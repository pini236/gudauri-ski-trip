package io.github.pini236.skiapp.redesign

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.services.LocalServices
import io.github.pini236.skiapp.services.Service
import io.github.pini236.skiapp.services.UsefulChip
import io.github.pini236.skiapp.services.UsefulRules
import io.github.pini236.skiapp.ui.Icons
import kotlin.math.roundToInt

/** The record red of help (round 3: rescue, pharmacy, police; the 112 row). */
internal val HELP_RED = Color(0xFFE5352B)

/** The useful places screen's sheet heights (dp): the food map's peek and half, a taller card for the facts strip. */
internal object UsefulSheet {
    const val CARD_DP = 330f
    /** the village hub (Goodaura bottom station): "All" with no location frames the places within [VILLAGE_M] of it */
    const val HUB_LAT = 42.471213
    const val HUB_LON = 44.492689
    const val VILLAGE_M = 1500f
}

/** A pin's colours: ordinary kinds in the ink (the ticket office pin's), help in the record red; the glyph on it. */
internal fun usefulFill(kind: String, k: SheetInk) = if (kind in io.github.pini236.skiapp.services.Services.HELP) HELP_RED else k.ink
internal fun usefulGlyphTint(kind: String, k: SheetInk) = if (kind in io.github.pini236.skiapp.services.Services.HELP) k.onRed else if (k.night) Color(0xFF0F1828) else Color.White

/** A kind's glyph or letter, centred, [size] dp. */
@Composable
internal fun KindMark(kind: String, tint: Color, size: Float) {
    val g = UsefulGlyphs.of(kind)
    if (g != null) Icon(g, null, Modifier.size(size.dp), tint = tint)
    else Text(UsefulGlyphs.letter(kind) ?: "", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = (size * .78f).sp, color = tint, maxLines = 1)
}

/**
 * The food map's pin (round 3): a 26 circle with a 2 dp border, the glyph 14; chosen 40 with the 3 dp accent ring. [at] in
 * screen px, read when placed; a 44 dp touch. [content] draws the glyph (a kind, or the camera).
 */
@Composable
internal fun UPin(fill: Color, on: Boolean, k: SheetInk, haptics: Haptics, a11y: String, at: () -> Offset, onTap: (() -> Unit)?, content: @Composable (Float) -> Unit) {
    val dens = LocalDensity.current
    val half = with(dens) { 22.dp.toPx() }
    val self by rememberUpdatedState(onTap)
    val d = if (on) 40.dp else 26.dp
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - half).roundToInt(), (o.y - half).roundToInt()) } }.size(44.dp)
        .let { m -> if (onTap == null) m else m.semantics { role = Role.Button; contentDescription = a11y; onClick { self?.invoke(); true } }.pointerInput(Unit) { detectTapGestures { haptics.tick(.3f); self?.invoke() } } },
        contentAlignment = Alignment.Center) {
        Box(Modifier.size(d).let { m -> if (on) m.border(3.dp, k.acc, CircleShape) else m }.clip(CircleShape).background(fill)
            .border(2.dp, if (k.night) Color(0xFF0F1828) else Color.White, CircleShape), contentAlignment = Alignment.Center) { content(if (on) 22f else 14f) }
    }
}

/** The chosen pin's name, 38 above it, in an ink tag (the food map's NameTag), whole on the screen. */
@Composable
internal fun UNameTag(text: String, at: () -> Offset, k: SheetInk) {
    val dens = LocalDensity.current
    var w by remember(text) { mutableStateOf(0) }
    val screenW = with(dens) { androidx.compose.ui.platform.LocalConfiguration.current.screenWidthDp.dp.toPx() }
    val edge = with(dens) { 8.dp.toPx() }
    val up = with(dens) { 38.dp.toPx() + 26.dp.toPx() }
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - w / 2f + PinRules.slide(o.x, w.toFloat(), screenW, edge)).roundToInt(), (o.y - up).roundToInt()) } }.onSizeChanged { w = it.width }
        .height(26.dp).clip(RoundedCornerShape(13.dp)).background(k.ink).padding(horizontal = 10.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = if (k.night) Color(0xFF0F1828) else Color.White, maxLines = 1)
    }
}

