package io.github.pini236.skiapp.redesign

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import kotlin.math.roundToInt
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.places.LocalPlaces
import io.github.pini236.skiapp.places.Place
import io.github.pini236.skiapp.ui.Icons
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * QA only (L-6, fix 2): one model point (x, y as `Geo`, metres up) that the live renderer marks in magenta in its own frame
 * and the food screen marks in cyan, 30 px to its right, placed as a pin is placed. The emulator shoots the screen while a
 * real finger drags the map: the two squares' distance (less the 30 px) is the gap between the mountain and the marks.
 */
internal object QaDragMark { @Volatile var at: FloatArray? = null }

/** a camera call waiting for the live model (LiveMountain) */
internal class FoodFrameReq(val points: FloatArray, val top: Float, val bottom: Float, val floor: Float)

private val FOOD_COL = Color(0xFFC2540A)
private val CAFE_COL = Color(0xFF7A4A2B)

/** The ticket office's pin id: the village picture's pin (village.json `tickets`), not a place of places.json. */
internal const val TICKETS = "tickets"

/**
 * A pin on a picture or the mountain: a 26 circle with a white border (40 and a 3 ring when chosen), an icon 14 (22) or a letter;
 * [at] in screen px, read when placed. It is touched in a 44 dp square round it (the architect's 44); a touch gives [onTapAt] the
 * screen point, so where pins overlap the screen picks the nearest (L-5); the screen reader's action is [onTap] for this pin.
 */
@Composable
private fun PinDot(col: Color, icon: ImageVector?, letter: String?, on: Boolean, k: SheetInk, haptics: Haptics, at: () -> Offset, onTap: (() -> Unit)?, onTapAt: ((Offset) -> Unit)? = null) {
    val dens = LocalDensity.current
    val d = if (on) 40.dp else 26.dp
    val half = with(dens) { 22.dp.toPx() }
    // the touch handler lives across recompositions (the pins recompose while the map moves); it reads the latest callbacks
    val atNow by androidx.compose.runtime.rememberUpdatedState(at)
    val self by androidx.compose.runtime.rememberUpdatedState(onTap)
    val near by androidx.compose.runtime.rememberUpdatedState(onTapAt)
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - half).roundToInt(), (o.y - half).roundToInt()) } }.size(44.dp)
        .let { m ->
            if (onTap == null) m
            else m.semantics { role = Role.Button; onClick { haptics.tick(.3f); self?.invoke(); true } }
                .pointerInput(Unit) {
                    detectTapGestures { p ->
                        haptics.tick(.3f)
                        val o = atNow(); val nr = near
                        if (nr != null && !o.x.isNaN()) nr(Offset(o.x - half + p.x, o.y - half + p.y)) else self?.invoke()
                    }
                }
        }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(d).let { m -> if (on) m.border(3.dp, k.acc, CircleShape) else m }.clip(CircleShape).background(col).border(2.dp, Color.White, CircleShape), contentAlignment = Alignment.Center) {
            if (icon != null) Icon(icon, null, Modifier.size(if (on) 22.dp else 14.dp), tint = Color.White)
            else if (letter != null) Text(letter, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = if (on) 18.sp else 13.sp, color = Color.White)
        }
    }
}

/** The chosen pin's name, 38 above it (height 26), centred on it and whole on the screen; [at] read when it is placed. */
@Composable
private fun NameTag(text: String, at: () -> Offset, k: SheetInk, night: Boolean) {
    val dens = LocalDensity.current
    var w by remember(text) { mutableStateOf(0) }
    val screenW = with(dens) { androidx.compose.ui.platform.LocalConfiguration.current.screenWidthDp.dp.toPx() }
    val edge = with(dens) { 8.dp.toPx() }
    val up = with(dens) { 38.dp.toPx() + 26.dp.toPx() }
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - w / 2f + PinRules.slide(o.x, w.toFloat(), screenW, edge)).roundToInt(), (o.y - up).roundToInt()) } }.onSizeChanged { w = it.width }
        .height(26.dp).clip(RoundedCornerShape(13.dp)).background(k.ink).padding(horizontal = 10.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = if (night) Color(0xFF0F1828) else Color.White, maxLines = 1)
    }
}

