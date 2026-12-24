package io.github.pini236.skiapp.dayrec

import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.ZoneId

/**
 * A descent that only a hole in the recording shows (tools/dayrec/README.md, step 11): every case of
 * tools/fixtures/dayrec-gap.json, compared by the rules of tools/dayrec/compare.py, plus `gap` and
 * `gap_parts` of each segment and whether a descent has heights. All the cases are synthetic. AnalyzerFixturesTest checks that the recorded days are as before.
 */
class HoleDescentsTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val root = dir.parentFile.parentFile
    private val fixture = JSONObject(File(root, "tools/fixtures/dayrec-gap.json").readText())
    private val params = Params(JSONObject(File(root, "tools/fixtures/dayrec-params.json").readText()))
    private val analyzer by lazy { Analyzer(Net(JSONObject(File(dir, "runs-and-lifts.json").readText()), JSONObject(File(dir, "terrain.json").readText()), params), params) }
    private val cases = fixture.getJSONArray("cases").let { a -> (0 until a.length()).map { a.getJSONObject(it) } }

    private fun read(case: JSONObject): DayLog.Day {
        val f = File.createTempFile("day-", ".jsonl")
        try {
            val log = case.getJSONArray("log")
            f.writeText((0 until log.length()).joinToString("\n", postfix = "\n") { log.getString(it) })
            return DayLog.read(f)
        } finally { f.delete() }
    }

    private fun result(day: DayLog.Day, holes: Boolean) = ResultJson.of(analyzer.final(day.header, day.points, day.events, holes), "gudauri", params.analysis)
    private fun segs(o: JSONObject) = o.getJSONArray("segments").let { a -> (0 until a.length()).map { a.getJSONObject(it) } }

    @Test fun everyCaseMatchesTheReference() {
        assertEquals(1, fixture.getInt("schema"))
        assertEquals(params.analysis, fixture.getInt("analysis"))
        val failures = ArrayList<String>()
        for (case in cases) {
            val exp = case.getJSONObject("expected")
            val got = result(read(case), holes = true)
            val errs = ArrayList(Compare.final(exp, got))
            fun parts(o: JSONObject) = segs(o).map { s ->
                val a = s.optJSONArray("gap_parts")
                (0 until (a?.length() ?: 0)).map { a!!.getJSONObject(it) }.map { Triple(it.getLong("t0"), it.getLong("t1"), it.getDouble("drop_m")) }
            }
            if (errs.isEmpty() && parts(exp) != parts(got)) errs += "gap_parts: expected ${parts(exp)}, got ${parts(got)}"
            fun marks(o: JSONObject) = segs(o).map { it.optBoolean("gap") to (it.isNull("top_m") to it.isNull("bottom_m")) }
            if (errs.isEmpty() && marks(exp) != marks(got)) errs += "gap or heights: expected ${marks(exp)}, got ${marks(got)}"
            if (errs.isNotEmpty()) failures += "${case.getString("name")}: ${errs.take(4).joinToString("; ")}"
        }
        assertTrue("${failures.size} of ${cases.size} cases differ:\n" + failures.joinToString("\n"), failures.isEmpty())
    }

    /** What the recording's own screens ask for (DayEngine): no hole descents, and the same day where there is none. */
    @Test fun theyAreOnlyInTheSavedResult() {
        for (case in cases) {
            val day = read(case); val name = case.getString("name")
            val off = result(day, holes = false).toString()
            assertFalse(name, off.contains("\"gap\":") || off.contains("\"gap_parts\":"))
            assertEquals(name, case.getBoolean("off"), off != result(day, holes = true).toString())
            assertEquals(name, off, ResultJson.of(analyzer.final(day.header, day.points, day.events), "gudauri", params.analysis).toString())
        }
    }

    @Test fun aHoleDescentNamesNoRunAndGoesToTheServerWithoutOne() {
        var n = 0
        for (case in cases) {
            val r = result(read(case), holes = true)
            if (!r.has("segments") || r.getInt("points") == 0) continue
            val holes = segs(r).filter { it.optBoolean("gap") }
            for (h in holes) {
                n++
                assertEquals(0, h.getJSONArray("legs").length())
                assertEquals(0.0, h.getDouble("dist_m"), 0.0)
                assertEquals(0, h.getInt("moving_s"))
                assertTrue(h.isNull("max_kmh") && h.isNull("avg_kmh") && h.isNull("max_at"))
                assertTrue(h.getDouble("drop_m") >= 50.0 && h.getLong("t1") - h.getLong("t0") < 1_800_000L)
            }
            val seq = DaySummary.of(r, "user").getJSONArray("seq")
            val unnamed = (0 until seq.length()).map { seq.getJSONObject(it) }.filter { it.getString("k") == "run" && it.getJSONArray("n").length() == 0 }
            assertEquals(case.getString("name"), holes.size, unnamed.size)
        }
        assertEquals(13, n)
    }

    /** What the day's timeline draws: the hole descents are marked, with their minutes; a joined run is an ordinary row. */
    @Test fun theDayScreenKnowsAHoleDescent() {
        for (case in cases) {
            val r = result(read(case), holes = true)
            val rows = DayModel.build(r, ZoneId.of("Asia/Tbilisi")).chapters.flatMap { it.items }.filterIsInstance<DayModel.Descent>()
            val name = case.getString("name")
            assertEquals(name, segs(r).filter { it.getString("type") == "descent" }.map { it.optBoolean("gap") }, rows.map { it.gap })
            // the chip of a run that lost its start or its end; the 72 seconds inside a run have the older chip (minuteGap)
            if (" of a run without" in name) assertTrue(name, rows.single().holeMinutes in 1..3)
            else assertTrue(name, rows.all { it.holeMinutes == 0 })
            for (d in rows) if (d.gap) assertTrue(name, d.runs.isEmpty() && d.gapMinutes == Math.round((d.t1 - d.t0) / 60_000.0).toInt())
        }
    }

    /** Lost at its start or its end: one descent, with the run of the recorded part, that has the whole drop. */
    @Test fun aHoleNextToARecordedRunIsPartOfIt() {
        var n = 0
        for (case in cases) {
            val name = case.getString("name")
            val r = result(read(case), holes = true)
            val runs = segs(r).filter { it.has("gap_parts") }
            if (runs.isEmpty()) continue
            n++
            assertEquals(name, 1, r.getJSONObject("stats").getInt("descents"))
            val s = runs.single()
            assertFalse(name, s.has("gap"))
            assertEquals(name, "Goodaura 1", s.getJSONArray("legs").getJSONObject(0).getJSONArray("runs").getString(0))
            assertEquals(name, 545.0, s.getDouble("drop_m"), 8.0)
        }
        assertEquals(2, n)
    }
}
