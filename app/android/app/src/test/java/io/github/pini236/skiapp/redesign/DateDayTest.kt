package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.data.Runs
import io.github.pini236.skiapp.data.Terrain
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Moments
import io.github.pini236.skiapp.dayrec.MomentsStore
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.ui.StoryData
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId

/** The day of a date from the files of a phone (step B). The rules alone are in [DayScreenTest]. Synthetic recordings only. */
class DateDayTest {
    @get:Rule val tmp = TemporaryFolder()
    private val site = File(System.getProperty("site.data") ?: "../../../site/data")
    private val root = site.absoluteFile.normalize().parentFile.parentFile
    private val paramsJson = RuleFixture.load("dayrec-params")
    private val p = Params(paramsJson)
    private val runsJson by lazy { JSONObject(File(site, "runs-and-lifts.json").readText()) }
    private val terrain by lazy { Terrain.parse(File(site, "terrain.json").readText()) }
    private val runs by lazy { Runs.parse(File(site, "runs-and-lifts.json").readText()) }
    private val analyzer by lazy { Analyzer(Net(runsJson, JSONObject(File(site, "terrain.json").readText()), p), p) }
    private val engine by lazy { Moments.runsOf(runsJson, terrain) to paramsJson.getJSONObject("moments") }
    private val ski = LocalDate.of(2027, 1, 11)..LocalDate.of(2027, 1, 14)
    private val tbilisi = ZoneId.of("Asia/Tbilisi")

    private fun put(case: String, at: String, cut: Boolean = false, tz: String? = null, analysed: Boolean = true): File {
        val lines = File(root, "tools/fixtures/dayrec-logs/$case.jsonl").readLines().filter { it.isNotBlank() }
        val to = LocalDateTime.parse(at).atZone(tz?.let(ZoneId::of) ?: tbilisi).toInstant().toEpochMilli()
        val by = to - JSONObject(lines[0]).getLong("start")
        val f = File(tmp.root, "day-$to.jsonl")
        f.writeText(lines.mapNotNull { raw ->
            val l = runCatching { JSONObject(raw) }.getOrNull() ?: return@mapNotNull raw
            if (cut && l.optString("ev") == "stop") return@mapNotNull null
            for (k in listOf("start", "t", "t0")) if (l.has(k)) l.put(k, l.getLong(k) + by)
            if (tz != null && l.has("start")) l.put("tz", tz)
            l.toString()
        }.joinToString("\n", postfix = "\n"))
        if (analysed) MomentsStore.apply(f, DayAnalysis.write(analyzer, p.analysis, f)!!, { ski }) { engine }
        return f
    }
    private fun result(f: File) = JSONObject(DayStore.resultOf(f).readText())
    private fun open(date: String, waiting: Set<File> = emptySet(), running: File? = null): DateDay {
        val files = DateDay.files(tmp.root, date)
        return DateDay(date, files.map { DateDay.part(it, if (it in waiting || it == running) null else result(it), it in waiting, it == running, files.size, terrain::elev) })
    }
    private fun disk() = tmp.root.listFiles()!!.associate { it.name to it.readBytes().contentHashCode() to it.lastModified() }
    private fun DateDay.all() = rows(runs, emptyList()).flatMap { it.rows }

    // --- one recording: today's page ---

    private fun row(r: DayTimelineRules.Row): String = when (r) {
        is DayTimelineRules.Lift -> "lift ${r.name} ${r.kind} ${r.minutes} ${r.riseM} queue ${r.queueMin}"
        is DayTimelineRules.Queue -> "queue ${r.minutes}"
        is DayTimelineRules.Walk -> "walk ${r.distM}"
        is DayTimelineRules.Break -> "break ${r.minutes} ${r.kind.javaClass.simpleName}"
        is DayTimelineRules.Descent -> "descent ${r.d.t0} ${r.d.t1} ${r.d.distM} ${r.d.dropM} ${r.d.maxKmh} stops ${r.stops} top ${r.top} gap ${r.gapAt}"
    }.let { "${r.t0} $it" }

