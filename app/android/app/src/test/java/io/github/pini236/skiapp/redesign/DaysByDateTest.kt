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
        o.dblOrNull("max_kmh"), o.longOrNull("cut_at"), o.getBoolean("record"))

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
        assertTrue(EmptyRules.today(ms("2027-01-12T08:53"), ms("2027-01-12T23:59"), z))
        assertFalse(EmptyRules.today(ms("2027-01-12T23:59"), ms("2027-01-13T00:01"), z))
        val said = EmptyRules.dated(ms("2027-01-12T08:41"), ms("2027-01-12T08:53"), z, Locale.ENGLISH)
        assertEquals("Tue · 12.1 · 08:41–08:53", said.filter { it != '\u2066' && it != '\u2069' })
        assertTrue(EmptyRules.dated(ms("2027-01-12T23:50"), ms("2027-01-13T00:10"), z, Locale.ENGLISH).filter { it != '\u2066' && it != '\u2069' }.endsWith("23:50–00:10 (13.1)"))
    }
}
