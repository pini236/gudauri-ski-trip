package io.github.pini236.skiapp.games.yaniv.ui

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import io.github.pini236.skiapp.fx.FxPrefs
import io.github.pini236.skiapp.fx.Synth
import io.github.pini236.skiapp.fx.Synth.Filter

/**
 * Real card recordings for Yaniv (G-8): Kenney's Casino Audio, Impact Sounds and RPG Audio (CC0), cut and shaped for the card room
 * (design/games-yaniv/audio/SOURCES.md on the card-room branch), re-encoded to Ogg Vorbis for every Android version; listed in
 * licenses/sounds.md. Several takes per sound, picked in turn, so a deal never repeats one click. Off with the settings' sound switch.
 */
class YanivSamples(private val context: Context) {
    private val pool = SoundPool.Builder().setMaxStreams(10)
        .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()
    private val ids = HashMap<String, Int>()
    private val turn = HashMap<String, Int>()

    init {
        val names = context.assets.list("games/yaniv/sounds").orEmpty()
        for (n in names) runCatching { context.assets.openFd("games/yaniv/sounds/$n").use { fd -> ids[n.removeSuffix(".ogg")] = pool.load(fd, 1) } }
    }

    /** Plays [name], or the next of its takes `name-1`, `name-2`, ... */
    fun play(name: String, vol: Float = 1f, rate: Float = 1f) {
        if (!FxPrefs.sound(context)) return
        val id = ids[name] ?: run {
            val takes = (1..6).mapNotNull { ids["$name-$it"] }
            if (takes.isEmpty()) return
            val k = (turn[name] ?: 0) % takes.size; turn[name] = k + 1; takes[k]
        }
        pool.play(id, vol.coerceIn(0f, 1f), vol.coerceIn(0f, 1f), 1, 0, rate.coerceIn(.5f, 2f))
    }

    fun release() = pool.release()
}

/**
 * The sounds of Yaniv (design/games-yaniv/SOUND.md). The cards, the table, the plates and the wheels are real recordings
 * ([YanivSamples]); the short musical notes (the call, a clean hand, the win and the loss, the slapdown's warning) stay made on the
 * phone by [Synth], as in the card room: no CC0 recording of them was found. Every sound has a visible twin.
 */
class YanivSounds(context: Context) {
    private val s = Synth(context)
    private val r = YanivSamples(context)

    fun pick() = r.play("card-tick", .7f)
    fun join() { r.play("card-tick", .7f, 1.12f); s.tone(0.0, 880.0, 880.0, .16, .06f, tri = true) }
    fun putBack() = r.play("card-tick", .5f, .86f)
    fun deal(i: Int) = r.play("card-deal", .55f, 1f + (i % 5) * .02f)
    fun put(cards: Int) { r.play("card-lay", .95f); if (cards > 1) r.play("card-lay", .6f, 1.06f) }
    fun take() = r.play("card-take", .8f)
    fun shuffle() = r.play("deck-riffle", .8f)
    fun slapOpen() { s.tone(0.0, 659.0, 659.0, .2, .12f, tri = true); s.tone(.09, 880.0, 880.0, .2, .12f, tri = true) }
    fun clockTick(last: Boolean) = r.play("wood-tap", if (last) .9f else .5f, if (last) 1.2f else 1.5f)
    fun slap() { r.play("pad-soft", 1f); r.play("card-lay", 1f, .9f) }
    fun callNotes() { r.play("sleeve-1", .8f); s.tone(.1, 587.0, 587.0, .5, .1f, tri = true); s.tone(.22, 740.0, 740.0, .5, .1f, tri = true); s.tone(.34, 880.0, 880.0, .7, .1f, tri = true) }
    fun stamp() { r.play("brass", .8f); r.play("pad-soft", .9f) }
    fun reveal() = r.play("hand-fan", .7f)
    fun flipTick(sum: Int) = r.play("card-tick", .6f, (1f + sum * .012f).coerceAtMost(1.5f))
    fun heart() { s.tone(0.0, 62.0, 50.0, .2, .35f); s.tone(.22, 58.0, 45.0, .2, .35f) }
    fun assaf() { r.play("pad-heavy", 1f); r.play("brass", 1f, .8f); s.tone(0.0, 128.0, 40.0, .8, .6f); s.tone(0.0, 293.0, 55.0, 1.0, .2f, saw = true, band = 400.0, q = 1.0) }
    fun secondCatcher() { r.play("pad-soft", .9f); s.tone(0.0, 140.0, 52.0, .2, .4f) }
    fun thirtyTick(i: Int) = r.play("wood-tap", if (i == 5) .9f else .5f)
    fun safe() { r.play("brass", .6f, 1.2f); listOf(587.0, 740.0, 880.0, 1175.0).forEachIndexed { i, f -> s.tone(.08 + i * .13, f, f, .8, .12f, tri = true) } }
    fun landingBell() { r.play("brass", .7f, 1.5f); s.tone(0.0, 1175.0, 1175.0, .6, .1f, tri = true) }
    fun out() { r.play("pad-heavy", .7f, .85f); s.tone(0.0, 196.0, 82.0, .7, .3f) }
    fun win() { r.play("hand-fan", .7f); listOf(293.0, 440.0, 587.0, 740.0, 880.0, 1175.0).forEachIndexed { i, f -> s.tone(.1 + i * .22, f, f, .9, .13f, tri = true) } }
    fun lose() { r.play("card-slide-1", .7f); listOf(440.0, 370.0, 293.0).forEachIndexed { i, f -> s.tone(.1 + i * .3, f, f, .6, .13f, tri = true) } }
    fun sheet() = r.play("card-slide-1", .5f, 1.1f)
    fun zero() = r.play("wood-tap", .7f, .9f)

    // the number wheels (SOUND.md rows wheel.tick, wheel.tok, wheel.stop, wheel.back, wheel.ten, wheel.lock): a light wooden tick
    fun wheelTick(k: Int) = r.play("wood-tap", .32f, (1.7f + (k % 10) * .01f).coerceAtMost(2f))
    fun wheelDown(k: Int) = r.play("wood-tap", .26f, 1.5f)
    fun wheelTok() = r.play("wood-tap", .6f, 1.1f)
    fun wheelStop() { r.play("wood-tap", .8f, .9f); r.play("pad-soft", .4f) }
    fun wheelTen(k: Int) = r.play("pad-soft", (.5f + .15f * k).coerceAtMost(1f))
    fun wheelLock() { r.play("wood-tap", .8f, .8f); r.play("pad-soft", .6f) }
    fun release() = r.release()
}
