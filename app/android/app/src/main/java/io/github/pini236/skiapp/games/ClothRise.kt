package io.github.pini236.skiapp.games

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * The cloth that rises from a tile of the games page to the whole screen when Yaniv or אליאס opens (board `PL1`), and goes back
 * down the same way. Plain numbers so a test holds them, the same as the iPhone's `ClothRise`: [t] is 0 on the tile and 1 on the
 * screen; the app runs it over [UP_MS] with an ease-out, and back over [DOWN_MS].
 */
object ClothRise {
    const val UP_MS = 320
    const val DOWN_MS = 280
    /** The tile's corner (dp); the screen's own corners cut the cloth at the end. */
    const val TILE_RADIUS = 20f

    data class Box(val x: Float, val y: Float, val w: Float, val h: Float)

    private fun unit(t: Float) = if (t.isFinite()) min(1f, max(0f, t)) else 0f

    /** The cloth's rectangle on the way: the top edge leads and the bottom edge follows, the sides go evenly; exact at both ends. */
    fun box(a: Box, b: Box, raw: Float): Box {
        val t = unit(raw)
        val top = 1f - (1f - t).pow(1.6f); val bottom = t.pow(1.25f)
        val x0 = a.x + (b.x - a.x) * t
        val x1 = a.x + a.w + (b.x + b.w - a.x - a.w) * t
        val y0 = a.y + (b.y - a.y) * top
        val y1 = a.y + a.h + (b.y + b.h - a.y - a.h) * bottom
        return Box(x0, y0, max(0f, x1 - x0), max(0f, y1 - y0))
    }

    fun radius(t: Float) = TILE_RADIUS * (1f - unit(t))

    /** How much of the tile's picture still shows on the cloth: all of it on the tile, gone by 45 percent of the way. */
    fun picture(t: Float) = max(0f, 1f - unit(t) / .45f)

    /** The shadow under the lifted cloth: none flat on the page and none covering the screen, deepest half way. */
    fun shadow(t: Float): Float { val u = unit(t); return 4f * u * (1f - u) }
}
