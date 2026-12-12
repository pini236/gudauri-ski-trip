package io.github.pini236.skiapp.game.explain

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * The rules of the explaining game, pure Kotlin with no clock and no randomness of its own. The same values as
 * tools/explain/explain.js, proved by tools/fixtures/explain-rules.json (ExplainRulesTest). The deck takes an injected
 * generator: the tests seed [mulberry32], the app seeds from the platform's secure random.
 */
object ExplainRules {
    enum class SkipRule(val key: String) { MINUS("minus"), FREE("free"), THREE("three") }
    enum class Kind(val key: String) { NORMAL("normal"), MIME("mime"), OPEN("open"), TIE("tie") }

    /** One word of a round: [res] is `ok`, `skip` or `last`; [by] is the team that took the last word (null: nobody). */
    data class Word(val res: String, val by: Int? = null)
    data class Round(val kind: Kind, val team: Int = 0, val words: List<Word> = emptyList())
    data class Total(val total: Int, val ok: Int, val cost: Int, val otherTeam: Int?, val otherPoints: Int)
    class Team(val id: Int) { var score = 0; var st = 0; var mimeNext = false }
    data class Next(val kind: Kind, val team: Int = 0, val teams: List<Int> = emptyList(), val seconds: Int = 0, val pack: String? = null)

    /** The same generator as the reference engine (tools/yaniv/yaniv.js rng). */
    fun mulberry32(seed: Int): () -> Double {
        var s = seed
        return {
            s += 0x6D2B79F5
            var t = s
            t = (t xor (t ushr 15)) * (t or 1)
            t = t xor (t + (t xor (t ushr 7)) * (t or 61))
            (t xor (t ushr 14)).toUInt().toDouble() / 4294967296.0
        }
    }

    // ---- 1. the round's total ----

    /** The cost of each word of a round, in order; recomputed from scratch whenever the review changes a row. */
    fun skipCosts(words: List<Word>, rule: SkipRule, kind: Kind): List<Int> {
        var free = 3
        val open = kind == Kind.OPEN || kind == Kind.TIE
        return words.map { w ->
            when {
                w.res != "skip" -> 0
                open || rule == SkipRule.FREE -> 0
                rule == SkipRule.MINUS -> 1
                free > 0 -> { free--; 0 }
                else -> 1
            }
        }
    }

    fun roundTotal(r: Round, rule: SkipRule): Total {
        val m = if (r.kind == Kind.MIME) 2 else 1
        val costs = skipCosts(r.words, rule, r.kind)
        var ok = 0; var cost = 0; var lastBy: Int? = null
        r.words.forEachIndexed { i, w ->
            if (w.res == "ok") ok++
            if (w.res == "skip") cost += costs[i]
            if (w.res == "last") lastBy = w.by
        }
        val bonus = if (lastBy == r.team) m else 0
        val other = lastBy != null && lastBy != r.team
        return Total(ok * m - cost + bonus, ok, cost, if (other) lastBy else null, if (other) 1 else 0)
    }

    /**
     * The words guessed right in a finished round, for the games page's status line (tools/fixtures/games-status.json: zero is a result):
     * the correct ones, and the last word when a team took it. A round of one word for everyone (open, tie) is not a round of words: null.
     */
    fun guessed(r: Round): Int? =
        if (r.kind == Kind.OPEN || r.kind == Kind.TIE) null else r.words.count { it.res == "ok" || (it.res == "last" && it.by != null) }

    // ---- 2. stations, scores, the end ----

    fun stations(target: Int): IntArray = intArrayOf(ceil(target / 3.0).toInt(), ceil(target * 2 / 3.0).toInt())

    class Game(n: Int, val target: Int) {
        val teams = List(n) { Team(it) }
        var turn = 0
        var final = false
        val queue = ArrayList<Int>()
        var over = false
        var winner: Int? = null
        var tied: List<Int>? = null

        /** A team gains (or loses) points. The stations fire the first time its score is at or above them and below the target. */
        fun addPoints(id: Int, pts: Int): List<String> {
            val t = teams[id]; val s = stations(target); val ev = ArrayList<String>()
            t.score = max(0, t.score + pts)
            if (pts > 0 && t.score < target) {
                if (t.st < 1 && t.score >= s[0]) { t.st = 1; queue.add(id); ev.add("open") }
                if (t.st < 2 && t.score >= s[1]) { t.st = 2; t.mimeNext = true; ev.add("mime") }
            }
            if (pts > 0 && t.score >= target) final = true
            return ev
        }

        /** What is played next: a queued open round first (explained by the team that passed the station), then the regular turn. */
        fun next(): Next? {
            if (over) return null
            tied?.let { return Next(Kind.TIE, teams = it.toList()) }
            if (queue.isNotEmpty()) return Next(Kind.OPEN, team = queue[0])
            val team = turn % teams.size
            return if (teams[team].mimeNext) Next(Kind.MIME, team = team, seconds = 45, pack = "verbs") else Next(Kind.NORMAL, team = team)
        }

        private fun leaders(): List<Int> { val top = teams.maxOf { it.score }; return teams.filter { it.score == top }.map { it.id } }

        private fun checkEnd() {
            if (!final || (tied == null && turn % teams.size != 0)) return
            val l = leaders()
            if (l.size == 1) { over = true; winner = l[0]; tied = null } else tied = l
        }

