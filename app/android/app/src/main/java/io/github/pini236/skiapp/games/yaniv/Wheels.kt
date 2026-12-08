package io.github.pini236.skiapp.games.yaniv

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sin

/**
 * The number wheels (design/games-yaniv/score/README.md, decision 104): a paper window with the total in ink, on a drum of
 * [wheels] wheels (hundreds, tens, units). It only DISPLAYS [value] (the engine's score, as a Float so a turn can be animated);
 * the last wheel turns one numeral per point and the one before it moves only while the last passes from 9 to 0, as in a counter.
 * Geometry of a drum: four numerals per wheel on a cylinder, 0.85 rad between two numerals; a numeral at angle a is moved by
 * sin(a)/0.85 of its height, squeezed to cos(a) and faded to 0.2 + 0.8 cos^2(a). A short number has no leading zero (47).
 */
object Wheels {
    const val STEP = 0.85f

    /** The position of each wheel for a counter at [value]: positions[0] is the units wheel. */
    fun positions(value: Float, wheels: Int): FloatArray {
        val p = FloatArray(wheels)
        var cur = value.coerceAtLeast(0f)
        for (k in 0 until wheels) {
            p[k] = cur
            val frac = cur - floor(cur / 10f) * 10f              // 0 until 10
            cur = floor(cur / 10f) + (frac - 9f).coerceIn(0f, 1f) // the next wheel moves while this one passes 9 to 0
        }
        return p
    }

    /**
     * How many wheels a window shows for [total]: one per digit, at least [min] (approved on the stills, 8.12.2026: `47` is two
     * wheels, `133` three; the window grows a wheel when the score passes 99).
     */
    fun count(total: Int, min: Int = 2): Int = maxOf(min, total.coerceAtLeast(0).toString().length)

    /**
     * Whether a numeral is printed: no leading zeros (`47`, never `047`). On wheel [k] > 0 the numeral at drum index [index]
     * (the wheel's absolute count, see [positions]) is blank while it is 0 or less; index 10 is a real 0 (the tens of 100).
     */
    fun shown(k: Int, index: Int): Boolean = k == 0 || index > 0

    /** The numerals that are visible on a wheel at position [p]: their digit, vertical offset in numeral heights, scale and alpha. */
    class Num(val digit: Int, val dy: Float, val sy: Float, val alpha: Float, val index: Int)
    fun numerals(p: Float): List<Num> {
        val base = floor(p).toInt()
        val out = ArrayList<Num>(4)
        for (i in -1..2) {
            val d = (base + i) - p                            // numerals between this one and the window's centre
            val a = d * STEP
            if (abs(a) >= Math.PI.toFloat() / 2f) continue
            val c = cos(a)
            out.add(Num(Math.floorMod(base + i, 10), sin(a) / STEP, c, 0.2f + 0.8f * c * c, base + i))
        }
        return out
    }

    /**
     * Who wears the leader's star (lowest total among the seats still in): nobody until someone has points (at the deal every seat
     * is 0 and nobody leads); ties share it.
     */
    fun leaders(totals: List<Int>, out: List<Boolean>): Set<Int> {
        val live = totals.indices.filter { !out.getOrElse(it) { false } }
        if (live.none { totals[it] > 0 }) return emptySet()
        val low = live.minOf { totals[it] }
        return live.filter { totals[it] == low }.toSet()
    }

    /** Each seat's place: the lowest total first, ties share a place, seats that are out after every seat still in. */
    fun places(totals: List<Int>, out: List<Boolean>): List<Int> {
        fun key(i: Int) = (if (out.getOrElse(i) { false }) 1_000_000 else 0) + totals[i]
        return totals.indices.map { i -> 1 + totals.indices.count { key(it) < key(i) } }
    }
}
