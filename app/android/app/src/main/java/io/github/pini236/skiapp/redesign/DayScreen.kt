package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.upload.DaySummary
import org.json.JSONObject

/**
 * The day screen over several recordings of one date (step B of design/handoff/2026-12-24-days-by-date, boards DD50 to DD67).
 * Port of tools/dayrec/dayscreen.py, where the rules are written; the cases are tools/fixtures/day-screen.json. It only reads,
 * at display time: nothing on disk is merged or changed, and the moments' counters are never run. A date with one recording
 * ([Page.ONE]) is today's screen of that recording; of these rules it has only the [heads].
 */
internal object DayScreen {
    /** A shorter time between two recordings is not shown. */
    const val SEAM_MS = 60_000L
    /** The width of a seam: on the chart, and on the small strip. */
    const val SEAM_CHART = 40f
    const val SEAM_STRIP = 14f
    /** All the seams together take at most this part of the chart. */
    private const val SEAM_SHARE = 0.6

    enum class Page { ONE, MERGED, CLOSED }

    /** A row of the merged timeline. */
    sealed interface Row { val t: Long; val at: String }
    /** A row of one recording, as its own page has it. */
    class Own(val rec: DaysByDate.Rec, val row: DayTimelineRules.Row) : Row { override val t get() = row.t0; override val at get() = DaysByDate.hm(row.t0, rec.tz) }
    /** The recording that ended here had no closing line, and another comes later: only its tag (DD54). Time with no recording has no row. */
    class Cut(override val t: Long, override val at: String) : Row
    /** A recording between two of the day that has nothing to show (DD67): why, and its hours ([to] null: its end is not known). */
    class Blank(val id: String, val why: Why, override val t: Long, override val at: String, val to: String?) : Row
    enum class Why { NO_DESCENTS, NO_LOCATION }
    /** A recording that is not analysed: its hours only ([to] null: being recorded now, or it has no reading). */
    class Unread(val rec: DaysByDate.Rec, override val t: Long, override val at: String, val to: String?) : Row
    /** The rows under one head: [date] after midnight, else [part] (partOfDay). */
    class Group(val part: Int, val date: String?, val rows: List<Row>) {
        val descents get() = rows.count { it is Own && it.row is DayTimelineRules.Descent }
    }

    class Numbers(val descents: Int, val dropM: Double, val distM: Double, val maxKmh: Double?, val maxId: String?, val maxAt: Long?,
                  val holeOnly: Boolean, val timeMs: Long, val where: DayTimelineRules.Where) {
        val hours get() = DayTimelineRules.hours(0L, timeMs)
    }

    /** A stretch of the chart: recorded time of [ids], or (no ids) a seam with its [minutes], null when no length can be said (the chart does not write them). */
    class Piece(val from: Long, val to: Long, val ids: List<String>, val minutes: Int? = null) { val seam get() = ids.isEmpty() }

    fun span(r: DaysByDate.Rec): LongRange { val a = r.first ?: r.start; return a..maxOf(a, r.end ?: a) }

    /** The recordings that are in the day, in order. One that is not analysed is never "no descents". */
    fun inDay(recs: List<DaysByDate.Rec>): List<DaysByDate.Rec> =
        recs.sortedWith(compareBy({ it.start }, { it.id })).filter { it.state != DaysByDate.State.OK || DaysByDate.counts(it) }

    /**
     * The recordings of the date with nothing to show that lie, even in part, between two times. One outside Gudauri with
     * descents did work: it is in "Other recordings", and nothing is said of it here.
     */
    private fun nothing(all: List<DaysByDate.Rec>, from: Long, to: Long): List<Pair<Blank, String?>> =
        all.sortedWith(compareBy({ it.start }, { it.id })).filter { DaysByDate.hidden(it) && (it.first == null || it.descents == 0) }.mapNotNull { r ->
            val a = span(r).first; val b = r.end ?: r.stopAt
            if (a >= to || (b ?: a) <= from) null
            else Blank(r.id, if (r.first == null) Why.NO_LOCATION else Why.NO_DESCENTS, a, DaysByDate.hm(a, r.tz), b?.let { DaysByDate.hm(it, r.tz) }) to r.tz
        }

