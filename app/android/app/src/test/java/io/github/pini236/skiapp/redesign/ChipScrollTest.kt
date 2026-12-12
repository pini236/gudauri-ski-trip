package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ChipScrollTest {
    // a phone: viewport 400, five chips of 100 with gaps, content 560
    @Test fun hebrewFirstChipAtTheRightEdgeIsInViewAtScrollZero() {
        // the first chip (easy) sits at the right end: left = 460, width = 100
        assertNull(ChipScroll.target(0, 400, 560, 460, 100, rtl = true, margin = 12))
    }

    @Test fun hebrewLastChipScrollsTowardTheLeftEnd() {
        // the last chip (sun) sits at the left end: left = 0
        assertEquals(172, ChipScroll.target(0, 400, 560, 0, 100, rtl = true, margin = 12))
    }

    @Test fun hebrewChipScrolledAwayComesBack() {
        // scrolled to the end (160); the first chip is out at the start side
        assertEquals(0, ChipScroll.target(160, 400, 560, 460, 100, rtl = true, margin = 12))
    }

    @Test fun leftToRightKeepsTheOldRule() {
        assertNull(ChipScroll.target(0, 400, 560, 0, 100, rtl = false, margin = 12))
        assertEquals(172, ChipScroll.target(0, 400, 560, 460, 100, rtl = false, margin = 12))
    }
}
