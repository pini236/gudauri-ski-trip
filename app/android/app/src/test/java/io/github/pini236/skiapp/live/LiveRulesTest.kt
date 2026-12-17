package io.github.pini236.skiapp.live

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Group live location on the phone, against the shared fixtures (tools/fixtures/live-share.json, people-marks.json). */
class LiveRulesTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val live by lazy { JSONObject(File(root, "tools/fixtures/live-share.json").readText()) }
    private val marks by lazy { JSONObject(File(root, "tools/fixtures/people-marks.json").readText()) }
    private fun strs(a: JSONArray) = List(a.length()) { a.getString(it) }

    @Test fun constantsMatchTheFixture() {
        val b = live.getJSONObject("box")
        assertEquals(LiveRules.LAT_MIN, b.getInt("lat_min_e4")); assertEquals(LiveRules.LAT_MAX, b.getInt("lat_max_e4"))
        assertEquals(LiveRules.LON_MIN, b.getInt("lon_min_e4")); assertEquals(LiveRules.LON_MAX, b.getInt("lon_max_e4"))
        assertEquals(LiveRules.STALE_S, live.getLong("stale_s")); assertEquals(LiveRules.GONE_S, live.getLong("gone_s"))
        assertEquals(LiveRules.ACC_MAX, live.getDouble("acc_max_m"), 0.0)
        assertEquals(PeopleMarks.STALE_S, marks.getLong("stale")); assertEquals(PeopleMarks.GONE_S, marks.getLong("gone"))
    }

    @Test fun points() {
        val cs = live.getJSONArray("points")
        assertTrue(cs.length() >= 10)
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i); val e = c.getJSONObject("expect"); val n = c.getString("name")
            val r = LiveRules.point(c.getDouble("lat"), c.getDouble("lon"), c.getDouble("acc"))
            if (e.getBoolean("send")) {
                val p = (r as LiveRules.Send.Yes).p
                assertEquals(n, e.getInt("lat_e4"), p.latE4); assertEquals(n, e.getInt("lon_e4"), p.lonE4); assertEquals(n, e.getInt("acc_m"), p.accM)
            } else assertEquals(n, e.getString("reason"), (r as LiveRules.Send.No).reason)
        }
    }

    @Test fun states() {
        val cs = live.getJSONArray("states")
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i); val e = c.getJSONObject("expect")
            when (val a = LiveRules.age(c.getLong("age_s"))) {
                LiveRules.Age.Live -> assertEquals("live", e.getString("state"))
                is LiveRules.Age.LastSeen -> { assertEquals("last_seen", e.getString("state")); assertEquals(e.getInt("minutes"), a.minutes) }
            }
        }
    }

    @Test fun shareStates() {
        val cs = live.getJSONArray("share_states"); val now = 1_800_000_000_000L
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val s = LiveRules.shareState(c.getBoolean("paused"), now + c.getLong("ends_in_s") * 1000, now)
            assertEquals(c.getString("name"), c.getString("expect"), s.name.lowercase())
        }
    }

    @Test fun sendCadence() {
        val a = LiveRules.Point(424578, 444800, 20)
        assertTrue(LiveRules.due(null, 0, a, 0))
        assertFalse("still, 59 s", LiveRules.due(a, 0, a, 59_000))
        assertTrue("still, 60 s", LiveRules.due(a, 0, a, 60_000))
        val moved = LiveRules.Point(424581, 444800, 20) // about 33 m north
        assertFalse("moved, 14 s", LiveRules.due(a, 0, moved, 14_000))
        assertTrue("moved, 15 s", LiveRules.due(a, 0, moved, 15_000))
        val small = LiveRules.Point(424579, 444800, 20) // about 11 m
        assertFalse("moved 11 m, 15 s", LiveRules.due(a, 0, small, 15_000))
    }

    @Test fun peopleMarks() {
        val tol = marks.getDouble("tol").toFloat() + 1e-4f
        val cs = marks.getJSONArray("cases")
        assertTrue(cs.length() >= 14)
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i); val n = c.getString("name"); val e = c.getJSONObject("expect")
            val v = c.getJSONObject("view"); val ce = c.getJSONObject("centre"); val me = c.optJSONObject("me")
            val ma = c.getJSONArray("members")
            val ms = List(ma.length()) { j -> ma.getJSONObject(j).let { PeopleMarks.In(it.getString("id"), it.getDouble("x").toFloat(), it.getDouble("y").toFloat(), it.getLong("age")) } }
            val ba = c.getJSONArray("blocks")
            val bs = List(ba.length()) { j -> ba.getJSONObject(j).let { PeopleMarks.Box(it.getDouble("x").toFloat(), it.getDouble("y").toFloat(), it.getDouble("w").toFloat(), it.getDouble("h").toFloat()) } }
            val o = PeopleMarks.place(v.getDouble("x0").toFloat(), v.getDouble("y0").toFloat(), v.getDouble("x1").toFloat(), v.getDouble("y1").toFloat(),
                ce.getDouble("x").toFloat(), ce.getDouble("y").toFloat(), me?.getDouble("x")?.toFloat(), me?.getDouble("y")?.toFloat(), ms, bs)
            val em = e.getJSONArray("marks")
            assertEquals("$n marks", em.length(), o.marks.size)
            for (j in 0 until em.length()) {
                val x = em.getJSONObject(j); val m = o.marks[j]
                assertEquals("$n front", x.getString("front"), m.front)
                assertEquals("$n ids", strs(x.getJSONArray("ids")), m.ids)
                assertEquals("$n x", x.getDouble("x").toFloat(), m.x, tol); assertEquals("$n y", x.getDouble("y").toFloat(), m.y, tol)
                assertEquals("$n stale", x.getBoolean("stale"), m.stale); assertEquals("$n slid", x.getBoolean("slid"), m.slid)
                assertEquals("$n named", x.getBoolean("named"), m.named)
            }
            assertEquals("$n order", strs(e.getJSONArray("order")), o.order)
            assertEquals("$n off", strs(e.getJSONArray("off")), o.off)
            assertEquals("$n gone", strs(e.getJSONArray("gone")), o.gone)
        }
    }
}
