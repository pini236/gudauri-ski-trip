package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Lift

/**
 * A chosen lift on the mountain (L-3, decision 109; design/handoff/2026-12-13-selection-and-food-map/README.md, section 1;
 * the architect's row "Selection on the mountain and one food map"): the lift twin of a chosen run. Both stages draw it
 * with these numbers; the pure parts (which lift, its ends, which face of the picture shows it) live here for the tests.
 */
internal object StageLift {
    /** the chosen lift's look, in dp: halo 20 at about 30 percent accent, casing 9, the line 4.5 ink */
    const val HALO_DP = 20f
    const val HALO_A = .3f
    const val CASE_DP = 9f
    const val LINE_DP = 4.5f
    /** stations: the bottom a ring of radius 7, the top filled radius 8 (the ring's stroke is 2, as the flag's ring) */
    const val BOTTOM_R_DP = 7f
    const val TOP_R_DP = 8f
    const val RING_DP = 2f
    /**
     * Every other run and lift while a lift is chosen. The design says "the existing setQuiet level"; the screen has
     * several (0.25 to 0.4); 0.4 is the meeting point's, the one other single-place focus (a builder's choice, A1).
     */
    const val QUIET = .4f
    /** the colours (ARGB): ink, casing and the accent of the halo, by day and at night (section 1, ui/Tokens.kt's accent) */
    const val INK_DAY = 0xFF0E2233.toInt(); const val INK_NIGHT = 0xFFEAF1F8.toInt()
    const val CASE_DAY = 0xFFFFFFFF.toInt(); const val CASE_NIGHT = 0xFF0B1220.toInt()
    const val ACCENT_DAY = 0xFF1F5FC4.toInt(); const val ACCENT_NIGHT = 0xFFF4B942.toInt()

    /** a lift's id as the stage calls know it: the data id, or its name for a lift without one */
    fun idOf(l: Lift): String = l.id.ifEmpty { l.name }

    /** the index of the lift [id] in [lifts] (the order of the data, which the renderers' lift lines keep); -1 if none */
    fun index(lifts: List<Lift>, id: String?): Int = if (id == null) -1 else lifts.indexOfFirst { idOf(it) == id }

    /** the lift's line in projected metres, bottom first (x0, y0, x1, y1, ...); null without a line */
    fun bottomFirst(l: Lift, elev: (Float, Float) -> Float): FloatArray? {
        val n = l.pts.size / 2
        if (n < 2) return null
        val up = elev(l.pts[0], l.pts[1]) <= elev(l.pts[(n - 1) * 2], l.pts[(n - 1) * 2 + 1])
        if (up) return l.pts.copyOf()
        return FloatArray(n * 2) { i -> val j = n - 1 - i / 2; l.pts[j * 2 + i % 2] }
    }

    /** the box of a line (x0, y0, x1, y1 of the points), as the old ends overload took it */
    fun box(pts: FloatArray): FloatArray? {
        if (pts.size < 4) return null
        var x0 = Float.MAX_VALUE; var y0 = Float.MAX_VALUE; var x1 = -Float.MAX_VALUE; var y1 = -Float.MAX_VALUE
        for (i in 0 until pts.size / 2) { x0 = minOf(x0, pts[i * 2]); x1 = maxOf(x1, pts[i * 2]); y0 = minOf(y0, pts[i * 2 + 1]); y1 = maxOf(y1, pts[i * 2 + 1]) }
        return floatArrayOf(x0, y0, x1, y1)
    }

    /** What a stage does when asked to show a run or a lift (the [Stage.showRun] contract: "light and frame it, wherever it is"). */
    enum class Go { FRAME, TURN, LIVE }

    /**
     * The picture's choice: [needsLive] its face has no picture or marking for it (or shows less than half) -> the live
     * model takes it inside the move; its face is not the one on the screen -> turn, then frame; else frame here.
     */
    fun go(needsLive: Boolean, onFace: Boolean): Go = when {
        needsLive -> Go.LIVE
        !onFace -> Go.TURN
        else -> Go.FRAME
    }

    /** The face that shows more of a line: the share seen on each face (0 to 1); the front wins a tie within 0.02. */
    fun kobiFace(seenKobi: Float, seenFront: Float): Boolean = seenKobi - seenFront > .02f
}