/** The food map's quiet dot (outside the chosen kind): 10 dp, a 44 dp touch, never named. */
@Composable
private fun UQuiet(k: SheetInk, name: String, haptics: Haptics, at: () -> Offset, onTap: () -> Unit) {
    val px = with(LocalDensity.current) { 44.dp.toPx() }
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - px / 2).roundToInt(), (o.y - px / 2).roundToInt()) } }.size(44.dp)
        .semantics { role = Role.Button; contentDescription = name }.clickable { haptics.tick(.3f); onTap() }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(13.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)).padding(1.5.dp).clip(CircleShape).background(k.ink.copy(alpha = .5f)))
    }
}

/** The food map's counted cluster: a 40 accent circle with a surface ring and a halo. */
@Composable
private fun UCluster(k: SheetInk, n: Int, haptics: Haptics, at: () -> Offset, onTap: () -> Unit) {
    val px = with(LocalDensity.current) { 56.dp.toPx() }
    val label = androidx.compose.ui.res.pluralStringResource(R.plurals.app_food_cluster_a11y, n, n.toString())
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - px / 2).roundToInt(), (o.y - px / 2).roundToInt()) } }.size(56.dp).clip(CircleShape).background(k.acc.copy(alpha = .30f))
        .semantics { role = Role.Button; contentDescription = label }.clickable { haptics.tick(.3f); onTap() }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(46.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)), contentAlignment = Alignment.Center) {
            Box(Modifier.size(40.dp).clip(CircleShape).background(k.acc), contentAlignment = Alignment.Center) {
                Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.onAcc, maxLines = 1)
            }
        }
    }
}

/** A chip of the sheet (the food map's FoodChipPill): 44 high; help in red (red line, red fill when on). */
@Composable
private fun UChip(text: String, on: Boolean, red: Boolean, k: SheetInk, onClick: () -> Unit) {
    val col = if (red) HELP_RED else k.acc
    Box(Modifier.height(44.dp).clip(RoundedCornerShape(22.dp)).let { m -> if (on) m.background(col) else m.border(1.5.dp, if (red) HELP_RED else k.line, RoundedCornerShape(22.dp)) }
        .semantics { role = Role.Tab; selected = on }.clickable(onClick = onClick).padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 15.sp, color = if (on) (if (red) k.onRed else k.onAcc) else if (red) HELP_RED else k.ink, maxLines = 1)
    }
}

@Composable
internal fun kindName(kind: String): String = stringResource(when (kind) {
    "wc" -> R.string.places_kind_wc; "atm" -> R.string.places_kind_atm; "parking" -> R.string.places_kind_parking; "fuel" -> R.string.places_kind_fuel
    "rental" -> R.string.places_kind_rental; "tickets" -> R.string.places_kind_tickets; "kids" -> R.string.places_kind_kids; "view" -> R.string.places_kind_view
    "rescue" -> R.string.places_kind_aid; "pharmacy" -> R.string.places_kind_pharmacy; else -> R.string.places_kind_police
})

@Composable
private fun chipName(c: UsefulChip): String = stringResource(when (c) {
    UsefulChip.ALL, UsefulChip.HELP -> R.string.app_useful_chip_help
    UsefulChip.WC -> R.string.app_useful_chip_wc; UsefulChip.ATM -> R.string.app_useful_chip_atm; UsefulChip.PARKING -> R.string.app_useful_chip_parking
    UsefulChip.RENTAL -> R.string.app_useful_chip_rental; UsefulChip.TICKETS -> R.string.app_useful_chip_tickets; UsefulChip.KIDS -> R.string.app_useful_chip_kids
    UsefulChip.VIEW -> R.string.app_useful_chip_view
})

