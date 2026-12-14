package io.github.pini236.skiapp.redesign

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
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
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.services.Cam
import io.github.pini236.skiapp.services.CamsState
import io.github.pini236.skiapp.services.LocalServices
import io.github.pini236.skiapp.services.Services
import io.github.pini236.skiapp.services.UsefulRules
import io.github.pini236.skiapp.ui.Icons
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.math.roundToInt

/**
 * The cameras chip on the mountain's top row (SC10): the shelf's Chip (36, the surface and a 1 dp line; ink when on), the camera
 * glyph and `מצלמות חיות`, a red dot when at least one is live (only from a server reading; none exists yet). A 44 dp touch.
 */
@Composable
internal fun CamsChip(on: Boolean, state: CamsState, k: SheetInk, onClick: () -> Unit) {
    val title = stringResource(R.string.app_cams_title)
    val fg = if (on) (if (k.night) Color(0xFF0F1828) else Color.White) else k.ink
    androidx.compose.runtime.DisposableEffect(Unit) { onDispose { WnBlockers.clear(WnBlockers.CAMS) } }
    // its box for the "new" marks' rule (the stars keep off it, as off the Kobi side pill)
    Box(Modifier.heightIn(min = 44.dp).onGloballyPositioned { c -> val b = c.boundsInRoot(); WnBlockers.set(WnBlockers.CAMS, b.left, b.top, b.right, b.bottom) }
        .semantics { role = Role.Switch; selected = on; contentDescription = title }.clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Row(Modifier.height(36.dp).shadow(6.dp, RoundedCornerShape(18.dp), clip = false).clip(RoundedCornerShape(18.dp)).background(if (on) k.ink else k.surf.copy(alpha = 1f))
            .let { if (on) it else it.border(1.dp, k.line, RoundedCornerShape(18.dp)) }.padding(horizontal = 12.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(UsefulGlyphs.camera, null, Modifier.size(16.dp), tint = fg)
            Text(title, fontFamily = Gudi, fontWeight = if (on) FontWeight.Bold else FontWeight.Medium, fontSize = 13.sp, color = fg, maxLines = 1)
            if (UsefulRules.camsLive(state) > 0) Box(Modifier.size(8.dp).clip(CircleShape).background(HELP_RED))
        }
    }
}

/** What a camera is near: the lift (`ליד הרכבל {lift}`) or the place (`ליד {place}`); never a position. */
@Composable
private fun nearLine(c: Cam): String = when {
    c.lift != null -> stringResource(R.string.app_cam_near_lift, c.lift)
    c.place != null -> stringResource(R.string.app_cam_near_place, "⁦${c.place}⁩")
    else -> ""
}

/**
 * Our own mountain picture near each camera (SC11, Pini: "our mountain picture inside each camera thumbnail"): a crop of the picture
 * stage's hero image (the app's own painting, never MTA's) around the camera's anchor, built once when the mode opens.
 */
private fun thumbs(context: android.content.Context, data: PeakData?, scene: MapScene, cams: List<Cam>, night: Boolean): Map<String, ImageBitmap> {
    val v = data?.hero ?: return emptyMap()
    val pr = v.proj ?: return emptyMap()
    val path = v.images[if (night) "night" else "morning"] ?: v.images.values.firstOrNull() ?: return emptyMap()
    val bmp = context.assets.open("redesign/$path").use { BitmapFactory.decodeStream(it) } ?: return emptyMap()
    val k = bmp.width / v.w
    val out = HashMap<String, ImageBitmap>()
    for (c in cams) {
        val z = scene.terrain.elev(c.x, c.y).toDouble()
        val o = pr.project(Geo.lat(c.y), Geo.lon(c.x), z) ?: continue
        val w = (96f * k).roundToInt().coerceAtMost(bmp.width); val h = (72f * k).roundToInt().coerceAtMost(bmp.height)
        val x0 = (o.x * k - w / 2f).roundToInt().coerceIn(0, bmp.width - w); val y0 = (o.y * k - h / 2f).roundToInt().coerceIn(0, bmp.height - h)
        out[c.id] = android.graphics.Bitmap.createBitmap(bmp, x0, y0, w, h).asImageBitmap()
    }
    bmp.recycle()
    return out
}

/**
 * The cameras mode (SC11 to SC13): the food screen's pattern on the mountain. The chip turned ink at the top, four camera pins (the
 * same pin family, the camera glyph) each inside a dashed accent ring "about here", the chosen one 40 with its name tag. The sheet:
 * the title and its line, four thumbnails of our own picture near each camera, the chosen one's name, near line and state, and one
 * button to MTA's cameras page (no stream in the app). States: no reading (no state shown; the only one today), none live (grey,
 * dashed, the quiet button), some live (the record red dot and `משדרת עכשיו`).
 */
@Composable
internal fun CamsScreen(
    scene: MapScene, data: PeakData?, night: Boolean, haptics: Haptics,
    state: CamsState = CamsState.NoReading,
    toScreen: (Float, Float) -> Offset? = { _, _ -> null },
    frame: (FloatArray, Float, Float, Float) -> Unit = { _, _, _, _ -> },
    needLive: (Boolean) -> Unit = {},
    canMove: Boolean = false,
    startSel: String? = null,
    onBack: () -> Unit,
) {
    val context = LocalContext.current
    val svc = LocalServices.current
    val stationPlaces = io.github.pini236.skiapp.places.LocalPlaces.current
    val cams = remember(svc, scene, stationPlaces) { UsefulRules.cams(svc?.cams.orEmpty(), scene.runs.lifts, stationPlaces) }
    val url = svc?.camsUrl ?: Services.CAMS_URL
    val k = remember(night) { SheetInk(night) }
    var sel by remember { mutableStateOf(startSel ?: cams.firstOrNull()?.id) }
    val chosen = cams.firstOrNull { it.id == sel }
    val live = (state as? CamsState.SomeLive)?.live.orEmpty()
    androidx.activity.compose.BackHandler { onBack() }
    LaunchedEffect(canMove) { needLive(canMove) }
    androidx.compose.runtime.DisposableEffect(Unit) { onDispose { needLive(false) } }
    LaunchedEffect(Unit) { Qa.log("redesign cams open ${cams.size} ${state.javaClass.simpleName}") }
    val pics by produceState<Map<String, ImageBitmap>>(emptyMap(), cams, night, data) {
        value = withContext(Dispatchers.IO) { runCatching { thumbs(context, data, scene, cams, night) }.getOrDefault(emptyMap()) }
    }
    val moved = remember { mutableIntStateOf(0) }
    val xy = remember(cams) { FloatArray(cams.size * 2) { Float.NaN } }
    LaunchedEffect(cams) {
        while (true) {
            withFrameNanos { }
            var ch = false
            for ((i, c) in cams.withIndex()) {
                val o = toScreen(c.x, c.y); val nx = o?.x ?: Float.NaN; val ny = o?.y ?: Float.NaN
                if (nx.toBits() != xy[i * 2].toBits() || ny.toBits() != xy[i * 2 + 1].toBits()) { xy[i * 2] = nx; xy[i * 2 + 1] = ny; ch = true }
            }
            if (ch) moved.intValue++
        }
    }
    fun at(i: Int): Offset { moved.intValue; return toScreen(cams[i].x, cams[i].y) ?: Offset(Float.NaN, Float.NaN) }
    val sheetDp = 318f
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val maxH = maxHeight.value
        val dens = LocalDensity.current
        // the view rises so the four cameras sit above the sheet (450 ms, the stage's own move)
        LaunchedEffect(cams.size) {
            if (cams.isEmpty()) return@LaunchedEffect
            val pts = FloatArray(cams.size * 2) { j -> if (j % 2 == 0) cams[j / 2].x else cams[j / 2].y }
            frame(pts, (FoodMap.TOP_DP + 50f) / maxH, (1f - (sheetDp + 40f) / maxH).coerceIn(.3f, .95f), FoodMap.MANY_PLACES_M)
        }
        @Suppress("UNUSED_VARIABLE") val tick = moved.intValue
        val sheetTopPx = with(dens) { (maxHeight - sheetDp.dp).toPx() }
        val ringPx = with(dens) { 34.dp.toPx() }
        for ((i, c) in cams.withIndex()) {
            if (xy[i * 2].isNaN() || xy[i * 2 + 1] > sheetTopPx) continue
            val on = c.id == sel
            val near = nearLine(c)
            val a11y = stringResource(R.string.app_cam_mark_a11y, c.name, near)
            // the dashed "about here" ring: MTA gives no position, so the pin never claims a point
            val about = stringResource(R.string.app_cam_about_here)
            Box(Modifier.atScreen { at(i).let { o -> IntOffset((o.x - ringPx).roundToInt(), (o.y - ringPx).roundToInt()) } }.size(68.dp)
                .semantics { contentDescription = about }.drawBehind {
                    drawCircle(k.acc.copy(alpha = .10f), size.minDimension / 2f)
                    drawCircle(k.acc, size.minDimension / 2f - 1.dp.toPx(), style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 5.dp.toPx()))))
                })
            UPin(if (c.id in live) HELP_RED else k.ink, on, k, haptics, a11y, { at(i) }, { sel = c.id; Qa.log("redesign cams sel ${c.id}") }) { sz ->
                Icon(UsefulGlyphs.camera, null, Modifier.size(sz.dp), tint = if (c.id in live) k.onRed else if (k.night) Color(0xFF0F1828) else Color.White)
            }
            if (on) UNameTag(c.name, { at(i) }, k)
        }
        // the chip, turned ink, at the top start; a tap (or back) leaves the mode
        Box(Modifier.align(Alignment.TopStart).statusBarsPadding().padding(start = 12.dp, top = 8.dp)) {
            CamsChip(true, state, k) { haptics.tick(.3f); onBack() }
        }
        val top = sheetShape()
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().height(sheetDp.dp)
            .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
            .pointerInput(Unit) { detectTapGestures { } }
            .navigationBarsPadding().padding(start = 18.dp, end = 18.dp, top = 10.dp, bottom = 12.dp)) {
            Box(Modifier.align(Alignment.CenterHorizontally).size(38.dp, 5.dp).clip(RoundedCornerShape(3.dp)).background(k.line))
            Row(Modifier.padding(top = 8.dp).fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(stringResource(R.string.app_cams_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)
                    val line = when (state) {
                        CamsState.NoReading -> stringResource(R.string.app_cams_sheet_sub, cams.size.toString())
                        CamsState.NoneLive -> stringResource(R.string.app_cams_off)
                        is CamsState.SomeLive -> stringResource(R.string.app_cams_live_n, live.size.toString())
                    }
                    Text(line, fontFamily = Gudi, fontSize = 13.sp, color = if (state is CamsState.SomeLive) HELP_RED else k.ink2)
                }
                Box(Modifier.size(44.dp).clip(CircleShape).semantics { role = Role.Button }.clickable { haptics.tick(.3f); onBack() }, contentAlignment = Alignment.Center) {
                    Icon(Icons.x, stringResource(R.string.app_vill_back), Modifier.size(20.dp), tint = k.ink)
                }
            }
            // four thumbnails like the run card's videos (80 x 60, radius 12), the chosen with the 3 dp accent ring
            Row(Modifier.padding(top = 10.dp).fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                for (c in cams) {
                    val on = c.id == sel
                    val off = state is CamsState.NoneLive || (state is CamsState.SomeLive && c.id !in live)
                    val shape = RoundedCornerShape(12.dp)
                    val a11y = stringResource(R.string.app_cam_mark_a11y, c.name, nearLine(c))
                    Column(Modifier.width(84.dp).semantics(mergeDescendants = true) { role = Role.Button; selected = on; contentDescription = a11y }
                        .clickable { haptics.tick(.3f); sel = c.id; Qa.log("redesign cams sel ${c.id}") }, horizontalAlignment = Alignment.CenterHorizontally) {
                        Box(Modifier.size(84.dp, 64.dp).let { if (on) it.border(3.dp, k.acc, RoundedCornerShape(14.dp)) else it }.padding(2.dp).clip(shape)
                            .background(k.line), contentAlignment = Alignment.Center) {
                            val pic = pics[c.id]
                            if (pic != null) Image(pic, null, Modifier.fillMaxSize().alpha(if (off) .38f else 1f), contentScale = ContentScale.Crop,
                                colorFilter = if (off) ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) }) else null)
                            else Icon(UsefulGlyphs.camera, null, Modifier.size(22.dp), tint = k.ink2)
                            if (off) Canvas(Modifier.fillMaxSize()) {
                                drawRoundRect(k.ink2, cornerRadius = androidx.compose.ui.geometry.CornerRadius(12.dp.toPx()),
                                    style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(5.dp.toPx(), 4.dp.toPx()))))
                            }
                            if (c.id in live) Box(Modifier.align(Alignment.TopEnd).padding(6.dp).size(9.dp).clip(CircleShape).background(HELP_RED).border(1.5.dp, Color.White, CircleShape))
                        }
                        Text(c.name, Modifier.padding(top = 4.dp), fontFamily = Gudi, fontWeight = if (on) FontWeight.Bold else FontWeight.Medium, fontSize = 12.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }
            }
            chosen?.let { c ->
                Text(c.name, Modifier.padding(top = 10.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink, maxLines = 1)
                val st = when {
                    state is CamsState.NoReading -> null
                    c.id in live -> true
                    else -> false
                }
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(nearLine(c), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    if (st != null) {
                        Text("·", fontSize = 12.5.sp, color = k.ink2)
                        if (st) Box(Modifier.size(8.dp).clip(CircleShape).background(HELP_RED))
                        else Box(Modifier.size(8.dp).clip(CircleShape).border(1.5.dp, k.ink2, CircleShape))
                        Text(stringResource(if (st) R.string.app_cam_live else R.string.app_cam_off), fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 12.5.sp,
                            color = if (st) HELP_RED else k.ink2, maxLines = 1)
                    }
                }
            }
            Box(Modifier.weight(1f))
            // one button: watch on MTA (accent 52), or the outlined cameras page when none is live; MTA's page in the browser.
            // A camera with its own stream (Pini, 14.12.2026: Soliko and Kudebi on YouTube) opens that url instead, labelled by its source.
            val ownCam = chosen?.takeIf { it.url != null }
            val own = ownCam?.url
            val quiet = own == null && state is CamsState.NoneLive
            Box(Modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(26.dp))
                .let { if (quiet) it.border(1.dp, k.line, RoundedCornerShape(26.dp)) else it.background(k.acc) }
                .semantics { role = Role.Button }.clickable { haptics.tick(.3f); Qa.log(if (own != null) "redesign cams own ${ownCam?.id}" else "redesign cams mta"); openMta(context, own ?: url) },
                contentAlignment = Alignment.Center) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(if (own != null) "\u2066${ownCam?.source ?: ownCam?.name}\u2069" else stringResource(if (quiet) R.string.app_cams_page else R.string.app_cam_watch),
                        fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp,
                        color = if (quiet) k.ink else k.onAcc)
                    Icon(Icons.out, null, Modifier.size(17.dp), tint = if (quiet) k.ink else k.onAcc)
                }
            }
        }
    }
}

/** MTA's cameras page, or a camera's own public stream, in the phone's browser or app (no stream, picture or embedding inside our app). */
private fun openMta(context: android.content.Context, url: String) {
    runCatching { context.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(url)).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) }
}