    /** Json with its keys in order. */
    private fun plain(x: Any?): String = if (x is JSONObject) x.keys().asSequence().toList().sorted().joinToString(" ", "{", "}") { "$it=${plain(x.get(it))}" } else x.toString()

    /** What today's page of [f] is made of: the numbers, the timeline's rows, the story's moments, and the lines and the item it shares. */
    private fun page(f: File, rowsOf: (DayModel.Day, List<JSONObject>, DayPaint.Day) -> List<DayTimelineRules.Row>): String {
        val r = result(f)
        val segs = r.getJSONArray("segments").let { a -> (0 until a.length()).map { a.getJSONObject(it) } }
        val day = DayModel.build(r, ZoneId.of(DayParams.TZ))
        val paint = DayPaint.build(DayLog.read(f).points.map { DayPaint.Pt(it.t, Geo.x(it.lon), Geo.y(it.lat), it.speed?.let { s -> s * 3.6 }) }, segs.map { DayPaint.Seg(it.optString("type"), it.optLong("t0"), it.optLong("t1")) })
        val s = day.summary; val story = StoryData.read(DayStore.momentsOf(f))!!
        return buildString {
            appendLine("numbers ${s.start} ${s.end} ${s.descents} ${s.lifts} ${s.dropM} ${s.distM} ${s.maxKmh} ${s.maxAt}")
            rowsOf(day, segs, paint).forEach { appendLine(row(it)) }
            for (c in story.cards()) appendLine("story ${plain(c)}")
            appendLine("share ${story.share} ${story.theme} lines ${paint.lines.size} lifts ${paint.lifts.size} points ${paint.points} track ${paint.track.t.size} ${paint.t0} ${paint.t1}")
        }
    }

    /** day-page-golden.txt was written by the timeline's code as it was before the rows moved out of the drawing (`DayRidge`, 24.12.2026). */
    @Test fun oneRecordingIsTheSamePage() {
        val got = listOf("full_day" to "2027-01-11T09:30", "queue_and_hut" to "2027-01-12T10:00", "run_short_stop" to "2027-01-13T23:58").joinToString("") { (case, at) ->
            val f = put(case, at)
            assertEquals("$case alone", DayScreen.Page.ONE, open(at.take(10)).page)
            "== $case\n" + page(f) { day, segs, paint -> dayRows(day, segs, paint, runs, emptyList(), day.summary.maxAt) }
        }
        assertEquals(javaClass.getResource("/day-page-golden.txt")!!.readText(), got)
    }

    // --- several ---

    @Test fun theDayIsReadAndNothingIsWritten() {
        val a = put("full_day", "2027-01-11T09:30"); val b = put("queue_and_hut", "2027-01-11T17:00")
        val before = disk()
        repeat(2) {
            val d = open("2027-01-11"); d.all()
            assertEquals(DayScreen.Page.MERGED, d.page); assertTrue(d.ready)
            val ra = result(a).getJSONObject("stats"); val rb = result(b).getJSONObject("stats")
            assertEquals(ra.getInt("descents") + rb.getInt("descents"), d.numbers!!.descents)
            assertEquals(ra.getDouble("drop_m") + rb.getDouble("drop_m"), d.numbers!!.dropM, .01)
            // no line of one recording reaches into the other
            val end = DayScreen.span(d.recs[0]).last; val next = DayScreen.span(d.recs[1]).first
            assertTrue(d.paint.lines.all { l -> l.t.last() <= end || l.t.first() >= next })
            assertEquals(d.paint.track.t.toList(), d.paint.track.t.sorted())
            assertEquals("one top speed", 1, d.all().count { r -> ((r as? DayScreen.Own)?.row as? DayTimelineRules.Descent)?.top == true })
        }
        assertEquals("opening a day, twice, changes no file: not the moments, not their counters", before, disk())
    }