/** A distance as the app writes it ("350 מ׳", "1.2 ק״מ"). */
@Composable
internal fun distString(m: Float): String = UsefulRules.distText(m).let { (n, km) -> stringResource(if (km) R.string.common_unit_km else R.string.common_unit_m, n) }

/** Where a place is: by the top or bottom station of its lift (the food map's strings), else nothing. */
@Composable
private fun whereLine(s: Service): String = when {
    s.lift == null -> ""
    s.end == "top" -> stringResource(R.string.app_food_near_top, s.lift)
    else -> stringResource(R.string.app_food_near_bottom, s.lift)
}

@Composable
private fun titleOf(s: Service) = s.name?.let { "⁦$it⁩" } ?: kindName(s.kind)

/**
 * Useful places (canvas page `svc`, round 3, SC2 to SC6): the food screen's pattern. One movable map on the live model, the low
 * sheet (peek, half, the place card), back and compass at the top, where-am-I riding the sheet. Chips with counts (All first,
 * then help in red), the chip's places as pins and the rest quiet dots, counted clusters only when far (the food map's 30 px rule,
 * `FoodLabels`). Help opens with the 112 row that only opens the dialler. The card: directions, share, only what OSM tags, one
 * more of the kind, the OSM line. Positions only from OSM; the attribution stays on this screen.
 */
