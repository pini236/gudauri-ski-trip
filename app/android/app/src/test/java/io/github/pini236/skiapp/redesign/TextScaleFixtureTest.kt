package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The large-text numbers are shared with the iPhone suite through tools/fixtures/text-scale.json. */
class TextScaleFixtureTest {
    private val fix by lazy { JSONObject(File("../../../tools/fixtures/text-scale.json").readText()) }

    @Test fun theConstantsAreTheSharedOnes() {
        assertEquals(fix.getDouble("hugeMax").toFloat(), BigText.HUGE_MAX, 1e-6f)
        assertEquals(fix.getDouble("bigFrom").toFloat(), BigText.FROM, 1e-6f)
    }

    @Test fun theShownSizeIsTheSharedOne() {
        val cs = fix.getJSONArray("cases")
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val base = c.getDouble("base").toFloat(); val scale = c.getDouble("scale").toFloat()
            val sp = if (base < fix.getDouble("hugeFrom").toFloat()) base else BigText.hugeSp(base, scale)
            assertEquals("base $base scale $scale", c.getDouble("shown").toFloat(), sp * scale, 1e-3f)
        }
    }
}
