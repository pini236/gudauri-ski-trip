package io.github.pini236.skiapp.whatsnew

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.redesign.Gudi

/**
 * The ONE place for the look of "new this season" on the map (decision 110, the designer's spec of round 4, 14.12.2026):
 * the approximate run line, the approximate lift cable and the "new" mark. Nothing else in the code hard-codes these;
 * a change of the spec is an edit here only. Colours are ARGB longs (Compose `Color(Long)`), sizes in dp.
 *
 * Runs: a hollow line, the same path drawn three times (casing, difficulty colour, a thin core in the casing colour);
 * round caps, no dash, no fade, no glow, never slope colours, never beads or arrows.
 * Lifts: a hollow cable (wire and core), tower ticks on the picture only (none on the carpet), real stations.
 * Mark: a four-point star centred ON the line, no stem: a far disc, or a capsule with the word when selected.
 */
object WhatsNewStyle {
    // ---- runs (hollow line)
    /** the picture stage: casing, colour, core (measured runs there are 4.6 / 2.7) */
    const val RUN_PIC_CASING = 6.2f
    const val RUN_PIC_COLOUR = 4.8f
    const val RUN_PIC_CORE = 2.0f
    /** the live model: casing, colour, core (measured 3.6 / 2.2) */
    const val RUN_LIVE_CASING = 5.2f
    const val RUN_LIVE_COLOUR = 4.0f
    const val RUN_LIVE_CORE = 1.6f
    /** chosen (the shelf's middle card, the open card): casing, colour, core */
    const val RUN_SEL_CASING = 8.0f
    const val RUN_SEL_COLOUR = 6.4f
    const val RUN_SEL_CORE = 2.6f
    /** close up (the near view, [MARK_NEAR_ZOOM]) the chosen widths grow by this, on top of the stage's own line scale */
    const val RUN_SEL_NEAR = 1.35f

    const val BLUE_DAY = 0xFF1B6FDBL
    const val BLUE_NIGHT = 0xFF6CB4FFL
    const val CASING_DAY = 0xFFFFFFFFL
    const val CASING_NIGHT = 0xFF081020L
    /** casing alpha as the measured runs have it */
    const val CASING_A_PIC = .92f
    const val CASING_A_LIVE_DAY = .95f
    const val CASING_A_LIVE_NIGHT = .70f
    /** a route that is not lit while the shelf shows another lens */
    const val QUIET_A = .40f

    // ---- lifts (hollow cable)
    const val LIFT_PIC_WIRE = 2.8f
    const val LIFT_PIC_CORE = 1.1f
    const val LIFT_LIVE_WIRE = 3.0f
    const val LIFT_LIVE_CORE = 1.2f
    const val LIFT_LIVE_A = .85f
    /** tower ticks on the picture: width, height, the bar across, one every [TICK_EVERY] of the length (none on the carpet) */
    const val TICK_W = 1.15f
    const val TICK_H = 5f
    const val TICK_BAR = 3.2f
    const val TICK_EVERY = 1f / 6f
    /** stations: a rounded rectangle */
    const val STATION_W = 6.8f
    const val STATION_H = 5f
    const val STATION_R = 1.4f
    const val WIRE_DAY = 0xFF22303FL
    const val WIRE_NIGHT = 0xFFC9D5E2L
    const val CORE_DAY = 0xFFFFFFFFL
    const val CORE_NIGHT = 0xFF081020L

    // ---- the "new" mark
    const val ACCENT_DAY = 0xFF6B3FD4L
    const val ACCENT_NIGHT = 0xFFB79CFFL
    const val ON_ACCENT_DAY = 0xFFFFFFFFL
    const val ON_ACCENT_NIGHT = 0xFF0F1828L
    /** the far disc's 1 dp hairline (the sheets' `line`) */
    const val LINE_DAY = 0x240E2233L
    const val LINE_NIGHT = 0x2EEAF1F8L
    const val MARK_HAIRLINE = 1f
    /** far view: a casing-colour disc with an accent star */
    const val MARK_DISC = 16f
    const val MARK_STAR = 10f
    /** near view and selected: a capsule with the star and the word (app.wn_mark) */
    const val MARK_CAPSULE_H = 22f
    const val MARK_CAPSULE_R = 11f
    const val MARK_CAPSULE_TEXT_SP = 11.5f
    const val MARK_CAPSULE_RING = 2f
    /** the picture's pinch from which every mark is the capsule (Stage.zoomNow) */
    const val MARK_NEAR_ZOOM = 1.6f
    /** the live model: the capsule once the camera is closer than its opening (hero) framing, with a 5 % margin */
    const val MARK_NEAR_ZOOM_LIVE = 1.05f
    /** anchor: a station blocks a mark within this (centre to centre) */
    const val MARK_STATION = 14f
    /** every other blocker (peak names, the Kobi pill, flags, pins, tags, other marks) keeps this margin round its own box */
    const val MARK_MARGIN = 6f
    /** far view: marks closer than this become one (the first in shelf order stays) */
    const val MARK_MERGE = 44f
    /** the anchor's slide along the line: 5% steps, alternating, up to 25% from the middle */
    val MARK_SLIDES = floatArrayOf(.5f, .55f, .45f, .6f, .4f, .65f, .35f, .7f, .3f, .75f, .25f)

