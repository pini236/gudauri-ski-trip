package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Geo
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SmallMapFitTest {
    private val w = 340f
    private val h = 104f
    private fun pt(lat: Double, lon: Double) = Geo.x(lon) to Geo.y(lat)

    private fun allInside(pts: List<Pair<Float, Float>>): SmallMapFit.Crop {
        val c = SmallMapFit.fit(pts, w, h)
        for ((x, y) in pts) {
            val (dx, dy) = SmallMapFit.dp(c, x, y, w, h)
            assertTrue("x $dx outside", dx >= SmallMapFit.EDGE - 0.01f && dx <= w - SmallMapFit.EDGE + 0.01f)
            assertTrue("y $dy outside the band (label below ${h - SmallMapFit.LABEL})", dy >= SmallMapFit.EDGE - 0.01f && dy <= h - SmallMapFit.LABEL + 0.01f)
        }
        return c
    }

    @Test fun villageOnly() {
        // New Gudauri and the village: below the old fixed band (lat 42.4778 to 42.5024)
        val c = allInside(listOf(pt(42.4621, 44.4851), pt(42.4709, 44.4874), pt(42.4672, 44.4840), pt(42.4645, 44.4890)))
        assertTrue(c.mPerDp < SmallMapFit.FIXED_H / h)
    }

    @Test fun kobiOnly() {
        allInside(listOf(pt(42.5112, 44.4928), pt(42.5317, 44.4932), pt(42.5567, 44.4975), pt(42.5440, 44.4950)))
    }

    @Test fun villageAndKudebi() {
        allInside(listOf(pt(42.4621, 44.4851), pt(42.4970, 44.5075), pt(42.4712, 44.4922), pt(42.4815, 44.4981)))
    }

    @Test fun onePersonNotOverZoomed() {
        val c = allInside(listOf(pt(42.4711, 44.4922)))
        assertEquals(SmallMapFit.MIN_H / h, c.mPerDp, 1e-3f)
        val two = allInside(listOf(pt(42.4711, 44.4922), pt(42.4718, 44.4930)))
        assertEquals(SmallMapFit.MIN_H / h, two.mPerDp, 1e-3f)
    }

    @Test fun keptInsideTheAreaWhenItFits() {
        // one person at the Pirveli bottom: the crop does not run south of the ski area (the point still inside the band)
        val c = allInside(listOf(pt(42.4620, 44.4851)))
        assertTrue(c.cy + h / 2f * c.mPerDp <= Geo.y(SmallMapFit.AREA_S) + 0.5f)
    }

    @Test fun emptyAndFarAwayGiveTheFixedCrop() {
        val f = SmallMapFit.fixed(h)
        assertEquals(f, SmallMapFit.fit(emptyList(), w, h))
        // someone in Tbilisi is left out of the fit
        assertEquals(f, SmallMapFit.fit(listOf(pt(41.7151, 44.8271)), w, h))
        assertEquals(6500f / h, f.mPerDp, 1e-4f)
    }
}
