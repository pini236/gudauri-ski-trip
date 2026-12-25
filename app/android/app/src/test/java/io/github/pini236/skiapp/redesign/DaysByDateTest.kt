package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Moments
import io.github.pini236.skiapp.dayrec.MomentsStore
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.dayrec.ui.StoryData
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.util.Locale
import java.util.TimeZone

/** My days by date, part A1: tools/fixtures/days-by-date.json (the iPhone suite reads the same file), and the files behind it. All synthetic. */
class DaysByDateTest {
    @get:Rule val tmp = TemporaryFolder()
    private val fix = RuleFixture.load("days-by-date")

    private fun JSONObject.longOrNull(k: String): Long? = if (isNull(k)) null else getLong(k)
    private fun JSONObject.dblOrNull(k: String): Double? = if (isNull(k)) null else getDouble(k)
    private fun rec(o: JSONObject) = DaysByDate.Rec(o.getString("id"), o.getLong("start"), o.longOrNull("first"), o.longOrNull("end"), o.str("tz"),
        DaysByDate.State.valueOf(o.getString("state").uppercase()), o.getBoolean("inside"), o.getInt("descents"), o.getDouble("drop_m"), o.getDouble("dist_m"),
        o.dblOrNull("max_kmh"), o.longOrNull("cut_at"), o.getBoolean("record"),
        if (o.has("stop_at")) o.longOrNull("stop_at") else null)

    /** The phone's own time zone never moves a recording: the same results wherever it is. */
    private fun inEveryZone(run: () -> Unit) {
        val was = TimeZone.getDefault()
        try { for (z in listOf("Asia/Tbilisi", "Asia/Jerusalem", "Pacific/Kiritimati", "America/Los_Angeles")) { TimeZone.setDefault(TimeZone.getTimeZone(z)); run() } }
        finally { TimeZone.setDefault(was) }
    }

    @Test fun theDateIsTheServers() = inEveryZone {
        for (d in fix.getJSONArray("day_of").objs()) assertEquals("$d", d.getString("day"), DaySummary.dayOf(d.getLong("start"), d.str("tz")))
        assertEquals(RuleFixture.load("dayrec-summary").getJSONArray("days").toString(), fix.getJSONArray("day_of").toString())
    }

    @Test fun everyCase() = inEveryZone {
        val cases = fix.getJSONArray("cases").objs()
        assertTrue(cases.size >= 26)
        for (c in cases) {
            val n = c.getString("name")
            val recs = c.getJSONArray("recordings").objs().map(::rec)
            val got = DaysByDate.dates(recs); val want = c.getJSONArray("dates").objs()
            assertEquals(n, want.map { it.getString("date") }, got.map { it.date })
            for ((g, w) in got.zip(want)) {
                val at = "$n ${g.date}"
                assertEquals(at, w.getJSONArray("ids").strings(), g.recs.map { it.id })
                assertEquals(at, w.getString("show"), g.show.name.lowercase())
                assertEquals(at, w.getInt("descents"), g.descents)
                assertEquals(at, w.getDouble("drop_m"), g.dropM, .051); assertEquals(at, w.getDouble("dist_m"), g.distM, .051)
                assertEquals(at, w.dblOrNull("max_kmh"), g.maxKmh)
                assertEquals(at, listOf(w.str("from"), w.str("to"), w.str("to_date")), listOf(g.from, g.to, g.toDate))
                assertEquals(at, w.getBoolean("record"), g.record); assertEquals(at, w.longOrNull("cut_at"), g.cutAt)
                var opened: String? = null
                DaysByDate.open(g) { opened = it }
                assertEquals("$at opens by its first recording that is in the day", (g.recs.firstOrNull { it.state != DaysByDate.State.OK || DaysByDate.counts(it) } ?: g.recs[0]).id, opened)
            }
            val t = DaysByDate.trip(recs); val w = c.getJSONObject("trip")
            assertEquals(n, w.getInt("days"), t.days); assertEquals(n, w.getJSONArray("dates").strings(), t.dates); assertEquals(n, w.getInt("descents"), t.descents)
            assertEquals(n, w.getDouble("drop_m"), t.dropM, .051); assertEquals(n, w.getDouble("dist_m"), t.distM, .051)
            val bars = w.getJSONArray("bars"); assertEquals(n, bars.length(), t.bars.size)
            t.bars.forEachIndexed { i, b -> assertEquals(n, bars.getDouble(i), b, .051) }
            assertEquals(n, c.getJSONArray("shown").strings(), recs.filterNot(DaysByDate::hidden).map { it.id })
            assertEquals(n, c.getJSONArray("other").strings(), DaysByDate.other(recs).map { it.id })
        }
    }

