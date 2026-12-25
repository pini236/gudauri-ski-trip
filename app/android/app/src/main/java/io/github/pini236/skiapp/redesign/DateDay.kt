package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.data.Runs
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.ui.StoryData
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import io.github.pini236.skiapp.places.Place
import org.json.JSONObject
import java.io.File
import java.time.ZoneId

/**
 * The merged day of a date ([DayScreen] has its rules): its recordings read together to be shown, and nothing else. It is made
 * from the recordings' own parts every time one is added or deleted; nothing of it is kept or written.
 *
 * The film, the story and the share picture of the date (boards DD51, DD55, DD56) are [film] and [story], and [hide], what is
 * never shared; [ready] says whether they can be shown at all. [rules]: the moments' numbers (dayrec-params.json, `moments`);
 * null: no story.
 */
internal class DateDay(val date: String, private val all: List<Part>, private val rules: JSONObject? = null) {
    /** One recording, read alone, by the same steps as its own page. [segs], [day], [paint] and [elev] only when it is analysed; [story], its saved moments. */
    class Part(val file: File, val rec: DaysByDate.Rec, val result: JSONObject? = null, val day: DayModel.Day? = null, val paint: DayPaint.Day = NONE, val elev: FloatArray = FloatArray(0), val story: StoryData? = null) {
        val segs: List<JSONObject> = result?.let(DayScreen::segsOf).orEmpty()
    }

    val recs: List<DaysByDate.Rec> = DayScreen.inDay(all.map { it.rec })
    val parts: List<Part> = recs.map { r -> all.first { it.rec.id == r.id } }
    val page = DayScreen.page(recs)
    /** The analysed ones. */
    val read = parts.filter { it.day != null }
    /** Null: nothing of the date is analysed. */
    private val results = read.associate { it.rec.id to it.result!! }
    val numbers = DayScreen.numbers(recs, results)
    val whole = DayScreen.whole(recs)
    /** One that is being recorded now is not a finished day either (DD65); one that failed holds nothing. */
    val ready = DateStory.ready(recs, numbers)
    val pieces = DayScreen.chart(recs)

    /**
     * All the lines, none joining two recordings, and one track in time order to find a place by its time. Where two recordings
     * overlap (the phone's clock was changed) the track is the earlier one's, so a place is never between the two.
     */
    val paint: DayPaint.Day = read.map { it.paint }.let { ps ->
        val from = ArrayList<IntArray>() // (part, point), by time
        var end = Long.MIN_VALUE
        ps.forEachIndexed { p, d -> d.track.t.let { t -> t.indices.forEach { if (t[it] > end) from += intArrayOf(p, it) }; if (t.isNotEmpty()) end = maxOf(end, t.last()) } }
        from.sortBy { ps[it[0]].track.t[it[1]] }
        fun tr(i: Int) = ps[from[i][0]].track
        DayPaint.Day(ps.flatMap { it.lines }, ps.flatMap { it.lifts }, ps.flatMap { it.liftT },
            DayPaint.Track(LongArray(from.size) { tr(it).t[from[it][1]] }, FloatArray(from.size) { tr(it).x[from[it][1]] }, FloatArray(from.size) { tr(it).y[from[it][1]] },
                IntArray(from.size) { tr(it).band[from[it][1]] }, BooleanArray(from.size) { tr(it).down[from[it][1]] }), ps.minOfOrNull { it.t0 } ?: 0L, ps.maxOfOrNull { it.t1 } ?: 0L)
    }

    /** The day as the mountain's card reads it: the date's numbers and one top speed, with every recording's chapters after another. */
    val day: DayModel.Day = run {
        val top = read.firstOrNull { it.rec.id == numbers?.maxId }?.day?.summary
        DayModel.Day(DayModel.Summary(recs.firstOrNull()?.let { DayScreen.span(it).first } ?: 0L, recs.maxOfOrNull { DayScreen.span(it).last } ?: 0L, numbers?.descents ?: 0,
            read.sumOf { it.day!!.summary.lifts }, numbers?.dropM ?: 0.0, numbers?.distM ?: 0.0, numbers?.maxKmh, numbers?.maxAt, top?.maxLat, top?.maxLon), read.flatMap { it.day!!.chapters })
    }

