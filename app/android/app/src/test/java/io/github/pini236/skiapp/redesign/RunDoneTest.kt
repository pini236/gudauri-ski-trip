package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.ui.DayModel
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.ZoneId

/**
 * The end of "one descent" when there was no signal (boards DD66 and DD64): which descent the card and the notification are
 * about, and the notification's words, over every case of tools/fixtures/dayrec-gap.json. The cases are synthetic, and their
 * expected results are the analysis's own (HoleDescentsTest checks that the app's analysis gives them).
 */
class RunDoneTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val cases = JSONObject(File(root, "tools/fixtures/dayrec-gap.json").readText()).getJSONArray("cases")
        .let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.associate { it.getString("name") to it.getJSONObject("expected") }
    private val strings = JSONObject(File(root, "i18n/strings.json").readText()).getJSONObject("strings")
    private val keys = mapOf(R.string.app_rec_gap_title to "app.rec_gap_title", R.string.app_rec_gap_len to "app.rec_gap_len", R.string.app_rec_m_down to "app.rec_m_down",
        R.string.app_rec_off to "app.rec_off", R.string.app_run_done_line to "app.run_done_line")

    /** The language file's text; its placeholders are numbered by the Hebrew text's order (tools/build-app-strings.py). */
    private fun str(lang: String): (Int, Array<Any>) -> String = { id, args ->
        val s = strings.getJSONObject(keys.getValue(id))
        val names = Regex("\\{\\w+\\}").findAll(s.getString("he")).map { it.value }.toList()
        assertEquals(names.size, args.size)
        names.foldIndexed(s.getString(lang)) { i, t, n -> t.replace(n, args[i].toString()) }
    }
    private fun line(d: JSONObject, lang: String = "en") = RunDoneRules.line(d, { mapOf("Goodaura 1" to "Goodaura One") }, str(lang))
    private fun descents(r: JSONObject) = r.optJSONArray("segments")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty().filter { it.getString("type") == "descent" }
    private fun hole(min: Double, drop: Double, t0: Long = 0L) = JSONObject().put("type", "descent").put("gap", true).put("t0", t0).put("t1", t0 + (min * 60_000).toLong())
        .put("dist_m", 0).put("drop_m", drop).put("moving_s", 0).put("max_kmh", JSONObject.NULL).put("legs", JSONArray())
    private fun recorded(dist: Double, t0: Long = 0L) = JSONObject().put("type", "descent").put("t0", t0).put("t1", t0 + 90_000L)
        .put("dist_m", dist).put("drop_m", 60.0).put("moving_s", 80).put("max_kmh", 31.4).put("legs", JSONArray())
    private fun result(vararg s: JSONObject) = JSONObject().put("segments", JSONArray(s.toList()))

    @Test fun everyCaseShowsARecordedDescentOrTheMinutesWithNoSignal() {
        var holes = 0; var runs = 0
        for ((name, r) in cases) {
            val ds = descents(r)
            val d = RunDoneRules.descent(r)
            if (ds.isEmpty()) { assertNull(name, d); continue }
            assertEquals(name, ds.all { it.optBoolean("gap") }, RunDoneRules.gap(d!!))
            val text = line(d)
            if (RunDoneRules.gap(d)) {
                holes++
                assertTrue("$name: $text", Regex("(A minute|\\d+ min) with no signal · [\\d,]+ m down").matches(text))
            } else {
                runs++
                // lost only in part: the words of today
                assertTrue("$name: $text", Regex("Goodaura One.* · \\d+ km/h · \\d+:\\d\\d").matches(text))
            }
        }
        assertTrue("$holes $runs", holes >= 10 && runs >= 5)
    }

    @Test fun aWholeRunWithoutReception() =
        assertEquals("4 min with no signal · 544 m down", line(RunDoneRules.descent(cases.getValue("a whole run without reception, pressure"))!!))

    /** The words of board DD66, in the four languages. */
    @Test fun theBoardsWords() {
        val d = hole(6.0, 410.0)
        assertEquals("6 דק׳ בלי קליטה · 410 מ׳ למטה", line(d, "he"))
        assertEquals("6 min with no signal · 410 m down", line(d, "en"))
        assertEquals("6 мин без сигнала · 410 м вниз", line(d, "ru"))
        assertEquals("6 წთ სიგნალის გარეშე · 410 მ დაღმართი", line(d, "ka"))
        assertEquals("A minute with no signal · 1,050 m down", line(hole(0.6, 1050.4)))
    }

    /** However deep and long a hole is, the end is about the descent that was recorded: a hole is never the longest, and has no speed. */
    @Test fun aHoleIsNeverTheLongestDescent() {
        for (dist in listOf(0.0, 150.0, 2500.0)) {
            val d = RunDoneRules.descent(result(hole(25.0, 900.0), recorded(dist, 2_000_000L), hole(12.0, 700.0, 3_000_000L)))!!
            assertFalse(RunDoneRules.gap(d))
            assertEquals(str("en")(R.string.app_rec_off, emptyArray()) + " · 31 km/h · 1:30", line(d))
        }
        assertEquals(2500.0, RunDoneRules.descent(result(recorded(900.0), recorded(2500.0, 200_000L)))!!.getDouble("dist_m"), 0.0)
        // only holes: the deepest
        assertEquals(700.0, RunDoneRules.descent(result(hole(25.0, 300.0), hole(12.0, 700.0, 3_000_000L)))!!.getDouble("drop_m"), 0.0)
        assertFalse(line(hole(25.0, 900.0)).contains("km"))
    }

    /** The day screen (DD64) drops its lines, km and buttons only when no descent of the day was recorded. */
    @Test fun aDayOfHolesOnly() {
        for ((name, r) in cases) {
            val ds = descents(r)
            val day = DayModel.build(r, ZoneId.of("Asia/Tbilisi"))
            assertEquals(name, ds.isNotEmpty() && ds.all { it.optBoolean("gap") }, day.holeOnly)
            if (day.holeOnly) { assertEquals(name, 0.0, day.summary.distM, 0.0); assertNull(name, day.summary.maxKmh) }
        }
        assertFalse(DayModel.build(result(hole(6.0, 410.0), recorded(150.0, 2_000_000L)), ZoneId.of("Asia/Tbilisi")).holeOnly)
    }
}