    /** Part A2: what stays in the list, what goes behind "Other recordings", and what its rows say. */
    @Test fun whatIsHidden() = inEveryZone {
        val cases = fix.getJSONArray("hide").objs()
        assertTrue(cases.size >= 20)
        for (c in cases) {
            val n = c.getString("name")
            val recs = c.getJSONArray("recordings").objs().map(::rec)
            val kept = recs.filterNot(DaysByDate::hidden)
            val got = DaysByDate.dates(kept); val want = c.getJSONArray("dates").objs()
            assertEquals(n, want.map { listOf<Any?>(it.getString("date"), it.getJSONArray("ids").strings(), it.getString("show"), it.getInt("descents"), it.str("from"), it.str("to"), it.str("to_date"), it.longOrNull("cut_at")) },
                got.map { listOf<Any?>(it.date, it.recs.map { r -> r.id }, it.show.name.lowercase(), it.descents, it.from, it.to, it.toDate, it.cutAt) })
            val other = DaysByDate.other(recs)
            assertEquals(n, c.getInt("count"), other.size)
            assertEquals(n, c.getJSONArray("other").objs().map { listOf<Any?>(it.getString("id"), it.getString("date"), it.getString("where"), it.getInt("descents"), it.str("from"), it.str("to"), it.str("to_date"), it.intOrNull("minutes")) },
                other.map { listOf<Any?>(it.id, it.date, it.where.name.lowercase(), it.descents, it.from, it.to, it.toDate, it.minutes) })
            // hiding moves no count
            assertEquals(n, c.getJSONObject("trip").getInt("days"), DaysByDate.trip(recs).days)
            assertEquals(n, DaysByDate.trip(recs).dates, DaysByDate.trip(kept).dates)
        }
    }

    // --- the files of a phone ---

    private val site = File(System.getProperty("site.data") ?: "../../../site/data")
    private val root = site.parentFile.parentFile
    private val paramsJson = RuleFixture.load("dayrec-params")
    private val p = Params(paramsJson)
    private val analyzer by lazy { Analyzer(Net(JSONObject(File(site, "runs-and-lifts.json").readText()), JSONObject(File(site, "terrain.json").readText()), p), p) }
    private val ski = LocalDate.of(2027, 1, 11)..LocalDate.of(2027, 1, 14)
    private val engine by lazy {
        Moments.runsOf(JSONObject(File(site, "runs-and-lifts.json").readText()), io.github.pini236.skiapp.data.Terrain.parse(File(site, "terrain.json").readText())) to paramsJson.getJSONObject("moments")
    }

    /** A synthetic log moved to [start]; without its closing lines when [cut]. */
    private fun move(dir: File, case: String, start: LocalDateTime, cut: Boolean = false): File {
        val lines = File(root, "tools/fixtures/dayrec-logs/$case.jsonl").readLines().filter { it.isNotBlank() }
        val to = start.atZone(ZoneId.of("Asia/Tbilisi")).toInstant().toEpochMilli()
        val by = to - JSONObject(lines[0]).getLong("start")
        val moved = lines.mapNotNull { raw ->
            val l = runCatching { JSONObject(raw) }.getOrNull() ?: return@mapNotNull raw
            if (cut && l.optString("ev") == "stop") return@mapNotNull null
            for (k in listOf("start", "t", "t0")) if (l.has(k)) l.put(k, l.getLong(k) + by)
            l.toString()
        }
        return File(dir, "day-$to.jsonl").also { f -> f.writeText(moved.joinToString("\n", postfix = "\n")) }
    }

