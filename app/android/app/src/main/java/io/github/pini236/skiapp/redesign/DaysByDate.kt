package io.github.pini236.skiapp.redesign

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.github.pini236.skiapp.BuildConfig
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.IdleWatch
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * My days by date (part A1 of design/handoff/2026-12-24-days-by-date): a day is a date and holds all its recordings. Port of
 * tools/dayrec/days.py, where the rules are written; the cases are tools/fixtures/days-by-date.json. It only reads: nothing
 * recorded or saved is written here, and the moments' counters are never run.
 */
internal object DaysByDate {
    /**
     * On since 25.12.2026 (Pini: one Android version with everything, DECISIONS 26 item 19): the list, the menu and "Me" go by
     * date. There is no fallback list (Pini, 24.12.2026). The commit that turned it on also changed the three texts of
     * [DaysByDateFlagTest]; setting it false again needs the old words back, or that test fails.
     */
    const val ENABLED = true

    /** The emulator's runs ask for it (qa.redesign bydate, with the list open). */
    var qa by mutableStateOf(false)
    fun on(): Boolean = ENABLED || (BuildConfig.DEBUG && qa)

    enum class State { OK, PENDING, FAILED, RUNNING }

    /** What the phone knows of one recording; the numbers are 0 (and null) unless it is [State.OK]. */
    class Rec(val id: String, val start: Long, val first: Long?, val end: Long?, val tz: String?, val state: State, val inside: Boolean,
              val descents: Int, val dropM: Double, val distM: Double, val maxKmh: Double?, val cutAt: Long?, val record: Boolean,
              /** The time of its closing line; asked for only where there is no reading. */
              val stopAt: Long? = null) {
        fun asRecord() = Rec(id, start, first, end, tz, state, inside, descents, dropM, distM, maxKmh, cutAt, true, stopAt)
    }

    /** NUMBERS: there are descents. NONE: all analysed, no descents. HOURS: something is not analysed, nothing to say yet. */
    enum class Show { NUMBERS, NONE, HOURS }

    class DateCard(val date: String, val recs: List<Rec>, val show: Show, val descents: Int, val dropM: Double, val distM: Double, val maxKmh: Double?,
                   val from: String, val to: String?, val toDate: String?, val record: Boolean, val cutAt: Long?, val cutTz: String?)

    class Trip(val dates: List<String>, val descents: Int, val dropM: Double, val distM: Double, val bars: List<Double>) { val days get() = dates.size }

    private val HM = DateTimeFormatter.ofPattern("HH:mm")
    fun hm(ms: Long, tz: String?): String {
        val zone = runCatching { ZoneId.of(tz?.ifEmpty { null } ?: DayParams.TZ) }.getOrDefault(ZoneId.of(DayParams.TZ))
        return HM.format(Instant.ofEpochMilli(ms).atZone(zone))
    }

    private fun byDate(recs: List<Rec>): Map<String, List<Rec>> =
        recs.sortedWith(compareBy({ it.start }, { it.id })).groupBy { DaySummary.dayOf(it.start, it.tz) }.toSortedMap()

    // --- part A2: the hide rule and "Other recordings" ---

    /**
     * Behind "Other recordings": only an analysed recording that has no descent, or was not in Gudauri. Not analysed, waiting
     * to be analysed again, failed and being made now are never hidden (architect, follow-up 11, condition 6).
     */
    fun hidden(r: Rec) = r.state == State.OK && !(r.inside && r.descents > 0)

    enum class Where { IN, OUT, NONE }

    /** One row of "Other recordings": the date it began, where, its hours and its whole minutes (null: no end is known). */
    class Other(val id: String, val date: String, val where: Where, val descents: Int, val from: String, val to: String?, val toDate: String?, val minutes: Int?)

    /** The hidden ones, flat, the newest first. */
    fun other(recs: List<Rec>): List<Other> = recs.filter(::hidden).sortedWith(compareBy({ it.start }, { it.id })).asReversed().map { r ->
        val a = r.first ?: r.start; val b = r.end ?: r.stopAt; val date = DaySummary.dayOf(r.start, r.tz)
        Other(r.id, date, if (r.first == null) Where.NONE else if (r.inside) Where.IN else Where.OUT, r.descents, hm(a, r.tz), b?.let { hm(it, r.tz) },
            b?.let { DaySummary.dayOf(it, r.tz) }?.takeIf { it != date }, b?.let { ((it - a) / 60_000L).toInt().coerceAtLeast(1) })
    }

