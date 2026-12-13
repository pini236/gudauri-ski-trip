package io.github.pini236.skiapp.redesign

import kotlin.math.atan2
import kotlin.math.roundToInt

/**
 * The one placement rule of the map labels (L-2, L-3, decision 109, architect condition 2): the chosen lift's name flag,
 * the run's name pill on the shelf and the edge chip after a hand pan. A line-for-line port of tools/maplabels/rules.js,
 * proven on tools/fixtures/map-flags.json (MapLabelsTest). Pure: one unit throughout (the app passes dp, so the rule's
 * constants 16, 12 and 10 are the design's dp); origin top left.
 */
internal object MapLabels {
    const val SIDE = 16f
    const val SHEET_GAP = 12f
    const val STEM = 10f
    /** a flag whose pill top would be above this (under the back button or the top pill) flips below its anchor */
    const val TOP_LIMIT = 100f
    /** the edge chip's row under the top pill */
    const val CHIP_TOP = 108f
    /** the edge chip shows when less than this share of the line is on screen */
    const val CHIP_SHARE = .2f

    class Flag(val side: String, val anchored: String, val ax: Float, val ay: Float, val x: Float, val y: Float,
               /** the stem: x, y1, y2; null when the pill was lifted over the anchor */
               val stem: FloatArray?, val slid: Boolean, val lifted: Boolean)

    /**
     * The flag of [w] x [h] for the anchor ([ax], [ay]: the top station, or the run's top), or null for no flag. [line]: the
     * line on screen (x0, y0, x1, y1, ...), used when the anchor is under the sheet; [aboveInModel] false flips it below.
     */
    fun flag(screenW: Float, topLimit: Float, sheetTop: Float, w: Float, h: Float, ax: Float, ay: Float,
             line: FloatArray? = null, aboveInModel: Boolean = true): Flag? {
        var x0 = ax; var y0 = ay; var anchored = "station"
        if (y0 >= sheetTop) {
            // the station is under the sheet: the highest visible point of the line
            var bi = -1
            val l = line ?: FloatArray(0)
            for (i in 0 until l.size / 2) {
                val px = l[i * 2]; val py = l[i * 2 + 1]
                if (py >= 0f && py < sheetTop && px >= 0f && px <= screenW && (bi < 0 || py < l[bi * 2 + 1])) bi = i
            }
            if (bi < 0) return null
            x0 = l[bi * 2]; y0 = l[bi * 2 + 1]; anchored = "line"
        }
        var side = "above"; var top = y0 - STEM - h
        if (top < topLimit || !aboveInModel) { side = "below"; top = y0 + STEM }
        val maxTop = sheetTop - SHEET_GAP - h
        var lifted = false
        if (top > maxTop) { top = maxTop; lifted = true }
        var left = x0 - w / 2f
        val maxL = screenW - SIDE - w
        val slid = left < SIDE || left > maxL
        left = if (maxL < SIDE) SIDE else left.coerceIn(SIDE, maxL)
        val sx = x0.coerceIn(left + h / 2f, maxOf(left + h / 2f, left + w - h / 2f))
        val y1 = if (side == "above") top + h else y0
        val y2 = if (side == "above") y0 else top
        return Flag(side, anchored, x0, y0, left, top, if (y2 > y1) floatArrayOf(sx, y1, y2) else null, slid, lifted)
    }

    class Chip(val edge: String, val x: Float, val y: Float, val arrowDeg: Int, val clamped: Boolean)

    /**
     * The edge chip of [w] x [h], or null: shows only when less than [CHIP_SHARE] of the run's line is on screen
     * ([onScreen] 0..1) and its middle ([tx], [ty], may be off screen) is outside the free area ([chipTop]..[sheetTop]).
     */
    fun chip(screenW: Float, chipTop: Float, sheetTop: Float, w: Float, h: Float, onScreen: Float, tx: Float, ty: Float): Chip? {
        val outside = tx < 0f || tx > screenW || ty < chipTop || ty > sheetTop
        if (!(onScreen < CHIP_SHARE) || !outside) return null
        val edge = if (ty < chipTop) "top" else if (ty > sheetTop) "bottom" else if (tx < 0f) "left" else "right"
        val lowest = sheetTop - SHEET_GAP - h
        val x: Float; val y: Float; val clamped: Boolean
        if (edge == "top" || edge == "bottom") {
            y = if (edge == "top") chipTop else lowest
            val raw = tx - w / 2f; x = raw.coerceIn(SIDE, maxOf(SIDE, screenW - SIDE - w)); clamped = x != raw
        } else {
            x = if (edge == "left") SIDE else screenW - SIDE - w
            val raw = ty - h / 2f; y = raw.coerceIn(chipTop, maxOf(chipTop, lowest)); clamped = y != raw
        }
        val deg = Math.toDegrees(atan2((ty - (y + h / 2f)).toDouble(), (tx - (x + w / 2f)).toDouble()))
        return Chip(edge, x, y, jsRound(deg), clamped)
    }

    /**
     * The share of a line on screen, by vertices (x0, y0, ...; null for a point the stage does not see): the vertices inside
     * the free area (0..[screenW], [top]..[bottom]) over all of them. 0 for an empty line.
     */
    fun onScreenShare(pts: Array<FloatArray?>, screenW: Float, top: Float, bottom: Float): Float {
        if (pts.isEmpty()) return 0f
        var n = 0
        for (p in pts) if (p != null && p[0] in 0f..screenW && p[1] in top..bottom) n++
        return n.toFloat() / pts.size
    }

    /** the middle vertex of the points seen (the chip's target); null when none is seen */
    fun middle(pts: Array<FloatArray?>): FloatArray? = pts.filterNotNull().let { s -> if (s.isEmpty()) null else s[s.size / 2] }

    /** Math.round of JavaScript (halves go up), so the arrow matches the fixture */
    private fun jsRound(v: Double): Int = kotlin.math.floor(v + .5).roundToInt()
}

/** The timings of the labels (design README sections 1 and 2, round 2), in ms. */
internal object LabelTiming {
    /** the lift's line, quiet and flag leave together */
    const val LIFT_FADE = 200
    /** the shelf's pill moves from card to card */
    const val PILL_CROSSFADE = 120
    /** the edge chip's tap flies back */
    const val CHIP_FLIGHT = 450
    /** "צד Kobi" beside the compass, then it folds to the circle */
    const val KOBI_LABEL = 3500L
    /** reduced motion: no fade (1 ms, as the screen's other reduced tweens) */
    fun fade(ms: Int, reduced: Boolean) = if (reduced) 1 else ms
}
