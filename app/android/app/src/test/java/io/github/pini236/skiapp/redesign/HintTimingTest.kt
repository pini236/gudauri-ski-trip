package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Test

/** The hint ring follows the clock: 9 s is 9 s, whatever the animator scale. Cases: tools/fixtures/hint-timing.json. */
class HintTimingTest {
    @Test fun ringDrainsWithTheClock() {
        val fix = RuleFixture.load("hint-timing")
        for (c in fix.getJSONArray("cases").objs())
            assertEquals("$c", c.getDouble("expect").toFloat(), HintTiming.left(c.getLong("elapsed_ms"), c.getInt("total_ms")), fix.getDouble("tol").toFloat())
    }
}
