package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.home.DayNight
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Which picture shows, by the sun: the shared values in tools/fixtures/peak-light.json, which the iPhone suite reads too. */
class PeakLightTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val fix by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/peak-light.json").readText()) }

    @Test fun thePictureFollowsTheSunAsTheSharedValuesSay() {
        val ls = fix.getJSONArray("lights")
        val lights = (0 until ls.length()).map { ls.getJSONObject(it).run {
            PeakData.Light(getString("name"), getDouble("hour").toFloat(), getDouble("alt").toFloat(), getDouble("az").toFloat(), getBoolean("night"))
        } }
        val cs = fix.getJSONArray("cases")
        assertTrue(cs.length() >= 20)
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val mode = DayNight.Mode.valueOf(c.getString("mode").uppercase())
            assertEquals("hour ${c.get("hour")} $mode", c.getString("expect"), PeakLight.pick(lights, c.getLong("epochMs"), mode).name)
        }
    }
}
