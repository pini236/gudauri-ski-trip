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

    @Test fun theZeroBeforeAShortNumberIsPale() {
        assertTrue(Wheels.pale(47f, 2)); assertFalse(Wheels.pale(47f, 1)); assertFalse(Wheels.pale(147f, 2)); assertFalse(Wheels.pale(0f, 0))
        assertTrue(Wheels.pale(0f, 1))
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