    fun page(inDay: List<DaysByDate.Rec>) = when (inDay.size) { 0 -> Page.CLOSED; 1 -> Page.ONE; else -> Page.MERGED }

    /** False while a recording waits for its analysis: film, story and share wait. */
    fun whole(inDay: List<DaysByDate.Rec>) = inDay.none { it.state == DaysByDate.State.PENDING }

    private fun covered(spans: List<LongRange>): Long {
        var total = 0L; var end = Long.MIN_VALUE
        for (s in spans.sortedBy { it.first }) { total += maxOf(0L, s.last - maxOf(s.first, end)); end = maxOf(end, s.last) }
        return total
    }

    /** The day's numbers, of its analysed recordings; null when there are none. [results]: the analysis result by id. */
    fun numbers(inDay: List<DaysByDate.Rec>, results: Map<String, JSONObject>): Numbers? {
        val ok = inDay.filter { it.state == DaysByDate.State.OK }
        if (ok.isEmpty()) return null
        val top = ok.filter { it.maxKmh != null }.maxByOrNull { it.maxKmh!! } // the first of equals
        val segs = ok.flatMap { segsOf(results.getValue(it.id)) }
        val downs = segs.filter { it.optString("type") == "descent" }
        fun secs(s: JSONObject) = (s.optLong("t1") - s.optLong("t0")) / 1000.0
        val ms = covered(ok.map(::span))
        val where = DayTimelineRules.where(ms / 1000.0,
            downs.filter { !it.optBoolean("gap") }.sumOf { d -> d.optDouble("moving_s", 0.0).takeIf { it > 0 } ?: secs(d) },
            segs.filter { it.optString("type") == "lift" }.sumOf(::secs),
            segs.filter { it.optString("type") == "stop" && it.optString("kind") == "queue" }.sumOf(::secs))
        return Numbers(ok.sumOf { it.descents }, ok.sumOf { it.dropM }, ok.sumOf { it.distM }, top?.maxKmh, top?.id,
            top?.let { results.getValue(it.id).optJSONObject("stats")?.optJSONObject("max_at")?.optLong("t") }, downs.all { it.optBoolean("gap") }, ms, where)
    }

    fun segsOf(result: JSONObject): List<JSONObject> = result.optJSONArray("segments")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty()

    /**
     * The timeline of the date's recordings, [all] of them: the ones that are not in the day can have a row too ([Blank]).
     * [rowsOf]: the rows of one analysed recording, made for it alone, so its rules never see a neighbour.
     */
    fun rows(all: List<DaysByDate.Rec>, rowsOf: (DaysByDate.Rec) -> List<DayTimelineRules.Row>): List<Group> {
        val inDay = inDay(all)
        if (inDay.isEmpty()) return emptyList()
        val out = ArrayList<Pair<Row, String?>>() // with its time zone
        val said = HashSet<String>()
        var before: DaysByDate.Rec? = null // the one with the latest end so far
        for (r in inDay) {
            val s = span(r)
            before?.let { p ->
                val e = span(p).last
                if (s.first - e >= SEAM_MS) {
                    if (p.cutAt != null && p.state != DaysByDate.State.RUNNING) out += Cut(e, DaysByDate.hm(e, p.tz)) to p.tz
                    out += nothing(all, e, s.first).filter { said.add(it.first.id) }
                }
            }
            if (r.state == DaysByDate.State.OK) { for (x in rowsOf(r)) out += Own(r, x) to r.tz }
            else out += Unread(r, s.first, DaysByDate.hm(s.first, r.tz), if (r.state == DaysByDate.State.RUNNING || r.end == null) null else DaysByDate.hm(s.last, r.tz)) to r.tz
            if (before == null || s.last > span(before!!).last) before = r
        }
        // stable: at one time, the earlier recording's rows, then the gap's, then the next one's
        return heads(out.sortedBy { it.first.t }, DaySummary.dayOf(inDay[0].start, inDay[0].tz), { it.first.t }, { it.second }).map { h -> Group(h.part, h.date, h.rows.map { it.first }) }
    }

