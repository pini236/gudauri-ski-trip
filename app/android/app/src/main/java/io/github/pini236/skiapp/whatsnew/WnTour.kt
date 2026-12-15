package io.github.pini236.skiapp.whatsnew

import androidx.compose.runtime.MutableFloatState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.github.pini236.skiapp.qa.Qa

/**
 * The pure rules of the "new this season" tour (D4 round 5, design/handoff/2026-12-14-new-this-season-tour): the stops in
 * mountain order, the motion's timings, the count-up, the story bar's segments. No Android types; the unit tests and the
 * iPhone port read the same numbers.
 */
object WnTourRules {
    /** the cover card's shelf key (no item: the tour's first and last card) */
    const val COVER = "cover"
    /** mountain order (WN25): the camera turns to the Kobi face once, at the last stop */
    val ORDER = listOf("carpet", "tbars", "tatra-3", "night", "snow", "kobi-3")
    /** the cover's cascade (the front's new lines, 0.12 s apart) */
    val COVER_LINES = listOf("tatra-3", "tbars", "carpet")

    const val LINE_MS = 1200
    const val LIFT_FADE_MS = 250
    const val COUNT_MS = 600
    const val STAR_MS = 220
    const val STAR_GAP_MS = 120L
    const val HOLD_MS = 5000
    const val MANUAL_LINE_MS = 500
    const val CASCADE_MS = 120L
    const val VEIL_MS = 900
    /** the night veil (night `veil` token) */
    const val VEIL = 0x94060B16.toInt()

    /** the tour's stops present in [d], in mountain order (only items the file has) */
    fun stops(d: WhatsNew.Data): List<String> = ORDER.filter { id -> d.item(id)?.announced == true }

    /** the shelf keys of the new lens: the cover, then the stops */
    fun keys(d: WhatsNew.Data): List<String> = listOf(WnRules.key(COVER)) + stops(d).map { WnRules.key(it) }

    /** autoplay only without Reduce Motion and without a screen reader */
    fun autoplay(reduced: Boolean, screenReader: Boolean) = !reduced && !screenReader

    enum class Seg { SEEN, CURRENT, COMING }

    /** segment [i] (0-based) of the story bar at [stop] (1-based; 0 the cover); [ended]: all seen */
    fun seg(i: Int, stop: Int, ended: Boolean): Seg = when {
        ended -> Seg.SEEN
        stop <= 0 -> Seg.COMING
        i < stop - 1 -> Seg.SEEN
        i == stop - 1 -> Seg.CURRENT
        else -> Seg.COMING
    }

    /**
     * The number at [f] (0 to 1) of the count from 0 to [value] (as the card prints it): a decimal ("3.0", "7.5") in 0.1
     * steps, whole metres in round steps of 10; anything else ("26/27") is shown final.
     */
    fun count(value: String, f: Float): String {
        val t = f.coerceIn(0f, 1f)
        if (t >= 1f) return value
        Regex("""^(\d+)\.(\d)$""").matchEntire(value)?.let { m ->
            val tenths = (m.groupValues[1].toInt() * 10 + m.groupValues[2].toInt())
            val n = (tenths * t).toInt()
            return "${n / 10}.${n % 10}"
        }
        if (Regex("""^\d+$""").matches(value)) {
            val v = value.toInt()
            return ((v * t).toInt() / 10 * 10).toString()
        }
        return value
    }

    /**
     * true when item [id] is not drawn at all: a tour stop ([stops], in order) not yet reached at [stop] (0 the cover), and
     * not one of the cover's lines; never at the [end] or without [stops]
     */
    fun hidden(stops: List<String>, id: String, stop: Int, end: Boolean): Boolean {
        if (end || stops.isEmpty() || id in COVER_LINES) return false
        val i = stops.indexOf(id)
        return i >= 0 && i + 1 > stop
    }

    /** the stop whose card is at shelf index [i] (index 0 the cover): 1-based, 0 for the cover */
    fun stopAt(i: Int) = i.coerceAtLeast(0)
}

/**
 * The tour's state (main thread only): what plays, which stop, and the per-item draw-in, star and count the layer and the
 * cards read in their draw (each a float state made once per item, so nothing is allocated per frame).
 */
object WnTour {
    enum class Phase { COVER, PLAYING, PAUSED, END }