@Composable
internal fun UsefulScreen(
    night: Boolean, haptics: Haptics,
    toScreen: (Float, Float) -> Offset? = { _, _ -> null },
    frame: (FloatArray, Float, Float, Float) -> Unit = { _, _, _, _ -> },
    needLive: (Boolean) -> Unit = {},
    canMove: Boolean = false,
    where: WhereUi? = null, onLocate: () -> Unit = {},
    northDeg: () -> Float = { 0f }, onNorth: () -> Unit = {},
    /** a chip to open on (QA, or the menu line's kind) */
    startChip: UsefulChip = UsefulChip.ALL,
    /** a place to open on (QA) */
    startSel: String? = null,
    onBack: () -> Unit,
) {
    val context = LocalContext.current
    val svc = LocalServices.current
    val stationPlaces = io.github.pini236.skiapp.places.LocalPlaces.current
    val all = remember(svc, stationPlaces) { UsefulRules.withStationPlaces(svc?.items.orEmpty(), stationPlaces) }
    val k = remember(night) { SheetInk(night) }
    var chip by remember { mutableStateOf(startChip) }
    var sel by remember { mutableStateOf(startSel) }
    val ws = where?.where?.state
    val you = (ws as? io.github.pini236.skiapp.map.WhereAmI.State.Fixed)?.takeIf { where != null && !where.away(it) }
    val chips = remember(all) { UsefulRules.chips(all) }
    val shown = remember(all, chip, you?.x, you?.y) { UsefulRules.list(all, chip, you?.x, you?.y) }
    val chosen = all.firstOrNull { it.id == sel }
    androidx.activity.compose.BackHandler { if (sel != null) sel = null else onBack() }
    val dens = LocalDensity.current
    val reduced = remember { io.github.pini236.skiapp.ui.Motion.reduced(context) }
    var base by remember { mutableStateOf(FoodMap.PEEK_DP) }
    var drag by remember { mutableStateOf<Float?>(null) }
    val card = chosen != null
    val target = if (card) UsefulSheet.CARD_DP else (drag ?: base)
    val sheetDp by androidx.compose.animation.core.animateFloatAsState(target, if (drag != null || reduced) androidx.compose.animation.core.snap() else androidx.compose.animation.core.tween(250), label = "usefulSheet")
    LaunchedEffect(canMove) { needLive(canMove) }
    androidx.compose.runtime.DisposableEffect(Unit) { onDispose { needLive(false) } }
    LaunchedEffect(Unit) { Qa.log("redesign useful open ${all.size} places") }
    // the pins' screen points, read in placement from the stage's pose (the fix 1 rule); [pinXY] only decides what shows
    val n = all.size
    val pinXY = remember(all) { FloatArray(n * 2) { Float.NaN } }
    val moved = remember { mutableIntStateOf(0) }
    var rest by remember { mutableIntStateOf(0) }
    fun live(i: Int): Offset { moved.intValue; return toScreen(all[i].x, all[i].y) ?: Offset(Float.NaN, Float.NaN) }
    LaunchedEffect(all) {
        var last = 0L; var dirty = true
        while (true) {
            val t = withFrameNanos { it }
            var ch = false
            for (i in 0 until n) {
                val o = toScreen(all[i].x, all[i].y)
                val nx = o?.x ?: Float.NaN; val ny = o?.y ?: Float.NaN
                if (!(nx == pinXY[i * 2] || (nx.isNaN() && pinXY[i * 2].isNaN())) || !(ny == pinXY[i * 2 + 1] || (ny.isNaN() && pinXY[i * 2 + 1].isNaN()))) { pinXY[i * 2] = nx; pinXY[i * 2 + 1] = ny; ch = true }
            }
            if (ch) { moved.intValue++; last = t; dirty = true } else if (dirty && t - last > 150_000_000L) { dirty = false; rest++ }
        }
    }
    val compassNorth by produceState(0f, canMove) { while (canMove) { value = northDeg(); kotlinx.coroutines.delay(120) } }
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val maxH = maxHeight.value
        val wPx = with(dens) { maxWidth.toPx() }
        val topLimit = with(dens) { FoodMap.TOP_DP.dp.toPx() }
        val sheetTopPx = with(dens) { (maxHeight - sheetDp.dp).toPx() }
        val gapPx = with(dens) { FoodMap.PIN_GAP_DP.dp.toPx() }
        val pinR = with(dens) { 13.dp.toPx() }
        fun topFrac() = FoodMap.TOP_DP / maxH
        fun bottomFrac(h: Float) = (1f - (h + FoodMap.PIN_GAP_DP + 20f) / maxH).coerceIn(.3f, .95f)
        fun frameOn(items: List<Service>, h: Float, floor: Float, me: Boolean = false) {
            val pts = ArrayList<Float>()
            if (me && you != null) { pts += you.x; pts += you.y }
            for (s in items) { pts += s.x; pts += s.y }
            if (pts.isNotEmpty()) frame(pts.toFloatArray(), topFrac(), bottomFrac(h), floor)
        }
        val hubX = io.github.pini236.skiapp.data.Geo.x(UsefulSheet.HUB_LON); val hubY = io.github.pini236.skiapp.data.Geo.y(UsefulSheet.HUB_LAT)
        fun village() = all.filter { kotlin.math.hypot(it.x - hubX, it.y - hubY) <= UsefulSheet.VILLAGE_M }.ifEmpty { all }
        // the opening ("All", SC2): with a location me and my nearest; without, the village
        LaunchedEffect(all.size, you != null) {
            if (all.isEmpty() || sel != null) return@LaunchedEffect
            if (chip != UsefulChip.ALL) frameOn(shown, FoodMap.PEEK_DP, FoodMap.MANY_PLACES_M)
            else if (you != null) frameOn(UsefulRules.list(all, UsefulChip.ALL, you.x, you.y).take(3), FoodMap.PEEK_DP, FoodMap.MANY_PLACES_M, me = true)
            else frameOn(village(), FoodMap.PEEK_DP, FoodMap.MANY_PLACES_M)
        }
        LaunchedEffect(sel) { chosen?.let { frameOn(listOf(it), UsefulSheet.CARD_DP, FoodMap.ONE_PLACE_M) } }
        val d = dens.density
        val labels = remember(rest, chip, all, (sheetTopPx / d).toInt(), wPx) {
            val pins = ArrayList<FoodLabels.Pin>(n)
            for ((i, s) in all.withIndex()) if (!pinXY[i * 2].isNaN()) pins += FoodLabels.Pin(s.id, pinXY[i * 2] / d, pinXY[i * 2 + 1] / d, if (chip.has(s.kind)) "village" else "mountain")
            val w = wPx / d; val y0 = topLimit / d; val y1 = (sheetTopPx - gapPx) / d
            val sc = FoodLabels.scaleAt(hubX, hubY, d, toScreen)
            FoodLabels.food(pins, if (chip == UsefulChip.ALL) FoodChip.ALL else FoodChip.VILLAGE, w / 2f, (y0 + y1) / 2f, 0f, y0, w, y1, sc)
        }
        val quiet = remember(labels) { labels.quiet.toHashSet() }
        val clustered = remember(labels) { labels.clusters.flatMap { it.ids }.toHashSet() }
        val named = remember(labels) { labels.named.toHashSet() }
        val index = remember(all) { all.withIndex().associate { (i, s) -> s.id to i } }
        LaunchedEffect(labels) { if (rest > 0) Qa.log("redesign useful labels ${chip.key} clusters ${labels.clusters.size} named ${labels.named.size} quiet ${labels.quiet.size}") }
        @Suppress("UNUSED_VARIABLE") val tick = moved.intValue
        fun shownAt(i: Int) = FoodMap.pinShown(pinXY[i * 2], pinXY[i * 2 + 1], wPx, topLimit, sheetTopPx, gapPx, pinR)
        for ((i, s) in all.withIndex()) {
            if (s.id !in quiet || s.id == sel || !shownAt(i)) continue
            UQuiet(k, kindName(s.kind), haptics, { live(i) }) { sel = s.id }
        }
        for ((i, s) in all.withIndex()) {
            val on = s.id == sel
            if (!on && (s.id in quiet || s.id in clustered)) continue
            if (!shownAt(i)) continue
            val title = titleOf(s)
            UPin(usefulFill(s.kind, k), on, k, haptics, title, { live(i) }, { sel = s.id }) { sz -> KindMark(s.kind, usefulGlyphTint(s.kind, k), sz) }
            if (on) UNameTag(title, { live(i) }, k)
            else if (s.id in named && sel == null && s.name != null && chip != UsefulChip.ALL) UPinName("⁦${s.name}⁩", { live(i) }, k)
        }
        for (c in labels.clusters) {
            val members = c.ids.mapNotNull { index[it] }
            var sx = 0f; var sy = 0f; var m = 0
            for (j in members) if (!pinXY[j * 2].isNaN()) { sx += pinXY[j * 2]; sy += pinXY[j * 2 + 1]; m++ }
            if (m == 0 || !FoodMap.pinShown(sx / m, sy / m, wPx, topLimit, sheetTopPx, gapPx, pinR)) continue
            UCluster(k, c.n, haptics, {
                var ax = 0f; var ay = 0f; var am = 0
                for (j in members) { val q = live(j); if (!q.x.isNaN()) { ax += q.x; ay += q.y; am++ } }
                if (am == 0) Offset(sx / m, sy / m) else Offset(ax / am, ay / am)
            }) { frameOn(members.map { all[it] }, sheetDp, FoodMap.ONE_PLACE_M) }
        }
        // back at the start corner, the compass at the end, where-am-I riding the sheet (the food screen's)
        Box(Modifier.align(Alignment.TopStart).statusBarsPadding().padding(start = 12.dp, top = 8.dp).size(44.dp).shadow(8.dp, CircleShape, clip = false).clip(CircleShape)
            .background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, CircleShape).semantics { role = Role.Button }
            .clickable { haptics.tick(.3f); if (sel != null) sel = null else onBack() }, contentAlignment = Alignment.Center) {
            Icon(Icons.back, stringResource(R.string.app_vill_back), Modifier.size(22.dp), tint = k.ink)
        }
        if (canMove) {
            val north = stringResource(R.string.app_map_north_a11y)
            Box(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(end = 12.dp, top = 8.dp)) {
                Round(k, Modifier.semantics { contentDescription = north; role = Role.Button }.clickable { haptics.tick(.3f); onNorth() }) {
                    Canvas(Modifier.size(20.dp).rotate(compassNorth)) { compass(k.ink, Color(0xFFE5352B)) }
                }
            }
            if (where != null) {
                val label = stringResource(R.string.loc_button)
                val lit = where.lit
                Box(Modifier.align(Alignment.BottomEnd).padding(end = 12.dp, bottom = (sheetDp + 12f).dp)) {
                    Round(k, Modifier.semantics { contentDescription = label; role = Role.Switch }.clickable { onLocate() }, fill = if (lit) YOU_BLUE else null) {
                        Canvas(Modifier.size(20.dp)) { locator(if (lit) Color.White else k.ink, filled = lit) }
                    }
                }
            }
        }
        // OSM's attribution on the map, this screen only: a small chip at the start corner above the sheet, riding it
        Box(Modifier.align(Alignment.BottomStart).padding(start = 12.dp, bottom = (sheetDp + 16f).dp).height(24.dp).clip(RoundedCornerShape(12.dp))
            .background(k.surf).border(1.dp, k.line, RoundedCornerShape(12.dp)).padding(horizontal = 8.dp), contentAlignment = Alignment.Center) {
            Text("© OpenStreetMap", fontFamily = Gudi, fontSize = 11.5.sp, color = k.ink2, maxLines = 1)
        }
        val top = sheetShape()
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().height(sheetDp.dp)
            .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
            .pointerInput(Unit) { detectTapGestures { } }
            .navigationBarsPadding().padding(start = 18.dp, end = 18.dp, top = 10.dp, bottom = 10.dp)) {
            Column(Modifier.fillMaxWidth().draggable(rememberDraggableState { dd -> if (!card) drag = ((drag ?: base) - dd / dens.density).coerceIn(FoodMap.PEEK_DP, FoodMap.HALF_DP) },
                Orientation.Vertical, enabled = !card, onDragStarted = { drag = base }, onDragStopped = { v -> val h = drag ?: base; base = FoodMap.settle(h, -v / dens.density); drag = null })) {
                Box(Modifier.align(Alignment.CenterHorizontally).size(38.dp, 5.dp).clip(RoundedCornerShape(3.dp)).background(k.line))
                if (chosen == null) {
                    Text(stringResource(R.string.app_menu_useful), Modifier.padding(top = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)
                    // one row of chips scrolling sideways inside the sheet: All first, help second in red (no count), then the kinds
                    Row(Modifier.padding(top = 8.dp, bottom = 4.dp).fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (c in chips) {
                            val text = when (c) {
                                UsefulChip.ALL -> stringResource(R.string.app_food_all, all.size.toString())
                                UsefulChip.HELP -> stringResource(R.string.app_useful_chip_help)
                                else -> stringResource(R.string.app_useful_chip_n, chipName(c), UsefulRules.count(all, c).toString())
                            }
                            UChip(text, chip == c, c == UsefulChip.HELP, k) {
                                haptics.tick(.3f); chip = c; sel = null; Qa.log("redesign useful chip ${c.key}")
                                frameOn(UsefulRules.list(all, c, null, null).ifEmpty { all }, sheetDp, FoodMap.MANY_PLACES_M)
                            }
                        }
                    }
                }
            }
            if (chosen != null) UsefulCard(chosen, all, you?.let { kotlin.math.hypot(chosen.x - it.x, chosen.y - it.y) }, svc?.fetched, k, haptics, context,
                onAnother = { sel = it.id }) { sel = null; base = FoodMap.PEEK_DP }
            else Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
                if (chip == UsefulChip.HELP) EmergencyRow(k, haptics, context)
                if (shown.isEmpty()) Text(stringResource(R.string.places_none), Modifier.padding(vertical = 14.dp), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
                for (s in shown) UsefulRow(s, you?.let { kotlin.math.hypot(s.x - it.x, s.y - it.y) }, k) { haptics.tick(.3f); sel = s.id }
                Text("© OpenStreetMap", Modifier.padding(top = 10.dp), fontFamily = Gudi, fontSize = 11.5.sp, color = k.ink2)
            }
        }
    }
}