    /** "Other recordings" is open over the list: kept here, so coming back from one of them lands on it again. */
    var others by mutableStateOf(false)
    /** The recording last opened from the list or from "Other recordings": its end screen says its date, not "Today". */
    @Volatile var opened: String? = null
    /** The recording on the screen now was opened so, not by Stop (set by [otherDay], before the screen itself). */
    @Volatile var later = false

    /** Whether a log has a reading in Gudauri; stops at the first one. */
    fun anyInside(f: File): Boolean = runCatching { f.bufferedReader().useLines { ls -> ls.any { l -> runCatching { JSONObject(l) }.getOrNull()?.let(::insideLine) == true } } }.getOrDefault(true)

    private fun insideLine(o: JSONObject) = !o.has("ev") && o.has("t") && o.has("la") && o.has("lo") && !o.isNull("la") && !o.isNull("lo") &&
        IdleWatch.inside(Geo.x(o.getDouble("lo")), Geo.y(o.getDouble("la")))

    /** One card per date, the newest first, of the recordings given (the list gives it the ones that are not [hidden]). */
    fun dates(recs: List<Rec>): List<DateCard> = byDate(recs).map { (d, rs) -> card(d, rs) }.asReversed()

    private fun card(date: String, rs: List<Rec>): DateCard {
        val ok = rs.filter { it.state == State.OK }
        val n = ok.sumOf { it.descents }
        val last = rs.filter { it.end != null }.maxByOrNull { it.end!! }
        val toDate = last?.let { DaySummary.dayOf(it.end!!, it.tz) }?.takeIf { it != date }
        val record = rs.any { it.record }
        // one recording: the record wins over the cut, as before; several: both
        val cut = if (rs.size == 1 && record) null else rs.firstOrNull { it.cutAt != null && it.state != State.RUNNING }
        return DateCard(date, rs, if (n > 0) Show.NUMBERS else if (ok.size == rs.size) Show.NONE else Show.HOURS, n, ok.sumOf { it.dropM }, ok.sumOf { it.distM },
            ok.mapNotNull { it.maxKmh }.maxOrNull(), hm(rs[0].first ?: rs[0].start, rs[0].tz), last?.let { hm(it.end!!, it.tz) }, toDate, record, cut?.cutAt, cut?.tz)
    }

    /** Whether a recording makes its date a day of the trip. */
    fun counts(r: Rec) = r.state == State.OK && r.inside && r.descents > 0

    /**
     * THE trip count, for the list, the menu, "Me" and the end-of-trip summary (architect, follow-up 12): the dates with a
     * descent in Gudauri, and the sums of those recordings. [ski]: only the trip's ski days (the summary).
     */
    fun trip(recs: List<Rec>, ski: ClosedRange<LocalDate>? = null): Trip {
        val days = byDate(recs.filter(::counts)).filterKeys { ski == null || LocalDate.parse(it) in ski }
        val mine = days.values.flatten()
        return Trip(days.keys.toList(), mine.sumOf { it.descents }, mine.sumOf { it.dropM }, mine.sumOf { it.distM }, days.values.map { rs -> rs.sumOf { it.dropM } })
    }

    /** A date opens by one of its recordings: the first that is in its day, so [DayOfDate] shows the day and not that recording's own end. */
    fun open(c: DateCard, go: (String) -> Unit) = go((DayScreen.inDay(c.recs).firstOrNull() ?: c.recs.first()).id)

    /**
     * The lines for a card's small window, without the points that fall within [part] of the drawing's size from the one before
     * (about a pixel there): a date with six recordings has thousands of them, drawn again on every frame of the scroll. A gap
     * (NaN) and both ends stay. Only for drawing: the strip and the numbers read the whole lines.
     */
    fun thin(lines: List<Pair<FloatArray, IntArray>>, part: Float = 1f / 200): List<Pair<FloatArray, IntArray>> {
        var x0 = Float.MAX_VALUE; var x1 = -Float.MAX_VALUE; var y0 = Float.MAX_VALUE; var y1 = -Float.MAX_VALUE
        for ((q, _) in lines) for (i in 0 until q.size / 2) {
            if (q[i * 2].isNaN() || q[i * 2 + 1].isNaN()) continue
            x0 = minOf(x0, q[i * 2]); x1 = maxOf(x1, q[i * 2]); y0 = minOf(y0, q[i * 2 + 1]); y1 = maxOf(y1, q[i * 2 + 1])
        }
        if (x0 > x1) return lines
        val step = maxOf(x1 - x0, y1 - y0) * part
        return lines.map { (q, b) ->
            val n = q.size / 2
            fun gap(i: Int) = q[i * 2].isNaN() || q[i * 2 + 1].isNaN()
            val keep = ArrayList<Int>()
            for (i in 0 until n) {
                val last = keep.lastOrNull()
                if (last == null || i == n - 1 || gap(i) || gap(last) || gap(i + 1) ||
                    kotlin.math.hypot(q[i * 2] - q[last * 2], q[i * 2 + 1] - q[last * 2 + 1]) >= step) keep.add(i)
            }
            FloatArray(keep.size * 2) { q[keep[it / 2] * 2 + it % 2] } to IntArray(keep.size) { b[keep[it]] }
        }
    }

