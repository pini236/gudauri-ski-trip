package io.github.pini236.skiapp.live

import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * No-go 6 (M-15): no location, coordinates or group ids in PostHog, Sentry, logs or breadcrumbs. A grep over the live
 * location code: every telemetry, Sentry, Log or Qa.log call in it carries none of the point's fields or a group id.
 */
class LiveNoLeakTest {
    private val src = File("src/main/java/io/github/pini236/skiapp")
    private val files = listOf("live/LiveShare.kt", "live/LiveApi.kt", "live/LiveAndroid.kt", "live/LiveRules.kt", "live/PeopleMarks.kt", "redesign/LiveGroupMap.kt")

    @Test fun nothingAboutThePointGoesOut() {
        val bad = Regex("""(lat|lon|latE4|lonE4|accM|pos\b|groupId|gid|\.id\b|userId)""")
        for (f in files) {
            val text = File(src, f).readText()
            for ((n, line) in text.lines().withIndex()) {
                val calls = Regex("""(Telemetry\.\w+|Sentry\.\w+|Log\.[diwev]|Qa\.log|events)\(([^)]*)\)""").findAll(line)
                for (c in calls) assertTrue("$f:${n + 1} sends something about the point: ${c.value}", !bad.containsMatchIn(c.groupValues[2]))
            }
        }
    }

    @Test fun onlyTheTwoContractEvents() {
        val text = File(src, "live/LiveShare.kt").readText()
        val names = Regex("""events\("(\w+)"""").findAll(text).map { it.groupValues[1] }.toSet()
        assertTrue("events outside docs/GROWTH.md: $names", names == setOf("loc_share_start", "loc_share_stop"))
    }
}