/** The ticket office as the sheet's head (the ski pass's "איפה הקופה?"): no coordinates in the data, so no navigation. */
@Composable
private fun TicketHead(k: SheetInk, onClose: () -> Unit) {
    Row(Modifier.padding(top = 8.dp).fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(44.dp).clip(CircleShape).background(k.ink), contentAlignment = Alignment.Center) { Icon(Icons.pin, null, Modifier.size(22.dp), tint = k.surf) }
        Text(stringResource(R.string.app_vill_pin_tickets), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
        Box(Modifier.size(44.dp).clip(CircleShape).semantics { role = Role.Button }.clickable(onClick = onClose), contentAlignment = Alignment.Center) { Icon(Icons.x, stringResource(R.string.app_vill_back), Modifier.size(20.dp), tint = k.ink) }
    }
}

/** The places the screen lists (also the menu tile's count): null when the feature is off. */
internal fun foodItems(places: io.github.pini236.skiapp.places.Places?, scene: MapScene, view: PeakData.View?): List<FoodItem>? {
    places ?: return null
    return FoodRules.items(places, scene.runs.lifts, { p -> FoodMap.inPicture(view, p) }, { p -> scene.terrain.elev(Geo.x(p.lon), Geo.y(p.lat)) })
}

/** A quiet place (round 2, `SF11B`): a 10 dp dot, the accent at 45 percent with a 1.5 dp casing ring, in a 44 dp touch; never named. */
@Composable
private fun QuietDot(k: SheetInk, name: String, haptics: Haptics, at: () -> Offset, onTap: () -> Unit) {
    val px = with(LocalDensity.current) { 44.dp.toPx() }
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - px / 2).roundToInt(), (o.y - px / 2).roundToInt()) } }.size(44.dp)
        .semantics { role = Role.Button; contentDescription = name }.clickable { haptics.tick(.3f); onTap() }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(13.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)).padding(1.5.dp).clip(CircleShape).background(k.acc.copy(alpha = .45f)))
    }
}

/** A counted cluster (design section 3): a 40 dp accent circle with a 3 dp casing ring and an 8 dp halo, the count inside. */
@Composable
private fun ClusterDot(k: SheetInk, n: Int, haptics: Haptics, at: () -> Offset, onTap: () -> Unit) {
    val px = with(LocalDensity.current) { 56.dp.toPx() }
    val label = pluralStringResource(R.plurals.app_food_cluster_a11y, n, n.toString())
    Box(Modifier.atScreen { at().let { o -> IntOffset((o.x - px / 2).roundToInt(), (o.y - px / 2).roundToInt()) } }.size(56.dp).clip(CircleShape).background(k.acc.copy(alpha = .30f))
        .semantics { role = Role.Button; contentDescription = label }.clickable { haptics.tick(.3f); onTap() }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(46.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)), contentAlignment = Alignment.Center) {
            Box(Modifier.size(40.dp).clip(CircleShape).background(k.acc), contentAlignment = Alignment.Center) {
                Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.onAcc, maxLines = 1)
            }
        }
    }
}

/** A pin's name under it (design `SF11`): 12.5 bold ink with a halo, 4 dp below the 26 dp pin, centred; placed by [FoodLabels]. */
@Composable
private fun PinName(text: String, at: () -> Offset, k: SheetInk) {
    var w by remember(text) { mutableStateOf(0) }
    val dy = with(LocalDensity.current) { 17.dp.toPx() }
    Text(text, Modifier.atScreen { at().let { o -> IntOffset((o.x - w / 2f).roundToInt(), (o.y + dy).roundToInt()) } }.onSizeChanged { w = it.width },
        fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, maxLines = 1,
        style = androidx.compose.ui.text.TextStyle(color = k.ink, shadow = androidx.compose.ui.graphics.Shadow(k.halo, Offset.Zero, 6f)))
}

/** A chip of the sheet's head (design `SF10`): 44 high, filled with the accent when on, else a 1.5 dp line. */
@Composable
private fun FoodChipPill(text: String, on: Boolean, k: SheetInk, onClick: () -> Unit) {
    Box(Modifier.height(44.dp).clip(RoundedCornerShape(22.dp)).let { m -> if (on) m.background(k.acc) else m.border(1.5.dp, k.line, RoundedCornerShape(22.dp)) }
        .semantics { role = Role.Tab; selected = on }.clickable(onClick = onClick).padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 15.sp, color = if (on) k.onAcc else k.ink, maxLines = 1)
    }
}

/**
 * The ticket office has no coordinates in the data, only its point on the painted village (village.json `tickets`, from
 * buildings.json "Gondola Tickets"): the model point the picture's projection draws there, found by a search over the
 * village (to about 1 m), or null when no point lands within 6 px.
 */
