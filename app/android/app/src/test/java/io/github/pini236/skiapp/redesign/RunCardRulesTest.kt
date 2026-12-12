package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.RunPoint
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/**
 * The run card's profile. The shared values are tools/fixtures/run-card.json, which the iPhone suite reads too.
 */
class RunCardRulesTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private fun fix(n: String) = JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/$n").readText())
    private val card by lazy { fix("run-card.json") }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.ints() = (0 until length()).map { getInt(it) }
    private fun p(d: Float, a: Float) = RunPoint(0f, 0f, d, 2000f - d / 4f, a)
    private fun points(c: JSONObject) = c.getJSONArray("angles").let { a -> (0 until a.length()).map { p(it * 10f, a.getDouble(it).toFloat()) } }

    @Test fun slopeClassesFollowTheThresholds() {
        for (c in card.getJSONArray("slopeClass").objs()) assertEquals("$c", c.getInt("expect"), RunCardRules.slopeClass(c.getDouble("deg").toFloat()))
    }

    @Test fun segmentsShareEndPointsAndCoverTheRun() {
        for (c in card.getJSONArray("segments").objs()) {
            val s = RunCardRules.segments(points(c))
            assertEquals("$c", c.getJSONArray("expect").let { a -> (0 until a.length()).map { a.getJSONArray(it).ints() } }, s.map { listOf(it.from, it.to, it.cls) })
            for (i in 1 until s.size) assertEquals(s[i - 1].to, s[i].from)
        }
    }

    @Test fun steepestIsTheHighestSlope() {
        for (c in card.getJSONArray("steepest").objs()) assertEquals("$c", c.getInt("expect"), RunCardRules.steepestAt(points(c)))
    }

    @Test fun ticksEvery500mNotAtTheEnds() {
        for (c in card.getJSONArray("ticks").objs())
            assertEquals("$c", c.getJSONArray("expect").let { a -> (0 until a.length()).map { a.getDouble(it).toFloat() } }, RunCardRules.ticks(c.getDouble("length").toFloat()))
    }

    @Test fun footRowAndFrames() {
        for (c in card.getJSONArray("frames").objs()) assertEquals("$c", c.getInt("expect"), RunCardRules.frames(c.getInt("videos")))
        for (c in card.getJSONArray("footRow").objs()) assertEquals("$c", c.getBoolean("expect"), RunCardRules.footRow(c.getInt("videos"), c.getBoolean("forecast")))
    }
}