@Composable
private fun UPinName(text: String, at: () -> Offset, k: SheetInk) {
    var w by remember(text) { mutableStateOf(0) }
    val dy = with(LocalDensity.current) { 17.dp.toPx() }
    Text(text, Modifier.atScreen { at().let { o -> IntOffset((o.x - w / 2f).roundToInt(), (o.y + dy).roundToInt()) } }.onSizeChanged { w = it.width },
        fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, maxLines = 1,
        style = androidx.compose.ui.text.TextStyle(color = k.ink, shadow = androidx.compose.ui.graphics.Shadow(k.halo, Offset.Zero, 6f)))
}

/** The 112 row (SC4): a red 36 circle, `112`, the line, and a red 46 `חיוג` pill that opens the dialler (ACTION_DIAL: never calls). */
@Composable
private fun EmergencyRow(k: SheetInk, haptics: Haptics, context: android.content.Context) {
    val a11y = stringResource(R.string.app_useful_112_a11y)
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 62.dp).semantics(mergeDescendants = true) { role = Role.Button; contentDescription = a11y }
            .clickable { haptics.tick(.4f); dial112(context) }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(36.dp).clip(CircleShape).background(HELP_RED), contentAlignment = Alignment.Center) { Icon(UsefulGlyphs.call, null, Modifier.size(19.dp), tint = k.onRed) }
            Column(Modifier.weight(1f)) {
                Text("112", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = HELP_RED, maxLines = 1)
                Text(stringResource(R.string.app_useful_112_sub), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Box(Modifier.height(46.dp).clip(RoundedCornerShape(23.dp)).background(HELP_RED).padding(horizontal = 18.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.app_useful_call), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.onRed)
            }
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
    }
}

