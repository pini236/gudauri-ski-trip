package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * K08: what each lens counts, and one lens at a time. The shared values are tools/fixtures/lens.json, which the iPhone suite reads too.
 */
class LensRulesTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private fun fix(n: String) = JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/$n").readText())
    private val lens by lazy { fix("lens.json") }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONObject.strOrNull(k: String): String? = if (isNull(k)) null else getString(k)

    @Test fun onlyNamedRunsCountNotBeginnerAreasOrSkiWays() {
        for (c in lens.getJSONArray("counted").objs()) assertEquals("$c", c.getBoolean("expect"), LensRules.counted(c.getBoolean("named"), c.getString("kind")))
    }

    @Test fun inTheSunAtLeastHalfTheRestInTheShade() {
        val s = lens.getJSONObject("sun")
        val sh = s.getJSONObject("shares")
        val shares = sh.keys().asSequence().associateWith { sh.getDouble(it).toFloat() }
        val counted = s.getJSONArray("counted").let { a -> (0 until a.length()).map { a.getString(it) } }
        val e = s.getJSONArray("expect")
        assertEquals(e.getInt(0) to e.getInt(1), LensRules.sun(shares, counted))
    }

    @Test fun openCountsOpenAndClosedButNotTheRunsWithNoLift() {
        val o = lens.getJSONObject("open")
        val st = o.getJSONObject("states")
        val e = o.getJSONArray("expect")
        assertEquals(e.getInt(0) to e.getInt(1), LensRules.openCount({ k -> if (st.isNull(k)) null else st.getBoolean(k) }, st.keys().asSequence().toList()))
        assertEquals(LensRules.Open.UNKNOWN, LensRules.open(null))
    }

    @Test fun oneLensAtATime() {
        for (c in lens.getJSONArray("tap").objs())
            assertEquals("$c", LensKind.of(c.strOrNull("expect")), LensRules.tap(LensKind.of(c.strOrNull("on")), LensKind.of(c.getString("tapped"))!!))
        for (c in lens.getJSONArray("ids").objs()) assertEquals(LensKind.of(c.strOrNull("expect")), LensKind.of(c.strOrNull("id")))
    }

    @Test fun newSnowBetweenThePointsByAltitudeAndItsClasses() {
        val pts = lens.getJSONArray("snowPoints").let { a -> (0 until a.length()).map { a.getJSONArray(it).let { p -> p.getDouble(0).toFloat() to p.getDouble(1) } } }
        for (c in lens.getJSONArray("snowAt").objs()) assertEquals("$c", c.getDouble("expect"), LensRules.snowAt(c.getDouble("alt").toFloat(), pts), 1e-9)
        for (c in lens.getJSONArray("snowClass").objs()) assertEquals("$c", c.getInt("expect"), LensRules.snowClass(c.getDouble("cm")))
    }
}
