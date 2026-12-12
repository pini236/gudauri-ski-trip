package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PullRulesTest {
    private val d = 2.75f
    private val h = 800f

    @Test fun pastAThirdGoesDown() {
        assertEquals(PullRules.To.DOWN, PullRules.settle(h / 3f + 1f, 0f, h, d, canDown = true, canUp = true))
        assertEquals(PullRules.To.BACK, PullRules.settle(h / 3f - 1f, 0f, h, d, canDown = true, canUp = true))
    }

    @Test fun aFlickDownGoesDownFromALittle() {
        assertEquals(PullRules.To.DOWN, PullRules.settle(20f, 1000f * d, h, d, canDown = true, canUp = false))
        // a flick down that never moved the sheet down is not a close
        assertEquals(PullRules.To.BACK, PullRules.settle(-5f, 1000f * d, h, d, canDown = true, canUp = false))
    }

    @Test fun upOnlyWhenThereIsAnUp() {
        assertEquals(PullRules.To.UP, PullRules.settle(-41f * d, 0f, h, d, canDown = true, canUp = true))
        assertEquals(PullRules.To.UP, PullRules.settle(0f, -1000f * d, h, d, canDown = true, canUp = true))
        assertEquals(PullRules.To.BACK, PullRules.settle(-200f * d, -3000f * d, h, d, canDown = true, canUp = false))
    }

    @Test fun noDownWhenNothingGoesDown() {
        assertEquals(PullRules.To.BACK, PullRules.settle(h, 5000f, h, d, canDown = false, canUp = true))
    }

    @Test fun downFollowsTheFingerUpGivesALittle() {
        assertEquals(123f, PullRules.shown(123f, d, canUp = false))
        assertTrue(PullRules.shown(-1000f, d, canUp = true) >= -48f * d)
        assertTrue(PullRules.shown(-1000f, d, canUp = false) >= -16f * d)
        assertEquals(-30f, PullRules.shown(-90f, d, canUp = true))
    }
    @Test fun whoseIsThePull() {
        assertTrue(PullRules.takes(-30f, canUp = true, canDown = true, atTop = false))   // up on the low sheet: the sheet's
        assertFalse(PullRules.takes(-30f, canUp = false, canDown = true, atTop = true))  // up on the full one: the list's
        assertTrue(PullRules.takes(30f, canUp = false, canDown = true, atTop = true))    // down at the list's top
        assertFalse(PullRules.takes(30f, canUp = false, canDown = true, atTop = false))  // down in a scrolled list: the list's
        assertFalse(PullRules.takes(30f, canUp = true, canDown = false, atTop = true))
    }

    @Test fun axisIsDecidedOncePastTheSlop() {
        val slop = 8f
        assertEquals(PullRules.Axis.NONE, PullRules.axis(5f, -6f, slop))
        assertEquals(PullRules.Axis.VERTICAL, PullRules.axis(2f, -30f, slop))
        assertEquals(PullRules.Axis.HORIZONTAL, PullRules.axis(-40f, 6f, slop))
        // diagonals: 44 degrees from the horizontal is sideways, 46 is vertical
        assertEquals(PullRules.Axis.HORIZONTAL, PullRules.axis(100f, 96.6f, slop))
        assertEquals(PullRules.Axis.VERTICAL, PullRules.axis(100f, 103.6f, slop))
    }

    @Test fun aGestureThatStartsVerticalStaysVertical() {
        val slop = 8f
        val first = PullRules.axis(1f, 12f, slop)
        assertEquals(PullRules.Axis.VERTICAL, first)
        // the callers keep the first decision: later sideways drift is never re-read
        assertTrue(first != PullRules.Axis.NONE)
    }
}
