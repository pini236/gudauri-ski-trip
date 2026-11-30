package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Cases: tools/fixtures/day-title.json (the iPhone suite reads the same file). */
class DayTitleRulesTest {
    private val fix = RuleFixture.load("day-title")

    @Test fun theSharedCases() {
        assertEquals(fix.getInt("last_tier"), DayTitleRules.LAST_TIER)
        for (c in fix.getJSONArray("text").objs())
            assertEquals("$c", c.getString("expect"), DayTitleRules.text(c.getString("title"), c.str("date"), c.str("range"), c.getInt("tier")))
        for (c in fix.getJSONArray("next").objs())
            assertEquals("$c", c.getInt("expect"), DayTitleRules.next(c.getInt("tier"), c.getBoolean("overflow")))
    }

    @Test fun dateAlwaysWhole() {
        for (tier in 0..5) assertTrue(DayTitleRules.text("Your day", "30.11.2026", "09:10–14:20", tier).contains("30.11.2026"))
    }
}
