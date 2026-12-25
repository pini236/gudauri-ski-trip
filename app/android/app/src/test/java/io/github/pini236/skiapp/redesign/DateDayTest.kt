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
        return DateDay(date, files.map { DateDay.part(it, if (it in waiting || it == running) null else result(it), it in waiting, it == running, files.size, terrain::elev) }, paramsJson.getJSONObject("moments"))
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

    /** day-media-golden.txt was written by the code before a date had a film (25.12.2026): the film's clock, the player's moments and what is not shared, of one recording. */
    @Test fun oneRecordingHasTheSameFilmAndStory() {
        val got = listOf("full_day" to "2027-01-11T09:30", "offpiste" to "2027-01-12T10:00", "run_short_stop" to "2027-01-13T23:58").joinToString("") { (case, at) ->
            val f = put(case, at); val r = result(f); val story = StoryData.read(DayStore.momentsOf(f))!!
            val segs = r.getJSONArray("segments").let { a -> (0 until a.length()).map { a.getJSONObject(it) } }
            val paint = DayPaint.build(DayLog.read(f).points.map { DayPaint.Pt(it.t, Geo.x(it.lon), Geo.y(it.lat), it.speed?.let { s -> s * 3.6 }) }, segs.map { DayPaint.Seg(it.optString("type"), it.optLong("t0"), it.optLong("t1")) })
            val film = DayPaint.film(paint, DayModel.build(r, ZoneId.of(DayParams.TZ)).summary.maxAt)
            val (cards, more) = StoryRules.fill(story.items.map { it.getString("key") }, story.story) { true }
            buildString {
                appendLine("== $case")
                appendLine("film ${film.t0} ${film.length} ${film.ms.size} ${film.ms.contentHashCode()}")
                appendLine("at ${(0..30).joinToString(" ") { film.at(it * 2000f).toString() }}")
                appendLine("cards $cards more $more hidden ${offPiste(segs).joinToString { "${it[0]}-${it[1]}" }}")
            }
        }
        assertEquals(javaClass.getResource("/day-media-golden.txt")!!.readText(), got)
    }

    private fun hm(t: Long) = java.time.Instant.ofEpochMilli(t).atZone(tbilisi).toLocalTime().toString().take(5)
    private fun rowsOf(f: File): Pair<DayModel.Day, List<DayTimelineRules.Row>> {
        val r = result(f); val segs = DayScreen.segsOf(r); val day = DayModel.build(r, tbilisi)
        val paint = DayPaint.build(DayLog.read(f).points.map { DayPaint.Pt(it.t, Geo.x(it.lon), Geo.y(it.lat), it.speed?.let { s -> s * 3.6 }) }, segs.map { DayPaint.Seg(it.optString("type"), it.optLong("t0"), it.optLong("t1")) })
        return day to dayRows(day, segs, paint, runs, emptyList(), day.summary.maxAt)
    }
    private fun heads(f: File) = rowsOf(f).let { (day, rows) -> DayScreen.heads(rows, java.time.Instant.ofEpochMilli(day.summary.start).atZone(tbilisi).toLocalDate().toString(), { it.t0 }, { "Asia/Tbilisi" }) }

    /** The heads of the page of one recording: as they were when it does not cross midnight (DD59), and what came after midnight last when it does (DD62). */
    @Test fun oneRecordingOverMidnight() {
        for ((case, at) in listOf("full_day" to "2027-01-11T09:30", "queue_and_hut" to "2027-01-12T11:40", "run_short_stop" to "2027-01-13T00:02")) {
            val f = put(case, at)
            // the heads as the page made them until 25.12.2026
            val was = rowsOf(f).second.groupBy { r -> partOfDay(java.time.Instant.ofEpochMilli(r.t0).atZone(tbilisi).hour) }.toSortedMap().toList()
            val now = heads(f)
            assertTrue(case, now.all { it.date == null })
            assertEquals(case, was.map { (p, rs) -> p to rs.map(::row) }, now.map { it.part to it.rows.map(::row) })
        }
        val got = listOf("full_day" to "2027-01-15T22:00", "queue_and_hut" to "2027-01-16T23:40", "run_short_stop" to "2027-01-17T23:58").joinToString("") { (case, at) ->
            "== $case ${at.takeLast(5)}\n" + heads(put(case, at)).joinToString("") { h ->
                "head ${h.date ?: if (h.part == 0) "morning" else "noon"} ${h.rows.count { it is DayTimelineRules.Descent }}\n" + h.rows.joinToString("") { "${hm(it.t0)} ${row(it).split(" ")[1]}\n" }
            }
        }
        assertEquals(javaClass.getResource("/day-midnight-golden.txt")!!.readText(), got)
    }

    // --- several ---

    @Test fun whatHasNothingToShowBetweenThem() {
        val a = put("run_single", "2027-01-12T09:00", cut = true); val b = put("lift_basic", "2027-01-12T10:00"); val c = put("run_single", "2027-01-12T11:00")
        fun rows(d: DateDay) = d.all().mapNotNull { r -> when (r) { is DayScreen.Cut -> "cut"; is DayScreen.Blank -> "${r.why} ${r.id}"; else -> null } }
        val d = open("2027-01-12")
        assertEquals(listOf(a, c).map(DaysByDate::idOf), d.recs.map { it.id })
        assertEquals(listOf("cut", "NO_DESCENTS ${DaysByDate.idOf(b)}"), rows(d))
        // deleting one of the day keeps what is known of the rest of the date
        val e = put("run_single", "2027-01-12T14:00")
        assertEquals(rows(d), rows(open("2027-01-12").without(DaysByDate.idOf(e))))
        assertEquals("nothing between them any more: the tag alone", listOf("cut"), rows(d.without(DaysByDate.idOf(b))))
        // no location at all: its hours, from its start to its closing line
        val t = LocalDateTime.parse("2027-01-13T10:20").atZone(tbilisi).toInstant().toEpochMilli()
        put("run_single", "2027-01-13T09:00"); put("run_single", "2027-01-13T11:00")
        val none = File(tmp.root, "day-$t.jsonl").also { it.writeText("{\"v\":1,\"tz\":\"Asia/Tbilisi\",\"start\":$t,\"mode\":\"day\"}\n{\"ev\":\"stop\",\"t\":${t + 25 * 60_000L}}\n") }
        val files = DateDay.files(tmp.root, "2027-01-13")
        val n = DateDay("2027-01-13", files.map { DateDay.part(it, if (it == none) null else result(it), false, false, files.size, terrain::elev) })
        val said = n.all().filterIsInstance<DayScreen.Blank>().single()
        assertEquals(listOf(DayScreen.Why.NO_LOCATION, "10:20", "10:45"), listOf(said.why, said.at, said.to))
    }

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

    @Test fun aKeptDateIsOnlyOfItsOwnRecording() {
        val a = File(tmp.root, "day-1798172417000.jsonl"); val b = File(tmp.root, "day-1799645400000.jsonl")
        val kept = DateDay.toSave("2026-12-25", a)
        assertEquals("2026-12-25", DateDay.savedDate(kept, a))
        assertNull("another page's date", DateDay.savedDate(kept, b))
        assertNull(DateDay.savedDate(null, a))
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
        val seam = d.pieces.single { it.seam }.minutes!!
        val (a, b) = d.recs.map(DayScreen::span)
        assertEquals(((b.first - a.last + 30_000) / 60_000).toInt(), seam)
        assertEquals("the clock moves two hours", 120, minutes(DaysByDate.hm(b.first, d.recs[1].tz)) - minutes(DaysByDate.hm(a.last, d.recs[0].tz)) - seam, 1)
        assertTrue("time with no recording has no row", d.all().all { it is DayScreen.Own })
    }
    private fun minutes(hm: String) = hm.split(":").let { it[0].toInt() * 60 + it[1].toInt() }
    private fun assertEquals(m: String, want: Int, got: Int, off: Int) = assertTrue("$m: $got", got in want - off..want + off)

    @Test fun sixRecordingsDrawNoMoreThanOne() {
        for (h in 8..18 step 2) put("full_day", "2027-01-14T%02d:00".format(h))
        val d = open("2027-01-14")
        assertEquals(6, d.parts.size); assertTrue("${d.paint.points}", d.paint.points <= DayPaint.MAX_POINTS)
        assertEquals(6 * d.parts[0].rec.descents, d.numbers!!.descents)
    }

    // --- its film, its story and its picture (boards DD51, DD55, DD56) ---

    private fun StoryData.of(key: String) = items.filter { it.getString("key") == key }.map { it.getJSONObject("p") }
    private fun saved(f: File) = DateStory.saved(f)!!
    private fun descents(f: File) = DayScreen.segsOf(result(f)).filter { it.getString("type") == "descent" }

    @Test fun theFilmHasNoTimeThatWasNotRecorded() {
        put("full_day", "2027-01-11T09:30"); put("queue_and_hut", "2027-01-11T17:00"); put("run_single", "2027-01-11T20:00")
        val d = open("2027-01-11"); val film = d.film
        assertEquals("a minute, as of one recording", 60_000f, film.length, 0f)
        val seams = d.pieces.filter { it.seam }; assertEquals(2, seams.size)
        var last = Long.MIN_VALUE; val seen = HashSet<Int>()
        for (i in 0..60_000 step 4) {
            val t = film.at(i.toFloat())
            assertTrue("time goes back at $i", t >= last); last = t
            assertTrue("nothing was recorded at $i", seams.none { t > it.from && t < it.to })
            seen += d.recs.indexOfFirst { t in DayScreen.span(it) }
        }
        assertEquals("every recording is in it", setOf(0, 1, 2), seen - -1)
        assertEquals(d.paint.t0, film.at(0f)); assertEquals(d.paint.t1, film.at(film.length), 1_000L)
        // a drag onto a seam is the end of the recording before it
        for (s in seams) assertEquals(film.of(s.from), film.of((s.from + s.to) / 2), 20f)
    }
    private fun assertEquals(want: Long, got: Long, off: Long) = assertTrue("$want: $got", got in want - off..want + off)

    @Test fun aPlaceIsNeverBetweenTwoRecordings() {
        // the clock was set back: they overlap, and the track is the first one's until it ends
        put("full_day", "2027-01-11T09:30"); put("full_day", "2027-01-11T10:30")
        val d = open("2027-01-11"); val (a, b) = d.parts.map { it.paint.track }
        for (i in a.t.indices) assertTrue(d.paint.track.at(a.t[i])!!.contentEquals(floatArrayOf(a.x[i], a.y[i])))
        for (i in b.t.indices) if (b.t[i] > a.t.last()) assertTrue(d.paint.track.at(b.t[i])!!.contentEquals(floatArrayOf(b.x[i], b.y[i])))
        assertEquals(d.paint.track.t.toList(), d.paint.track.t.sorted())
    }

    @Test fun oneStoryOfTheDate() {
        val a = put("queue_and_hut", "2027-01-11T08:30"); val b = put("full_day", "2027-01-11T12:00"); val c = put("run_single", "2027-01-11T19:00")
        val before = disk()
        val d = open("2027-01-11"); val s = d.story!!
        assertEquals("the story is read, never written or counted", before, disk())
        val all = listOf(a, b, c); val downs = all.flatMap(::descents)
        // the best of the day, once
        for (k in listOf("fastest", "longest_descent", "steepest", "favorite", "time_split", "drop_compare", "queue", "tomorrow", "trip")) assertTrue("$k ${s.of(k).size}", s.of(k).size <= 1)
        val fast = s.of("fastest").single()
        assertEquals(all.maxOf { result(it).getJSONObject("stats").getDouble("max_kmh") }, fast.getDouble("kmh"), 0.0)
        assertEquals("of all the date's descents", downs.size, fast.getInt("of"))
        val at = s.items.single { it.getString("key") == "fastest" }.getLong("t")
        assertEquals(downs.indexOfFirst { at in it.getLong("t0")..it.getLong("t1") } + 1, fast.getInt("nth"))
        assertEquals(downs.filter { !it.optBoolean("gap") }.maxOf { it.getDouble("dist_m") }, s.of("longest_descent").single().getDouble("dist_m"), 0.0)
        // the sums are the date's
        s.of("drop_compare").singleOrNull()?.let { assertEquals(d.numbers!!.dropM, it.getDouble("drop_m"), 0.0) }
        s.of("time_split").singleOrNull()?.let { assertEquals(all.sumOf { f -> result(f).getJSONObject("stats").getDouble("ski_s") } / 60, it.getDouble("ski"), .5) }
        // what one recording says of another of the same date is not said
        assertTrue(s.of("vs_day").isEmpty() && s.of("flow").isEmpty() && s.of("record").none { it.getString("what") in setOf("drop_m", "descents", "ski_dist_m") })
        assertTrue(s.of("first_color").map { it.getString("color") }.let { it.size == it.toSet().size })
        // chosen by the engine's own rules, and each of the indexes is there
        assertEquals(s.story.size, s.cards().size); assertTrue(s.cards().map { it.getString("key") }.let { it.size == it.toSet().size })
        assertTrue(s.items.map { it.getLong("t") }.let { it == it.sorted() }); assertTrue(s.theme != null)
        assertTrue("the shared moment is not one that is never shared", s.items[s.share!!].getString("key") !in setOf("fall", "trip", "tomorrow", "time_split"))
        assertEquals(all.sumOf { f -> offPiste(DayScreen.segsOf(result(f))).size }, d.hide.size)
        // the saved ones were not changed on the way
        assertEquals(all.map { DateStory.saved(it)!!.items.map(::plain) }, d.read.map { it.story!!.items.map(::plain) })
    }

    @Test fun theEndOfTheTripIsSaidOnceAndMovesWhenItsRecordingIsDeleted() {
        put("run_single", "2027-01-13T10:00"); val a = put("full_day", "2027-01-14T09:30"); val b = put("queue_and_hut", "2027-01-14T17:00")
        val d = open("2027-01-14")
        val want = listOf(a, b).map { saved(it).of("trip").single() }
        assertEquals(plain(want[1]), plain(d.story!!.of("trip").single()))
        assertEquals("trip", d.story!!.cards().last { it.getString("key") != "tomorrow" }.getString("key"))
        put("run_single", "2027-01-14T19:00")
        val three = open("2027-01-14")
        assertEquals(plain(want[1]), plain(three.without(three.recs[2].id).story!!.of("trip").single()))
        assertEquals(1, three.story!!.of("trip").size)
    }

    @Test fun nothingIsOfferedBeforeTheWholeDateIsRead() {
        val a = put("full_day", "2027-01-13T09:30"); val b = put("run_single", "2027-01-13T17:00", analysed = false)
        fun DateDay.none(why: String) { assertFalse(why, ready); assertNull(why, story) }
        open("2027-01-13", waiting = setOf(b)).none("one waits for its analysis")
        open("2027-01-13", running = b).none("one is being recorded")
        open("2027-01-13", waiting = setOf(a, b)).none("nothing is analysed")
        // one that failed holds nothing: the film and the story of the rest
        val f = DateDay("2027-01-13", DateDay.files(tmp.root, "2027-01-13").map { DateDay.part(it, if (it == a) result(a) else null, false, false, 2, terrain::elev) }, paramsJson.getJSONObject("moments"))
        assertEquals(DaysByDate.State.FAILED, f.recs[1].state); assertTrue(f.ready); assertTrue(f.film.length > 0f); assertEquals(saved(a).items.size, f.story!!.items.size + saved(a).items.count { DateStory.DROPPED.contains(it.getString("key")) })
        // analysed, but with no saved moments (it was cut and not closed): the film, and no story
        DayAnalysis.write(analyzer, p.analysis, b)
        val d = open("2027-01-13"); assertTrue(d.ready); assertNull(d.story); assertTrue(d.film.length > 0f)
        assertFalse("and they were not made here", DayStore.momentsOf(b).exists())
    }

    /** The counters of the moments run once, where a recording is saved: never where a date is shown. */
    @Test fun noCodeOfADateRunsTheCounters() {
        val call = Regex("""MomentsStore\s*\.\s*(apply|clear|history)|Moments\s*\.\s*(moments|update|emptyHistory)\b|DayAnalysis\s*\.\s*ensure|\bensure\(""")
        for (n in listOf("DateDay", "DateDayUi", "DateStory", "DateFilm", "DateMedia", "DayScreen", "DaysByDate", "DayStory", "DayShare")) {
            val code = File("src/main/java/io/github/pini236/skiapp/redesign/$n.kt").readLines().filterNot { l -> l.trim().let { it.startsWith("//") || it.startsWith("*") || it.startsWith("/**") } }.joinToString("\n")
            assertNull("$n.kt", call.find(code)?.value)
        }
    }

    /** A new moment of the engine must be given its place in the story of a date: it is not shown there until it has one. */
    @Test fun everyMomentHasItsPlace() {
        val code = File("src/main/java/io/github/pini236/skiapp/redesign/DateStory.kt").readText()
        for (k in paramsJson.getJSONObject("moments").getJSONObject("priority").keys()) assertTrue(k, "\"$k\"" in code)
    }

    @Test fun sixRecordingsKeepOneDaysPoints() {
        for (h in 3..18 step 3) put("full_day", "2027-01-14T%02d:00".format(h))
        val d = open("2027-01-14")
        assertEquals(60_000f, d.film.length, 0f); assertTrue(d.paint.points <= DayPaint.MAX_POINTS)
        assertEquals(1, d.story!!.of("fastest").size); assertEquals(6 * d.parts[0].rec.descents, d.story!!.of("fastest").single().getInt("of"))
        d.story!!.of("favorite").singleOrNull()?.let { assertEquals(0, it.getInt("n") % 6) }
    }
}
