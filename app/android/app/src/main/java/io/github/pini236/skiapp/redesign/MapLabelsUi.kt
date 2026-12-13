package io.github.pini236.skiapp.redesign

import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import kotlin.math.roundToInt
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.data.Runs
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.ui.Motion

/*
 * The map labels of the launch feedback build (L-2, L-3, decision 109; design/handoff/2026-12-13-selection-and-food-map,
 * sections 1 and 2): the chosen lift's name flag, the shelf's run name pill and the edge chip. All three are placed by
 * MapLabels (one rule, the shared fixture) from points the stage projects on every frame, in dp.
 */

/** points of a line, at most [max] of them evenly spaced (the first and the last kept): the per-frame projection stays small */
private fun thin(pts: FloatArray, max: Int): FloatArray {
    val n = pts.size / 2
    if (n <= max) return pts
    return FloatArray(max * 2) { i -> val j = ((i / 2) * (n - 1).toFloat() / (max - 1)).toInt(); pts[j * 2 + i % 2] }
}

/** project [pts] (metres) to screen dp; null for a point the stage does not see */
private fun project(view: Stage, pts: FloatArray, d: Float): Array<FloatArray?> =
    Array(pts.size / 2) { i -> view.toScreen(pts[i * 2], pts[i * 2 + 1])?.let { floatArrayOf(it[0] / d, it[1] / d) } }

private fun seen(p: Array<FloatArray?>): FloatArray {
    val s = p.filterNotNull(); return FloatArray(s.size * 2) { i -> s[i / 2][i % 2] }
}

/**
 * The chosen lift on the mountain (section 1): its two stations ([LiftStations], A1) and its name flag over the top
 * station. [id] null lets it go: stations and flag fade together in 200 ms (reduced motion: at once), as the stage's line
 * and quiet go with the sheet. A new lift is announced to the screen reader ("נבחר: {name}"). [sheetTopPx] where the
 * lift's sheet starts (null: the design's 54 percent).
 */
@Composable
internal fun ChosenLift(view: Stage, scene: MapScene, id: String?, night: Boolean, sheetTopPx: Float?) {
    val ctx = LocalContext.current
    val reduced = remember { Motion.reduced(ctx) }
    var shown by remember { mutableStateOf(id) }
    val a = remember { Animatable(if (id != null) 1f else 0f) }
    val lift = id?.let { i -> scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, i)) }
    val said = lift?.let { stringResource(R.string.app_map_lift_selected_a11y, it.name) }
    val host = LocalView.current
    LaunchedEffect(id) {
        if (id != null) { shown = id; a.snapTo(1f); said?.let { host.announceForAccessibility(it) }; Qa.log("redesign lift flag $id") }
        else if (shown != null) { a.animateTo(0f, tween(LabelTiming.fade(LabelTiming.LIFT_FADE, reduced))); shown = null }
    }
    val s = shown ?: return
    Box(Modifier.fillMaxSize().graphicsLayer { alpha = a.value }) {
        LiftStations(view, scene, s, night)
        LiftFlag(view, scene, s, night, sheetTopPx)
    }
}