internal fun ticketsAt(view: PeakData.View?, marks: VillageMarks?, scene: MapScene, near: List<FoodItem>): FloatArray? {
    val pr = view?.proj ?: return null
    val m = marks?.pins?.firstOrNull { it.kind == "tickets" } ?: return null
    if (near.isEmpty()) return null
    var lat = near.sumOf { it.place.lat } / near.size; var lon = near.sumOf { it.place.lon } / near.size
    var step = .0004; var best = Double.MAX_VALUE
    fun err(la: Double, lo: Double): Double {
        val z = scene.terrain.elev(Geo.x(lo), Geo.y(la)).toDouble()
        val o = pr.project(la, lo, z) ?: return Double.MAX_VALUE
        return kotlin.math.hypot((o.x - m.x).toDouble(), (o.y - m.y).toDouble())
    }
    repeat(4) {
        var bl = lat; var bo = lon
        for (i in -15..15) for (j in -15..15) { val e = err(lat + i * step, lon + j * step); if (e < best) { best = e; bl = lat + i * step; bo = lon + j * step } }
        lat = bl; lon = bo; step /= 8
    }
    return if (best <= 6.0) floatArrayOf(Geo.x(lon), Geo.y(lat)) else null
}

/**
 * UX pass part 4 and P.27 (30.11.2026), one movable map (L-1, decision 109, 13.12.2026): food and drink. A low sheet (peek
 * 214 dp, half 452, the place card 176) over the mountain, which keeps its gestures above the sheet. Three chips (All first):
 * the chip's places are pins with names and counted clusters, the rest quiet dots; every chip leaves the map free. One map on
 * the live model for every place (the village picture left this screen); a phone without the live model keeps the same pins
 * on the picture stage, which does not move. A row or a pin frames the place; X returns to the list at peek.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FoodScreen(
    scene: MapScene, data: PeakData?, mode: DayNight.Mode, now: Long, night: Boolean, haptics: Haptics,
    /** a pin to open on: [TICKETS] from the ski pass ("איפה הקופה?"), or a place from a station; selected with its name tag and the sheet low; null for the list. */
    focus: String? = null,
    /** the stage's screen point of a model point (x, y as `Geo`), or null when it is not on the screen; the pins follow it. */
    toScreen: (Float, Float) -> Offset? = { _, _ -> null },
    /** [Stage.framePoints] through the caller, which takes the live model for a moment when the picture cannot: points, top, bottom (fractions), zoom floor (m) */
    frame: (FloatArray, Float, Float, Float) -> Unit = { _, _, _, _ -> },
    /** the screen asks for the live model (the one movable map) while it is open */
    needLive: (Boolean) -> Unit = {},
    /** whether the live model can run here; without it the picture stage keeps the pins, chips and list, with no pan and no compass */
    canMove: Boolean = false,
    where: WhereUi? = null, onLocate: () -> Unit = {},
    northDeg: () -> Float = { 0f }, onNorth: () -> Unit = {},
    onBack: () -> Unit,
) {
    val context = LocalContext.current
    val places = LocalPlaces.current
    val k = remember(night) { SheetInk(night) }
    val geo = data?.geo
    // the painted village's projection stays for the app's split (inVillage) and the ticket office's point; its picture is not drawn here
    val view by produceState<PeakData.View?>(null, geo?.toList()) {
        if (geo == null) return@produceState
        value = withContext(Dispatchers.IO) { runCatching { PeakData.village(context.assets.open("redesign/village/village.json").bufferedReader().use { it.readText() }, geo) }.getOrNull() }
    }
    val marks by produceState<VillageMarks?>(null) {
        value = withContext(Dispatchers.IO) { runCatching { VillageMarks.parse(context.assets.open("redesign/village/village.json").bufferedReader().use { it.readText() }) }.getOrNull() }
    }
    val ready = view != null || geo == null
    val all = remember(view, places, scene) { foodItems(places, scene, view).orEmpty() }
    val tickets by produceState<FloatArray?>(null, view, marks, all) {
        value = withContext(Dispatchers.Default) { runCatching { ticketsAt(view, marks, scene, all.filter { it.inVillage }) }.getOrNull() }
    }
    val counts = remember(all) { FoodLabels.counts(all.map { it.inVillage }) }
    var chip by remember { mutableStateOf(FoodChip.ALL) }
    var sel by remember { mutableStateOf(focus) }
    // "איפה אני": the reading in metres, once a place is known; the list is then sorted by distance from it
    val ws = where?.where?.state
    val you = (ws as? io.github.pini236.skiapp.map.WhereAmI.State.Fixed)?.takeIf { where != null && !where.away(it) }
    val sorted = remember(all, you?.x, you?.y) { if (you != null) FoodMap.byDistance(all, you.x, you.y) else all }
    val shown = sorted.filter { FoodLabels.inFocus(it.inVillage, chip) }
    val chosen = all.firstOrNull { it.place.id == sel }
    val ticketSel = sel == TICKETS
    androidx.activity.compose.BackHandler { if (sel != null) sel = null else onBack() }
    val dens = LocalDensity.current
    val reduced = remember { io.github.pini236.skiapp.ui.Motion.reduced(context) }
    // the sheet: peek or half (the user's), the card height while a place is chosen; dragged by its head
    var base by remember { mutableStateOf(FoodMap.PEEK_DP) }
    var drag by remember { mutableStateOf<Float?>(null) }
    val card = chosen != null || ticketSel
    val target = if (card) FoodMap.CARD_DP else (drag ?: base)
    val sheetDp by androidx.compose.animation.core.animateFloatAsState(target, if (drag != null || reduced) androidx.compose.animation.core.snap() else androidx.compose.animation.core.tween(250), label = "foodSheet")
    // the one movable map runs on the live model in every chip, rendering only when something moves
    LaunchedEffect(canMove) { needLive(canMove) }
    androidx.compose.runtime.DisposableEffect(Unit) { onDispose { needLive(false) } }
    // L-6 (13.12.2026): a pin's screen point is read when it is placed (the layout phase of the frame the picture is drawn in),
    // from the stage's pose of that frame: one pose for the picture and every pin, no copy of it. Before, the point was taken
    // in composition from [pinXY], which this loop fills after the frame's composition: the pins were placed a frame late,
    // so they slid behind the picture and its station marks while the map moved. [pinXY] now only decides which pins show
    // (and the labels, once the camera has rested 150 ms, architect condition 3); [moved] wakes the placement on the live
    // model, whose pose is not snapshot state.
    val n = all.size + 1 // the ticket office last
    val pinXY = remember(all) { FloatArray(n * 2) { Float.NaN } }
    val mxy = remember(all, tickets) {
        FloatArray(n * 2) { j -> val i = j / 2; if (i < all.size) (if (j % 2 == 0) Geo.x(all[i].place.lon) else Geo.y(all[i].place.lat)) else tickets?.get(j % 2) ?: Float.NaN }
    }
    val moved = remember { androidx.compose.runtime.mutableIntStateOf(0) }
    var rest by remember { androidx.compose.runtime.mutableIntStateOf(0) }
    // QA only: where each pin was last placed, checked against the stage's pose when the frame is drawn (L-6 evidence)
    val placed = remember(all) { FloatArray(n * 2) { Float.NaN } }
    val drift = remember { floatArrayOf(0f) }
    /** pin [i]'s screen point now: called in placement only */
    fun live(i: Int): Offset {
        moved.intValue
        val x = mxy[i * 2]; val y = mxy[i * 2 + 1]
        val o = (if (x.isNaN()) null else toScreen(x, y)) ?: Offset(Float.NaN, Float.NaN)
        placed[i * 2] = o.x; placed[i * 2 + 1] = o.y
        return o
    }
    LaunchedEffect(mxy) {
        var last = 0L; var dirty = true
        while (true) {
            val t = withFrameNanos { it }
            var ch = false
            for (i in 0 until n) {
                val px = mxy[i * 2]; val py = mxy[i * 2 + 1]
                val o = if (px.isNaN()) null else toScreen(px, py)
                val nx = o?.x ?: Float.NaN; val ny = o?.y ?: Float.NaN
                if (!(nx == pinXY[i * 2] || (nx.isNaN() && pinXY[i * 2].isNaN())) || !(ny == pinXY[i * 2 + 1] || (ny.isNaN() && pinXY[i * 2 + 1].isNaN()))) { pinXY[i * 2] = nx; pinXY[i * 2 + 1] = ny; ch = true }
            }
            if (ch) { moved.intValue++; last = t; dirty = true }
            else if (dirty && t - last > 150_000_000L) {
                dirty = false; rest++
                if (io.github.pini236.skiapp.qa.Qa.enabled) { io.github.pini236.skiapp.qa.Qa.log("redesign food drift max ${"%.1f".format(java.util.Locale.ROOT, drift[0])} px"); drift[0] = 0f }
            }
        }
    }
    val compassNorth by produceState(0f, canMove) { while (canMove) { value = northDeg(); kotlinx.coroutines.delay(120) } }
    val composed = BooleanArray(n) // the pins composed this time (QA's check skips the rest)
    BoxWithConstraints(Modifier.fillMaxSize().then(if (!io.github.pini236.skiapp.qa.Qa.enabled) Modifier else Modifier.drawWithContent {
        drawContent()
        // after this frame's placement, in its draw: the pose the picture draws with now against where each pin was placed
        moved.intValue
        for (i in 0 until n) {
            val px = placed[i * 2]; if (!composed[i] || px.isNaN() || mxy[i * 2].isNaN()) continue
            val o = toScreen(mxy[i * 2], mxy[i * 2 + 1]) ?: continue
            drift[0] = maxOf(drift[0], kotlin.math.hypot(o.x - px, o.y - placed[i * 2 + 1]))
        }
    })) {
        composed.fill(false)
        val maxH = maxHeight.value
        val wPx = with(dens) { maxWidth.toPx() }
        val topLimit = with(dens) { FoodMap.TOP_DP.dp.toPx() }
        val sheetTopPx = with(dens) { (maxHeight - sheetDp.dp).toPx() }
        val gapPx = with(dens) { FoodMap.PIN_GAP_DP.dp.toPx() }
        val pinR = with(dens) { 13.dp.toPx() }
        fun topFrac() = FoodMap.TOP_DP / maxH
        fun bottomFrac(h: Float) = (1f - (h + FoodMap.PIN_GAP_DP + 20f) / maxH).coerceIn(.3f, .95f)
        fun frameItems(items: List<FoodItem>, h: Float, floor: Float, me: Boolean = false) {
            val pts = (if (me && you != null) floatArrayOf(you.x, you.y) else FloatArray(0)) + FoodMap.points(items)
            if (pts.isNotEmpty()) frame(pts, topFrac(), bottomFrac(h), floor)
        }
        // the opening (design section 3): a place asked for frames it (below); with a location, me and my nearest places;
        // without, the village; the chip stays "All". Once a location comes, it frames me, unless a place is open.
        LaunchedEffect(ready, you != null) {
            if (!ready || all.isEmpty() || sel != null) return@LaunchedEffect
            when (FoodLabels.opening(null, you != null)) {
                FoodLabels.Open.Near -> frameItems(sorted.take(3), sheetDp.coerceAtLeast(FoodMap.PEEK_DP), FoodMap.MANY_PLACES_M, me = true)
                else -> frameItems(all.filter { it.inVillage }.ifEmpty { all }, FoodMap.PEEK_DP, FoodMap.MANY_PLACES_M)
            }
        }
        // a chosen place (a row, a pin, a dot, or the place the screen opened on)
        LaunchedEffect(sel, chosen != null, tickets != null) {
            chosen?.let { frameItems(listOf(it), FoodMap.CARD_DP, FoodMap.ONE_PLACE_M) }
            if (ticketSel) tickets?.let { frame(it, topFrac(), bottomFrac(FoodMap.CARD_DP), FoodMap.ONE_PLACE_M) }
        }
        // the labels, in dp as the fixture's px, over the free map between the top buttons and the sheet
        val d = dens.density
        val labels = remember(rest, chip, all, (sheetTopPx / d).toInt(), wPx) {
            val pins = ArrayList<FoodLabels.Pin>(all.size)
            for ((i, f) in all.withIndex()) if (!pinXY[i * 2].isNaN()) pins += FoodLabels.Pin(f.place.id, pinXY[i * 2] / d, pinXY[i * 2 + 1] / d, FoodLabels.area(f.inVillage))
            val w = wPx / d; val y0 = topLimit / d; val y1 = (sheetTopPx - gapPx) / d
            // the scale at the village (its places' middle): clusters only when the view is really far (L-5)
            val vil = all.filter { it.inVillage }.ifEmpty { all }
            val sc = if (vil.isEmpty()) Float.NaN else FoodLabels.scaleAt(vil.sumOf { Geo.x(it.place.lon).toDouble() }.toFloat() / vil.size,
                vil.sumOf { Geo.y(it.place.lat).toDouble() }.toFloat() / vil.size, d, toScreen)
            FoodLabels.food(pins, chip, w / 2f, (y0 + y1) / 2f, 0f, y0, w, y1, sc)
        }
        val quiet = remember(labels) { labels.quiet.toHashSet() }
        val clustered = remember(labels) { labels.clusters.flatMap { it.ids }.toHashSet() }
        val named = remember(labels) { labels.named.toHashSet() }
        val index = remember(all) { all.withIndex().associate { (i, f) -> f.place.id to i } }
        LaunchedEffect(labels) { if (rest > 0) io.github.pini236.skiapp.qa.Qa.log("redesign food labels ${chip.key} clusters ${labels.clusters.size} named ${labels.named.size} quiet ${labels.quiet.size} off ${labels.off.size}") }
        // the map above the sheet takes its own gestures: no scrim, no cover; quiet dots first, so a pin in focus wins a touch on both
        @Suppress("UNUSED_VARIABLE") val tick = moved.intValue
        // L-5: no clusters at the usual zoom, so pins can overlap; a touch on any of them takes the nearest pin shown within 22 dp
        val shownPins = ArrayList<Int>(n)
        val reach = with(dens) { 22.dp.toPx() }
        fun nearest(s: Offset) {
            var best = -1; var bd = Float.MAX_VALUE
            for (i in shownPins) { val o = live(i); if (o.x.isNaN()) continue; val dd = kotlin.math.hypot(o.x - s.x, o.y - s.y); if (dd < bd) { bd = dd; best = i } }
            if (best < 0 || bd > reach * 1.5f) return
            sel = if (best == all.size) TICKETS else all[best].place.id
        }
        for ((i, f) in all.withIndex()) {
            val id = f.place.id
            if (id !in quiet || id == sel) continue
            val o = Offset(pinXY[i * 2], pinXY[i * 2 + 1])
            if (!FoodMap.pinShown(o.x, o.y, wPx, topLimit, sheetTopPx, gapPx, pinR)) continue
            composed[i] = true; QuietDot(k, "⁦${f.place.name}⁩", haptics, { live(i) }) { sel = id }
        }
        if (!ticketSel && chip != FoodChip.MOUNTAIN) {
            val o = Offset(pinXY[all.size * 2], pinXY[all.size * 2 + 1])
            if (FoodMap.pinShown(o.x, o.y, wPx, topLimit, sheetTopPx, gapPx, pinR)) { shownPins += all.size; PinDot(k.ink, Icons.pin, null, false, k, haptics, { live(all.size) }, { sel = TICKETS }, ::nearest) }
        }
        for ((i, f) in all.withIndex()) {
            val id = f.place.id; val on = id == sel
            if (!on && (id in quiet || id in clustered)) continue
            val o = Offset(pinXY[i * 2], pinXY[i * 2 + 1])
            if (!FoodMap.pinShown(o.x, o.y, wPx, topLimit, sheetTopPx, gapPx, pinR)) continue
            composed[i] = true; if (!on) shownPins += i
            PinDot(kindColor(f.place.kind), kindIcon(f.place.kind), null, on, k, haptics, { live(i) }, { sel = id }, if (on) null else ::nearest)
            if (on) NameTag("⁦${f.place.name}⁩", { live(i) }, k, night)
            else if (id in named && sel == null) PinName("⁦${f.place.name}⁩", { live(i) }, k)
        }
        // the clusters follow their members every frame; a tap zooms to fit them
        for (c in labels.clusters) {
            var sx = 0f; var sy = 0f; var m = 0
            for (id in c.ids) { val i = index[id] ?: continue; if (!pinXY[i * 2].isNaN()) { sx += pinXY[i * 2]; sy += pinXY[i * 2 + 1]; m++ } }
            if (m == 0) continue
            val o = Offset(sx / m, sy / m)
            if (!FoodMap.pinShown(o.x, o.y, wPx, topLimit, sheetTopPx, gapPx, pinR)) continue
            val members = c.ids.mapNotNull { id -> index[id] }
            ClusterDot(k, c.n, haptics, {
                var ax = 0f; var ay = 0f; var am = 0
                for (j in members) { val q = live(j); if (!q.x.isNaN()) { ax += q.x; ay += q.y; am++ } }
                if (am == 0) o else Offset(ax / am, ay / am)
            }) { frameItems(c.ids.mapNotNull { id -> index[id]?.let { all[it] } }, sheetDp, FoodMap.ONE_PLACE_M) }
        }
        // QA only (fix 2): the cyan square of [QaDragMark], above every pin, read when placed like them
        if (io.github.pini236.skiapp.qa.Qa.enabled && canMove) {
            val vil = all.filter { it.inVillage }.ifEmpty { all }
            if (vil.isNotEmpty()) {
                val qx = vil.sumOf { Geo.x(it.place.lon).toDouble() }.toFloat() / vil.size
                val qy = vil.sumOf { Geo.y(it.place.lat).toDouble() }.toFloat() / vil.size - 400f
                androidx.compose.runtime.DisposableEffect(qx, qy) { QaDragMark.at = floatArrayOf(qx, qy, 4f); onDispose { QaDragMark.at = null } }
                Box(Modifier.atScreen { moved.intValue; toScreen(qx, qy)?.let { IntOffset(kotlin.math.round(it.x + 30f).toInt() - 10, kotlin.math.round(it.y).toInt() - 10) } ?: IntOffset(-5000, -5000) }
                    .size(with(dens) { 20.toDp() }).background(Color(0xFF00FFFF)))
            }
        }
        if (ticketSel) {
            val o = Offset(pinXY[all.size * 2], pinXY[all.size * 2 + 1])
            if (!o.x.isNaN()) { PinDot(k.ink, Icons.pin, null, true, k, haptics, { live(all.size) }, null); NameTag(stringResource(R.string.app_vill_pin_tickets), { live(all.size) }, k, night) }
        }
        // back, at the top start corner; the compass at the top end corner (a tap turns north up)
        Box(Modifier.align(Alignment.TopStart).statusBarsPadding().padding(start = 12.dp, top = 8.dp).size(44.dp).shadow(8.dp, CircleShape, clip = false).clip(CircleShape)
            .background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, CircleShape).semantics { role = Role.Button }
            .clickable { haptics.tick(.3f); if (sel != null) sel = null else onBack() }, contentAlignment = Alignment.Center) {
            Icon(Icons.back, stringResource(R.string.app_vill_back), Modifier.size(22.dp), tint = k.ink)
        }
        if (canMove) {
            val north = stringResource(R.string.app_map_north_a11y)
            Box(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(end = 12.dp, top = 8.dp)) {
                Round(k, Modifier.semantics { contentDescription = north; role = Role.Button }.clickable {
                    haptics.tick(.3f); onNorth()
                }) { Canvas(Modifier.size(20.dp).rotate(compassNorth)) { compass(k.ink, Color(0xFFE5352B)) } }
            }
            // "איפה אני" rides 12 dp above the sheet's top edge, at the end side, and moves with it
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
        val top = sheetShape()
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().height(sheetDp.dp)
            .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
            // a touch on the sheet stays on the sheet; a touch above it goes to the mountain
            .pointerInput(Unit) { detectTapGestures { } }
            .navigationBarsPadding().padding(start = 18.dp, end = 18.dp, top = 10.dp, bottom = 10.dp)) {
            Column(Modifier.fillMaxWidth().draggable(rememberDraggableState { dd -> if (!card) drag = ((drag ?: base) - dd / dens.density).coerceIn(FoodMap.PEEK_DP, FoodMap.HALF_DP) },
                Orientation.Vertical, enabled = !card, onDragStarted = { drag = base }, onDragStopped = { v -> val h = drag ?: base; base = FoodMap.settle(h, -v / dens.density); drag = null })) {
                Box(Modifier.align(Alignment.CenterHorizontally).size(38.dp, 5.dp).clip(RoundedCornerShape(3.dp)).background(k.line))
                if (ticketSel) TicketHead(k) { sel = null; base = FoodMap.PEEK_DP }
                else if (chosen != null) PlaceHead(chosen, k, context) { sel = null; base = FoodMap.PEEK_DP }
                else {
                    Text(stringResource(R.string.app_vill_food), Modifier.padding(top = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)
                    // three chips, "All" first; the English row uses the short place labels so it never scrolls sideways, and wraps if still too wide
                    FlowRow(Modifier.padding(top = 8.dp, bottom = 4.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        fun pick(c: FoodChip, items: List<FoodItem>) { haptics.tick(.3f); chip = c; sel = null; frameItems(items.ifEmpty { all }, sheetDp, FoodMap.MANY_PLACES_M) }
                        FoodChipPill(stringResource(R.string.app_food_all, counts[0].toString()), chip == FoodChip.ALL, k) { pick(FoodChip.ALL, all) }
                        FoodChipPill(stringResource(R.string.app_food_chip_village_short, counts[1].toString()), chip == FoodChip.VILLAGE, k) { pick(FoodChip.VILLAGE, all.filter { it.inVillage }) }
                        FoodChipPill(stringResource(R.string.app_food_chip_rest_short, counts[2].toString()), chip == FoodChip.MOUNTAIN, k) { pick(FoodChip.MOUNTAIN, all.filter { !it.inVillage }) }
                    }
                }
            }
            if (!card) Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
                if (shown.isEmpty()) Text(stringResource(R.string.places_none), Modifier.padding(vertical = 14.dp), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
                for (f in shown) FoodRow(f, k) { haptics.tick(.3f); sel = f.place.id }
                Text(stringResource(R.string.places_check) + " · " + (places?.attribution?.substringBefore(", http")?.replace("(c)", "©")?.takeIf { it.isNotBlank() } ?: "© OpenStreetMap"), Modifier.padding(top = 10.dp), fontFamily = Gudi, fontSize = 11.5.sp, color = k.ink2)
            }
        }
    }
}

private fun kindColor(kind: String) = if (kind == "cafe") CAFE_COL else FOOD_COL
private fun kindIcon(kind: String): ImageVector = if (kind == "cafe") Icons.cup else Icons.fork

@Composable
private fun kindText(kind: String) = stringResource(if (kind == "cafe") R.string.places_kind_cafe else R.string.places_kind_food)

@Composable
private fun whereText(w: FoodWhere): String = when (w) {
    is FoodWhere.FromLift -> stringResource(R.string.app_food_from_lift, w.metres.toString(), w.lift)
    is FoodWhere.NearTop -> if (w.lift.isBlank()) stringResource(R.string.places_near_top) else stringResource(R.string.app_food_near_top, w.lift)
    is FoodWhere.NearBottom -> if (w.lift.isBlank()) stringResource(R.string.places_near_bottom) else stringResource(R.string.app_food_near_bottom, w.lift)
    is FoodWhere.OnRun -> stringResource(R.string.app_food_on_run, w.lift)
    FoodWhere.None -> ""
}

@Composable
private fun FoodRow(item: FoodItem, k: SheetInk, onClick: () -> Unit) {
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 58.dp).semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onClick),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(36.dp).clip(CircleShape).background(kindColor(item.place.kind)), contentAlignment = Alignment.Center) { Icon(kindIcon(item.place.kind), null, Modifier.size(19.dp), tint = Color.White) }
            Column(Modifier.weight(1f)) {
                Text("⁦${item.place.name}⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(listOf(kindText(item.place.kind), whereText(item.where)).filter { s -> s.isNotEmpty() }.joinToString(" · "), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Icon(Icons.forward, null, Modifier.size(18.dp), tint = k.ink2)
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
    }
}

