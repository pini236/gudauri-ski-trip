package io.github.pini236.skiapp.dayrec.upload

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The shared cases (tools/fixtures/dayrec-upload.json), the same on the server's reference rule and on the iPhone. */
class UploadRulesTest {
    private val fixture = JSONObject(File(File(System.getProperty("site.data")!!).parentFile!!.parentFile, "tools/fixtures/dayrec-upload.json").readText())

    @Test fun limit() = assertEquals(fixture.getInt("mobile_max_kb"), UploadRules.MOBILE_MAX_KB)

    @Test fun cases() {
        val cases = fixture.getJSONArray("cases")
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val x = c.getJSONObject("input")
            val got = UploadRules.decide(x.getBoolean("sent"), x.getBoolean("finished"), x.getBoolean("before_version"),
                UploadRules.Flag.valueOf(x.getString("flag").uppercase()), x.getInt("kb"),
                UploadRules.Network.valueOf(x.getString("network").uppercase()), x.getInt("attempts"))
            assertEquals(c.getString("name"), c.getString("expect"), got.name.lowercase())
        }
    }

    @Test fun backoff() {
        assertEquals(0L, UploadRules.backoffMs(0))
        assertEquals(60_000L, UploadRules.backoffMs(1))
        assertEquals(240_000L, UploadRules.backoffMs(3))
        assertEquals(6 * 3_600_000L, UploadRules.backoffMs(40))
    }
}