    private fun analyse(f: File) { MomentsStore.apply(f, DayAnalysis.write(analyzer, p.analysis, f)!!, { ski }) { engine } }
    private fun read(f: File, running: Boolean = false) =
        DaysByDate.of(f, DayLog.read(f), DayStore.resultOf(f).takeIf { it.isFile }?.let { JSONObject(it.readText()) }, running, false)
    private fun legacy(files: List<File>): Pair<Int, Double> {
        // the menu's own lines before this change
        var m = 0.0
        for (f in files) runCatching { m += JSONObject(DayStore.resultOf(f).readText()).optJSONObject("stats")?.optDouble("ski_dist_m", 0.0) ?: 0.0 }
        return files.size to m
    }

    @Test fun recordingsOnTheirDates() {
        val dir = tmp.newFolder()
        val d = LocalDate.of(2027, 1, 12)
        val a = move(dir, "run_single", d.atTime(9, 0)).also(::analyse)
        val b = move(dir, "shared_tatra", d.atTime(13, 0), cut = true).also(::analyse)
        val lift = move(dir, "lift_basic", d.plusDays(1).atTime(9, 0)).also(::analyse)
        val waiting = move(dir, "run_single", d.plusDays(2).atTime(9, 0))
        val now = move(dir, "run_single", d.plusDays(2).atTime(12, 0), cut = true)
        val files = listOf(a, b, lift, waiting, now)
        val cards = DaysByDate.dates(files.map { read(it, it == now) })
        assertEquals(listOf("2027-01-14", "2027-01-13", "2027-01-12"), cards.map { it.date })
        assertEquals(listOf(DaysByDate.Show.HOURS, DaysByDate.Show.NONE, DaysByDate.Show.NUMBERS), cards.map { it.show })
        assertEquals(2, cards[2].descents)
        assertEquals(DayLog.read(b).points.last().t, cards[2].cutAt)
        assertEquals("a recording being made is not cut", null, cards[0].cutAt)
        // the list's count, and the menu's and "Me", which read less: the same
        val list = DaysByDate.trip(files.map { read(it, it == now) })
        assertEquals(list.days to list.distM, DaysByDate.count(files, now, by = true))
        assertEquals(1, list.days)
        // off: as before, a recording is a day
        assertEquals(legacy(files), DaysByDate.count(files, now, by = false))
    }

    /** A saved day with what the fixture says of a recording, as its analysis and its moments would. */
    private fun saved(o: JSONObject): Records.SavedDay {
        val r = rec(o); val longest = if (o.has("longest_m")) o.dblOrNull("longest_m") else null
        val downs = (0 until r.descents).joinToString(",") { """{"type":"descent","t0":$it,"t1":$it,"dist_m":${if (it == 0) longest ?: 0.0 else 0.0}}""" }
        val res = JSONObject("""{"mode":"${o.getString("mode")}","segments":[$downs],"stats":{"descents":${r.descents},"drop_m":${r.dropM},"ski_dist_m":${r.distM},"max_kmh":${r.maxKmh}}}""")
        val deg = if (o.has("steep_deg")) o.dblOrNull("steep_deg") else null
        return Records.SavedDay(r.id, r.start, res, deg?.let { JSONObject("""{"items":[{"key":"steepest","t":0,"p":{"run":"x","deg":${it.toInt()},"ever":false}}]}""") })
    }

    /** D9 and rule 10: the numbers "in a day" are of a date, and only from Gudauri. The history itself is only read. */
    @Test fun theBiggestDayIsADate() = inEveryZone {
        for (c in fix.getJSONArray("records").objs()) {
            val n = c.getString("name"); val best = c.getJSONObject("best"); val was = best.toString()
            val os = c.getJSONArray("recordings").objs(); val recs = os.map(::rec)
            val rows = Records.byDate(best, recs, os.filter { it.getString("state") == "ok" }.map(::saved))
            assertEquals(n, Records.ORDER, rows.map { it.what }); assertEquals(n, was, best.toString())
            for (r in rows) {
                val e = c.getJSONObject("expect").optJSONObject(r.what) ?: continue
                val tag = "$n ${r.what}"
                assertEquals(tag, e.isNull("value"), r.value == null)
                if (r.value != null) assertEquals(tag, e.getDouble("value"), r.value!!, .051)
                assertEquals(tag, listOf<Any?>(e.str("date"), e.getBoolean("fresh")), listOf<Any?>(r.date?.date, r.date != null && r.fresh))
                if (r.date != null) assertEquals(tag, r.date!!.recs.first { it.state == DaysByDate.State.OK && it.descents > 0 }.id, r.day?.id)
            }
        }
    }

