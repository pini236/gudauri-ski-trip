package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The chosen run's limits. Shared values: tools/fixtures/chosen-onscreen.json (the iPhone suite reads it too). */
class ChosenRulesTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private fun fix(n: String) = JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/$n").readText())
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }

    @Test fun aPieceOnTheScreenIsDrawnOffTheScreenOrBrokenIsNot() {
        val f = fix("chosen-onscreen.json")
        fun v(a: Any): Float = when (a) { "nan" -> Float.NaN; "inf" -> Float.POSITIVE_INFINITY; else -> (a as Number).toFloat() }
        for (c in f.getJSONArray("cases").objs()) {
            val p = c.getJSONArray("p").let { a -> (0 until 4).map { v(a.get(it)) } }
            assertEquals("$c", c.getBoolean("expect"), ChosenRules.onScreen(p[0], p[1], p[2], p[3], f.getDouble("w").toFloat(), f.getDouble("h").toFloat(), f.getDouble("pad").toFloat()))
        }
    }
}
