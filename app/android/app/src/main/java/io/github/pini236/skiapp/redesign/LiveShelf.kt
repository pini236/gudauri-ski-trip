package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.ui.layout.positionInParent
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.RunFacts
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.whatsnew.WnRules
import io.github.pini236.skiapp.whatsnew.WnTour
import io.github.pini236.skiapp.whatsnew.WnTourRules
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import androidx.compose.ui.layout.onSizeChanged
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/** The shelf's runs from the data: the named runs, their numbers as the run's sheet has them (RunFacts). */
internal object ShelfData {
    fun runs(scene: MapScene): List<ShelfRun> = scene.runs.pistes.filter { it.named }.map { p ->
        val f = RunFacts.of(scene.terrain, p)
        val back = p.toLifts.firstOrNull()
        ShelfRun(p.key, p.title, p.color, p.kind, p.len, f?.drop ?: 0, f?.let { RunFacts.deg(it.maxG) } ?: 0,
            p.fromLifts.firstOrNull(), back, back?.let { b -> scene.runs.lifts.firstOrNull { it.name == b }?.dur }, f?.top ?: 0)
    }

    /** Each named run with all its fromLifts (K06 gathers the runs of a station's lifts). */
    fun withLifts(scene: MapScene): List<Pair<ShelfRun, List<String>>> {
        val by = runs(scene).associateBy { it.key }
        return scene.runs.pistes.filter { it.named }.mapNotNull { p -> by[p.key]?.let { it to p.fromLifts } }
    }

    /** The height of each lift's bottom station, from the height model (the order of "by lift", from the village up). */
    fun bottoms(scene: MapScene): Map<String, Float> = scene.runs.lifts.mapNotNull { l ->
        LiveLifts.ends(l, scene.terrain::elev)?.let { e -> l.name to scene.terrain.elev(e[0], e[1]) }
    }.groupBy({ it.first }, { it.second }).mapValues { (_, v) -> v.min() }

    /** A run's line turned so its start is up and its end down, in a box of [w] by [h] with a margin of [m]. */
    fun shape(scene: MapScene, key: String, w: Float, h: Float, m: Float): List<FloatArray> {
        val p = scene.runs.pistes.firstOrNull { it.key == key } ?: return emptyList()
        val lines = scene.topDown(p).map { l -> FloatArray(l.size / 3 * 2) { i -> l[(i / 2) * 3 + (i % 2) * 2] } }
        if (lines.isEmpty()) return emptyList()
        val a = lines.first(); val z = lines.last()
        val dx = z[z.size - 2] - a[0]; val dy = z[z.size - 1] - a[1]
        // turn the start-to-end direction to point down the box
        val ang = (Math.PI / 2 - atan2(dy.toDouble(), dx.toDouble())).toFloat()
        val c = cos(ang); val s = sin(ang)
        val turned = lines.map { l -> FloatArray(l.size) { i -> val x = l[i - i % 2]; val y = l[i - i % 2 + 1]; if (i % 2 == 0) x * c - y * s else x * s + y * c } }
        var x0 = Float.MAX_VALUE; var y0 = Float.MAX_VALUE; var x1 = -Float.MAX_VALUE; var y1 = -Float.MAX_VALUE
        for (l in turned) for (i in 0 until l.size / 2) { x0 = minOf(x0, l[i * 2]); x1 = maxOf(x1, l[i * 2]); y0 = minOf(y0, l[i * 2 + 1]); y1 = maxOf(y1, l[i * 2 + 1]) }
        val k = minOf((w - 2 * m) / (x1 - x0).coerceAtLeast(1f), (h - 2 * m) / (y1 - y0).coerceAtLeast(1f))
        val ox = (w - (x1 - x0) * k) / 2f; val oy = (h - (y1 - y0) * k) / 2f
        return turned.map { l -> FloatArray(l.size) { i -> if (i % 2 == 0) ox + (l[i] - x0) * k else oy + (l[i] - y0) * k } }
    }
}

/** The run chosen from the shelf last, since the app opened (the card the shelf opens on next time). */
internal object ShelfMemory { @Volatile var last: String? = null }

internal object ShelfPrefs {
    private fun p(c: android.content.Context) = c.getSharedPreferences("redesign", android.content.Context.MODE_PRIVATE)
    fun sort(c: android.content.Context) = ShelfSort.initial(p(c).getString("shelf_sort", null))
    fun setSort(c: android.content.Context, s: ShelfSort) = p(c).edit().putString("shelf_sort", s.id).apply()
}

@Composable
private fun colourWord(c: String) = stringResource(when (c) {
    "green" -> R.string.common_color_green; "blue" -> R.string.common_color_blue; "red" -> R.string.common_color_red; else -> R.string.common_color_black })

@Composable
private fun levelWord(c: String) = stringResource(when (c) {
    "red" -> R.string.map_difficulty_intermediate; "black" -> R.string.map_difficulty_hard; else -> R.string.map_difficulty_easy })

/** "Red · intermediate"; a beginner area "green · beginner area"; a ski way only "ski way" (section 2). */
@Composable
internal fun shelfKind(r: ShelfRun): String = when (r.kind) {
    "ski-way" -> stringResource(R.string.map_legend_way)
    "beginner-area" -> colourWord(r.color) + " · " + stringResource(R.string.app_shelf_beginner)
    else -> colourWord(r.color) + " · " + levelWord(r.color)
}

@Composable
internal fun shelfBack(r: ShelfRun): String = when {
    r.back == null -> stringResource(R.string.app_shelf_back_none)
    r.backMin != null -> stringResource(R.string.app_shelf_back, r.back, r.backMin)
    else -> stringResource(R.string.app_shelf_back_nomin, r.back)
}

/**
 * The bottom bar (design/enamel, boards home and home-night): petrol under the wire, 64 high, 12 from the sides; at the start the menu, at
 * the end the runs with their count, and in the middle, standing over the bar, the record pin. [runsHidden]: the opening's
 * surface is drawn in the runs cell's place.
 */