    /** Rows under one head: see [Group]. */
    class Head<R>(val part: Int, val date: String?, val rows: List<R>)

    /**
     * The heads over [rows], which are in time order: morning and noon of [day], and the date once a row is of a later one, so
     * what came after midnight stays last (DD62). For the merged day and for the page of one recording.
     */
    fun <R> heads(rows: List<R>, day: String, t: (R) -> Long, tz: (R) -> String?): List<Head<R>> {
        val out = ArrayList<Head<R>>()
        for (x in rows) {
            val date = DaySummary.dayOf(t(x), tz(x)).takeIf { it > day }
            val part = if (date != null) 1 else partOfDay(DaysByDate.hm(t(x), tz(x)).substring(0, 2).toInt())
            val h = out.lastOrNull()
            if (h != null && h.date == date && h.part == part) (h.rows as ArrayList<R>) += x else out += Head(part, date, arrayListOf(x))
        }
        return out
    }

    /**
     * Whether no line leads from row [i] on: what follows it is not of the same recording. No line joins two recordings, and
     * the last row of one that is followed by another has a little more space under it (DD53). [rows]: of the whole day.
     */
    fun ends(rows: List<Row>, i: Int): Boolean {
        val own = rows[i] as? Own ?: return false
        val next = rows.getOrNull(i + 1) ?: return false
        return (next as? Own)?.rec?.id != own.rec.id
    }

    private fun wholeMin(ms: Long) = ((ms + 30_000L) / 60_000L).toInt()

    /** The chart: recorded time only, of the analysed recordings. */
    fun chart(inDay: List<DaysByDate.Rec>): List<Piece> {
        val out = ArrayList<Piece>()
        for (r in inDay) if (r.state == DaysByDate.State.OK) {
            val s = span(r); val cur = out.lastOrNull()
            if (cur != null && s.first - cur.to < SEAM_MS) { out[out.size - 1] = Piece(cur.from, maxOf(cur.to, s.last), cur.ids + r.id); continue }
            if (cur != null) {
                val hidden = inDay.any { it.state != DaysByDate.State.OK && span(it).first < s.first && span(it).last >= cur.to }
                out += Piece(cur.to, s.first, emptyList(), if (hidden) null else wholeMin(s.first - cur.to))
            }
            out += Piece(s.first, s.last, listOf(r.id))
        }
        return out
    }

    /** Where a time is on a chart [w] wide with seams of [seam], and back. */
    class Axis(private val pieces: List<Piece>, private val w: Float, seam: Float) {
        private val n = pieces.count { it.seam }
        private val s = if (n == 0) 0.0 else minOf(seam.toDouble(), SEAM_SHARE * w / n)
        private val k = (w - n * s) / pieces.filter { !it.seam }.sumOf { it.to - it.from }.coerceAtLeast(1L)
        fun width(p: Piece): Float = (if (p.seam) s else (p.to - p.from) * k).toFloat()
        fun x(t: Long): Float {
            var x = 0f
            for (p in pieces) {
                if (t <= p.to) return x + (width(p) * (t - p.from).coerceAtLeast(0L).toDouble() / (p.to - p.from).coerceAtLeast(1L)).toFloat()
                x += width(p)
            }
            return w
        }
        fun time(at: Float): Long {
            var x = 0f
            for (p in pieces) {
                val size = width(p)
                if (at <= x + size) return p.from + ((at - x).coerceAtLeast(0f) / size.coerceAtLeast(1e-3f) * (p.to - p.from)).toLong()
                x += size
            }
            return pieces.lastOrNull()?.to ?: 0L
        }
    }
}