        /** Applies a finished round. [picked]: the team that gets the +2 of an open round or the +1 of a tie round (null: nobody). Returns the events fired. */
        fun apply(round: Round, rule: SkipRule, picked: Int? = null): List<String> {
            var ev: List<String> = emptyList()
            if (round.kind == Kind.OPEN) {
                queue.removeAt(0)
                if (picked != null) ev = addPoints(picked, 2)
                checkEnd(); return ev
            }
            if (round.kind == Kind.TIE) {
                if (picked != null) addPoints(picked, 1)
                checkEnd(); return ev
            }
            val r = roundTotal(round, rule)
            if (round.kind == Kind.MIME) teams[round.team].mimeNext = false
            ev = addPoints(round.team, r.total)
            if (r.otherTeam != null) ev = ev + addPoints(r.otherTeam, r.otherPoints)
            turn++
            checkEnd()
            return ev
        }
    }

    // ---- 3. the stamp card's boxes ----

    data class Boxes(val perRow: Int, val rows: Int, val size: Int, val stationBoxes: IntArray, val summit: Int)

    /** s1 boxes to a row, so a row ends at a station or at the summit; the box is at most 46 and shrinks to fit [width]. */
    fun boxes(target: Int, width: Int = 250): Boxes {
        val st = stations(target); val s = st[0]
        return Boxes(s, ceil(target.toDouble() / s).toInt(), min(46, floor(width.toDouble() / s - 3).toInt()), st, target)
    }

    // ---- 4. the snowball clock ----

    data class Ball(val segment: Int, val x: Double, val y: Double, val cx: Double, val cy: Double, val r: Double, val rot: Double)

    /** The ball on a W x [ch] band, p = elapsed / seconds. The last five seconds are the second segment. */
    fun snowball(seconds: Int, ch: Int, p0: Double): Ball {
        val p = p0.coerceIn(0.0, 1.0)
        val a = doubleArrayOf(330.0, 18.0); val b = doubleArrayOf(128.0, (ch * .44).roundToInt().toDouble()); val c = doubleArrayOf(20.0, ch - 8.0)
        val u5 = 1 - 5.0 / seconds; val two = p > u5; val f = if (two) (p - u5) / (1 - u5) else p / u5
        val pp = if (two) b else a; val q = if (two) c else b
        val l = hypot(q[0] - pp[0], q[1] - pp[1]); val nx = -(q[1] - pp[1]) / l; val ny = -(pp[0] - q[0]) / l
        val r = if (two) 22 + 15 * f else 6 + 16 * f
        val x = pp[0] + (q[0] - pp[0]) * f; val y = pp[1] + (q[1] - pp[1]) * f
        return Ball(if (two) 2 else 1, x, y, x + nx * r, y + ny * r, r, (-p * seconds * 56) % 360)
    }

    // ---- 5. the deck: no repeat until a pack is used up ----

    /** A pack's saved order and the next index. Plain data, saved after every draw. */
    class Deck(var order: IntArray, var i: Int)
    data class Drawn(val pack: String, val word: String, val index: Int)

    fun shuffle(n: Int, rnd: () -> Double): IntArray {
        val a = IntArray(n) { it }
        for (i in n - 1 downTo 1) { val j = floor(rnd() * (i + 1)).toInt(); val t = a[i]; a[i] = a[j]; a[j] = t }
        return a
    }

    /** One rnd() for the weighted pack pick (even for one pack), then n rnd() calls only when the pack is used up or its size changed. */
    fun draw(ids: List<String>, packs: Map<String, List<String>>, decks: MutableMap<String, Deck>, rnd: () -> Double): Drawn {
        val tot = ids.sumOf { packs.getValue(it).size }
        var r = rnd() * tot; var id = ids[0]
        for (k in ids) { r -= packs.getValue(k).size; if (r < 0) { id = k; break } }
        val ws = packs.getValue(id)
        var d = decks[id]
        if (d == null || d.i >= d.order.size || d.order.size != ws.size) { d = Deck(shuffle(ws.size, rnd), 0); decks[id] = d }
        val idx = d.order[d.i++]
        return Drawn(id, ws[idx], idx)
    }

    // ---- 6. the text fit, against a stated metric (the fixture), so the search is proved; the screen measures with the real font ----

    private const val NARROW = "\"'.,:;!׳״"
    fun textWidth(s: String, size: Int): Double = s.sumOf { c -> if (c == ' ') .25 else if (NARROW.indexOf(c) >= 0) .28 else .5 } * size
    fun wrapMetric(text: String, size: Int, w: Double): List<String> {
        val lines = ArrayList<String>(); var cur = ""
        for (word in text.split(' ')) {
            val t = if (cur.isNotEmpty()) "$cur $word" else word
            if (cur.isNotEmpty() && textWidth(t, size) > w) { lines.add(cur); cur = word } else cur = t
        }
        lines.add(cur); return lines
    }
    fun fitsMetric(text: String, size: Int, w: Double, h: Double): Boolean {
        val ls = wrapMetric(text, size, w)
        return ls.size * size * 1.08 <= h && ls.all { textWidth(it, size) <= w }
    }
    /** The largest whole size in [lo, hi] for which [fits] holds, [lo] when none does (a binary search, as the reference). */
    fun fitSize(lo: Int, hi: Int, fits: (Int) -> Boolean): Int {
        var a = lo; var b = hi
        while (a < b) { val m = ceil((a + b) / 2.0).toInt(); if (fits(m)) a = m else b = m - 1 }
        return a
    }

    internal fun near(a: Double, b: Double, tol: Double) = abs(a - b) <= tol
}