@Composable
internal fun BoxScope.Dock(night: Boolean, haptics: Haptics, onVillage: (() -> Unit)?, onFind: () -> Unit, onRecord: (() -> Unit)?,
                           runs: RunsFace, flight: RunsFlight, runsHidden: Boolean, pending: Int = 0) {
    val k = remember { SheetInk(true) }
    // on a tablet 420 wide at the start side, the map's buttons above it (part 8)
    val tab = isTabletUi()
    val shape = RoundedCornerShape(22.dp)
    Box((if (tab) Modifier.align(Alignment.BottomStart).width(TabletUi.DOCK.dp) else Modifier.align(Alignment.BottomCenter).fillMaxWidth())
        .navigationBarsPadding().padding(start = 12.dp, end = 12.dp, bottom = 14.dp), contentAlignment = Alignment.BottomCenter) {
        Row(Modifier.fillMaxWidth().height(64.dp).shadow(12.dp, shape, clip = false).enamel(Enamel.PETROL, shape), verticalAlignment = Alignment.CenterVertically) {
            if (onVillage != null) {
                // push (PU11, PU12): the requests waiting for me, on the menu's icon; the button says it in words
                val menu = if (pending > 0) androidx.compose.ui.res.pluralStringResource(R.plurals.app_push_dot_a11y, pending, pending.toString()) else stringResource(R.string.app_dock_menu)
                Row(Modifier.weight(1f).fillMaxHeight().hintTarget("village").semantics { contentDescription = menu; role = Role.Button
                        if (pending > 0) liveRegion = androidx.compose.ui.semantics.LiveRegionMode.Polite }
                    .clickable { haptics.tick(.3f); onVillage() }.padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp, Alignment.CenterHorizontally)) {
                    Box {
                        Canvas(Modifier.size(22.dp)) { // the mosaic: four cells of unequal width
                            val st = Stroke(2.dp.toPx(), join = StrokeJoin.Round); val g = 2.6.dp.toPx(); val a = size.width; val r = androidx.compose.ui.geometry.CornerRadius(1.6.dp.toPx())
                            val w1 = a * .5f; val w2 = a - w1 - g - 2 * st.width / 2; val h1 = a * .5f; val o = st.width / 2
                            fun cell(x: Float, y: Float, w: Float, h: Float) = drawRoundRect(Color.White, Offset(x, y), androidx.compose.ui.geometry.Size(w, h), r, style = st)
                            cell(o, o, w1 - o, h1 - o); cell(w1 + g + o, o, w2 - o, h1 - o); cell(o, h1 + g + o, w2 - o, w2 - o); cell(w2 + g + o, h1 + g + o, w1 - o, w2 - o)
                        }
                        if (pending > 0) Box(Modifier.align(Alignment.TopEnd).offset(x = 11.dp, y = (-11).dp)) {
                            LaunchedEffect(pending) { io.github.pini236.skiapp.qa.Qa.log("push dot $pending") }
                            PushCount(pending, k, ring = Enamel.PETROL)
                        }
                    }
                    FitText(stringResource(R.string.app_dock_menu), 19f, 13f, Color.White, Modifier.weight(1f, fill = false))
                }
            }
            if (onRecord != null) androidx.compose.foundation.layout.Spacer(Modifier.width(92.dp))
            else Box(Modifier.width(2.dp).fillMaxHeight().background(Enamel.WIRE))
            RunsButton(runs, runsHidden, flight, Modifier.weight(1f)) { haptics.tick(.3f); onFind() }
        }
        if (onRecord != null) RecordButton(k, haptics, onRecord)
    }
}

/**
 * The record pin (design/enamel): pomegranate enamel under the wire, standing over the bar, a white dome in its middle.
 * While recording the dome is a square, the rim breathes, and the time (from the first reading of the location) is a tag
 * over it. A touch opens the sheet, or the live screen while recording; it never stops the recording by itself.
 */
