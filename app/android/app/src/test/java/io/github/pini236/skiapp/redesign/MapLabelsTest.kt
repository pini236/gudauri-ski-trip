package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The map labels' placement rule against the shared fixture (tools/fixtures/map-flags.json), every case (L-2, L-3). */
class MapLabelsTest {
    private val fx by lazy { RuleFixture.load("map-flags") }
    private val tol by lazy { fx.getDouble("tol").toFloat() + 1e-4f }
    private fun near(msg: String, e: Double, a: Float) = assertEquals(msg, e.toFloat(), a, tol)

    @Test fun everyFlag() {
        val cases = fx.getJSONArray("flags").objs()
        assertTrue(cases.size >= 15)
        for (c in cases) {
            val n = c.getString("name"); val e = c.getJSONObject("expect")
            val s = c.getJSONObject("screen"); val f = c.getJSONObject("flag"); val a = c.getJSONObject("anchor")
            val line = c.optJSONArray("line")?.let { l -> FloatArray(l.length() * 2) { i -> l.getJSONArray(i / 2).getDouble(i % 2).toFloat() } }
            val r = MapLabels.flag(s.getDouble("w").toFloat(), c.getDouble("topLimit").toFloat(), c.getDouble("sheetTop").toFloat(),
                f.getDouble("w").toFloat(), f.getDouble("h").toFloat(), a.getDouble("x").toFloat(), a.getDouble("y").toFloat(),
                line, c.optBoolean("aboveInModel", true))
            if (!e.getBoolean("show")) { assertNull(n, r); continue }
            assertNotNull(n, r); r!!
            assertEquals("$n side", e.getString("side"), r.side)
            assertEquals("$n anchored", e.getString("anchored"), r.anchored)
            val ea = e.getJSONObject("anchor"); near("$n ax", ea.getDouble("x"), r.ax); near("$n ay", ea.getDouble("y"), r.ay)
            val ef = e.getJSONObject("flag"); near("$n x", ef.getDouble("x"), r.x); near("$n y", ef.getDouble("y"), r.y)
            if (e.isNull("stem")) assertNull("$n stem", r.stem)
            else {
                val st = e.getJSONObject("stem"); val rs = r.stem; assertNotNull("$n stem", rs); rs!!
                near("$n stem x", st.getDouble("x"), rs[0]); near("$n stem y1", st.getDouble("y1"), rs[1]); near("$n stem y2", st.getDouble("y2"), rs[2])
            }
            assertEquals("$n slid", e.getBoolean("slid"), r.slid)
            assertEquals("$n lifted", e.getBoolean("lifted"), r.lifted)
        }
    }

    @Test fun everyChip() {
        val cases = fx.getJSONArray("chips").objs()
        assertTrue(cases.isNotEmpty())
        for (c in cases) {
            val n = c.getString("name"); val e = c.getJSONObject("expect")
            val s = c.getJSONObject("screen"); val ch = c.getJSONObject("chip"); val t = c.getJSONObject("target")
            val r = MapLabels.chip(s.getDouble("w").toFloat(), c.getDouble("chipTop").toFloat(), c.getDouble("sheetTop").toFloat(),
                ch.getDouble("w").toFloat(), ch.getDouble("h").toFloat(), c.getDouble("onScreen").toFloat(), t.getDouble("x").toFloat(), t.getDouble("y").toFloat())
            if (!e.getBoolean("show")) { assertNull(n, r); continue }
            assertNotNull(n, r); r!!
            assertEquals("$n edge", e.getString("edge"), r.edge)
            val ec: JSONObject = e.getJSONObject("chip"); near("$n x", ec.getDouble("x"), r.x); near("$n y", ec.getDouble("y"), r.y)
            assertEquals("$n arrow", e.getInt("arrowDeg"), r.arrowDeg)
            assertEquals("$n clamped", e.getBoolean("clamped"), r.clamped)
        }
    }

    /** the 20 percent rule: the share of a line's vertices in the free area; an unseen vertex counts as off screen */
    @Test fun onScreenShare() {
        val inside = floatArrayOf(100f, 300f); val above = floatArrayOf(100f, 50f); val left = floatArrayOf(-5f, 300f)
        assertEquals(0f, MapLabels.onScreenShare(emptyArray(), 390f, 108f, 574f), 0f)
        assertEquals(1f, MapLabels.onScreenShare(arrayOf(inside, inside), 390f, 108f, 574f), 0f)
        assertEquals(.2f, MapLabels.onScreenShare(arrayOf(inside, above, left, null, above), 390f, 108f, 574f), 1e-6f)
        // one vertex of six is under 20 percent: the chip can show
        val share = MapLabels.onScreenShare(arrayOf(inside, above, above, above, above, above), 390f, 108f, 574f)
        assertTrue(share < MapLabels.CHIP_SHARE)
        assertFalse(.2f < MapLabels.CHIP_SHARE)
        assertEquals(above.toList(), MapLabels.middle(arrayOf(null, inside, above, above))!!.toList())
        assertNull(MapLabels.middle(arrayOf(null, null)))
    }

    @Test fun timings() {
        assertEquals(3500L, LabelTiming.KOBI_LABEL)
        assertEquals(200, LabelTiming.fade(LabelTiming.LIFT_FADE, false))
        assertEquals(1, LabelTiming.fade(LabelTiming.LIFT_FADE, true))
        assertEquals(120, LabelTiming.PILL_CROSSFADE)
        assertEquals(450, LabelTiming.CHIP_FLIGHT)
    }
}
