package io.github.pini236.skiapp.games.yaniv

import org.json.JSONArray
import org.json.JSONObject
import kotlin.random.Random

/** How a game is set up. Seat 0 is the phone's owner. Names stay on the phone; they never enter a measurement event. */
data class YSetup(
    val mode: String = MODE_BOTS,            // bots | real
    val seats: Int = 3,                      // 2..6 in total, me included
    val nameSet: String = "lifts",
    val names: List<String> = emptyList(),   // typed names per seat; blank means the set's name
    val opts: YOpts = YOpts(),
) {
    companion object {
        const val MODE_BOTS = "bots"
        const val MODE_REAL = "real"
        const val NAME_MAX = 14
    }
}

/** One finished round, for the round table. Arrays are per seat; null for a seat that was out. */
class RoundRec(val caller: Int, val sums: List<Int?>, val gains: List<Int?>, val after: List<Int?>, val assaf: Boolean, val landing: Boolean)

object Names {
    /** A seat's name: the typed one (one line, at most 14 characters), else the set's, else "player N" from [fallback]. */
    fun resolve(typed: String?, setNames: List<String>, seat: Int, fallback: (Int) -> String): String {
        val t = typed?.trim()?.replace('\n', ' ')?.take(YSetup.NAME_MAX)
        if (!t.isNullOrEmpty()) return t
        return setNames.getOrNull(seat - 1)?.trim()?.take(YSetup.NAME_MAX)?.takeIf { it.isNotEmpty() } ?: fallback(seat + 1)
    }
}

/**
 * What Yaniv keeps of finished games (round 2, 8.12.2026): counters only, on this phone, beside the saved game. Never sent, never in a
 * measurement event. The games page writes its status line from them (tools/fixtures/games-status.json).
 */
data class YanivRecord(val played: Int = 0, val phonePlayed: Int = 0, val phoneWins: Int = 0) {
    /**
     * A game that ended. Against the phone a win is the engine's own [winner] being seat 0 (a tie is decided by the engine's rule, not by
     * a second look at the totals); null is a game that ended for me before the table had a winner (I went out). With real cards only the
     * count grows. A game that was left is not finished: nothing calls this, and it counts nowhere.
     */
    fun finished(mode: String, winner: Int?): YanivRecord =
        if (mode == YSetup.MODE_BOTS) YanivRecord(played + 1, phonePlayed + 1, phoneWins + if (winner == 0) 1 else 0) else copy(played = played + 1)
}

/** What the front screen shows of a saved game (board E3): the round, each seat's total and who is out. */
class YanivSaved(val setup: YSetup, val round: Int, val totals: List<Int>, val outs: List<Boolean>) {
    companion object {
        /** From a saved table or a saved scoreboard; null when the file does not read (then there is nothing to continue). */
        fun of(j: JSONObject): YanivSaved? = runCatching {
            val setup = YanivSession.setupOf(j); val ps = j.getJSONArray("players")
            val round = if (setup.mode == YSetup.MODE_BOTS) j.getInt("round") else j.getJSONArray("history").length() + 1
            YanivSaved(setup, round.coerceAtLeast(1), List(setup.seats) { ps.getJSONObject(it).getInt("total") }, List(setup.seats) { ps.getJSONObject(it).getBoolean("out") })
        }.getOrNull()
    }
}

/** A game against the phone's players: the engine, the bots, the history, and a save that restores the same table. */
class YanivSession(val setup: YSetup, val rnd: Random, restore: JSONObject? = null) {
    val n = setup.seats
    val g = YGame(n, setup.opts)
    /** The persona behind each seat; null for me (seat 0). */
    val personas: List<String?> = List(n) { if (it == 0) null else Persona.ORDER[(it - 1) % Persona.ORDER.size] }
    private val mems = List(n) { Persona.Mem() }
    val history = ArrayList<RoundRec>()
    /** The bots' lines already said this round (a lift speaks at most once a round). */
    var spoke = HashSet<Int>()
    var roundsPlayed = 0

    init {
        if (restore != null) load(restore) else g.starter = 0 // the first game always starts with me
    }

    val finished get() = g.winner != null
    val myTurn get() = g.turn == 0 && (g.phase == Phase.THROW || g.phase == Phase.TAKE || g.phase == Phase.SLAP)

    fun deal(): YGame {
        mems.forEach { it.waited = 0; it.plan = null }; spoke = HashSet()
        return Yaniv.deal(g, Yaniv.fullDeck().shuffled(rnd))
    }