    var phase by mutableStateOf(Phase.COVER)
        private set
    /** 0 the cover, 1 to 6 the stops */
    var stop by mutableIntStateOf(0)
    /** the current stop's story-bar fill, 0 to 1 */
    val hold = mutableFloatStateOf(0f)
    /** the current card's count-up, 0 to 1 */
    val count = mutableFloatStateOf(1f)
    /** the night veil over the stage, 0 to 1 */
    val veil = mutableFloatStateOf(0f)
    /** the snow stop's clock, seconds since the camera settled on it (negative: not on it), and the stop's pistes (WN6, C-6) */
    val snowT = mutableFloatStateOf(-1f)
    var fxRefs: List<String> = emptyList()
    /**
     * the night stop's lit lines (new-routes.json `litLines[]`, metres x, y pairs of the site's projection), used instead
     * of [fxRefs] for the lamps when the night item's lit lines resolve; only ever lit, never drawn as a line
     */
    var fxLit: List<FloatArray> = emptyList()
    /** the night stop's lamps on its newly lit pistes ([fxRefs]) or lit lines ([fxLit]), 0 to 1 (WN5) */
    val lamps = mutableFloatStateOf(0f)
    /** the shelf index the tour asks the shelf to bring to the middle (-1 none) and its sequence */
    var goTo by mutableIntStateOf(-1)
        private set
    var goSeq by mutableIntStateOf(0)
        private set
    /** set by the discovery card's "tour the mountain": the lens plays at once */
    var autoStart = false
    /** the shelf key the camera last settled on (Stage.whenSettled; the stop's motion starts from it) */
    var arrivedKey by mutableStateOf<String?>(null)
        private set
    var arrivedSeq by mutableIntStateOf(0)
        private set
    private var pausedAt = 0L
    /** the emulator only (qa.redesign wn:tour:play:qa): each stop held this many times longer, so a slow emulator draws and shoots it */
    var qaHold = 1

    private val draws = HashMap<String, MutableFloatState>()
    private val stars = HashMap<String, MutableFloatState>()
    fun drawOf(id: String): MutableFloatState = draws.getOrPut(id) { mutableFloatStateOf(1f) }
    fun starOf(id: String): MutableFloatState = stars.getOrPut(id) { mutableFloatStateOf(1f) }
    /** read in draw: the item's draw-in (1 drawn whole) */
    fun draw(id: String) = if (hidden(id)) 0f else draws[id]?.floatValue ?: 1f
    fun star(id: String) = if (hidden(id)) 0f else stars[id]?.floatValue ?: 1f

    /**
     * the tour's stops in order while the cover plays its cascade (empty: nothing hidden, e.g. Reduce Motion); the canvas
     * ("Cover (stop 0)") and the iPhone (`WnTourState.line`): the cover shows only [WnTourRules.COVER_LINES], and a stop's
     * line and star stay hidden until the tour reaches it; the end shows everything
     */
    var unseenFrom by mutableStateOf<List<String>>(emptyList())
    fun hidden(id: String): Boolean = WnTourRules.hidden(unseenFrom, id, stop, phase == Phase.END)

    val playing get() = phase == Phase.PLAYING

    /** the lens opened, closed, a card opened or the app left: the cover again, everything drawn whole */
    fun reset() {
        phase = Phase.COVER; stop = 0; hold.floatValue = 0f; count.floatValue = 1f; veil.floatValue = 0f; snowT.floatValue = -1f; lamps.floatValue = 0f
        for (s in draws.values) s.floatValue = 1f
        for (s in stars.values) s.floatValue = 1f
    }

    fun play(fromIndex: Int) {
        val next = if (phase == Phase.END || fromIndex <= 0) 1 else fromIndex
        phase = Phase.PLAYING; stop = next; hold.floatValue = 0f
        ask(next); Qa.log("redesign wn tour play $next")
    }

    /** a touch on the mountain or the shelf: autoplay pauses, the current stop stays drawn */
    fun pause(why: String) {
        if (phase != Phase.PLAYING) return
        phase = Phase.PAUSED; pausedAt = System.currentTimeMillis(); finishStop()
        Qa.log("redesign wn tour pause $why")
    }

    /** the head button: pause, play or replay; a press whose own touch just paused the tour keeps it paused */
    fun toggle(index: Int) {
        when (phase) {
            Phase.PLAYING -> pause("button")
            Phase.PAUSED -> if (System.currentTimeMillis() - pausedAt > 400) play(index)
            else -> play(0)
        }
    }

    fun ended() { phase = Phase.END; stop = 0; hold.floatValue = 1f; veil.floatValue = 0f; ask(0); Qa.log("redesign wn tour end") }
    fun advance(stops: Int) { if (stop >= stops) ended() else { stop += 1; hold.floatValue = 0f; ask(stop); Qa.log("redesign wn tour next $stop") } }

    /** a card came to the middle by hand (paused or manual): the stop follows the card */
    fun manual(index: Int) { if (phase != Phase.PLAYING) stop = WnTourRules.stopAt(index) }

    fun arrived(key: String) { arrivedKey = key; arrivedSeq++ }

    private fun ask(index: Int) {
        goTo = index; goSeq++
        if (phase == Phase.PLAYING) unseenFrom.getOrNull(index - 1)?.let { drawOf(it).floatValue = 0f; starOf(it).floatValue = 0f }
    }
    private fun finishStop() { hold.floatValue = 0f; count.floatValue = 1f }
}
