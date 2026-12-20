package io.github.pini236.skiapp.status

import io.github.pini236.skiapp.data.Piste
import io.github.pini236.skiapp.data.Runs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.Instant

/** The lift status reads the site's /api/status the way the site does (LSTAT in site/js/app.js). */
class LiftStatusTest {
    private val site = File(System.getProperty("site.data") ?: "../../../site/data").parentFile
    private val app = File(site, "js/app.js").readText()
    private val t0 = Instant.parse("2027-01-12T08:00:00Z").toEpochMilli()

    private fun report(json: String) = Report.parse(json)!!
    private val sample = """{"updated":"2027-01-12T08:00:00Z",
        "lifts":{"Goodaura":{"open":true},"Sadzele":{"open":false,"reason":"wind"},"Kudebi":{"open":false}},
        "pistes":{"Tatra 2":{"open":false},"Kudebi 1":{"open":true}}}"""
    private fun piste(key: String, vararg up: String) = Piste(key, key, "blue", true, "run", emptyList(), fromLifts = up.toList())

    @Test fun theSitesRules() {
        assertTrue("30 minutes, as on the site", app.contains("STALE=30*6e4"))
        assertTrue("the same file", app.contains("fetch('api/status'"))
        assertTrue("every five minutes", app.contains("setInterval(load,5*6e4)"))
        assertEquals(30 * 60_000L, LiftStatus.STALE_MS)
        assertEquals(5 * 60_000L, LiftStatus.EVERY_MS)
    }

    /** The season rule (14.12.2026): only `open: true` on a lift or a piste counts, and only in a fresh report. */
    @Test fun anyOpenForTheSeasonRule() {
        val closed = """{"updated":"2027-01-12T08:00:00Z","lifts":{"Goodaura":{"open":false,"reason":"planned"}},"pistes":{"Tatra 2":{"open":false}}}"""
        val pisteOnly = """{"updated":"2027-01-12T08:00:00Z","lifts":{"Goodaura":{"open":false}},"pistes":{"Tatra 2":{"open":true}}}"""
        assertFalse(LiftStatus(listOf("Goodaura"), report(closed), t0).anyOpen)
        assertTrue(LiftStatus(listOf("Goodaura"), report(pisteOnly), t0).anyOpen)
        assertTrue(LiftStatus(listOf("Goodaura"), report(sample), t0).anyOpen)
        assertFalse("a stale report is never open", LiftStatus(listOf("Goodaura"), report(sample), t0 + LiftStatus.STALE_MS).anyOpen)
        assertFalse(LiftStatus(listOf("Goodaura"), null, t0).anyOpen)
    }

    @Test fun aReportNeedsATimeAndLifts() {
        assertNull(Report.parse("""{"lifts":{}}"""))
        assertNull(Report.parse("""{"updated":"2027-01-12T08:00:00Z"}"""))
        assertNull(Report.parse("<html>not found</html>"))
        assertEquals(t0, report("""{"updated":"2027-01-12T12:00:00+04:00","lifts":{}}""").updated)
        val r = report(sample)
        assertEquals(t0, r.updated)
        assertEquals("wind", r.lifts["Sadzele"]!!.reason)
        assertNull(r.lifts["Kudebi"]!!.reason)
        assertEquals(false, r.pistes["Tatra 2"])
    }

    @Test fun olderThanHalfAnHourIsNoInformation() {
        val names = listOf("Goodaura", "Sadzele", "Kudebi", "Zuma")
        val fresh = LiftStatus(names, report(sample), t0 + 29 * 60_000L)
        assertTrue(fresh.fresh)
        assertEquals(true, fresh.isOpen("Goodaura"))
        assertEquals(false, fresh.isOpen("Sadzele"))
        assertNull("the report says nothing about it", fresh.isOpen("Zuma"))
        assertEquals(1, fresh.open)
        assertEquals("wind", fresh.reason("Sadzele"))
        val stale = LiftStatus(names, report(sample), t0 + 31 * 60_000L)
        assertFalse(stale.fresh)
        assertNull(stale.isOpen("Goodaura"))
        assertNull(stale.reason("Sadzele"))
        assertEquals(0, stale.open)
        assertFalse(LiftStatus(names, null, t0).fresh)
        assertEquals(6, LiftStatus(names, report(sample), t0 + 6 * 60_000L + 20_000).minutesAgo)
    }