    fun act(a: Action): List<Ev> {
        val ev = Yaniv.apply(g, a) { it.shuffled(rnd) }
        ev.forEach { e ->
            if (e is Ev.Round) {
                val r = e.r
                history.add(RoundRec(r.caller, List(n) { r.sums[it] }, List(n) { r.gains[it] }, List(n) { r.after[it] }, r.assaf, r.landings.isNotEmpty()))
                roundsPlayed++
            }
        }
        return ev
    }

    /** What the bot at the current seat would do now. */
    fun botAction(): Action {
        val p = g.turn; val persona = Persona.ALL.getValue(personas[p]!!)
        return persona.move(g, p, rnd, mems[p])
    }

    fun thinkMs(): Int { val persona = Persona.ALL.getValue(personas[g.turn]!!); return rnd.nextInt(persona.thinkMs.first, persona.thinkMs.last + 1) }

    // ---- save and restore ----
    private fun arr(l: List<String>) = JSONArray(l)
    private fun thr(t: Throw?): Any = t?.let { JSONObject().put("k", it.kind).put("c", arr(it.cards)).put("by", it.by) } ?: JSONObject.NULL

    fun toJson(): JSONObject = JSONObject().apply {
        put("v", 1)
        put("setup", JSONObject().put("mode", setup.mode).put("seats", setup.seats).put("set", setup.nameSet).put("names", JSONArray(setup.names))
            .put("opts", JSONObject().put("handSize", setup.opts.handSize).put("yanivAt", setup.opts.yanivAt).put("penalty", setup.opts.penalty)
                .put("lowestZero", setup.opts.lowestZero).put("limit", setup.opts.limit).put("landings", setup.opts.landings).put("slapdown", setup.opts.slapdown)
                .put("jokerInSets", setup.opts.jokerInSets).put("openCard", setup.opts.openCard)))
        put("round", g.round); put("starter", g.starter); put("phase", g.phase.name); put("turn", g.turn); put("turns", g.turns)
        put("deck", arr(g.deck)); put("buried", arr(g.buried)); put("slap", g.slapCard ?: JSONObject.NULL)
        put("prev", thr(g.prev)); put("cur", thr(g.cur)); put("winner", g.winner ?: JSONObject.NULL)
        put("players", JSONArray().also { a -> g.players.forEach { p -> a.put(JSONObject().put("hand", arr(p.hand)).put("total", p.total).put("out", p.out)) } })
        put("history", JSONArray().also { a -> history.forEach { h ->
            a.put(JSONObject().put("caller", h.caller).put("assaf", h.assaf).put("landing", h.landing)
                .put("sums", JSONArray(h.sums.map { it ?: JSONObject.NULL })).put("gains", JSONArray(h.gains.map { it ?: JSONObject.NULL })).put("after", JSONArray(h.after.map { it ?: JSONObject.NULL })))
        } })
        put("played", roundsPlayed)
    }

    private fun strs(a: JSONArray) = MutableList(a.length()) { a.getString(it) }
    private fun thr(o: JSONObject?) = o?.let { Throw(it.getString("k"), strs(it.getJSONArray("c")), it.getInt("by")) }
    private fun nint(a: JSONArray) = List(a.length()) { if (a.isNull(it)) null else a.getInt(it) }

    private fun load(j: JSONObject) {
        g.round = j.getInt("round"); g.starter = j.getInt("starter"); g.phase = Phase.valueOf(j.getString("phase")); g.turn = j.getInt("turn"); g.turns = j.getInt("turns")
        g.deck = strs(j.getJSONArray("deck")); g.buried = strs(j.getJSONArray("buried")); g.slapCard = j.optString("slap", "").ifEmpty { null }
        g.prev = thr(j.optJSONObject("prev")); g.cur = thr(j.optJSONObject("cur")); g.winner = if (j.isNull("winner")) null else j.getInt("winner")
        val ps = j.getJSONArray("players")
        for (i in 0 until n) { val p = ps.getJSONObject(i); g.players[i].hand = strs(p.getJSONArray("hand")); g.players[i].total = p.getInt("total"); g.players[i].out = p.getBoolean("out") }
        val h = j.getJSONArray("history")
        for (i in 0 until h.length()) { val o = h.getJSONObject(i); history.add(RoundRec(o.getInt("caller"), nint(o.getJSONArray("sums")), nint(o.getJSONArray("gains")), nint(o.getJSONArray("after")), o.getBoolean("assaf"), o.getBoolean("landing"))) }
        roundsPlayed = j.optInt("played", history.size)
    }

    companion object {
        fun setupOf(j: JSONObject): YSetup {
            val s = j.getJSONObject("setup")
            return YSetup(s.getString("mode"), s.getInt("seats"), s.getString("set"), s.getJSONArray("names").let { a -> List(a.length()) { a.getString(it) } }, YOpts.from(s.getJSONObject("opts")))
        }
        fun restore(j: JSONObject, rnd: Random) = YanivSession(setupOf(j), rnd, j)
    }
}

