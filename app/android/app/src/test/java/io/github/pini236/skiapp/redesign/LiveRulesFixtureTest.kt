package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.map.OrbitCamera
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import kotlin.math.abs

/** The live stage's numbers from `tools/fixtures/live-rules.json`, the file the iPhone suite reads too (test-only; no app code changed). */
class LiveRulesFixtureTest {
    private val fx = JSONObject(File(File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile, "tools/fixtures/live-rules.json").readText())
    private val live = LiveData.parse(File("src/main/assets/redesign/live/peak-live.json").readText())
    private fun v3(a: org.json.JSONArray) = floatArrayOf(a.getDouble(0).toFloat(), a.getDouble(1).toFloat(), a.getDouble(2).toFloat())

    @Test fun lightFollowsTheSunAltitude() {
        val tol = fx.getDouble("tol").toFloat(); val sun = v3(fx.getJSONArray("sun_dir")); val night = v3(fx.getJSONArray("night_dir"))
        val cs = fx.getJSONArray("light")
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val m = LiveLight.at(live.keys, c.getDouble("alt").toFloat(), c.getBoolean("am"), sun, night, c.getBoolean("moon"))
            for ((n, got) in listOf("lit" to m.lit, "shade" to m.shade, "zen" to m.zen, "hor" to m.hor, "dir" to m.dir)) {
                val want = v3(c.getJSONArray(n)); for (j in 0..2) assertEquals("$n$j ${c.getDouble("alt")}", want[j], got[j], tol)
            }
            assertEquals(c.getDouble("band_on").toFloat(), m.bandOn, tol); assertEquals(c.getDouble("direct").toFloat(), m.direct, tol)
            assertEquals(c.getDouble("stars").toFloat(), m.stars, tol); assertEquals(c.getDouble("glow").toFloat(), m.glow, tol)
            assertEquals(c.getDouble("sun_up").toFloat(), m.sunUp, tol)
        }
    }

    @Test fun cameraNumbersAndLimits() {
        val c = fx.getJSONObject("camera"); val k = c.getJSONObject("kobi")
        assertEquals(c.getDouble("open_dist_k").toFloat(), LiveOpen.DIST, 0f); assertEquals(c.getDouble("open_pitch_deg").toFloat(), LiveOpen.PITCH_DEG, 0f)
        assertEquals(c.getDouble("min_dist").toFloat(), LiveLimits.MIN_DIST, 0f); assertEquals(c.getDouble("max_dist").toFloat(), LiveLimits.MAX_DIST, 0f)
        assertEquals(c.getDouble("chosen_free").toFloat(), LiveLimits.CHOSEN_FREE, 0f); assertEquals(c.getDouble("frame_pitch").toFloat(), LiveLimits.FRAME_PITCH, 0f)
        assertTrue(k.getDouble("dist") > 0)
        val s = fx.getJSONObject("step"); val f = s.getJSONObject("from")
        val from = OrbitCamera.State(f.getDouble("tx").toFloat(), f.getDouble("ty").toFloat(), f.getDouble("tz").toFloat(), f.getDouble("dist").toFloat(), f.getDouble("yaw").toFloat(), f.getDouble("pitch").toFloat())
        val cs = s.getJSONArray("cases")
        for (i in 0 until cs.length()) {
            val c1 = cs.getJSONObject(i); val t = c1.getJSONObject("to")
            val to = from.copy(tx = t.optDouble("tx", from.tx.toDouble()).toFloat(), tz = t.optDouble("tz", from.tz.toDouble()).toFloat(),
                dist = t.optDouble("dist", from.dist.toDouble()).toFloat(), yaw = t.optDouble("yaw", from.yaw.toDouble()).toFloat())
            val got = LiveLimits.step(from, to)
            assertEquals(c1.getDouble("dist").toFloat(), got.dist, 0f)
            assertEquals(if (c1.getBoolean("centre_kept")) from.tx else to.tx, got.tx, 0f)
        }
    }

    @Test fun swapRule() {
        val cs = fx.getJSONObject("swap").getJSONArray("shows")
        for (i in 0 until cs.length()) { val c = cs.getJSONObject(i)
            assertEquals(c.getString("shows").uppercase(), StageRules.shows(c.getBoolean("chosen"), c.getBoolean("temp"), c.getBoolean("metal")).name) }
    }
}