/** The name flag (section 1): pill 32, radius 16, ink fill, the casing's colour for the text and a 2 dp ring, the lift kind's icon, a 10 dp stem. */
@Composable
private fun LiftFlag(view: Stage, scene: MapScene, id: String, night: Boolean, sheetTopPx: Float?) {
    val lift = scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, id)) ?: return
    val line = remember(id) { StageLift.bottomFirst(lift, scene.terrain::elev)?.let { thin(it, 32) } } ?: return
    val density = LocalDensity.current; val d = density.density
    val conf = LocalConfiguration.current
    val wDp = conf.screenWidthDp.toFloat(); val hDp = conf.screenHeightDp.toFloat()
    val sheetDp = sheetTopPx?.takeIf { it > 0f }?.let { it / d } ?: (hDp * .54f)
    val measurer = rememberTextMeasurer()
    val style = TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, textDirection = TextDirection.Ltr)
    // the pill's width before it is drawn (padding 12 + icon 16 + gap 6 + the name + padding 14), so it is placed in its first frame
    val pillW = remember(lift.name, density) { 12f + 16f + 6f + measurer.measure(lift.name, style).size.width / d + 14f }
    fun place(): MapLabels.Flag? {
        val p = project(view, line, d)
        val top = p.last()
        // a top station the stage does not see counts as under the sheet: the highest visible point of the line takes it
        return MapLabels.flag(wDp, MapLabels.TOP_LIMIT, sheetDp, pillW, 32f, top?.get(0) ?: 0f, top?.get(1) ?: sheetDp, seen(p))
    }
    // whether it shows and its stem's side come from the frame loop; where it is, from the pose of the frame it is drawn in
    // (L-6: read in placement and draw, like the picture; the loop's value is a frame late)
    val tick = remember(id) { androidx.compose.runtime.mutableIntStateOf(0) }
    var at by remember(id, sheetDp) { mutableStateOf(place()) }
    LaunchedEffect(id, sheetDp) {
        while (true) {
            withFrameNanos { }; at = place(); tick.intValue++
            // the flag's box for the "new" marks' rule
            at?.let { g -> WnBlockers.set(WnBlockers.LIFT_FLAG, g.x * d, g.y * d, (g.x + pillW) * d, (g.y + 32f) * d) } ?: WnBlockers.clear(WnBlockers.LIFT_FLAG)
        }
    }
    androidx.compose.runtime.DisposableEffect(id) { onDispose { WnBlockers.clear(WnBlockers.LIFT_FLAG) } }
    val f = at ?: return
    fun now(): MapLabels.Flag { tick.intValue; return place() ?: f }
    val ink = Color(if (night) StageLift.INK_NIGHT else StageLift.INK_DAY)
    val cs = Color(if (night) StageLift.CASE_NIGHT else StageLift.CASE_DAY)
    if (f.stem != null) {
        Canvas(Modifier.fillMaxSize()) {
            val st = now().stem ?: return@Canvas
            val x = st[0] * d
            drawLine(cs, Offset(x, st[1] * d), Offset(x, st[2] * d), 4.dp.toPx(), StrokeCap.Round)
            drawLine(ink, Offset(x, st[1] * d), Offset(x, st[2] * d), 2.dp.toPx(), StrokeCap.Round)
        }
    }
    val shape = RoundedCornerShape(16.dp)
    Row(Modifier.atScreen { now().let { g -> IntOffset((g.x * d).roundToInt(), (g.y * d).roundToInt()) } }.height(32.dp).width(pillW.dp)
        .clearAndSetSemantics { }.shadow(6.dp, shape, clip = false).clip(shape).background(ink).border(2.dp, cs, shape)
        .padding(start = 12.dp, end = 14.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Canvas(Modifier.size(16.dp)) { if (lift.kind == "gondola") gondola(cs) else chair(cs) }
        Text(lift.name, style = style, color = cs, maxLines = 1, softWrap = false)
    }
}

/** a cabin hanging from the cable */
private fun DrawScope.gondola(c: Color) {
    val w = size.width; val h = size.height; val sw = 1.6.dp.toPx()
    drawLine(c, Offset(0f, h * .14f), Offset(w, h * .02f), sw, StrokeCap.Round)
    drawLine(c, Offset(w * .5f, h * .08f), Offset(w * .5f, h * .3f), sw, StrokeCap.Round)
    drawRoundRect(c, Offset(w * .18f, h * .3f), androidx.compose.ui.geometry.Size(w * .64f, h * .62f), androidx.compose.ui.geometry.CornerRadius(w * .12f))
}