/**
 * The real-cards scoreboard: no cards, no bots. It knows only each seat's hand total when a round ends (decision of the design:
 * the same engine path, [Yaniv.scoreFromSums]). Undo returns the last round.
 */
class Scoreboard(val setup: YSetup, restore: JSONObject? = null) {
    val n = setup.seats
    val g = YGame(n, setup.opts)
    val history = ArrayList<RoundRec>()
    private val undo = ArrayList<IntArray>()   // per round: totals, then out flags, then the starter and the winner (-1: none)

    init { if (restore != null) load(restore) }

    /** Whose deal it is now. */
    val dealer get() = g.starter
    val winner get() = g.winner
    val maxCaller get() = g.opts.yanivAt

    /** A round: [caller] and the hand totals of the seats still in. A caller with more than the Yaniv limit is refused (null). */
    fun submit(caller: Int, sums: Map<Int, Int>): Reveal? {
        if (g.winner != null || g.players[caller].out) return null
        if ((sums[caller] ?: return null) > g.opts.yanivAt) return null
        if (Yaniv.active(g).any { it !in sums }) return null
        undo.add(snap())
        g.phase = Phase.THROW
        val r = Yaniv.scoreFromSums(g, caller, sums)
        history.add(RoundRec(r.caller, List(n) { r.sums[it] }, List(n) { r.gains[it] }, List(n) { r.after[it] }, r.assaf, r.landings.isNotEmpty()))
        return r
    }

    fun canUndo() = undo.isNotEmpty()

    fun undoLast() {
        val s = undo.removeLastOrNull() ?: return
        for (i in 0 until n) { g.players[i].total = s[i]; g.players[i].out = s[n + i] == 1 }
        g.starter = s[2 * n]; g.winner = if (s[2 * n + 1] < 0) null else s[2 * n + 1]; g.phase = Phase.IDLE
        history.removeLastOrNull()
    }

    private fun snap(): IntArray {
        val a = IntArray(2 * n + 2)
        for (i in 0 until n) { a[i] = g.players[i].total; a[n + i] = if (g.players[i].out) 1 else 0 }
        a[2 * n] = g.starter; a[2 * n + 1] = g.winner ?: -1
        return a
    }

    fun toJson(): JSONObject = JSONObject().apply {
        put("v", 1)
        put("setup", JSONObject().put("mode", setup.mode).put("seats", setup.seats).put("set", setup.nameSet).put("names", JSONArray(setup.names))
            .put("opts", JSONObject().put("yanivAt", setup.opts.yanivAt).put("penalty", setup.opts.penalty).put("lowestZero", setup.opts.lowestZero).put("limit", setup.opts.limit).put("landings", setup.opts.landings)))
        put("players", JSONArray().also { a -> g.players.forEach { p -> a.put(JSONObject().put("total", p.total).put("out", p.out)) } })
        put("starter", g.starter); put("winner", g.winner ?: JSONObject.NULL)
        put("undo", JSONArray().also { a -> undo.forEach { a.put(JSONArray(it.toList())) } })
        put("history", JSONArray().also { a -> history.forEach { h ->
            a.put(JSONObject().put("caller", h.caller).put("assaf", h.assaf).put("landing", h.landing)
                .put("sums", JSONArray(h.sums.map { it ?: JSONObject.NULL })).put("gains", JSONArray(h.gains.map { it ?: JSONObject.NULL })).put("after", JSONArray(h.after.map { it ?: JSONObject.NULL })))
        } })
    }

    private fun nint(a: JSONArray) = List(a.length()) { if (a.isNull(it)) null else a.getInt(it) }
    private fun load(j: JSONObject) {
        val ps = j.getJSONArray("players")
        for (i in 0 until n) { val p = ps.getJSONObject(i); g.players[i].total = p.getInt("total"); g.players[i].out = p.getBoolean("out") }
        g.starter = j.getInt("starter"); g.winner = if (j.isNull("winner")) null else j.getInt("winner")
        j.getJSONArray("undo").let { a -> for (i in 0 until a.length()) { val r = a.getJSONArray(i); undo.add(IntArray(r.length()) { r.getInt(it) }) } }
        val h = j.getJSONArray("history")
        for (i in 0 until h.length()) { val o = h.getJSONObject(i); history.add(RoundRec(o.getInt("caller"), nint(o.getJSONArray("sums")), nint(o.getJSONArray("gains")), nint(o.getJSONArray("after")), o.getBoolean("assaf"), o.getBoolean("landing"))) }
    }

    companion object {
        fun restore(j: JSONObject) = Scoreboard(YanivSession.setupOf(j), j)
    }
}
