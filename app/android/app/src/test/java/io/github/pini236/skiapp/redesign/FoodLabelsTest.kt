package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The food map's clusters, names and quiet dots against the shared fixture (tools/fixtures/food-clusters.json), every case. */
class FoodLabelsTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val fx by lazy { JSONObject(File(root, "tools/fixtures/food-clusters.json").readText()) }
    private fun strs(a: JSONArray) = List(a.length()) { a.getString(it) }

    @Test fun everyCase() {
        val tol = fx.getDouble("tol").toFloat() + 1e-4f
        val cases = fx.getJSONArray("cases")
        assertTrue(cases.length() >= 21)
        assertEquals(FoodLabels.FAR, fx.getDouble("far").toFloat(), 1e-6f)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i); val e = c.getJSONObject("expect"); val n = c.getString("name")
            val pa = c.getJSONArray("pins")
            val pins = List(pa.length()) { j -> pa.getJSONObject(j).let { p -> FoodLabels.Pin(p.getString("id"), p.getDouble("x").toFloat(), p.getDouble("y").toFloat(), p.getString("area")) } }
            val chip = FoodChip.values().first { it.key == c.getString("chip") }
            val ce = c.getJSONObject("centre"); val v = c.getJSONObject("view")
            val o = FoodLabels.food(pins, chip, ce.getDouble("x").toFloat(), ce.getDouble("y").toFloat(),
                v.getDouble("x0").toFloat(), v.getDouble("y0").toFloat(), v.getDouble("x1").toFloat(), v.getDouble("y1").toFloat(), c.getDouble("scale").toFloat())
            val ec = e.getJSONArray("clusters")
            assertEquals("$n clusters", ec.length(), o.clusters.size)
            for (j in 0 until ec.length()) {
                val x = ec.getJSONObject(j); val g = o.clusters[j]
                assertEquals("$n cluster $j ids", strs(x.getJSONArray("ids")), g.ids)
                assertEquals("$n cluster $j n", x.getInt("n"), g.n)
                assertEquals("$n cluster $j x", x.getDouble("x").toFloat(), g.x, tol)
                assertEquals("$n cluster $j y", x.getDouble("y").toFloat(), g.y, tol)
            }
            assertEquals("$n plain", strs(e.getJSONArray("plain")), o.plain)
            assertEquals("$n named", strs(e.getJSONArray("named")), o.named)
            assertEquals("$n quiet", strs(e.getJSONArray("quiet")), o.quiet)
            assertEquals("$n off", strs(e.getJSONArray("off")), o.off)
        }
    }

    @Test fun chipsFilterAndCount() {
        assertTrue(FoodLabels.inFocus(true, FoodChip.ALL) && FoodLabels.inFocus(false, FoodChip.ALL))
        assertTrue(FoodLabels.inFocus(true, FoodChip.VILLAGE) && !FoodLabels.inFocus(false, FoodChip.VILLAGE))
        assertTrue(!FoodLabels.inFocus(true, FoodChip.MOUNTAIN) && FoodLabels.inFocus(false, FoodChip.MOUNTAIN))
        assertEquals(listOf(5, 3, 2), FoodLabels.counts(listOf(true, false, true, true, false)).toList())
        assertEquals("village", FoodLabels.area(true)); assertEquals("mountain", FoodLabels.area(false))
        assertEquals(FoodChip.ALL, FoodChip.values().first())
    }

    @Test fun scaleIsTheLargerOf100mEastAndNorth() {
        // 0.25 px a metre east, 0.1 north (foreshortened), density 2: 100 m east is 50 px = 25 dp
        val s = FoodLabels.scaleAt(10f, 20f, 2f) { x, y -> androidx.compose.ui.geometry.Offset(x * .5f, y * .2f) }
        assertEquals(.25f, s, 1e-5f)
        assertTrue(FoodLabels.scaleAt(0f, 0f, 1f) { _, _ -> null }.isNaN())
        // NaN (nothing on the screen) is never far: no clusters
        assertTrue(FoodLabels.food(listOf(FoodLabels.Pin("a", 1f, 1f, "village"), FoodLabels.Pin("b", 2f, 1f, "village"), FoodLabels.Pin("c", 1f, 2f, "village")),
            FoodChip.ALL, 0f, 0f, 0f, 0f, 10f, 10f, Float.NaN).clusters.isEmpty())
    }

    @Test fun openingRules() {
        assertTrue(FoodLabels.opening("tickets", true) is FoodLabels.Open.Focus)
        assertEquals("p1", (FoodLabels.opening("p1", false) as FoodLabels.Open.Focus).id)
        assertTrue(FoodLabels.opening(null, true) is FoodLabels.Open.Near)
        assertTrue(FoodLabels.opening(null, false) is FoodLabels.Open.Village)
    }
}