    // ---- the map tag of the chosen route (run-colour plate, the name and app.wn_approx under it)
    const val TAG_R = 9f
    const val TAG_NAME_SP = 12.5f
    const val TAG_SUB_SP = 10.5f

    // ---- the tour (round 5): the lamp's warm core and the snow stop's blue
    const val LAMP = 0xFFFFC56BL
    const val SNOW_BLUE = 0xFF2A8FD8L

    fun runColour(color: String?, night: Boolean): Long = when (color) {
        "green" -> 0xFF178A4AL; "red" -> 0xFFD8362CL; "black" -> if (night) 0xFFEAF1F8L else 0xFF14171BL
        else -> if (night) BLUE_NIGHT else BLUE_DAY
    }
    fun casing(night: Boolean) = if (night) CASING_NIGHT else CASING_DAY
    fun casingA(picture: Boolean, night: Boolean) = if (picture) CASING_A_PIC else if (night) CASING_A_LIVE_NIGHT else CASING_A_LIVE_DAY
    fun accent(night: Boolean) = if (night) ACCENT_NIGHT else ACCENT_DAY
    fun onAccent(night: Boolean) = if (night) ON_ACCENT_NIGHT else ON_ACCENT_DAY
    fun wire(night: Boolean) = if (night) WIRE_NIGHT else WIRE_DAY
    fun core(night: Boolean) = if (night) CORE_NIGHT else CORE_DAY
    fun line(night: Boolean) = if (night) LINE_NIGHT else LINE_DAY

    /** The four-point star of the mark, centre ([cx], [cy]), outer radius [r], written into [into] (reset first; no new Path). */
    fun star(into: Path, cx: Float, cy: Float, r: Float): Path {
        val i = r * .38f
        into.reset()
        into.moveTo(cx, cy - r); into.lineTo(cx + i, cy - i); into.lineTo(cx + r, cy); into.lineTo(cx + i, cy + i)
        into.lineTo(cx, cy + r); into.lineTo(cx - i, cy + i); into.lineTo(cx - r, cy); into.lineTo(cx - i, cy - i); into.close()
        return into
    }
}

// ------------------------------------------------------------------------- the mark's one look (map, shelf, card, chrome)

/** The star glyph alone (the shelf chip, the menu and pre-season tiles, the capsule). */
@Composable
fun WnStar(color: Color, size: Dp, modifier: Modifier = Modifier) {
    val p = remember { Path() }
    Canvas(modifier.size(size)) { drawPath(WhatsNewStyle.star(p, this.size.width / 2, this.size.height / 2, this.size.width / 2), color) }
}

/** The far mark: a casing-colour disc ([WhatsNewStyle.MARK_DISC]) with the accent star and the 1 dp hairline. */
@Composable
fun WnMarkDisc(night: Boolean, modifier: Modifier = Modifier) {
    val p = remember { Path() }
    Canvas(modifier.size(WhatsNewStyle.MARK_DISC.dp)) {
        val r = this.size.width / 2
        drawCircle(Color(WhatsNewStyle.casing(night)), r)
        val hw = WhatsNewStyle.MARK_HAIRLINE.dp.toPx()
        drawCircle(Color(WhatsNewStyle.line(night)), r - hw / 2, style = Stroke(hw))
        drawPath(WhatsNewStyle.star(p, r, r, (WhatsNewStyle.MARK_STAR / 2).dp.toPx()), Color(WhatsNewStyle.accent(night)))
    }
}

/**
 * The capsule: 22 high, radius 11, accent fill, the star and the word (app.wn_mark) in `onacc`; on the map [ring] adds the
 * 2 dp casing ring, in a sheet or card it is left out (the paper is its own edge).
 */
@Composable
fun WnMarkCapsule(night: Boolean, modifier: Modifier = Modifier, ring: Boolean = true) {
    val shape = RoundedCornerShape(WhatsNewStyle.MARK_CAPSULE_R.dp)
    val on = Color(WhatsNewStyle.onAccent(night))
    Row(modifier.height(WhatsNewStyle.MARK_CAPSULE_H.dp)
        .let { if (ring) it.border(WhatsNewStyle.MARK_CAPSULE_RING.dp, Color(WhatsNewStyle.casing(night)), shape) else it }
        .clip(shape).background(Color(WhatsNewStyle.accent(night))).padding(horizontal = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        WnStar(on, WhatsNewStyle.MARK_STAR.dp)
        Text(stringResource(R.string.app_wn_mark), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = WhatsNewStyle.MARK_CAPSULE_TEXT_SP.sp, color = on, maxLines = 1)
    }
}
