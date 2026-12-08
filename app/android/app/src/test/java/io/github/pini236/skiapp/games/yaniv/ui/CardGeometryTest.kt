package io.github.pini236.skiapp.games.yaniv.ui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The corner index keeps its breathing room (Pini, 8.12.2026, twice: "the corner number or letter is pushed against the frame").
 * Every corner mark of every card keeps at least [CardGeometry.MIN] card units (5 of 100: 3.4 dp on the 68 dp hand card) from the
 * card's left and top edges, the court or joker panel frame, and the nearest pip; and the left and top gaps are equal by design.
 */
class CardGeometryTest {
    private val codes = "A23456789TJQK".flatMap { r -> "SHDC".map { s -> "$r$s" } } + listOf("X1", "X2")

    @Test
    fun everyCornerKeepsItsMargin() {
        for (c in codes) {
            val m = CardGeometry.margins(c)
            assertTrue("$c: $m is under ${CardGeometry.MIN}", m.min >= CardGeometry.MIN)
        }
    }

    @Test
    fun leftAndTopAreTheSameRoom() {
        for (c in codes) {
            val m = CardGeometry.margins(c)
            assertEquals("$c left", CardGeometry.MARGIN, m.left, .01f)
            // round glyphs overshoot the cap line by up to 14 font units (0.3 card units): allowed, the minimum above still holds
            assertEquals("$c top", CardGeometry.MARGIN, m.top, .35f)
        }
    }

    @Test
    fun theCourtCornersStayOutOfThePanel() {
        // the panel frame is a straight edge beside the index: the gap is measured across, not on a diagonal
        for (r in "JQK") for (s in "SHDC") assertTrue("$r$s", CardGeometry.corner("$r$s").all { CardGeometry.PANEL_X - it.box[2] >= CardGeometry.MIN })
        assertTrue(CardGeometry.corner("X1").all { CardGeometry.PANEL_X - it.box[2] >= CardGeometry.MIN })
    }

    @Test
    fun everyFrontHasItsArt() {
        for (r in "JQK") for (s in "SHDC") assertTrue(CardArt.LAYERS.containsKey("$r$s"))
        assertTrue(CardArt.LAYERS.containsKey("X1") && CardArt.LAYERS.containsKey("X2"))
        for (k in "0123456789AKQJ") assertTrue(CardArt.GLYPHS.containsKey(k.toString()))
        for (k in "JOKER") assertTrue(CardArt.GLYPHS.containsKey("j$k"))
    }
}
