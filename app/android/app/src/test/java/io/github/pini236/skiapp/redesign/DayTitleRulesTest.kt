package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class DayTitleRulesTest {
    private val d = "30.11.2026"; private val r = "09:10–14:20"

    @Test fun fullThenDateThenDateOnly() {
        assertTrue(DayTitleRules.text("היום שלך", d, r, 0).contains(r))
        val t1 = DayTitleRules.text("היום שלך", d, r, 1)
        assertTrue(t1.contains(d) && !t1.contains(r) && t1.startsWith("היום שלך"))
        assertEquals("⁦$d⁩", DayTitleRules.text("Your day", d, r, 2))
    }

    @Test fun dateAlwaysWhole() {
        for (tier in 0..5) assertTrue(DayTitleRules.text("Your day", d, r, tier).contains(d))
    }

    @Test fun noDateKeepsTitle() = assertEquals("Your day", DayTitleRules.text("Your day", null, null, 0))

    @Test fun stepsStopAtLast() {
        assertEquals(1, DayTitleRules.next(0, true)); assertEquals(2, DayTitleRules.next(1, true))
        assertEquals(2, DayTitleRules.next(2, true)); assertEquals(0, DayTitleRules.next(0, false))
    }
}