    @Test fun aRecordingDeleted() {
        val a = put("run_single", "2027-01-12T09:00"); val b = put("full_day", "2027-01-12T10:30"); val c = put("queue_and_hut", "2027-01-12T17:30")
        val kept = listOf(a, c).associateWith { DayStore.momentsOf(it).readText() }
        val three = open("2027-01-12")
        DayStore(tmp.root.parentFile).delete(b)
        val two = three.without(DaysByDate.idOf(b)); val fresh = open("2027-01-12")
        assertEquals(listOf(a, c).map(DaysByDate::idOf), two.recs.map { it.id })
        assertEquals(DayScreen.Page.MERGED, two.page)
        assertEquals("nothing is left of it", 0, tmp.root.listFiles()!!.count { DaysByDate.idOf(b) in it.name })
        assertEquals(fresh.numbers!!.dropM, two.numbers!!.dropM, 0.0); assertEquals(fresh.numbers!!.maxAt, two.numbers!!.maxAt); assertEquals(fresh.numbers!!.hours, two.numbers!!.hours)
        assertEquals(fresh.all().map { it.t to it.at }, two.all().map { it.t to it.at })
        assertTrue("the numbers are of what is left", two.numbers!!.descents < three.numbers!!.descents)
        kept.forEach { (f, m) -> assertEquals("saved moments are not written again", m, DayStore.momentsOf(f).readText()) }
        val one = two.without(DaysByDate.idOf(a))
        assertEquals(DayScreen.Page.ONE, one.page); assertEquals(DayScreen.Page.CLOSED, one.without(DaysByDate.idOf(c)).page)
    }

    @Test fun oneThatIsNotAnalysed() {
        val a = put("full_day", "2027-01-13T09:30"); val b = put("run_single", "2027-01-13T17:00", analysed = false)
        val waiting = open("2027-01-13", waiting = setOf(b))
        assertFalse(waiting.whole); assertFalse(waiting.ready); assertEquals(DaysByDate.State.PENDING, waiting.recs[1].state)
        assertEquals(result(a).getJSONObject("stats").getInt("descents"), waiting.numbers!!.descents)
        assertEquals(1, waiting.all().count { it is DayScreen.Unread })
        // being recorded: its beginning only, and it was not analysed here
        val now = open("2027-01-13", running = b)
        assertTrue(now.whole); assertNull((now.all().last() as DayScreen.Unread).to)
        assertFalse(DayStore.resultOf(b).exists())
        // nothing of the date is analysed: no number at all
        val none = open("2027-01-13", waiting = setOf(a, b))
        assertNull(none.numbers); assertEquals(0, none.paint.points); assertEquals(0, none.pieces.size); assertEquals(2, none.all().count { it is DayScreen.Unread })
    }

    @Test fun twoTimeZones() {
        // the day began before the flight: its hours are of its own zone, and the time between them is the real one
        put("run_single", "2027-01-10T10:00", tz = "Asia/Jerusalem"); put("run_single", "2027-01-10T18:00", tz = "Asia/Tbilisi")
        val d = open("2027-01-10")
        assertEquals(listOf("Asia/Jerusalem", "Asia/Tbilisi"), d.recs.map { it.tz })
        val seam = d.all().filterIsInstance<DayScreen.Seam>().single()
        val (a, b) = d.recs.map(DayScreen::span)
        assertEquals(((b.first - a.last + 30_000) / 60_000).toInt(), seam.minutes)
        assertEquals("the clock moves two hours", 120, minutes(seam.to) - minutes(seam.at) - seam.minutes, 1)
        assertEquals(seam.minutes, d.pieces.single { it.seam }.minutes)
    }
    private fun minutes(hm: String) = hm.split(":").let { it[0].toInt() * 60 + it[1].toInt() }
    private fun assertEquals(m: String, want: Int, got: Int, off: Int) = assertTrue("$m: $got", got in want - off..want + off)

    @Test fun sixRecordingsDrawNoMoreThanOne() {
        for (h in 8..18 step 2) put("full_day", "2027-01-14T%02d:00".format(h))
        val d = open("2027-01-14")
        assertEquals(6, d.parts.size); assertTrue("${d.paint.points}", d.paint.points <= DayPaint.MAX_POINTS)
        assertEquals(6 * d.parts[0].rec.descents, d.numbers!!.descents)
    }
}