    @Test fun theRecordsOfADescentAreFromGudauri() = inEveryZone {
        for (c in fix.getJSONArray("of_descent").objs()) {
            val n = c.getString("name"); val best = c.getJSONObject("best"); val os = c.getJSONArray("recordings").objs()
            val rows = Records.byDate(best, os.map(::rec), os.filter { it.getString("state") == "ok" }.map(::saved)).associateBy { it.what }
            for ((what, e) in c.getJSONObject("expect").let { x -> x.keys().asSequence().map { it to x.getJSONObject(it) }.toList() }) {
                assertEquals("$n $what", e.dblOrNull("value"), rows.getValue(what).value)
                assertEquals("$n $what", e.str("id"), rows.getValue(what).day?.id)
            }
        }
    }

    /** From the files: no real ski day is ever hidden, whatever happened to its result. */
    @Test fun whatTheFilesHide() {
        val dir = tmp.newFolder()
        val d = LocalDate.of(2027, 1, 12)
        fun hides(f: File, running: Boolean = false) = DaysByDate.hidden(read(f, running))
        val ski = move(dir, "run_single", d.atTime(9, 0)).also(::analyse)
        assertFalse(hides(ski)); assertTrue(DaysByDate.anyInside(ski))
        val lift = move(dir, "lift_basic", d.atTime(11, 0))
        assertFalse("not analysed", hides(lift))
        analyse(lift)
        assertTrue("analysed, no descents", hides(lift)); assertFalse("being recorded now", hides(lift, running = true))
        assertEquals(DaysByDate.Where.IN, DaysByDate.other(listOf(read(lift))).single().where)
        // a result of an older analysis is "not analysed" until it is made again, both ways: not hidden, not counted
        for (f in listOf(ski, lift)) {
            val old = JSONObject(DayStore.resultOf(f).readText()).put("analysis", p.analysis - 1)
            val r = DaysByDate.of(f, DayLog.read(f), old, false, false, analysis = p.analysis)
            assertEquals(DaysByDate.State.PENDING, r.state); assertFalse(DaysByDate.hidden(r)); assertFalse(DaysByDate.counts(r)); assertEquals(0, r.descents)
        }
        assertEquals(DaysByDate.State.OK, DaysByDate.of(ski, DayLog.read(ski), JSONObject(DayStore.resultOf(ski).readText()), false, false, analysis = p.analysis).state)
        // the same descents far from Gudauri
        val far = File(dir, "day-${d.atTime(13, 0).atZone(ZoneId.of("Asia/Tbilisi")).toInstant().toEpochMilli()}.jsonl")
        val by = far.name.removePrefix("day-").removeSuffix(".jsonl").toLong() - read(ski).start
        far.writeText(ski.readLines().filter { it.isNotBlank() }.joinToString("\n", postfix = "\n") { l ->
            val o = JSONObject(l)
            for (k in listOf("start", "t", "t0")) if (o.has(k)) o.put(k, o.getLong(k) + by)
            if (o.has("la")) o.put("la", o.getDouble("la") + 1.0)
            o.toString()
        })
        analyse(far)
        assertFalse(DaysByDate.anyInside(far)); assertTrue(hides(far))
        DaysByDate.other(listOf(read(far))).single().let { assertEquals(DaysByDate.Where.OUT, it.where); assertEquals(read(far).descents, it.descents) }
    }

    /** No location at all is said of a log that was read whole, and only of a closed one. */
    @Test fun aLogWithNoLocation() {
        val dir = tmp.newFolder()
        val at = LocalDate.of(2026, 12, 23).atTime(16, 2).atZone(ZoneId.of("Asia/Tbilisi")).toInstant().toEpochMilli()
        val head = "" + JSONObject().put("v", 1).put("tz", "Asia/Tbilisi").put("start", at).put("mode", "day") + "\n" + JSONObject().put("ev", "start").put("t", at) + "\n"
        val stop = "" + JSONObject().put("ev", "stop").put("t", at + 432_000).put("reason", "user") + "\n"
        fun log(name: String, text: String) = File(dir, "day-$name.jsonl").also { it.writeText(text) }
        val none = log("$at", head + stop)
        assertEquals(null, DayAnalysis.write(analyzer, p.analysis, none))
        val o = DaysByDate.other(listOf(read(none))).single()
        assertEquals(listOf<Any?>(DaysByDate.Where.NONE, "16:02", "16:09", 7), listOf<Any?>(o.where, o.from, o.to, o.minutes))
        for (f in listOf(log("1", head), log("2", head + "{\"t\":1,\"la\":42.4\n" + stop), log("3", ""), log("4", stop))) {
            val r = read(f)
            assertEquals(f.name, DaysByDate.State.FAILED, r.state); assertFalse(f.name, DaysByDate.hidden(r))
        }
    }