/** a chair hanging from the cable */
private fun DrawScope.chair(c: Color) {
    val w = size.width; val h = size.height; val sw = 1.6.dp.toPx()
    drawLine(c, Offset(0f, h * .14f), Offset(w, h * .02f), sw, StrokeCap.Round)
    drawPath(Path().apply { moveTo(w * .5f, h * .08f); lineTo(w * .5f, h * .62f); lineTo(w * .86f, h * .62f); moveTo(w * .3f, h * .36f); lineTo(w * .3f, h * .62f) },
        c, style = Stroke(sw, cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawLine(c, Offset(w * .3f, h * .62f), Offset(w * .3f, h * .86f), sw * 1.2f, StrokeCap.Round)
    drawLine(c, Offset(w * .3f, h * .86f), Offset(w * .72f, h * .86f), sw * 1.2f, StrokeCap.Round)
}

/** the run's top (the end of its longest line that stands higher) and that line, top first, in metres */
private fun runLine(scene: MapScene, key: String): FloatArray? {
    val l = scene.runs.pistes.firstOrNull { it.key == key }?.lines?.maxByOrNull { it.size } ?: return null
    val n = l.size / 2; if (n < 2) return null
    val first = scene.terrain.elev(l[0], l[1]); val last = scene.terrain.elev(l[(n - 1) * 2], l[(n - 1) * 2 + 1])
    return if (first >= last) l else FloatArray(n * 2) { i -> val j = n - 1 - i / 2; l[j * 2 + i % 2] }
}

/**
 * The shelf's run name pill (section 2): the middle card's run named on the mountain, placed by the flag rule over the
 * run's top in the same frame as the run lights, and crossfading 120 ms from card to card (also while dragging; the
 * camera waits for the settle). The look is the existing run tag's: 22 high, a dot of the run's colour, 11.5 bold.
 */
@Composable
internal fun ShelfRunPill(view: Stage, scene: MapScene, run: ShelfRun?, night: Boolean, sheetTopDp: Float) {
    val ctx = LocalContext.current
    val reduced = remember { Motion.reduced(ctx) }
    Crossfade(run, animationSpec = tween(LabelTiming.fade(LabelTiming.PILL_CROSSFADE, reduced)), label = "shelfPill") { r ->
        if (r != null) RunFlag(view, scene, r.key, r.title, r.color, night, sheetTopDp)
    }
}

@Composable
private fun RunFlag(view: Stage, scene: MapScene, key: String, title: String, color: String, night: Boolean, sheetTopDp: Float) {
    val line = remember(key) { runLine(scene, key)?.let { thin(it, 32) } } ?: return
    val k = remember(night) { SheetInk(night) }
    val density = LocalDensity.current; val d = density.density
    val wDp = LocalConfiguration.current.screenWidthDp.toFloat()
    val measurer = rememberTextMeasurer()
    val style = TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.5.sp, textDirection = TextDirection.Ltr)
    // padding 8 + dot 8 + gap 5 + the name + padding 8
    val pillW = remember(title, density) { 8f + 8f + 5f + measurer.measure(title, style).size.width / d + 8f + 2f }
    fun place(): MapLabels.Flag? {
        val p = project(view, line, d)
        val top = p.first()
        return MapLabels.flag(wDp, MapLabels.TOP_LIMIT, sheetTopDp, pillW, 22f, top?.get(0) ?: 0f, top?.get(1) ?: sheetTopDp, seen(p))
    }
    var at by remember(key, sheetTopDp) { mutableStateOf(place()) }
    LaunchedEffect(key, sheetTopDp) {
        while (true) {
            withFrameNanos { }; at = place()
            // the name tag's box for the "new" marks' rule (none while it hides under the top pill)
            at?.takeIf { it.y >= TOP_GUARD_DP - 22 }?.let { g -> WnBlockers.set(WnBlockers.RUN_FLAG, g.x * d, g.y * d, (g.x + pillW) * d, (g.y + 22f) * d) } ?: WnBlockers.clear(WnBlockers.RUN_FLAG)
        }
    }
    androidx.compose.runtime.DisposableEffect(key) { onDispose { WnBlockers.clear(WnBlockers.RUN_FLAG) } }
    val f = at ?: return
    // never over the pill at the top (the review of 24.11)
    if (f.y < TOP_GUARD_DP - 22) return
    f.stem?.let { st -> Canvas(Modifier.fillMaxSize()) { drawLine(k.ink, Offset(st[0] * d, st[1] * d), Offset(st[0] * d, st[2] * d), 1.5.dp.toPx(), StrokeCap.Round) } }
    val shape = RoundedCornerShape(11.dp)
    Row(Modifier.atScreen { IntOffset((f.x * d).toInt(), (f.y * d).toInt()) }.height(22.dp).width(pillW.dp)
        .clip(shape).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, shape).padding(horizontal = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
        Box(Modifier.size(8.dp).clip(CircleShape).background(plate(color)))
        Text(title, style = style, color = k.ink, maxLines = 1, softWrap = false)
    }
}

/**
 * The edge chip (section 2, "hand pan"): while the shelf stays on [run] and less than 20 percent of its line is on
 * screen, a glass pill 44 high at the screen's edge toward the run, an arrow to it, its name and a 2 dp ring of its
 * colour; a tap flies back ([onBack], which calls showRun again). Silent until [quietUntil] (ms, the flight of a settle
 * or of the chip itself), and never for a run of the other face (the compass or the "צד Kobi" tag goes back there).
 */
@Composable
internal fun EdgeChip(view: Stage, scene: MapScene, run: ShelfRun?, night: Boolean, sheetTopDp: Float, quietUntil: Long, onBack: (ShelfRun) -> Unit) {
    val r = run ?: return
    val piste = remember(r.key) { scene.runs.pistes.firstOrNull { it.key == r.key } } ?: return
    val line = remember(r.key) { piste.lines.maxByOrNull { it.size }?.let { thin(it, 48) } } ?: return
    val kobi = piste.lat > Runs.KOBI_LAT
    val density = LocalDensity.current; val d = density.density
    val wDp = LocalConfiguration.current.screenWidthDp.toFloat()
    val measurer = rememberTextMeasurer()
    val style = TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, textDirection = TextDirection.Ltr)
    // padding 14 + arrow 16 + gap 8 + the name + padding 16
    val chipW = remember(r.title, density) { 14f + 16f + 8f + measurer.measure(r.title, style).size.width / d + 16f }
    var at by remember(r.key) { mutableStateOf<MapLabels.Chip?>(null) }
    LaunchedEffect(r.key, sheetTopDp, quietUntil) {
        while (true) {
            withFrameNanos { }
            val n = if (System.currentTimeMillis() < quietUntil || kobi != view.onKobiSide()) null else {
                val p = project(view, line, d)
                val t = MapLabels.middle(p)
                if (t == null) null
                else MapLabels.chip(wDp, MapLabels.CHIP_TOP, sheetTopDp, chipW, 44f, MapLabels.onScreenShare(p, wDp, MapLabels.CHIP_TOP, sheetTopDp), t[0], t[1])
            }
            if ((n == null) != (at == null)) Qa.log("redesign shelf edge chip ${if (n != null) "shown ${n.edge}" else "gone"} ${r.key}")
            at = n
        }
    }
    val c = at ?: return
    val g = remember(night) { Glass(night) }
    val back = stringResource(R.string.app_map_back_to_a11y, r.title)
    val shape = RoundedCornerShape(22.dp)
    val tap = { onBack(r) }
    Row(Modifier.atScreen { IntOffset((c.x * d).toInt(), (c.y * d).toInt()) }.height(44.dp).width(chipW.dp)
        .clearAndSetSemantics { contentDescription = back; role = Role.Button; onClick { tap(); true } }
        .shadow(8.dp, shape, clip = false).clip(shape).background(g.bg).border(2.dp, plate(r.color), shape)
        .clickable(onClick = tap).padding(start = 14.dp, end = 16.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Canvas(Modifier.size(16.dp).rotate(c.arrowDeg.toFloat())) { arrow(g.ink) }
        Text(r.title, style = style, color = g.ink, maxLines = 1, softWrap = false)
    }
}

/** an arrow pointing right (0 degrees); the chip turns it toward the run */
private fun DrawScope.arrow(c: Color) {
    val w = size.width; val h = size.height; val sw = 2.dp.toPx()
    drawPath(Path().apply { moveTo(w * .12f, h * .5f); lineTo(w * .88f, h * .5f); moveTo(w * .56f, h * .2f); lineTo(w * .88f, h * .5f); lineTo(w * .56f, h * .8f) },
        c, style = Stroke(sw, cap = StrokeCap.Round, join = StrokeJoin.Round))
}
