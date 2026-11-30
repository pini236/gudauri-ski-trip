package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The "מסלולים" button's picture geometry (run button v4, A): the crop on the peak, and the window covering it. Shared values: tools/fixtures/runs-crop.json (the iPhone suite reads it too). */
class RunsButtonTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private fun fix(n: String) = JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/$n").readText())
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.ints() = (0 until length()).map { getInt(it) }
    private val crop by lazy { fix("runs-crop.json") }

    @Test fun cropIsTheWindowAtHalfScaleCentredOnThePeak() {
        val vw = crop.getDouble("viewW").toFloat()
        for (c in crop.getJSONArray("rect").objs())
            assertArrayEquals("$c", c.getJSONArray("expect").ints().toIntArray(), RunsCrop.rect(c.getInt("fullW"), c.getInt("fullH"), vw, c.getBoolean("endOnLeft")))
        val a = crop.getJSONArray("fullAspect").ints()
        for (end in listOf(true, false)) for (w in crop.getJSONArray("insideWidths").ints()) {
            val h = w * a[0] / a[1]
            val r = RunsCrop.rect(w, h, vw, end)
            assertTrue("crop outside for $w $end", r[0] >= 0 && r[1] >= 0 && r[0] + r[2] <= w && r[1] + r[3] <= h)
        }
    }

    @Test fun windowCoversWithoutStretching() {
        for (c in crop.getJSONArray("cover").objs()) {
            val got = RunsCrop.cover(c.getInt("imgW"), c.getInt("imgH"), c.getDouble("aspect").toFloat())
            if (c.has("expect")) assertArrayEquals("$c", c.getJSONArray("expect").ints().toIntArray(), got)
            if (c.has("fullWidth")) { assertEquals(c.getInt("imgW"), got[2]); assertEquals(0, got[0]); assertTrue(got[3] < c.getInt("imgH")) }
        }
    }
}