private fun dial112(context: android.content.Context) {
    runCatching { context.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:112")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
}

/** A row (the food map's FoodRow): the kind's 36 circle, the title, kind and where, the distance at the end as in the station's places list. */
@Composable
private fun UsefulRow(s: Service, meters: Float?, k: SheetInk, onClick: () -> Unit) {
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 58.dp).semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onClick),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(36.dp).clip(CircleShape).background(usefulFill(s.kind, k)), contentAlignment = Alignment.Center) { KindMark(s.kind, usefulGlyphTint(s.kind, k), 19f) }
            Column(Modifier.weight(1f)) {
                Text(titleOf(s), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                val sub = listOf(if (s.name != null) kindName(s.kind) else "", whereLine(s)).filter { it.isNotEmpty() }.joinToString(" · ")
                if (sub.isNotEmpty()) Text(sub, fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            if (meters != null) Text(distString(meters), fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp, color = k.ink2, maxLines = 1)
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
    }
}

/** The place card (SC5, SC6): the head, `ניווט` and `שיתוף`, the number row (only what OSM tags), one more of the kind, the OSM line. */
@Composable
private fun UsefulCard(s: Service, all: List<Service>, meters: Float?, fetched: String?, k: SheetInk, haptics: Haptics, context: android.content.Context, onAnother: (Service) -> Unit, onClose: () -> Unit) {
    val title = titleOf(s)
    val plain = s.name ?: kindName(s.kind)
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState())) {
        Row(Modifier.padding(top = 8.dp).fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(44.dp).clip(CircleShape).background(usefulFill(s.kind, k)), contentAlignment = Alignment.Center) { KindMark(s.kind, usefulGlyphTint(s.kind, k), 22f) }
            Column(Modifier.weight(1f)) {
                Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
                val sub = listOfNotNull(if (s.name != null) kindName(s.kind) else null, whereLine(s).takeIf { it.isNotEmpty() }, s.operator?.let { "⁦$it⁩" }).joinToString(" · ")
                if (sub.isNotEmpty()) Text(sub, fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 2, overflow = TextOverflow.Ellipsis)
            }
            Box(Modifier.size(44.dp).clip(CircleShape).semantics { role = Role.Button }.clickable(onClick = onClose), contentAlignment = Alignment.Center) { Icon(Icons.x, stringResource(R.string.app_vill_back), Modifier.size(20.dp), tint = k.ink) }
        }
        Row(Modifier.padding(top = 10.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(Modifier.weight(1f).height(46.dp).clip(RoundedCornerShape(23.dp)).background(k.acc).semantics { role = Role.Button }.clickable {
                haptics.tick(.3f)
                val uri = Uri.parse("geo:${s.lat},${s.lon}?q=${s.lat},${s.lon}(${Uri.encode(plain)})")
                runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                Icon(Icons.forward, null, Modifier.size(18.dp), tint = k.onAcc)
                Text(stringResource(R.string.app_food_navigate), Modifier.padding(start = 6.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.onAcc)
            }
            Row(Modifier.weight(1f).height(46.dp).clip(RoundedCornerShape(23.dp)).border(1.dp, k.line, RoundedCornerShape(23.dp)).semantics { role = Role.Button }.clickable {
                haptics.tick(.3f)
                val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "$plain\nhttps://www.google.com/maps/search/?api=1&query=${s.lat},${s.lon}")
                runCatching { context.startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                Icon(Icons.share, null, Modifier.size(18.dp), tint = k.ink)
                Text(stringResource(R.string.app_food_share), Modifier.padding(start = 6.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
            }
        }
        // the lift panel's number row: the distance, the hours and the fee, only what OSM tags
        Row(Modifier.padding(top = 14.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(22.dp)) {
            if (meters != null) Fact(distString(meters), stringResource(R.string.app_useful_from_you), k)
            s.hours?.let { h -> if (UsefulRules.alwaysOpen(h)) Fact("24/7", stringResource(R.string.app_useful_always_open), k) else Fact("⁦$h⁩", stringResource(R.string.app_useful_hours), k, small = true) }
            s.fee?.let { f -> Fact(stringResource(if (f) R.string.app_useful_paid else R.string.app_useful_free), stringResource(R.string.app_useful_entry), k, small = true) }
        }
        UsefulRules.another(all, s)?.let { o ->
            Row(Modifier.padding(top = 12.dp).fillMaxWidth().heightIn(min = 44.dp).semantics(mergeDescendants = true) { role = Role.Button }.clickable { haptics.tick(.3f); onAnother(o) },
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(Modifier.size(28.dp).clip(CircleShape).background(usefulFill(o.kind, k)), contentAlignment = Alignment.Center) { KindMark(o.kind, usefulGlyphTint(o.kind, k), 15f) }
                Text(stringResource(R.string.app_useful_more_kind, kindName(o.kind)), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(distString(kotlin.math.hypot(o.x - s.x, o.y - s.y)), fontFamily = Gudi, fontSize = 13.sp, color = k.ink2)
                Icon(Icons.forward, null, Modifier.size(16.dp), tint = k.ink2)
            }
        }
        val date = (s.date ?: fetched)?.let { runCatching { java.time.LocalDate.parse(it) }.getOrNull() }?.let { "${it.dayOfMonth}.${it.monthValue}.${it.year}" }
        Text("© OpenStreetMap" + (date?.let { " · " + stringResource(R.string.app_useful_updated, it) } ?: ""), Modifier.padding(top = 12.dp),
            fontFamily = Gudi, fontSize = 11.5.sp, color = k.ink2)
    }
}

@Composable
private fun Fact(value: String, label: String, k: SheetInk, small: Boolean = false) {
    Column {
        Text(value, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = if (small) 19.sp else 26.sp, color = k.ink, maxLines = 1)
        Text(label, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.5.sp, color = k.ink2, maxLines = 1)
    }
}