@Composable
private fun PlaceHead(item: FoodItem, k: SheetInk, context: android.content.Context, onClose: () -> Unit) {
    val name = item.place.name.orEmpty()
    Row(Modifier.padding(top = 8.dp).fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(44.dp).clip(CircleShape).background(kindColor(item.place.kind)), contentAlignment = Alignment.Center) { Icon(kindIcon(item.place.kind), null, Modifier.size(22.dp), tint = Color.White) }
        Column(Modifier.weight(1f)) {
            Text("⁦$name⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
            Text(listOf(kindText(item.place.kind), whereText(item.where)).filter { s -> s.isNotEmpty() }.joinToString(" · "), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
            if (item.place.seasonal) Text(stringResource(R.string.places_seasonal), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
        }
        Box(Modifier.size(44.dp).clip(CircleShape).semantics { role = Role.Button }.clickable(onClick = onClose), contentAlignment = Alignment.Center) { Icon(Icons.x, stringResource(R.string.app_vill_back), Modifier.size(20.dp), tint = k.ink) }
    }
    Row(Modifier.padding(top = 10.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.weight(1f).height(46.dp).clip(RoundedCornerShape(23.dp)).background(k.acc).semantics { role = Role.Button }.clickable {
            val uri = Uri.parse("geo:${item.place.lat},${item.place.lon}?q=${item.place.lat},${item.place.lon}(${Uri.encode(name)})")
            runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
        }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
            Icon(Icons.forward, null, Modifier.size(18.dp), tint = k.onAcc)
            Text(stringResource(R.string.app_food_navigate), Modifier.padding(start = 6.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.onAcc)
        }
        Row(Modifier.weight(1f).height(46.dp).clip(RoundedCornerShape(23.dp)).border(1.dp, k.line, RoundedCornerShape(23.dp)).semantics { role = Role.Button }.clickable {
            val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "$name\nhttps://www.google.com/maps/search/?api=1&query=${item.place.lat},${item.place.lon}")
            runCatching { context.startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
        }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
            Icon(Icons.share, null, Modifier.size(18.dp), tint = k.ink)
            Text(stringResource(R.string.app_food_share), Modifier.padding(start = 6.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
        }
    }
}