    /** "The day in a minute" over all the recordings, without the time between them. */
    val film: DayPaint.Film by lazy { DateFilm.of(pieces, results, numbers?.maxAt) }
    /** One story of the date; null when it cannot be told ([DateStory.of]). */
    val story: StoryData? by lazy { rules?.let { DateStory.of(recs, results, read.associate { p -> p.rec.id to p.story }, numbers, it) } }
    /** The off-piste stretches of every recording: never drawn in what is shared. */
    val hide: List<LongArray> by lazy { offPiste(read.flatMap { it.segs }) }
    /** The time zone of the recording that [t] is in. */
    fun zone(t: Long): ZoneId = runCatching { ZoneId.of(tz(t)?.ifEmpty { null } ?: DayParams.TZ) }.getOrDefault(ZoneId.of(DayParams.TZ))
    private fun tz(t: Long): String? = (recs.firstOrNull { t in DayScreen.span(it) } ?: recs.lastOrNull { DayScreen.span(it).first <= t } ?: recs.first()).tz

    fun part(id: String) = parts.first { it.rec.id == id }
    fun without(id: String) = DateDay(date, all.filter { it.rec.id != id }, rules)

    fun rows(runs: Runs?, places: List<Place>): List<DayScreen.Group> = DayScreen.rows(all.map { it.rec }) { r ->
        val p = part(r.id)
        dayRows(p.day!!, p.segs, p.paint, runs, places, if (r.id == numbers?.maxId) numbers?.maxAt else null)
    }

    companion object {
        private val NONE = DayPaint.Day(emptyList(), emptyList())

        /** The date a recording is of, from its log's first line; null when there is no log. */
        fun dateOf(f: File): String? {
            if (!f.isFile) return null
            val h = runCatching { f.bufferedReader().use { JSONObject(it.readLine()) } }.getOrNull()
            val start = h?.optLong("start", 0L)?.takeIf { it > 0 } ?: DaysByDate.idOf(f).toLongOrNull() ?: return null
            return DaySummary.dayOf(start, h?.optString("tz")?.ifEmpty { null })
        }

        /** The date to keep over a restart (the recording itself may be deleted by then), with the recording it is of. */
        fun toSave(date: String, f: File) = "${f.name} $date"
        /** The date that was kept, only when it is of [f]. */
        fun savedDate(saved: String?, f: File): String? = saved?.takeIf { it.startsWith(f.name + " ") }?.substringAfterLast(' ')

        fun files(dir: File, date: String): List<File> = DaysByDate.recordings(dir).filter { dateOf(it) == date }.sortedBy { DaysByDate.idOf(it).toLongOrNull() ?: 0L }

        /**
         * One recording's part. [result]: as its own page gets it (null: the analysis failed); [waiting]: not asked for yet;
         * [running]: being recorded now, never analysed here. [share]: the date's recordings share the mountain's buffer, so a
         * day of six draws no more points than a day of one.
         */
        fun part(f: File, result: JSONObject?, waiting: Boolean, running: Boolean, share: Int, elev: (Float, Float) -> Float): Part {
            val log = runCatching { DayLog.read(f) }.getOrNull() ?: DayLog.Day(JSONObject(), emptyList(), emptyList(), 0)
            val r = DaysByDate.of(f, log, if (waiting || running) null else result, running, record = false)
            val rec = if (!waiting || running || r.state == DaysByDate.State.OK) r else DaysByDate.Rec(r.id, r.start, r.first, r.end, r.tz, DaysByDate.State.PENDING, r.inside, 0, 0.0, 0.0, null, r.cutAt, r.record)
            if (rec.state != DaysByDate.State.OK || result == null || !DaysByDate.counts(rec)) return Part(f, rec)
            val segs = DayScreen.segsOf(result).map { DayPaint.Seg(it.optString("type"), it.optLong("t0"), it.optLong("t1")) }
            val paint = DayPaint.build(log.points.map { DayPaint.Pt(it.t, Geo.x(it.lon), Geo.y(it.lat), it.speed?.let { s -> s * 3.6 }) }, segs, DayPaint.MAX_POINTS / share.coerceAtLeast(1))
            val tr = paint.track
            return Part(f, rec, result, DayModel.build(result, ZoneId.of(DayParams.TZ)), paint, FloatArray(tr.t.size) { elev(tr.x[it], tr.y[it]) }, DateStory.saved(f))
        }
    }
}