    @Test fun oneRecordingSaysWhatItsCardSaidBefore() {
        val dir = tmp.newFolder()
        val f = move(dir, "full_day", LocalDate.of(2027, 1, 11).atTime(9, 0)).also(::analyse)
        val sm = io.github.pini236.skiapp.dayrec.ui.DayModel.build(JSONObject(DayStore.resultOf(f).readText()), ZoneId.of("Asia/Tbilisi")).summary
        val c = DaysByDate.dates(listOf(read(f))).single()
        assertEquals(listOf<Any?>(sm.descents, sm.dropM, sm.distM, sm.maxKmh), listOf<Any?>(c.descents, c.dropM, c.distM, c.maxKmh))
        assertEquals(DaysByDate.hm(sm.start, null) to DaysByDate.hm(sm.end, null), c.from to c.to)
        val t = DaysByDate.trip(listOf(read(f))); val was = MyDaysRules.sum(listOf(Triple(sm.descents, sm.dropM, sm.distM)))
        assertEquals(listOf<Any>(was.days, was.descents, was.dropM, was.km), listOf<Any>(t.days, t.descents, t.dropM, t.distM / 1000.0))
    }

    /** The list's count and the number in the saved end-of-trip summary, recordings added and deleted one after the other. */
    @Test fun theSummarySaysTheListsCount() {
        val finals = RuleFixture.load("dayrec-cases").getJSONArray("cases").objs().associate { it.getString("name") to it.getJSONObject("expected").getJSONObject("final") }
        val days = fix.getJSONObject("ski_days").let { LocalDate.parse(it.getString("first"))..LocalDate.parse(it.getString("last")) }
        for (c in fix.getJSONArray("summary").objs()) {
            val store = DayStore(tmp.newFolder()); val files = HashMap<String, File>(); var saved: File? = null
            for (s in c.getJSONArray("steps").objs()) {
                if (s.has("delete")) store.delete(files.getValue(s.getString("delete"))) else {
                    val r = s.getJSONObject("add"); val start = r.getLong("start")
                    val f = store.newFile(start).also { files[r.getString("id")] = it }
                    f.writeText("" + JSONObject().put("v", 1).put("tz", r.getString("tz")).put("start", start).put("mode", r.getString("mode")) + "\n" +
                        JSONObject().put("t", start).put("la", if (r.getBoolean("inside")) 42.48 else 41.7).put("lo", 44.48) + "\n" + JSONObject().put("ev", "stop").put("t", start) + "\n")
                    DayStore.resultOf(f).writeText(JSONObject(finals.getValue(if (r.getString("mode") == "run") "run_from_middle" else "full_day").toString()).put("start", start).toString())
                    MomentsStore.apply(f, DayStore.resultOf(f), { days }) { engine }
                    if (said(f) != null) saved = f
                }
                val name = "${c.getString("name")} $s"
                assertEquals(name, s.getInt("list_days"), DaysByDate.count(store.days(), null, by = true).first)
                assertEquals(name, s.intOrNull("summary_days"), saved?.let(::said))
            }
        }
    }

    private fun said(f: File): Int? = JSONObject(DayStore.momentsOf(f).readText()).getJSONArray("items").objs().firstOrNull { it.getString("key") == "trip" }?.getJSONObject("p")?.getInt("days")

