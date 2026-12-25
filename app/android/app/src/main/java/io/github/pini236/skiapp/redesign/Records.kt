package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.abs

/**
 * The completion round, part 1 (P05, P06): your records, against yourself only. The numbers come from the moments
 * engine's history (history.best), which the phone already keeps; the date, the run and the place from the saved day
 * whose number equals the record. A deleted day leaves the record without them. The example day never counts. Pure,
 * so a test pins the matching.
 */
internal object Records {
    /** A saved day: its id (the file's name), when it began, its analysis and its moments (null if missing). */
    class SavedDay(val id: String, val start: Long, val result: JSONObject, val moments: JSONObject?)

    /** One row: [what] the history's key, [value] the record (null: none yet), and where it comes from when the day is still there. */
    class Row(
        val what: String, val value: Double?, val day: SavedDay?, val runs: List<String> = emptyList(),
        val at: DoubleArray? = null, val atT: Long? = null, val fresh: Boolean = false,
        /** By date (D9): the date's card, whose sum this is; [day] is then its first recording. */
        val date: DaysByDate.DateCard? = null,
    )

    /**
     * The numbers "in a day" by date (tools/dayrec/days.py `records`, rule 9; Pini, 24.12.2026): the biggest date in place of the
     * biggest recording. A bigger record of the history stays as [rows] has it. The other rows are of one descent: as they are.
     * All of them only from Gudauri (rule 10): the history [best] is read through [here] and never written.
     */
    fun byDate(best: JSONObject, recs: List<DaysByDate.Rec>, days: List<SavedDay>): List<Row> {
        val away = recs.filter { DaysByDate.hidden(it) }.map { it.id }.toSet()
        val ours = days.filter { it.id !in away }
        val out = recs.filter { DaysByDate.hidden(it) && !it.inside }.map { it.id }.toSet()
        val rows = rows(here(best, ours, days.filter { it.id in out }), ours)
        val cards = DaysByDate.dates(recs.filterNot(DaysByDate::hidden)).asReversed().filter { it.descents > 0 }
        return rows.map { r ->
            val of: (DaysByDate.DateCard) -> Double = when (r.what) {
                "drop_m" -> ({ c -> c.dropM })
                "descents" -> ({ c -> c.descents.toDouble() })
                "ski_dist_m" -> ({ c -> c.distM })
                else -> return@map r
            }
            val top = cards.maxByOrNull(of) // the first of equal ones
            if (top == null || of(top) <= 0 || (r.value != null && r.value > of(top) + .05)) return@map r
            Row(r.what, of(top), ours.firstOrNull { it.id == top.recs.first { x -> x.state == DaysByDate.State.OK && x.descents > 0 }.id },
                fresh = top === cards.last() && cards.dropLast(1).all { of(it) < of(top) }, date = top)
        }
    }

    /** What a recording could have written in the history under a key; a recording of one descent writes no "in a day". */
    private fun own(what: String, d: SavedDay): Double? = when (what) {
        "longest_m" -> descents(d.result).filter { !it.optBoolean("gap") }.mapNotNull { num(it, "dist_m") }.maxOrNull()
        "steep_deg" -> items(d.moments).firstOrNull { it.optString("key") == "steepest" }?.let { num(it.optJSONObject("p"), "deg") }
        "max_kmh" -> num(d.result.optJSONObject("stats"), what)
        else -> if (isDay(d.result)) num(d.result.optJSONObject("stats"), what) else null
    }

    /**
     * The history's records as they are read: one that is bigger than everything of [ours], and that a recording of [outside]
     * has, was set outside Gudauri and is no record; the greatest of ours stands in its place, or none. One that no recording
     * has is of a deleted day and stays.
     */
    fun here(best: JSONObject, ours: List<SavedDay>, outside: List<SavedDay>): JSONObject {
        val out = JSONObject(best.toString())
        for (what in ORDER) {
            val old = num(best, what) ?: continue
            val mine = ours.mapNotNull { own(what, it) }
            if (outside.none { d -> own(what, d)?.let { near(it, old) } == true } || mine.any { it > old || near(it, old) }) continue
            mine.filter { it > 0 }.maxOrNull()?.let { out.put(what, it) } ?: out.remove(what)
        }
        return out
    }

    /** The order of the six rows (the handoff's table). */
    val ORDER = listOf("max_kmh", "longest_m", "drop_m", "descents", "ski_dist_m", "steep_deg")

