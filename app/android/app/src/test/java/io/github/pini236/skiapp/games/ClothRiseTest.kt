package io.github.pini236.skiapp.games

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The cloth rise holds the same numbers as the iPhone's (GudiDomain `ClothRise`): exact ends, top leads, picture and shadow. */
class ClothRiseTest {
    private val tile = ClothRise.Box(200f, 900f, 160f, 150f)
    private val screen = ClothRise.Box(0f, 0f, 1080f, 2400f)

    @Test fun bothEndsAreExact() {
        assertEquals(tile, ClothRise.box(tile, screen, 0f))
        assertEquals(screen, ClothRise.box(tile, screen, 1f))
        assertEquals(tile, ClothRise.box(tile, screen, Float.NaN))
    }

    @Test fun theTopEdgeLeadsTheBottom() {
        val m = ClothRise.box(tile, screen, .5f)
        val topDone = (tile.y - m.y) / tile.y
        val bottomDone = (m.y + m.h - tile.y - tile.h) / (screen.h - tile.y - tile.h)
        assertTrue(topDone > .5f && bottomDone < .5f)
    }

    @Test fun pictureRadiusAndShadow() {
        assertEquals(1f, ClothRise.picture(0f), 1e-6f); assertEquals(0f, ClothRise.picture(.45f), 1e-6f)
        assertEquals(20f, ClothRise.radius(0f), 1e-6f); assertEquals(0f, ClothRise.radius(1f), 1e-6f)
        assertEquals(0f, ClothRise.shadow(0f), 1e-6f); assertEquals(1f, ClothRise.shadow(.5f), 1e-6f); assertEquals(0f, ClothRise.shadow(1f), 1e-6f)
    }
}