    @Test fun openingADateTwiceChangesNothingOnThePhone() {
        val dir = tmp.newFolder()
        val d = LocalDate.of(2027, 1, 14)
        val files = listOf(move(dir, "run_single", d.minusDays(1).atTime(9, 0)), move(dir, "full_day", d.atTime(9, 0)), move(dir, "shared_tatra", d.atTime(15, 0)))
        files.forEach(::analyse)
        fun all() = dir.walkTopDown().filter { it.isFile }.associate { it.name to it.readText() }
        val before = all()
        assertTrue(before.keys.containsAll(listOf("moments-history.json", "moments-applied.json")))
        repeat(2) {
            val c = DaysByDate.dates(files.map { read(it) }).first()
            assertEquals(2, c.recs.size)
            // what the list and then the day's screen do with every recording of the date: the result asked for, the moments read
            for (r in c.recs) File(dir, "day-${r.id}.jsonl").let { f -> analyse(f); assertNotNull(StoryData.read(DayStore.momentsOf(f))) }
            DaysByDate.count(files, null, by = true)
        }
        assertEquals(before, all())
    }

    @Test fun deletingOneRecordingLeavesTheOtherOfItsDate() {
        val store = DayStore(tmp.root); val dir = store.dir
        val d = LocalDate.of(2027, 1, 12)
        val a = move(dir, "run_single", d.atTime(9, 0)).also(::analyse); val b = move(dir, "shared_tatra", d.atTime(13, 0)).also(::analyse)
        val kept = listOf(b, DayStore.resultOf(b), DayStore.momentsOf(b)).associateWith { it.readText() }
        store.delete(a)
        for (f in listOf(a, DayStore.resultOf(a), DayStore.momentsOf(a))) assertFalse(f.name, f.exists())
        for ((f, text) in kept) assertEquals(text, f.readText())
        val c = DaysByDate.dates(store.days().map { read(it) }).single()
        assertEquals(listOf(DaysByDate.idOf(b)), c.recs.map { it.id })
        assertEquals(1, DaysByDate.count(store.days(), null, by = true).first)
    }

    @Test fun theWindowsLinesAreThinnedAndKeepTheirShape() {
        val n = 2000; val nan = Float.NaN
        val q = FloatArray(n * 2) { val i = it / 2; if (i == 1000) nan else if (it % 2 == 0) i * .1f else (i % 7) * .01f }
        val b = IntArray(n) { it / 400 }
        val (tq, tb) = DaysByDate.thin(listOf(q to b)).single()
        assertEquals(tb.size, tq.size / 2)
        assertTrue("${tb.size}", tb.size in 150..260) // from 2000: about one a step
        assertEquals(q[0], tq[0]); assertEquals(q[n * 2 - 2], tq[tq.size - 2])
        assertEquals(1, (0 until tb.size).count { tq[it * 2].isNaN() }) // the gap stays a gap
        val g = (0 until tb.size).first { tq[it * 2].isNaN() }
        assertEquals(q[999 * 2], tq[(g - 1) * 2]); assertEquals(q[1001 * 2], tq[(g + 1) * 2])
        assertEquals(listOf(0, 1, 2, 3, 4), tb.distinct())
        assertTrue(DaysByDate.thin(emptyList()).isEmpty())
    }

    @Test fun anOldRecordingWithNoDescentsIsNotToday() {
        val z = ZoneId.of("Asia/Tbilisi")
        fun ms(t: String) = LocalDateTime.parse(t).atZone(z).toInstant().toEpochMilli()
        // DD25, DD29: with seconds only under an hour
        assertEquals(listOf("0:12", "12:04", "59:59", "1:00", "3:28", "12:05"), listOf(12L, 724L, 3_599L, 3_600L, 12_498L, 43_559L).map { EmptyRules.length(it * 1000) })
        assertTrue(EmptyRules.today(ms("2027-01-12T08:53"), ms("2027-01-12T23:59"), z))
        assertFalse(EmptyRules.today(ms("2027-01-12T23:59"), ms("2027-01-13T00:01"), z))
        val said = EmptyRules.dated(ms("2027-01-12T08:41"), ms("2027-01-12T08:53"), z, Locale.ENGLISH)
        assertEquals("Tue · 12.1 · 08:41–08:53", said.filter { it != '\u2066' && it != '\u2069' })
        assertTrue(EmptyRules.dated(ms("2027-01-12T23:50"), ms("2027-01-13T00:10"), z, Locale.ENGLISH).filter { it != '\u2066' && it != '\u2069' }.endsWith("23:50–00:10 (13.1)"))
    }
}
