package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Geo

/**
 * The group box's small map crop (GL12, GL28), fitted to the members' own spread (17.12.2026, small map crop brief).
 * Pure: points in the site's projected metres (`data/Geo`, y grows to the south), the tile in dp. The circles may sit
 * only inside the band [EDGE, w - EDGE] x [EDGE, h - LABEL] (clear of the tile edge and the label row), so the crop is
 * the smallest that puts every point inside that band, never less than [MIN_H] metres tall (one or two people close
 * together are not over-zoomed), and kept inside the ski area when the points allow it. Points outside the ski area
 * (someone at home, at the airport) are left out of the fit. No point inside: today's fixed crop.
 */
internal object SmallMapFit {
    data class Crop(val cx: Float, val cy: Float, val mPerDp: Float)

    /** A circle's radius (the 24 dp avatar). */
    const val R = 12f
    /** Circle centres stay a radius plus 2 dp from the tile's top and sides. */
    const val EDGE = R + 2f
    /** The label pill's top above the tile's bottom (8 dp padding + 28 dp pill); circles and runs stay above it. */
    const val LABEL_TOP = 36f
    /** Circle centres stay a radius plus 2 dp above the pill's top. */
    const val LABEL = LABEL_TOP + R + 2f
    const val MIN_H = 1500f
    const val FIXED_H = 6500f
    const val FIXED_LAT = 42.4800
    const val FIXED_LON = 44.4930
    const val AREA_N = 42.557
    const val AREA_S = 42.455

    fun fixed(hDp: Float) = Crop(Geo.x(FIXED_LON), Geo.y(FIXED_LAT), FIXED_H / hDp)

    /** [pts] are (x, y) in site metres, mine included. */
    fun fit(pts: List<Pair<Float, Float>>, wDp: Float, hDp: Float, minH: Float = MIN_H,
            areaN: Double = AREA_N, areaS: Double = AREA_S): Crop {
        val top = Geo.y(areaN); val bot = Geo.y(areaS)
        val p = pts.filter { it.second in top..bot }
        if (p.isEmpty() || wDp <= 2 * EDGE || hDp <= EDGE + LABEL) return fixed(hDp)
        val x0 = p.minOf { it.first }; val x1 = p.maxOf { it.first }
        val y0 = p.minOf { it.second }; val y1 = p.maxOf { it.second }
        val bandW = wDp - 2 * EDGE; val bandH = hDp - EDGE - LABEL
        val m = maxOf((x1 - x0) / bandW, (y1 - y0) / bandH, minH / hDp)
        val cx = (x0 + x1) / 2f
        // the points' middle on the band's middle: (y - cy) / m + h / 2 = (EDGE + h - LABEL) / 2
        var cy = (y0 + y1) / 2f + (LABEL - EDGE) / 2f * m
        // inside the ski area when it fits, then the points win (each must stay inside the band)
        val half = hDp / 2f * m
        if (bot - top >= 2 * half) cy = cy.coerceIn(top + half, bot - half)
        val lo = y1 - (hDp / 2f - LABEL) * m; val hi = y0 + (hDp / 2f - EDGE) * m
        cy = cy.coerceIn(minOf(lo, hi), maxOf(lo, hi))
        return Crop(cx, cy, m)
    }

    /** Where a point in site metres falls on the tile, in dp. */
    fun dp(c: Crop, x: Float, y: Float, wDp: Float, hDp: Float) = ((x - c.cx) / c.mPerDp + wDp / 2f) to ((y - c.cy) / c.mPerDp + hDp / 2f)
}
