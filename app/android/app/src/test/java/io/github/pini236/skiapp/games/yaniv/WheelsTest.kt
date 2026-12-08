package io.github.pini236.skiapp.games.yaniv

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** The number wheels only display the engine's score: the geometry of the drum, and that every score reads back exactly. */
class WheelsTest {
    private fun read(value: Int): Int {
        val p = Wheels.positions(value.toFloat(), 3)
        var out = 0
        for (k in 2 downTo 0) out = out * 10 + Math.round(p[k]).mod(10)
        return out
    }

    @Test fun everyScoreAtRestReadsBackExactly() { for (v in 0..299) assertEquals(v, read(v)) }

    @Test fun theNextWheelMovesOnlyWhilePassingNineToZero() {
        assertEquals(0f, Wheels.positions(8.5f, 3)[1], 1e-4f)
        assertEquals(0f, Wheels.positions(9.0f, 3)[1], 1e-4f)
        assertEquals(0.5f, Wheels.positions(9.5f, 3)[1], 1e-4f)
        assertEquals(1f, Wheels.positions(10f, 3)[1], 1e-4f)
        assertEquals(1f, Wheels.positions(19f, 3)[1], 1e-4f)
        assertEquals(1.5f, Wheels.positions(19.5f, 3)[1], 1e-4f)
        // the hundreds wheel follows the tens wheel the same way
        assertEquals(0f, Wheels.positions(98f, 3)[2], 1e-4f)
        assertEquals(0.5f, Wheels.positions(99.5f, 3)[2], 1e-4f)
        assertEquals(1f, Wheels.positions(100f, 3)[2], 1e-4f)
    }

    @Test fun aNumeralAtTheCentreIsFullAndNeighboursAreSqueezed() {
        val n = Wheels.numerals(7f)
        val c = n.first { it.digit == 7 }
        assertEquals(0f, c.dy, 1e-5f); assertEquals(1f, c.sy, 1e-5f); assertEquals(1f, c.alpha, 1e-5f)
        val up = n.first { it.digit == 6 }; val down = n.first { it.digit == 8 }
        assertTrue(up.dy < 0 && down.dy > 0); assertTrue(up.sy < 1f && up.alpha < 1f)
        assertTrue(n.size in 3..4)
    }

    @Test fun oneWheelPerDigitAndNoLeadingZeros() {
        assertEquals(2, Wheels.count(0)); assertEquals(2, Wheels.count(47)); assertEquals(3, Wheels.count(133)); assertEquals(2, Wheels.count(99))
        assertEquals(3, Wheels.count(100))
        // 47: the tens wheel prints 4, its neighbours above (index 3) and below (5); the hundreds wheel of 47 (index 0) is blank
        val p = Wheels.positions(47f, 3)
        assertTrue(Wheels.numerals(p[1]).filter { Wheels.shown(1, it.index) }.any { it.digit == 4 && it.dy == 0f })
        assertTrue(Wheels.numerals(p[2]).none { Wheels.shown(2, it.index) && it.dy == 0f })
        // 7: the tens wheel is blank, the units wheel prints 7
        assertFalse(Wheels.numerals(Wheels.positions(7f, 2)[1]).any { Wheels.shown(1, it.index) && it.dy == 0f })
        // 105: the tens wheel prints a real 0 (index 10)
        assertTrue(Wheels.numerals(Wheels.positions(105f, 3)[1]).any { Wheels.shown(1, it.index) && it.digit == 0 && it.dy == 0f })
        assertTrue(Wheels.shown(0, 0))
    }

    @Test fun nobodyLeadsAtTheDealThenTheLowestTotalLeadsAndTiesShare() {
        assertTrue(Wheels.leaders(listOf(0, 0, 0), listOf(false, false, false)).isEmpty())
        assertEquals(setOf(2), Wheels.leaders(listOf(47, 133, 12, 168, 48), List(5) { false }))
        assertEquals(setOf(0, 2), Wheels.leaders(listOf(0, 9, 0), listOf(false, false, false)))
        assertEquals(setOf(1), Wheels.leaders(listOf(5, 9, 220), listOf(true, false, true)))
    }

    @Test fun placesRankLowFirstTiesShareAndOutSeatsLast() {
        assertEquals(listOf(2, 4, 1, 5, 3), Wheels.places(listOf(47, 133, 12, 168, 48), List(5) { false }))
        assertEquals(listOf(1, 1, 3), Wheels.places(listOf(10, 10, 30), List(3) { false }))
        assertEquals(listOf(3, 1, 2), Wheels.places(listOf(5, 90, 120), listOf(true, false, false)))
    }
}