@Composable
private fun RecordButton(k: SheetInk, haptics: Haptics, onRecord: () -> Unit) {
    val recording = io.github.pini236.skiapp.dayrec.DayRec.recording
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(recording) { while (recording) { now = System.currentTimeMillis(); kotlinx.coroutines.delay(1000) } }
    val first = io.github.pini236.skiapp.dayrec.DayRec.since
    val time = if (recording && first > 0L) io.github.pini236.skiapp.dayrec.ui.LiveNumbers.elapsed(SearchRules.sinceFix(now, first)) else null
    val label = if (recording) stringResource(R.string.app_sr_rec_live, time ?: "0:00") else stringResource(R.string.app_rec_sign)
    val hold = rememberNameHold()
    val reduced = io.github.pini236.skiapp.ui.Motion.reduced(androidx.compose.ui.platform.LocalContext.current)
    val square by androidx.compose.animation.core.animateFloatAsState(if (recording) 1f else 0f, if (reduced) tween(0) else tween(200), label = "rec-square")
    val breath = remember { androidx.compose.animation.core.Animatable(0f) }
    LaunchedEffect(recording, reduced) {
        if (!recording || reduced) breath.snapTo(0f)
        else while (true) { breath.animateTo(1f, tween(1300)); breath.animateTo(0f, tween(1300)) }
    }
    Box(contentAlignment = Alignment.BottomCenter) {
        if (time != null) Box(Modifier.padding(bottom = 98.dp).shadow(4.dp, Enamel.TAG, clip = false).enamel(Enamel.RECORD, Enamel.TAG).padding(horizontal = 12.dp, vertical = 5.dp).clearAndSetSemantics { }) {
            Text("\u2066$time\u2069", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Color.White, maxLines = 1, style = androidx.compose.ui.text.TextStyle(fontFeatureSettings = "tnum"))
        }
        Box(Modifier.offset(y = 8.dp).size(96.dp), contentAlignment = Alignment.Center) {
            Canvas(Modifier.size(96.dp)) {
                drawCircle(Color(0x4007272D), 47.dp.toPx(), center + Offset(0f, 4.dp.toPx()))
                drawCircle(Enamel.WIRE, 48.dp.toPx())
                drawCircle(Enamel.PETROL, 46.dp.toPx())
                if (breath.value > 0f) drawCircle(Enamel.SAFFRON.copy(alpha = breath.value), 43.5.dp.toPx(), style = Stroke(4.dp.toPx()))
            }
            Box(Modifier.size(82.dp).hintTarget("rec").enamel(Enamel.RECORD, CircleShape, 4.dp)
                .semantics { contentDescription = label; role = Role.Button }.nameHold(hold, k) { haptics.tick(.4f); onRecord() }, contentAlignment = Alignment.Center) {
                NamePill(hold, stringResource(R.string.app_rec_sign), k, above = true)
                Canvas(Modifier.size(34.dp)) {
                    // the dome (28) turns into the square (22, corners 5)
                    val side = (28f + (22f - 28f) * square).dp.toPx(); val r = (14f + (5f - 14f) * square).dp.toPx()
                    val o = Offset(center.x - side / 2, center.y - side / 2); val z = androidx.compose.ui.geometry.Size(side, side); val c = androidx.compose.ui.geometry.CornerRadius(r)
                    drawRoundRect(androidx.compose.ui.graphics.Brush.radialGradient(listOf(Color.White, Color(0xFFDFE8E7)), Offset(center.x - side * .15f, center.y - side * .2f), side * .8f), o, z, c)
                    drawRoundRect(Enamel.WIRE, o, z, c, style = Stroke(2.5.dp.toPx()))
                }
            }
        }
    }
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.house(c: Color) {
    val w = size.width; val h = size.height; val st = Stroke(1.7.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
    drawPath(Path().apply { moveTo(w * .12f, h * .48f); lineTo(w * .5f, h * .14f); lineTo(w * .88f, h * .48f) }, c, style = st)
    drawPath(Path().apply { moveTo(w * .24f, h * .4f); lineTo(w * .24f, h * .86f); lineTo(w * .76f, h * .86f); lineTo(w * .76f, h * .4f) }, c, style = st)
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.glass(c: Color) {
    val w = size.width; val st = Stroke(1.8.dp.toPx(), cap = StrokeCap.Round)
    drawCircle(c, w * .3f, Offset(w * .42f, w * .42f), style = st)
    drawLine(c, Offset(w * .64f, w * .64f), Offset(w * .9f, w * .9f), st.width, StrokeCap.Round)
}

/** A chip (section 1): 36 high (44 to touch), radius 18; on: ink behind, the background's colour in bold. */
@Composable
internal fun Chip(text: String, on: Boolean, k: SheetInk, enabled: Boolean = true, a11y: String? = null, onClick: () -> Unit) {
    val shape = RoundedCornerShape(12.dp)
    Box(Modifier.heightIn(min = 44.dp).alpha(if (enabled) 1f else .45f).semantics { role = Role.Tab; selected = on; a11y?.let { contentDescription = it } }
        .clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Box(Modifier.height(38.dp).let { if (on) it.enamel(Enamel.PETROL, shape) else it.clip(shape).background(k.plate).border(2.dp, k.line, shape) }.padding(horizontal = 13.dp), contentAlignment = Alignment.Center) {
            Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.5.sp, color = if (on) Color.White else k.ink, maxLines = 1)
        }
    }
}

/** What the mountain shows for the shelf's chip and middle card (the shelf reports it, the mountain paints it). */
internal data class ShelfMode(val sort: ShelfSort, val lit: Set<String>, val lifts: Set<String>, val lens: LensKind?, val ranks: List<String>)

/**
 * K07, the shelf, version 2 (design/handoff/2026-11-27-redesign-shelf-layers, "Version 2"): the strip panel (chip name, group,
 * position, one tick per run), six chips that each order the cards and paint the mountain, and the cards in one row, the middle
 * one lit on the mountain. [runOpen] null when there is no fresh lift report; [snowCm] null when there is no forecast; [openHint]
 * the line a tap on the dim "open" chip shows; [onMode] what to paint; [onPanel] the strip panel's rectangle (the runs button lands there).
 */
@Composable
internal fun BoxScope.Shelf(scene: MapScene, view: Stage, runs: List<ShelfRun>, night: Boolean, haptics: Haptics, open: (List<Pair<String, ShelfGroup>>) -> Int,
                            closed: (String) -> Boolean, onCenter: (ShelfRun) -> Unit, onPick: (String) -> Unit, onClose: () -> Unit,
                            onPanel: (androidx.compose.ui.geometry.Rect) -> Unit = {},
                            onSettle: (ShelfRun) -> Unit = {},
                            runOpen: ((String) -> Boolean?)? = null, snowCm: ((ShelfRun) -> Double?)? = null, openHint: String = "",
                            onMode: (ShelfMode) -> Unit = {},
                            wn: io.github.pini236.skiapp.whatsnew.WhatsNew.Data? = null, wnLens: io.github.pini236.skiapp.whatsnew.WnLens? = null,
                            wnFirst: Boolean = false, onWnLens: (io.github.pini236.skiapp.whatsnew.WnLens?) -> Unit = {}) {
    val context = LocalContext.current
    val k = remember(night) { SheetInk(night) }
    var chosenSort by remember { mutableStateOf(ShelfPrefs.sort(context)) }
    val sun = remember(night, view.lightTime / 600_000) { view.sunShares() }
    // "new this season" (WN3 to WN7): a lens replaces the chip's order with its own cards (WN items keyed "wn:<id>", or pistes)
    val wnLang = LocalConfiguration.current.locales[0].language.let { if (it == "iw") "he" else it }
    val wnKeys = remember(wn, wnLens, runs) { if (wn == null || wnLens == null) null else WnRules.lensKeys(wn, wnLens, runs.map { it.key }.toSet()) }
    val byKey = remember(runs, wn, wnLang) {
        runs.associateBy { it.key } + (wn?.items.orEmpty().associate { i ->
            WnRules.key(i.id) to ShelfRun(WnRules.key(i.id), i.title(wnLang), i.routes.firstNotNullOfOrNull { wn?.route(it)?.color } ?: "blue", "wn", 0, 0, 0, null, null, null)
        }) + (if (wn == null) emptyMap() else mapOf(WnRules.key(WnTourRules.COVER) to ShelfRun(WnRules.key(WnTourRules.COVER), "", "blue", "wn", 0, 0, 0, null, null, null)))
    }
    val tourOn = wn != null && wnLens == io.github.pini236.skiapp.whatsnew.WnLens.NEW
    val tourStops = remember(wn) { wn?.let { WnTourRules.stops(it) }.orEmpty() }
    val snowOf = remember(snowCm, runs) { snowCm?.let { f -> runs.associate { it.key to f(it) } } }
    val snowAny = snowOf != null && snowOf.values.any { (it ?: 0.0) >= 1.0 }
    // the sun down: "in the sun now" is off; no lift report: "open" is off; both fall back to by lift (the empty answers never grey the mountain)
    val sort = when {
        chosenSort == ShelfSort.SUN && sun == null -> ShelfSort.EASY
        chosenSort == ShelfSort.OPEN && runOpen == null -> ShelfSort.EASY
        else -> chosenSort
    }
    val scope = androidx.compose.runtime.rememberCoroutineScope()
    var notice by remember { mutableStateOf<String?>(null) }
    val noSunText = stringResource(R.string.app_lens_no_sun)
    val bottoms = remember(scene) { ShelfData.bottoms(scene) }
    val groups = remember(sort, runs, sun, runOpen, snowOf, wnKeys) {
        wnKeys?.let { listOf(ShelfGroup(it)) } ?: Shelf.groups(sort, runs, bottoms::get, sun?.let { m -> { key: String -> m[key] ?: 0f } }, runOpen, snowOf?.let { m -> { key: String -> m[key] ?: 0.0 } }.takeIf { snowAny })
    }
    val flat = remember(groups) { Shelf.flat(groups) }
    val list = rememberLazyListState(initialFirstVisibleItemIndex = remember { open(flat) })
    var keep by remember { mutableStateOf<String?>(null) }
    // the opening's table (run button v4): the panel's first row fades 270 to 470 ms, the chips rise 14 from 140, the cards rise 46 from 160,
    // the middle one first and 45 ms apart; reduced motion: everything cross-fades in 150 ms and nothing moves
    val reduced = io.github.pini236.skiapp.ui.Motion.reduced(context)
    val enter = remember { androidx.compose.animation.core.Animatable(0f) }
    LaunchedEffect(Unit) { enter.animateTo(700f, tween(if (reduced) 150 else 700, easing = androidx.compose.animation.core.LinearEasing)) }
    val rise = { delay: Float, dur: Float -> if (reduced) enter.value / 700f else RunsFlight.OPEN.transform(((enter.value - delay) / dur).coerceIn(0f, 1f)) }
    val startMid = remember { list.firstVisibleItemIndex }
    // a new order keeps the middle card the same run (section 2)
    LaunchedEffect(flat) { keep?.let { list.scrollToItem(Shelf.keep(flat, it)) } }
    val mid by remember { derivedStateOf {
        val info = list.layoutInfo; val c = (info.viewportStartOffset + info.viewportEndOffset) / 2
        info.visibleItemsInfo.minByOrNull { kotlin.math.abs(it.offset + it.size / 2 - c) }?.index ?: list.firstVisibleItemIndex
    } }
    LaunchedEffect(flat) {
        snapshotFlow { mid }.collect { i ->
            val key = flat.getOrNull(i)?.first ?: return@collect
            keep = key; byKey[key]?.let { onCenter(it) }; haptics.tick(.2f); Qa.log("redesign shelf center $key")
        }
    }
    // the camera waits for the settle (L-2, section 2): [onCenter] follows the card nearest the middle while dragging (the
    // line and its pill), [onSettle] once the row rests on a card (the flight); never per drag frame
    val settleNow by androidx.compose.runtime.rememberUpdatedState(onSettle)
    var settled by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(flat) {
        snapshotFlow { if (list.isScrollInProgress) null else flat.getOrNull(mid)?.first }.collect { key ->
            if (key == null || key == settled) return@collect
            settled = key; byKey[key]?.let { settleNow(it) }; Qa.log("redesign shelf settle $key")
        }
    }
    // what the mountain paints: the chip's lens, or the middle card's group (by lift, by colour) or the six longest
    val group = flat.getOrNull(mid)?.second
    val lens = when (sort) { ShelfSort.SNOW -> if (snowAny) LensKind.SNOW else null; else -> sort.lens }
    LaunchedEffect(sort, group, flat, lens, wnKeys, if (wnKeys != null) mid else 0) {
        if (wnKeys != null) {
            // the tour's night and snow stops light their real runs (Soliko and Kikilo; New Goodaura only when the night
            // item's lit lines do not resolve: a lit line is glowed by the layer, never lit as a piste)
            val midItem = flat.getOrNull(mid)?.first?.takeIf { WnRules.isWn(it) }?.let { wn?.item(WnRules.itemId(it)) }
            val refs = midItem?.takeIf { it.kind == io.github.pini236.skiapp.whatsnew.WhatsNew.Kind.NIGHT || it.kind == io.github.pini236.skiapp.whatsnew.WhatsNew.Kind.SNOW }?.let { wn?.fxRefs(it) }.orEmpty()
            onMode(ShelfMode(sort, wnKeys.filterNot { WnRules.isWn(it) }.toSet() + refs, emptySet(), null, emptyList()))
        }
        else onMode(ShelfMode(sort, Shelf.lit(sort, group, flat), setOfNotNull(group?.lift), lens, Shelf.ranks(sort, flat)))
    }
    LaunchedEffect(Unit) { Qa.log("redesign shelf open ${sort.id} ${flat.size}") }
    LaunchedEffect(notice) { if (notice != null) { delay(2000); notice = null } }
    androidx.activity.compose.BackHandler { onClose() }
    // ---- the tour (D4 round 5): the cover's cascade, autoplay stop after stop, manual draw-in, stop on leaving
    val a11yOn = remember { (context.getSystemService(android.content.Context.ACCESSIBILITY_SERVICE) as? android.view.accessibility.AccessibilityManager)?.isTouchExplorationEnabled == true }
    val autoOk = WnTourRules.autoplay(reduced, a11yOn)
    var tourScroll by remember { mutableStateOf(false) }
    if (tourOn) {
        androidx.compose.runtime.DisposableEffect(Unit) {
            WnTour.reset()
            onDispose { WnTour.reset(); WnTour.unseenFrom = emptyList(); view.chooseLift(null); Qa.log("redesign wn tour stopped") }
        }
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        androidx.compose.runtime.DisposableEffect(life) {
            val o = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_STOP) { WnTour.reset(); scope.launch { list.scrollToItem(0) } } }
            life?.addObserver(o); onDispose { life?.removeObserver(o) }
        }
        LaunchedEffect(Unit) {
            // every entry (the lens chip, the menu and pre-season tiles, the discovery card) starts on the cover, centred;
            // a lens switched to while the shelf is open must not keep the run card it had in the middle
            if (list.firstVisibleItemIndex != 0 || list.firstVisibleItemScrollOffset != 0) list.scrollToItem(0)
            withFrameNanos { }
            Qa.log("redesign wn tour cover ${flat.getOrNull(mid)?.first} ${WnTour.phase.name.lowercase()} hidden ${tourStops.filter { autoOk && WnTourRules.hidden(tourStops, it, 0, false) }}")
            if (autoOk) {
                // the cover: the front's new lines draw in a cascade, 0.12 s apart, their stars after; every other stop
                // (Kobi 3) stays hidden until the tour reaches it (canvas "Cover (stop 0)", as on the iPhone)
                WnTour.unseenFrom = tourStops
                for (id in WnTourRules.COVER_LINES) { WnTour.drawOf(id).floatValue = 0f; WnTour.starOf(id).floatValue = 0f }
                for (id in WnTourRules.COVER_LINES) launch {
                    val d = WnTour.drawOf(id); val st = WnTour.starOf(id)
                    androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.LINE_MS, easing = WnEase.LINE)) { v, _ -> d.floatValue = v }
                    androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.STAR_MS, easing = WnEase.STAR)) { v, _ -> st.floatValue = v }
                }.also { delay(WnTourRules.CASCADE_MS) }
            }
            if (WnTour.autoStart) { WnTour.autoStart = false; if (autoOk) WnTour.play(0) }
        }
        // the tour asks for a card in the middle
        LaunchedEffect(WnTour.goSeq) {
            val i = WnTour.goTo
            if (i < 0 || i >= flat.size) return@LaunchedEffect
            tourScroll = true
            try { if (reduced) list.scrollToItem(i) else list.animateScrollToItem(i) } finally { tourScroll = false }
        }
        // a swipe on the shelf by hand pauses autoplay
        LaunchedEffect(Unit) { snapshotFlow { list.isScrollInProgress && !tourScroll }.collect { if (it) WnTour.pause("shelf") } }
        LaunchedEffect(mid) { WnTour.manual(mid) }
        // one stop's motion, from the camera's settle (Stage.whenSettled through WnFrame): line, count, star, hold, advance
        LaunchedEffect(WnTour.arrivedSeq) {
            val key = WnTour.arrivedKey ?: return@LaunchedEffect
            val i = flat.indexOfFirst { it.first == key }
            val id = WnRules.itemId(key)
            val item = wn?.item(id) ?: return@LaunchedEffect
            val isNight = item.kind == io.github.pini236.skiapp.whatsnew.WhatsNew.Kind.NIGHT
            // the night item's lit lines (architect 15.12.2026), null: its refs as before
            val litLines = if (isNight) WnLines.litLines(wn!!, item) else null
            val ngLift = if (isNight) scene.runs.lifts.firstOrNull { it.name == item.refs.firstOrNull() }?.id?.toString() else null
            try {
                // the emulator's measure of the camera on this card, a tour stop or one swiped to (debug builds only; C-1 by a number)
                if (Qa.enabled) context.resources.displayMetrics.let { dm ->
                    val tour = WnTour.playing
                    launch { qaWnPose(view, scene, wn!!, id, i, dm.widthPixels.toFloat(), dm.heightPixels.toFloat()) { WnTour.arrivedKey == key && (!tour || WnTour.stop == i) } }
                }
                if (WnTour.playing && WnTour.stop == i) {
                    if (isNight) launch { androidx.compose.animation.core.animate(WnTour.veil.floatValue, 1f, animationSpec = tween(WnTourRules.VEIL_MS)) { v, _ -> WnTour.veil.floatValue = v } }
                    // the lamps after the veil (the iPhone's 0.3 s lag, 0.5 s fade)
                    if (isNight) { WnTour.fxRefs = wn!!.fxRefs(item); WnTour.fxLit = litLines.orEmpty(); launch { delay(WnTourRules.VEIL_MS + 300L); androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(500)) { v, _ -> WnTour.lamps.floatValue = v } } }
                    if (ngLift != null) { delay(300); view.chooseLift(ngLift) }
                    if (item.kind == io.github.pini236.skiapp.whatsnew.WhatsNew.Kind.SNOW) {
                        WnTour.fxRefs = item.refs
                        launch { androidx.compose.animation.core.animate(0f, 600f, animationSpec = tween(600_000, easing = androidx.compose.animation.core.LinearEasing)) { v, _ -> WnTour.snowT.floatValue = v } }
                    }
                    val d = WnTour.drawOf(id); val st = WnTour.starOf(id)
                    d.floatValue = 0f; st.floatValue = 0f; WnTour.count.floatValue = 0f
                    launch { androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.COUNT_MS, easing = androidx.compose.animation.core.LinearEasing)) { v, _ -> WnTour.count.floatValue = v } }
                    androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.LINE_MS, easing = WnEase.LINE)) { v, _ -> d.floatValue = v }
                    haptics.tick(.3f)
                    androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.STAR_MS, easing = WnEase.STAR)) { v, _ -> st.floatValue = v }
                    Qa.log("redesign wn tour stop $i $id")
                    androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.HOLD_MS * WnTour.qaHold, easing = androidx.compose.animation.core.LinearEasing)) { v, _ -> WnTour.hold.floatValue = v }
                    if (WnTour.playing && WnTour.stop == i) WnTour.advance(tourStops.size)
                } else if (!WnTour.playing) {
                    // swiped to by hand: a lit line glows while its card rests (its piste is no longer lit, so nothing else shows it)
                    if (litLines != null) {
                        WnTour.fxRefs = emptyList(); WnTour.fxLit = litLines
                        if (reduced) WnTour.lamps.floatValue = 1f
                        else launch { androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(500)) { v, _ -> WnTour.lamps.floatValue = v } }
                    }
                    if (!reduced) {
                        val d = WnTour.drawOf(id); d.floatValue = 0f
                        androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(WnTourRules.MANUAL_LINE_MS, easing = WnEase.LINE)) { v, _ -> d.floatValue = v }
                    }
                    if (litLines != null) kotlinx.coroutines.awaitCancellation()
                }
            } finally {
                // leaving the stop: the line whole, the veil and the chosen lift gone
                WnTour.drawOf(id).floatValue = 1f; WnTour.starOf(id).floatValue = 1f
                if (isNight) { WnTour.veil.floatValue = 0f; view.chooseLift(null) }
                WnTour.snowT.floatValue = -1f; WnTour.lamps.floatValue = 0f; WnTour.fxLit = emptyList()
            }
        }
    }
    // the night lens (WN5): the night card in the middle glows its lit lines (architect 15.12.2026: glow and lamps in the
    // night lens are allowed); outside the tour, no stop motion runs, so the lamps follow the middle card
    if (!tourOn && wn != null && wnLens == io.github.pini236.skiapp.whatsnew.WnLens.NIGHT) {
        val midNight = flat.getOrNull(mid)?.first?.takeIf { WnRules.isWn(it) }?.let { wn.item(WnRules.itemId(it)) }
            ?.takeIf { it.kind == io.github.pini236.skiapp.whatsnew.WhatsNew.Kind.NIGHT }
        LaunchedEffect(midNight?.id) {
            val lit = midNight?.let { WnLines.litLines(wn, it) } ?: return@LaunchedEffect
            try {
                WnTour.fxRefs = emptyList(); WnTour.fxLit = lit
                if (reduced) WnTour.lamps.floatValue = 1f
                else androidx.compose.animation.core.animate(0f, 1f, animationSpec = tween(500)) { v, _ -> WnTour.lamps.floatValue = v }
                Qa.log("redesign wn night lens lit ${lit.size}")
                kotlinx.coroutines.awaitCancellation()
            } finally { WnTour.lamps.floatValue = 0f; WnTour.fxLit = emptyList() }
        }
    }
    // the emulator's switches (qa.redesign shelf:sort:<id>, shelf:next)
    LaunchedEffect(RedesignQa.seq) {
        val c = RedesignQa.cmd
        if (c.startsWith("shelf:sort:")) { chosenSort = ShelfSort.of(c.removePrefix("shelf:sort:")); Qa.log("redesign shelf sort ${chosenSort.id}") }
        if (c.startsWith("shelf:to:")) { // qa: bring the card of the run with this title to the middle
            val t = c.removePrefix("shelf:to:").replace('_', ' ')
            val i = flat.indexOfFirst { byKey[it.first]?.title == t }
            Qa.log("redesign shelf to $t $i"); if (i >= 0) list.animateScrollToItem(i)
        }
        if (c.startsWith("shelf:wn:")) { onWnLens(io.github.pini236.skiapp.whatsnew.WnLens.values().firstOrNull { it.name.equals(c.removePrefix("shelf:wn:"), true) }); Qa.log("redesign shelf wn ${c.removePrefix("shelf:wn:")}") }
        if (c == "shelf:next") list.animateScrollToItem((mid + 1).coerceAtMost(flat.size - 1))
        if (c == "wn:tour:play") { WnTour.qaHold = 1; WnTour.play(mid) }
        if (c == "wn:tour:play:qa") { WnTour.qaHold = 5; WnTour.play(mid) }
        if (c == "wn:tour:pause") WnTour.pause("qa")
    }
    val screenW = LocalConfiguration.current.screenWidthDp.dp
    val density = LocalDensity.current
    val tickSpecs = remember(sort, flat, sun, runOpen, snowOf) {
        ShelfAnswers.ticks(sort, flat, byKey, { key -> if (sun == null) null else (sun[key] ?: 0f) }, { key -> runOpen?.invoke(key) }, { key -> snowOf?.get(key) })
    }
    val runColour: (String) -> Color = { key -> byKey[key]?.let { plate(it.color) } ?: Color.Gray }
    val chipName = wnLens?.let { stringResource(wnLabel(it)) } ?: stringResource(sortLabel(sort))
    Column(Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(bottom = 12.dp)) {
        // the strip panel: the chip's name, the group or the count, the position, and the ticks
        val g = group
        val groupTitle: String? = when {
            // WN3, WN5: the new lens counts the announced items, the night lens its lit runs; the snow lens no count
            wnKeys != null && wn != null && wnLens == io.github.pini236.skiapp.whatsnew.WnLens.NEW -> pluralStringResource(R.plurals.app_wn_count, wn.announcedCount, wn.announcedCount.toString())
            g == null || wnKeys != null -> null
            g.lift != null -> pluralStringResource(R.plurals.app_shelf_group_lift, g.keys.size, g.lift, g.keys.size.toString())
            g.color != null -> pluralStringResource(R.plurals.app_shelf_group_color, g.keys.size, stringResource(when (g.color) {
                "green" -> R.string.app_shelf_colors_green; "blue" -> R.string.app_shelf_colors_blue; "red" -> R.string.app_shelf_colors_red; else -> R.string.app_shelf_colors_black }), g.keys.size.toString())
            g.sun == true -> stringResource(R.string.app_shelf_group_sun, g.keys.size.toString())
            g.sun == false -> stringResource(R.string.app_shelf_group_shade, g.keys.size.toString())
            g.open == true -> stringResource(R.string.status_lift_open) + " · " + g.keys.size
            g.open == false -> stringResource(R.string.app_lens_closed_leg) + " · " + g.keys.size
            sort == ShelfSort.LONG || sort == ShelfSort.SNOW -> null
            else -> pluralStringResource(R.plurals.app_shelf_group_rest, g.keys.size, g.keys.size.toString())
        }
        val pos = if (flat.isEmpty()) "" else stringResource(R.string.app_shelf_pos, (mid + 1).toString(), flat.size.toString())
        val noSnow = sort == ShelfSort.SNOW && !snowAny
        val panel: @Composable () -> Unit = {
        val shape = Enamel.STRIP
        // petrol under the wire, as everything over the mountain (design/enamel)
        val k = remember { SheetInk(true) }
        Column(Modifier.padding(horizontal = 12.dp).fillMaxWidth().onGloballyPositioned { onPanel(it.boundsInWindow()) }
            .graphicsLayer { alpha = rise(270f, 200f) }.shadow(10.dp, shape, clip = false).enamel(Enamel.PETROL, shape)
            .padding(start = 14.dp, end = 14.dp, top = 9.dp, bottom = 8.dp)) {
            if (tourOn) WnTourHead(tourStops, k, view.onKobiSide(), haptics) { WnTour.toggle(mid) } else {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                androidx.compose.animation.Crossfade(notice ?: (if (noSnow) stringResource(R.string.app_shelf_snow_none) else if (Shelf.groupTitleLeads(g)) (groupTitle ?: chipName) else chipName + (groupTitle?.let { " · $it" } ?: "")), animationSpec = tween(150), label = "strip-row") { t ->
                    Text(t, Modifier.fillMaxWidth(.78f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
                }
                androidx.compose.foundation.layout.Spacer(Modifier.weight(1f))
                Text(pos, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = k.ink2, maxLines = 1,
                    style = androidx.compose.ui.text.TextStyle(fontFeatureSettings = "tnum"))
            }
            androidx.compose.foundation.layout.Spacer(Modifier.height(4.dp))
            val name = flat.getOrNull(mid)?.first?.let { byKey[it]?.title } ?: ""
            RunStrip(tickSpecs, { key -> if (byKey[key]?.color == "black") Color.White else runColour(key) }, mid, k, stringResource(R.string.app_shelf_tick_a11y, name, (mid + 1).toString(), flat.size.toString())) { i, tap ->
                if (i != mid && i in flat.indices) { haptics.tick(.2f); scope.launch { if (tap) list.animateScrollToItem(i) else list.scrollToItem(i) } }
            }
            }
        }
        }
        // the tour leads with its own head; the runs' strip is the shelf's foot, under the cards
        if (tourOn) { panel(); androidx.compose.foundation.layout.Spacer(Modifier.height(8.dp)) }
        // the chips: the row scrolls and the lit chip is always fully in view
        val chipScroll = rememberScrollState()
        val rtl = androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
        val chipBox = remember { mutableMapOf<ShelfSort, Pair<Int, Int>>() }
        LaunchedEffect(sort) {
            chipBox[sort]?.let { (l, w) ->
                val view0 = with(density) { screenW.roundToPx() }
                ChipScroll.target(chipScroll.value, view0, chipScroll.maxValue + view0, l, w, rtl, 12)?.let { chipScroll.animateScrollTo(it) }
            }
        }
        if (!(tourOn && WnTour.playing)) Row(Modifier.fillMaxWidth().graphicsLayer { val r = rise(140f, 330f); alpha = r; if (!reduced) translationY = (1f - r) * 14.dp.toPx() }
            .horizontalScroll(chipScroll).padding(horizontal = 12.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            val wnChip: @Composable (io.github.pini236.skiapp.whatsnew.WnLens) -> Unit = { l ->
                val label = stringResource(wnLabel(l))
                WnShelfChip(label, wnLens == l, l == io.github.pini236.skiapp.whatsnew.WnLens.NEW, k, stringResource(R.string.app_shelf_sort_a11y, label)) {
                    haptics.tick(.3f); onWnLens(l); Qa.log("redesign shelf wn ${l.name.lowercase()}")
                }
            }
            if (wn != null && wnFirst) wnChip(io.github.pini236.skiapp.whatsnew.WnLens.NEW)
            for (s in ShelfSort.chips) {
                val label = stringResource(sortLabel(s))
                val enabled = when (s) { ShelfSort.SUN -> sun != null; ShelfSort.OPEN -> runOpen != null; else -> true }
                ShelfChip(s, label, sort == s && wnLens == null, enabled, k, stringResource(R.string.app_shelf_sort_a11y, label),
                    Modifier.onGloballyPositioned { c -> chipBox[s] = c.positionInParent().x.toInt() to c.size.width }) {
                    if (s == ShelfSort.SUN && sun == null) { notice = noSunText; Qa.log("redesign shelf no sun"); return@ShelfChip }
                    if (s == ShelfSort.OPEN && runOpen == null) { notice = openHint; Qa.log("redesign shelf no report"); return@ShelfChip }
                    haptics.tick(.3f); onWnLens(null); chosenSort = s; ShelfPrefs.setSort(context, s); Qa.log("redesign shelf sort ${s.id}")
                }
            }
            // night and snowmaking after "in the sun now"; "new this season" last once the season start is over
            if (wn != null) {
                wnChip(io.github.pini236.skiapp.whatsnew.WnLens.NIGHT); wnChip(io.github.pini236.skiapp.whatsnew.WnLens.SNOW)
                if (!wnFirst) wnChip(io.github.pini236.skiapp.whatsnew.WnLens.NEW)
            }
        }
        androidx.compose.foundation.layout.Spacer(Modifier.height(6.dp))
        // the first and the last card reach the middle whatever their width (a run's plate, or a wider "new" card)
        val sideOf = { key: String? -> ((screenW - (if (key != null && WnRules.isWn(key)) 232.dp else RUN_CARD)) / 2).coerceAtLeast(12.dp) }
        val rankOf = remember(flat) { flat.withIndex().associate { it.value.first to it.index + 1 } }
        LazyRow(Modifier.fillMaxWidth().pointerInput(Unit) { detectVerticalDragGestures { _, dy -> if (dy > 18f) onClose() } },
            state = list, contentPadding = PaddingValues(start = sideOf(flat.firstOrNull()?.first), end = sideOf(flat.lastOrNull()?.first)), horizontalArrangement = Arrangement.spacedBy(if (wnKeys != null) 12.dp else 0.dp), verticalAlignment = Alignment.Bottom,
            flingBehavior = rememberSnapFlingBehavior(list)) {
            itemsIndexed(flat, key = { _, it -> it.first }) { i, (key, _) ->
                val r = byKey[key] ?: return@itemsIndexed
                val cardMod = Modifier.graphicsLayer {
                    val e = rise(160f + 45f * minOf(kotlin.math.abs(i - startMid), 5), 390f)
                    alpha = e; if (!reduced) translationY = (1f - e) * 46.dp.toPx()
                }
                val click = { if (i == mid) { haptics.tick(.5f); onPick(key) } else scope.launch { list.animateScrollToItem(i) }; Unit }
                if (WnRules.isWn(key)) {
                    wn?.let { d -> val id = WnRules.itemId(key); val it = d.item(id)
                        // the cover's tap plays the tour (or replays it at the end)
                        if (id == WnTourRules.COVER) WnShelfCard(d, null, k, cardMod, end = WnTour.phase == WnTour.Phase.END) { haptics.tick(.4f); if (i == mid) WnTour.play(0) else scope.launch { list.animateScrollToItem(i) } }
                        else if (it != null) WnShelfCard(d, it, k, cardMod, current = i == mid, onClick = click) }
                    return@itemsIndexed
                }
                val ans = ShelfAnswers.answer(sort, r, rankOf[key] ?: 1, flat.size, sun?.get(key), runOpen?.invoke(key), snowOf?.get(key))
                // the middle card stands forward, the others a step back on the same foot
                val near by androidx.compose.animation.core.animateFloatAsState(if (i == mid) 1f else .82f, tween(if (reduced) 0 else 180), label = "card")
                ShelfCard(scene, r, k, closed(key), sort, ans, cardMod.graphicsLayer { scaleX = near; scaleY = near; transformOrigin = androidx.compose.ui.graphics.TransformOrigin(.5f, 1f) }, click)
            }
        }
        if (!tourOn) { androidx.compose.foundation.layout.Spacer(Modifier.height(8.dp)); panel() }
        // the sources, only while the sun or snow chip is on (one line under the cards)
        val source = if (wnKeys != null) null else when (sort) {
            ShelfSort.SUN -> stringResource(R.string.app_lens_sun_note)
            ShelfSort.SNOW -> if (snowAny) stringResource(R.string.app_lens_snow_note) + " Open-Meteo" else null
            else -> null
        }
        if (source != null) Text(source, Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2,
            style = androidx.compose.ui.text.TextStyle(shadow = androidx.compose.ui.graphics.Shadow(k.halo, Offset.Zero, 8f)))
    }
}

private fun wnLabel(l: io.github.pini236.skiapp.whatsnew.WnLens): Int = when (l) {
    io.github.pini236.skiapp.whatsnew.WnLens.NEW -> R.string.app_wn_title
    io.github.pini236.skiapp.whatsnew.WnLens.NIGHT -> R.string.app_wn_night
    io.github.pini236.skiapp.whatsnew.WnLens.SNOW -> R.string.app_wn_snow
}

private fun sortLabel(s: ShelfSort): Int = when (s) {
    ShelfSort.LIFT -> R.string.app_shelf_by_lift; ShelfSort.EASY -> R.string.app_shelf_by_diff; ShelfSort.LONG -> R.string.app_shelf_longest
    ShelfSort.SUN -> R.string.app_shelf_sun; ShelfSort.OPEN -> R.string.app_shelf_open; ShelfSort.SNOW -> R.string.app_wx_snow_cap
}

internal val RUN_CARD = 186.dp

/**
 * One card (version 2): 232 by 172, radius 24, padding 14 / 16. At the start a panel 52 wide, the run's colour at 12%, with its
 * shape (40 by 110); beside it the sign and the name, the chip's answer as the big number (42 light) with its unit and a caption
 * in the accent, and a foot line. The number rolls (digits slide 12 up, 200 ms) when the chip changes.
 */
@Composable
private fun ShelfCard(scene: MapScene, r: ShelfRun, k: SheetInk, closed: Boolean, sort: ShelfSort, ans: ShelfAnswer, modifier: Modifier, onClick: () -> Unit) {
    val nf = remember { java.text.NumberFormat.getIntegerInstance() }
    val (len, km) = Shelf.length(r.len)
    val lenShown = if (km) java.text.NumberFormat.getNumberInstance().apply { minimumFractionDigits = 1; maximumFractionDigits = 1 }.format(r.len / 1000.0) else nf.format(len.toInt())
    val kind = shelfKind(r); val back = shelfBack(r)
    val a11y = stringResource(R.string.app_shelf_card_a11y, r.title, colourWord(r.color), if (r.kind == "run") levelWord(r.color) else kind,
        lenShown + " " + (if (km) stringResource(R.string.app_shelf_km_cap) else stringResource(R.string.app_shelf_m_cap)), nf.format(r.drop), back)
    val col = plate(r.color)
    val reduced = io.github.pini236.skiapp.ui.Motion.reduced(LocalContext.current)
    val unitText = when (ans.unit) {
        AUnit.MIN -> stringResource(R.string.app_shelf_unit_min); AUnit.DEG -> ""; AUnit.KM -> stringResource(R.string.app_shelf_km_cap); AUnit.M -> stringResource(R.string.app_shelf_m_cap)
        AUnit.PCT -> ""; AUnit.CM -> stringResource(R.string.app_shelf_unit_cm); else -> ""
    }
    val big = when (ans.unit) { AUnit.WORD_OPEN -> stringResource(R.string.app_shelf_word_open); AUnit.WORD_CLOSED -> stringResource(R.string.app_shelf_word_closed); AUnit.DEG -> "\u2066${ans.num}°\u2069"; AUnit.PCT -> "\u2066${ans.num}%\u2069"; else -> ans.num }
    val caption = when (ans.cap) {
        Cap.BACK -> stringResource(R.string.app_shelf_cap_back, ans.a); Cap.STEEP -> stringResource(R.string.app_shelf_cap_steep)
        Cap.RANK -> stringResource(R.string.app_shelf_cap_rank, ans.a, ans.b); Cap.SUN -> stringResource(R.string.app_shelf_cap_sun)
        Cap.OPEN -> stringResource(R.string.app_shelf_cap_open, ans.a); Cap.CLOSED -> stringResource(R.string.app_shelf_cap_closed, ans.a)
        Cap.SNOW -> stringResource(R.string.app_shelf_cap_snow); Cap.NONE -> ""
    }
    val lenFoot = lenShown + " " + (if (km) stringResource(R.string.app_shelf_km_cap) else stringResource(R.string.app_shelf_m_cap))
    val dropFoot = nf.format(r.drop) + " " + stringResource(R.string.app_shelf_drop_cap)
    val steepFoot = stringResource(R.string.app_shelf_foot_steep, r.steep.toString())
    val colourFoot = colourWord(r.color)
    val foot = (if (sort == ShelfSort.LONG) listOf(dropFoot, steepFoot) else listOf(lenFoot, dropFoot)).joinToString(" · ")
    val shape = RoundedCornerShape(22.dp)
    val base = Enamel.run(r.color)
    // the run's own line, white, its start a dot, over the plate's upper part; the MTA number on its tile at the start corner
    val pic = remember(r.key) { ShelfData.shape(scene, r.key, 104f, 92f, 5f) }
    val num = remember(r.key) { scene.runs.pistes.firstOrNull { it.key == r.key }?.refs?.firstOrNull() }
    Box(modifier.width(RUN_CARD).height(196.dp).shadow(12.dp, shape, clip = false).enamel(base, shape, 2.5.dp)
        .semantics(mergeDescendants = true) { contentDescription = a11y; role = Role.Button }.clickable(onClick = onClick)
        .padding(12.dp)) {
        Canvas(Modifier.align(Alignment.TopEnd).padding(top = 2.dp).size(104.dp, 92.dp)) {
            val s = density
            for (l in pic) {
                if (l.size < 4) continue
                val p = Path().apply { moveTo(l[0] * s, l[1] * s); for (i in 1 until l.size / 2) lineTo(l[i * 2] * s, l[i * 2 + 1] * s) }
                drawPath(p, Color.White, style = Stroke(6.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
            pic.firstOrNull()?.takeIf { it.size >= 2 }?.let { l ->
                val o = Offset(l[0] * s, l[1] * s)
                drawCircle(Color.White, 6.dp.toPx(), o); drawCircle(base, 2.6.dp.toPx(), o)
            }
        }
        Column(Modifier.align(Alignment.TopStart), verticalArrangement = Arrangement.spacedBy(5.dp)) {
            if (num != null) NumberTile(num, 32.dp, 17.sp)
            if (closed) Text(stringResource(R.string.app_lens_closed_leg), Modifier.clip(RoundedCornerShape(8.dp)).background(Enamel.INK).border(1.dp, Color(0x80FFFFFF), RoundedCornerShape(8.dp)).padding(horizontal = 7.dp, vertical = 3.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Color.White)
        }
        Column(Modifier.align(Alignment.BottomStart).fillMaxWidth()) {
            FitText(r.title, 25f, 17f, Color.White, Modifier.fillMaxWidth(), align = if (androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl) androidx.compose.ui.text.style.TextAlign.Right else null)
            // the chip's answer: the digits slide in 200 ms when the chip changes
            androidx.compose.animation.AnimatedContent(Triple(big, unitText, caption), transitionSpec = {
                if (reduced) androidx.compose.animation.fadeIn(tween(150)) togetherWith androidx.compose.animation.fadeOut(tween(150))
                else (androidx.compose.animation.slideInVertically(tween(200)) { it / 3 } + androidx.compose.animation.fadeIn(tween(200))) togetherWith
                    (androidx.compose.animation.slideOutVertically(tween(200)) { -it / 3 } + androidx.compose.animation.fadeOut(tween(120)))
            }, label = "answer") { (num, unit, cap) ->
                Row(Modifier.padding(top = 2.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(num, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = Color.White, maxLines = 1, style = androidx.compose.ui.text.TextStyle(fontFeatureSettings = "tnum"))
                    if (unit.isNotEmpty()) Text(unit, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Color.White, maxLines = 1)
                    if (cap.isNotEmpty()) Text(cap, Modifier.weight(1f).padding(start = 3.dp), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 12.sp, lineHeight = 13.sp, color = Color.White, maxLines = 2, overflow = TextOverflow.Ellipsis)
                }
            }
            Text(foot, fontFamily = Gudi, fontSize = 12.sp, lineHeight = 14.sp, color = Color(0xEBFFFFFF), maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

/** A run's number as MTA signs it: ink on a white tile. */
@Composable
internal fun NumberTile(num: String, size: androidx.compose.ui.unit.Dp, text: androidx.compose.ui.unit.TextUnit, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(size * .28f)
    Box(modifier.heightIn(min = size).widthIn(min = size).clip(shape).background(Color.White).border(1.dp, Color(0x330A1F26), shape).padding(horizontal = size * .16f), contentAlignment = Alignment.Center) {
        Text(num, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = text, color = Enamel.INK, maxLines = 1, style = androidx.compose.ui.text.TextStyle(textDirection = TextDirection.Ltr))
    }
}

/**
 * The name tag of a lit run on the mountain (section 1, as the POC's): 22 high, radius 11, a dot of the run's colour,
 * 11.5 bold; [side] dp beside the line's middle, on the side with more room; with [onLine] the whole pill is centred on the middle point.
 */
@Composable
internal fun RunTag(view: Stage, scene: MapScene, key: String, title: String, color: String, night: Boolean, side: Float = 44f, onLine: Boolean = false, onTap: (() -> Unit)? = null) {
    val k = remember(night) { SheetInk(night) }
    val mid = remember(key) {
        scene.runs.pistes.firstOrNull { it.key == key }?.lines?.maxByOrNull { it.size }?.let { l -> val n = l.size / 2; if (n == 0) null else floatArrayOf(l[(n / 2) * 2], l[(n / 2) * 2 + 1]) }
    } ?: return
    var at by remember(key) { mutableStateOf<Offset?>(null) }
    val w = with(LocalDensity.current) { LocalConfiguration.current.screenWidthDp.dp.toPx() }
    LaunchedEffect(key) { while (true) { withFrameNanos { }; at = view.toScreen(mid[0], mid[1])?.let { Offset(it[0], it[1]) } } }
    val p = at ?: return
    // never over the pill at the top (the review of 24.11: tags drawn over it)
    if (p.y < with(LocalDensity.current) { (TOP_GUARD_DP + 11).dp.toPx() }) return
    val dx = with(LocalDensity.current) { side.dp.toPx() }
    // on the side with more room: right of the line's middle when it is in the left half, else left of it (measured width)
    var tagW by remember { mutableStateOf(0) }
    val flip = p.x > w / 2f
    // [onLine]: the whole pill is centred on the line's middle point (the line passes through it), kept 8 dp inside the screen
    val edge = with(LocalDensity.current) { 8.dp.toPx() }
    val left = if (onLine) (p.x - tagW / 2f).coerceIn(edge, maxOf(edge, w - tagW - edge)) else if (flip) p.x - dx - tagW else p.x + dx
    Row(Modifier.atScreen { IntOffset(left.toInt(), (p.y - 15.dp.toPx()).toInt()) }.onSizeChanged { tagW = it.width }
        .height(30.dp).enamel(Enamel.PETROL, Enamel.TAG)
        .let { if (onTap != null) it.clickable(onClick = onTap) else it }.padding(horizontal = 10.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(Modifier.size(10.dp).clip(CircleShape).background(Color.White).padding(1.5.dp).clip(CircleShape).background(plate(color)))
        Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = Color.White, maxLines = 1,
            style = androidx.compose.ui.text.TextStyle(textDirection = TextDirection.Ltr))
    }
}

/**
 * The ranks on the mountain (version 2, "הארוכים"): discs 22 with the number 1 to 6, ink with a 2 ring of the background,
 * about a third of the way down each run's line. The selected run's disc is drawn last (on top), and a disc closer than
 * one disc width to an earlier one slides along its own line to the first free spot (shared start stations, review T1).
 */
@Composable
internal fun RankDiscs(view: Stage, scene: MapScene, keys: List<String>, selected: String?, night: Boolean) {
    val k = remember(night) { SheetInk(night) }
    val lines = remember(keys) { keys.map { key -> scene.runs.pistes.firstOrNull { it.key == key }?.lines?.maxByOrNull { it.size } } }
    var at by remember(keys) { mutableStateOf<List<Offset?>>(emptyList()) }
    val d = with(LocalDensity.current) { 22.dp.toPx() }
    val guard = with(LocalDensity.current) { (TOP_GUARD_DP + 11).dp.toPx() }
    LaunchedEffect(keys, selected) {
        while (true) {
            withFrameNanos { }
            val order = keys.indices.sortedBy { if (keys[it] == selected) 0 else it + 1 }   // the selected keeps its spot
            val out = arrayOfNulls<Offset>(keys.size)
            val placed = ArrayList<Offset>()
            for (ix in order) {
                val l = lines[ix] ?: continue
                val n = l.size / 2; if (n == 0) continue
                var pick: Offset? = null
                for (f in floatArrayOf(.33f, .43f, .53f, .23f, .63f, .13f, .73f)) {
                    val j = (n * f).toInt().coerceIn(0, n - 1)
                    val o = view.toScreen(l[j * 2], l[j * 2 + 1])?.let { Offset(it[0], it[1]) } ?: continue
                    if (pick == null) pick = o
                    if (placed.none { (it - o).getDistance() < d }) { pick = o; break }
                }
                if (pick != null) { out[ix] = pick; placed.add(pick) }
            }
            at = out.toList()
        }
    }
    val r = d / 2
    for (ix in keys.indices.sortedByDescending { if (keys[it] == selected) -1 else it }) {   // the selected last
        val p = at.getOrNull(ix) ?: continue
        if (p.y < guard) continue
        Box(Modifier.atScreen { IntOffset((p.x - r).toInt(), (p.y - r).toInt()) }.size(22.dp).enamel(Enamel.PETROL, CircleShape, 1.5.dp, rays = false, pool = .4f), contentAlignment = Alignment.Center) {
            Text((ix + 1).toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Color.White, maxLines = 1)
        }
    }
}

/** How far down the top pill reaches (with the status bar): nothing of the mountain's is drawn over it. */
internal const val TOP_GUARD_DP = 120