    @Test fun aRunIsOpenForMeOnlyWithALiftUpToIt() {
        val s = LiftStatus(emptyList(), report(sample), t0)
        assertEquals("closed in the report", false, s.runOpen(piste("Tatra 2", "Goodaura")))
        assertEquals("a lift up to it is open", true, s.runOpen(piste("Soliko 1", "Goodaura", "Sadzele")))
        assertEquals("every lift up to it is closed", false, s.runOpen(piste("Kudebi 1", "Kudebi")))
        assertEquals("no lift in the report: the run's own state", null, s.runOpen(piste("Zuma 1", "Zuma")))
        assertNull(LiftStatus(emptyList(), report(sample), t0 + 31 * 60_000L).runOpen(piste("Tatra 2")))
    }

    @Test fun whatChangedSinceYouChecked() {
        val names = listOf("Goodaura", "Sadzele", "Kudebi", "Zuma")
        val s = LiftStatus(names, report(sample), t0)
        assertEquals(emptyList<Pair<String, Boolean>>(), s.changes(null))
        val before = mapOf("Goodaura" to false, "Sadzele" to false, "Kudebi" to true, "Zuma" to true)
        assertEquals(listOf("Goodaura" to true, "Kudebi" to false), s.changes(before))
        assertEquals("a lift the fresh report omits is off the board", mapOf("Goodaura" to true, "Sadzele" to false, "Kudebi" to false), s.snapshot())
    }

    @Test fun theBoardHasTheSitesLifts() {
        val runs = Runs.parse(File(site, "data/runs-and-lifts.json").readText())
        val names = LiftStatus.names(runs.lifts)
        assertEquals("both sides, Kobi and Truso included", 14, names.size)
        assertTrue(names.containsAll(listOf("Kobi", "Truso")))
        assertTrue(names.containsAll(listOf("Goodaura", "New Goodaura", "Sadzele", "Kudebi", "Snow Park")))
        assertTrue("runs know their lifts", runs.pistes.count { it.fromLifts.isNotEmpty() } >= 20)
    }

    /** tools/fixtures/lift-board.json: the board and the counts, every case (the iPhone suite reads the same file). */
    @Test fun liftBoardFixture() {
        val f = org.json.JSONObject(File(site.parentFile, "tools/fixtures/lift-board.json").readText())
        val ls = f.getJSONArray("lifts")
        val lifts = (0 until ls.length()).map { ls.getJSONObject(it) }.map { o ->
            io.github.pini236.skiapp.data.Lift(o.getString("name"), "chair_lift", FloatArray(0), status = o.optString("status").ifBlank { null }, lat = if (o.optBoolean("kobi")) 42.6 else 42.4)
        }
        val cs = f.getJSONArray("cases")
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i); val e = c.getJSONObject("expect")
            val r = c.optJSONObject("report")
            val report = r?.let { rj ->
                val upd = java.time.Instant.ofEpochMilli(t0).toString()
                fun arr(k: String) = rj.getJSONArray(k).let { a -> (0 until a.length()).map { a.getString(it) } }
                val body = (arr("open").map { "\"$it\":{\"open\":true}" } + arr("closed").map { "\"$it\":{\"open\":false}" }).joinToString(",")
                report("""{"updated":"$upd","lifts":{$body}}""")
            }
            val now = t0 + (r?.getInt("ageMin") ?: 0) * 60_000L
            val st = LiftStatus(LiftStatus.names(lifts), report, now)
            val board = e.getJSONArray("board").let { a -> (0 until a.length()).map { a.getString(it) } }
            val name = c.getString("name")
            assertEquals(name, e.getBoolean("fresh"), st.fresh)
            assertEquals(name, board, st.names)
            assertEquals(name, e.getInt("total"), st.names.size)
            assertEquals(name, e.getInt("open"), st.open)
        }
    }
}