    // --- from the files ---

    fun recordings(dir: File): List<File> = dir.listFiles { f -> f.isFile && f.name.startsWith("day-") && f.name.endsWith(".jsonl") }.orEmpty().toList()
    fun idOf(f: File) = f.name.removePrefix("day-").removeSuffix(".jsonl")

    private fun rec(f: File, header: JSONObject, result: JSONObject?, missing: State, running: Boolean, inside: Boolean, first: Long?, end: Long?, cutAt: Long?, record: Boolean, stopAt: Long? = null): Rec {
        val id = idOf(f)
        val start = header.optLong("start", 0L).takeIf { it > 0 } ?: id.toLongOrNull() ?: f.lastModified()
        val state = if (running) State.RUNNING else if (result == null) missing else State.OK
        val st = if (state == State.OK) result?.optJSONObject("stats") else null
        return Rec(id, start, first, end, header.optString("tz").ifEmpty { null }, state, inside, st?.optInt("descents", 0) ?: 0, st?.optDouble("drop_m", 0.0) ?: 0.0,
            st?.optDouble("ski_dist_m", 0.0) ?: 0.0, st?.optDouble("max_kmh", Double.NaN)?.takeIf { !it.isNaN() }, cutAt, record, stopAt)
    }

    /** A closed log that was read whole and holds no location at all: there is nothing to analyse, and nothing failed. */
    private fun noLocation(day: DayLog.Day) = day.points.isEmpty() && !day.cut && day.dropped == 0 && day.header.has("start")

    /**
     * A recording for the list, from its log as read and its result (null: it could not be analysed). [analysis]: the version
     * now, so a result of an older one is "not analysed", whatever it says.
     */
    fun of(f: File, day: DayLog.Day, result: JSONObject?, running: Boolean, record: Boolean, analysis: Int? = null): Rec {
        val old = result != null && analysis != null && result.optInt("analysis", -1) != analysis
        return rec(f, day.header, if (old) null else result, if (old) State.PENDING else if (noLocation(day)) State.OK else State.FAILED, running, day.points.any { IdleWatch.inside(Geo.x(it.lon), Geo.y(it.lat)) },
            day.points.firstOrNull()?.t, day.points.lastOrNull()?.t, if (day.cut) day.points.lastOrNull()?.t else null, record, day.endedAt)
    }

    /** For a count only: the saved result as it is (nothing is analysed), and the log only until its first reading in Gudauri. */
    fun light(f: File, running: Boolean): Rec {
        var header = JSONObject(); var inside = false
        val result = if (running) null else runCatching { JSONObject(DayStore.resultOf(f).readText()) }.getOrNull()
        if (result != null && (result.optJSONObject("stats")?.optInt("descents", 0) ?: 0) > 0) runCatching {
            f.bufferedReader().useLines { ls ->
                for (l in ls) {
                    val o = runCatching { JSONObject(l) }.getOrNull() ?: continue
                    if (o.has("v") && !o.has("t")) { if (header.length() == 0) header = o; continue }
                    if (insideLine(o)) { inside = true; break }
                }
            }
        }
        return rec(f, header, result, State.PENDING, running, inside, null, null, null, false)
    }

    /** How many days, and the metres skied, for the menu and "Me": the trip count, or (while this is off) every recording, as before. */
    fun count(files: List<File>, current: File?, by: Boolean = on()): Pair<Int, Double> {
        if (by) return trip(files.map { light(it, it == current) }).let { it.days to it.distM }
        var m = 0.0
        for (f in files) runCatching { m += JSONObject(DayStore.resultOf(f).readText()).optJSONObject("stats")?.optDouble("ski_dist_m", 0.0) ?: 0.0 }
        return files.size to m
    }
}
