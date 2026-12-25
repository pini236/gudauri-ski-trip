package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import kotlin.math.abs

/**
 * "The day in a minute" of a date with several recordings (board DD51). Port of tools/dayrec/daymedia.py, where the rules are
 * written; the cases are tools/fixtures/day-media.json. Whole milliseconds only, so both phones are on the same frame, and the
 * time between two recordings takes none. A date with one recording has [DayPaint.film], as it always had.
 */
internal object DateFilm {
    private const val LENGTH = 60_000L
    private const val SLOW = 6_000L
    // the weights of DayPaint.film, times four
    private const val PLAIN = 1; private const val DESCENT = 4; private const val TOP = 12

    /** [ms]: the film's place at each second of the date from [t0]; whole numbers. */
    private class Clock(t0: Long, places: LongArray) : DayPaint.Film(t0, FloatArray(places.size) { places[it].toFloat() }) {
        private val p = places
        override fun at(f: Float): Long {
            val x = f.toLong()
            if (x <= 0L) return t0
            if (x >= p.last()) return t0 + (p.size - 1) * 1000L
            var lo = 0; var hi = p.size - 1
            while (hi - lo > 1) { val m = (lo + hi) / 2; if (p[m] <= x) lo = m else hi = m }
            return t0 + lo * 1000L + (x - p[lo]) * 1000L / (p[hi] - p[lo])
        }
        override fun of(t: Long): Float {
            if (p.size < 2) return 0f
            val s = (t - t0).coerceIn(0L, (p.size - 1) * 1000L); val i = (s / 1000L).toInt().coerceAtMost(p.size - 2)
            return (p[i] + (p[i + 1] - p[i]) * (s - i * 1000L) / 1000L).toFloat()
        }
    }

    /** [pieces]: the date's chart ([DayScreen.chart]); [results]: the analysis results of its analysed recordings; [maxAt]: the date's top speed. */
    fun of(pieces: List<DayScreen.Piece>, results: Map<String, JSONObject>, maxAt: Long?): DayPaint.Film {
        if (pieces.isEmpty()) return Clock(0L, longArrayOf(0L))
        val t0 = pieces.first().from; val n = ((pieces.last().to - t0) / 1000L).toInt() + 1
        val w = IntArray(n) { PLAIN }
        fun secs(a: Long, b: Long) = ((a - t0) / 1000L).coerceAtLeast(0L).toInt() until ((b - t0) / 1000L).coerceAtMost(n.toLong()).toInt()
        for (id in pieces.flatMap { it.ids }) {
            val r = results.getValue(id)
            val dark = r.optJSONArray("gaps")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty().map { secs(it.getLong("t0"), it.getLong("t1")) }
            for (s in DayScreen.segsOf(r)) if (s.optString("type") == "descent" && !s.optBoolean("gap"))
                for (k in secs(s.getLong("t0"), s.getLong("t1"))) if (dark.none { k in it }) w[k] = DESCENT
        }
        if (maxAt != null) for (k in 0 until n) if (abs(t0 + k * 1000L - maxAt) <= SLOW) w[k] = TOP
        for (p in pieces) if (p.seam) for (k in secs(p.from, p.to + 999L)) w[k] = 0
        val total = (0 until n - 1).sumOf { w[it].toLong() }
        var acc = 0L
        // the place is rounded, not the length of a second, so the last one is the whole minute
        return Clock(t0, LongArray(n) { k -> (if (total == 0L) 0L else (2 * LENGTH * acc + total) / (2 * total)).also { acc += w[k] } })
    }
}
