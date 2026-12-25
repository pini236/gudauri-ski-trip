package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.Disclosure
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The shared cases (tools/fixtures/dayrec-summary.json), the same on the reference rule and on the iPhone. */
class DaySummaryTest {
    private val fixture = JSONObject(File(File(System.getProperty("site.data")!!).parentFile!!.parentFile, "tools/fixtures/dayrec-summary.json").readText())

    /** JSON as plain values, so key order and 1 against 1.0 do not matter. */
    private fun plain(v: Any?): Any? = when (v) {
        is JSONObject -> v.keys().asSequence().associateWith { plain(v.get(it)) }
        is JSONArray -> (0 until v.length()).map { plain(v.get(it)) }
        is Number -> v.toDouble()
        JSONObject.NULL -> null
        else -> v
    }

    @Test fun cases() = check("cases")

    /** The checkpoints: the day so far, `end` running. */
    @Test fun running() = check("running")

    private fun check(list: String) {
        val cases = fixture.getJSONArray(list)
        assertTrue(cases.length() > 0)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val got = DaySummary.of(c.optJSONObject("result"), if (c.isNull("end")) null else c.getString("end"),
                c.optInt("points"), c.optString("mode").ifEmpty { null })
            assertEquals(c.getString("name"), plain(c.getJSONObject("summary")), plain(JSONObject(got.toString())))
        }
    }

    /** When a recording may leave the phone: before, at and after the acceptance, and with none. */
    @Test fun disclosure() {
        val cases = fixture.getJSONArray("disclosure")
        assertTrue(cases.length() > 0)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val a = c.optJSONObject("accepted")?.let { Disclosure.Accepted(it.getInt("version"), it.getLong("at")) }
            val got = if (Disclosure.sends(a, c.getLong("start"), c.getInt("version"))) a!!.version else null
            assertEquals(c.getString("name"), if (c.isNull("disclosure")) null else c.getInt("disclosure"), got)
        }
    }

    @Test fun days() {
        val days = fixture.getJSONArray("days")
        for (i in 0 until days.length()) {
            val d = days.getJSONObject(i)
            assertEquals(d.getString("day"), DaySummary.dayOf(d.getLong("start"), if (d.isNull("tz")) null else d.getString("tz")))
        }
    }
}