    private fun near(a: Double, b: Double) = abs(a - b) < 0.05 * maxOf(1.0, abs(b) / 1000.0)
    private fun num(o: JSONObject?, k: String): Double? = if (o == null || !o.has(k) || o.isNull(k)) null else o.optDouble(k).takeIf { !it.isNaN() }
    private fun descents(r: JSONObject): List<JSONObject> =
        r.optJSONArray("segments")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty().filter { it.optString("type") == "descent" }
    private fun runsOf(d: JSONObject): List<String> {
        val out = LinkedHashSet<String>()
        val legs = d.optJSONArray("legs") ?: JSONArray()
        for (i in 0 until legs.length()) { val l = legs.getJSONObject(i); if (l.optString("kind") == "run") l.optJSONArray("runs")?.let { a -> for (j in 0 until a.length()) out += a.getString(j) } }
        return out.toList()
    }
    private fun items(m: JSONObject?): List<JSONObject> = m?.optJSONArray("items")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty()
    private fun isDay(r: JSONObject) = r.optString("mode", "day") == "day"

    /**
     * The rows for [best] (history.best) over the saved [days] (no example day among them), oldest first. "New" is on a
     * record set on the last day recorded: that day has a record moment for it, or it is the only day.
     */
    fun rows(best: JSONObject, days: List<SavedDay>): List<Row> {
        // a recording without descents is not a day here (the designer, 24.11.2026), and neither is one descent alone
        val real = days.filter { isDay(it.result) && descents(it.result).isNotEmpty() }
        val last = real.maxByOrNull { it.start }
        fun fresh(what: String, d: SavedDay?): Boolean {
            if (d == null || d !== last) return false
            if (real.size == 1) return true
            return items(d.moments).any { (it.optString("key") == "record" && it.optJSONObject("p")?.optString("what") == what) ||
                (what == "steep_deg" && it.optString("key") == "steepest" && it.optJSONObject("p")?.optBoolean("ever") == true) }
        }
        return ORDER.map { what ->
            val v = num(best, what)
            if (v == null) return@map Row(what, null, null)
            // the first day that matches is the day the record was set (an equal later day set no record)
            // a whole day before one descent recorded at the same time, so a record is found on the day
            val sorted = days.sortedWith(compareBy<SavedDay>({ it.start }, { if (isDay(it.result)) 0 else 1 }))
            when (what) {
                "max_kmh" -> {
                    val d = sorted.firstOrNull { num(it.result.optJSONObject("stats"), "max_kmh")?.let { m -> near(m, v) } == true }
                    val maxAt = d?.result?.optJSONObject("stats")?.optJSONObject("max_at")
                    val t = maxAt?.optLong("t")
                    val desc = d?.let { descents(it.result).firstOrNull { s -> t != null && t >= s.optLong("t0") && t <= s.optLong("t1") } }
                    Row(what, v, d, desc?.let { runsOf(it) }.orEmpty(), maxAt?.let { doubleArrayOf(it.optDouble("lat"), it.optDouble("lon")) }, t, fresh(what, d))
                }
                "longest_m" -> {
                    var hit: Pair<SavedDay, JSONObject>? = null
                    for (d in sorted) { val s = descents(d.result).firstOrNull { near(it.optDouble("dist_m"), v) }; if (s != null) { hit = d to s; break } }
                    Row(what, v, hit?.first, hit?.second?.let { runsOf(it) }.orEmpty(), null, hit?.second?.optLong("t0"), fresh(what, hit?.first))
                }
                "descents" -> {
                    val d = sorted.firstOrNull { isDay(it.result) && descents(it.result).size == v.toInt() && v > 0 }
                    Row(what, v, d, fresh = fresh(what, d))
                }
                "drop_m", "ski_dist_m" -> {
                    val d = sorted.firstOrNull { isDay(it.result) && descents(it.result).isNotEmpty() && num(it.result.optJSONObject("stats"), what)?.let { m -> near(m, v) } == true }
                    Row(what, v, d, fresh = fresh(what, d))
                }
                else -> { // steep_deg: the day with a "steepest" moment at that angle, and its run
                    var hit: Pair<SavedDay, JSONObject>? = null
                    for (d in sorted) { val it = items(d.moments).firstOrNull { i -> i.optString("key") == "steepest" && i.optJSONObject("p")?.optInt("deg") == v.toInt() }; if (it != null) { hit = d to it; break } }
                    Row(what, v, hit?.first, listOfNotNull(hit?.second?.optJSONObject("p")?.optString("run")?.takeIf { it.isNotEmpty() }), null, null, fresh(what, hit?.first))
                }
            }
        }
    }
}
