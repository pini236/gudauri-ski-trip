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
    /** qa only: open with the chosen camera's stream already playing */
    startPlay: Boolean = false,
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
    // the in-app player (C-Z, architect's in-app video design): created only on a tap on play, destroyed when it stops
    // (another camera, back, close); offline shows a short line, YouTube's own refusal shows inside the player
    var playing by remember(sel) { mutableStateOf(startPlay && sel == (startSel ?: cams.firstOrNull()?.id)) }
    val vid = chosen?.let { Services.youtubeId(it.url) }
    val online = remember(playing) { if (playing) isOnline(context) else true }
    androidx.activity.compose.BackHandler { if (playing) { playing = false; Qa.log("redesign cams stop") } else onBack() }
    // architect (C-Z): the player also goes when the app goes to the background
    androidx.compose.runtime.DisposableEffect(context) {
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_STOP) playing = false }
        life?.addObserver(obs)
        onDispose { life?.removeObserver(obs) }
    }
    LaunchedEffect(playing, vid) { if (playing && vid != null) Qa.log("redesign cams play ${chosen?.id} ${if (online) "online" else "offline"}") }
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
    val sheetDp = if (playing && vid != null) 440f else 318f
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
            if (playing && vid != null) {
                // the stream in the sheet: 16:9 in the thumbnails' place, radius 12, then the open link under it in every state
                Box(Modifier.padding(top = 10.dp).fillMaxWidth().height(196.dp).let { if (CamQa.variant == "noclip") it else it.clip(RoundedCornerShape(12.dp)) }.background(Color.Black), contentAlignment = Alignment.Center) {
                    if (online) CamWebPlayer(vid, Modifier.fillMaxSize())
                    else Text(stringResource(R.string.app_offline_title), fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, color = Color.White)
                }
            } else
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
                    Text(nearLine(c) + (c.source?.let { " · \u2066$it\u2069" } ?: ""), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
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
            if (vid != null) {
                if (playing) {
                    // "open in YouTube" under the player, in every state (playing, offline, refused)
                    Box(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(24.dp)).border(1.dp, k.line, RoundedCornerShape(24.dp))
                        .semantics { role = Role.Button }.clickable { haptics.tick(.3f); Qa.log("redesign cams own ${ownCam?.id}"); openMta(context, "https://www.youtube.com/watch?v=$vid") },
                        contentAlignment = Alignment.Center) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text(stringResource(R.string.app_cam_open_youtube), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
                            Icon(Icons.out, null, Modifier.size(17.dp), tint = k.ink)
                        }
                    }
                } else {
                    val playLabel = stringResource(R.string.app_cam_play)
                    Box(Modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(26.dp)).background(k.acc)
                        .semantics(mergeDescendants = true) { role = Role.Button; contentDescription = playLabel }
                        .clickable { haptics.tick(.3f); playing = true }, contentAlignment = Alignment.Center) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Canvas(Modifier.size(14.dp)) {
                                val path = androidx.compose.ui.graphics.Path().apply {
                                    // a play triangle points the way video plays (right), in either direction
                                    moveTo(size.width * .12f, 0f); lineTo(size.width, size.height / 2f); lineTo(size.width * .12f, size.height); close()
                                }
                                drawPath(path, k.onAcc)
                            }
                            Text(playLabel, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.onAcc)
                        }
                    }
                }
            } else {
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
}

private fun isOnline(context: android.content.Context): Boolean = runCatching {
    val cm = context.getSystemService(android.content.Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
    cm.getNetworkCapabilities(cm.activeNetwork)?.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
}.getOrDefault(true)

/** The site's address: the page's base URL, so YouTube gets a valid origin and Referer (an embed without one is refused). */
private const val PLAYER_BASE = "https://gudauri-ski-trip.vercel.app/"

/** Hosts the player may navigate to inside the app; any other link (the YouTube logo, "watch on YouTube") opens outside. */
private fun playerHost(h: String?): Boolean {
    h ?: return false
    if (CamQa.variant == "yt" && (h == "www.youtube.com" || h == "youtube.com")) return true
    return h == "youtube-nocookie.com" || h.endsWith(".youtube-nocookie.com") || h.endsWith(".googlevideo.com") || h.endsWith(".ytimg.com") || h == "about"
}

/** qa only (temporary, the player fix of 15.12.2026): a variant of the player for one emulator step; never set outside a debug build. */
internal object CamQa { @Volatile var variant = "" }

private fun esc(t: String) = t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

/**
 * The small packaged page: the youtube-nocookie iframe, full size, and our own failure panel. The page reads the player's state with
 * YouTube's iframe messages (`enablejsapi=1`, `origin` = the site) inside the page itself, with no bridge to the app: when the player
 * reports an error (2, 5, 100, 101, 150, 152, 153) or has not started within 8 seconds, the page covers it with a short line and a
 * big "open in YouTube" link (opened outside by the navigation rule), so an empty black player is never what is left.
 * [qa]: the page also writes its readings to the console (QA log only).
 */
internal fun playerHtml(id: String, failed: String, open: String, rtl: Boolean, qa: Boolean, host: String = "www.youtube-nocookie.com"): String {
    val origin = PLAYER_BASE.trimEnd('/')
    return """<!doctype html><html dir="${if (rtl) "rtl" else "ltr"}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body{margin:0;height:100%;background:#000;overflow:hidden;font-family:system-ui,-apple-system,sans-serif}iframe{border:0;width:100%;height:100%;display:block}
#f{position:absolute;inset:0;display:none;flex-direction:column;align-items:center;justify-content:center;gap:14px;padding:16px;background:#0f1828;color:#fff;text-align:center}
#f p{margin:0;font-size:15px;line-height:1.35}#f a{display:flex;align-items:center;justify-content:center;min-height:48px;padding:0 24px;border-radius:24px;background:#fff;color:#0f1828;font-weight:700;font-size:16px;text-decoration:none}</style></head><body>
<iframe id="p" src="https://$host/embed/$id?autoplay=1&playsinline=1&rel=0&enablejsapi=1&origin=${java.net.URLEncoder.encode(origin, "UTF-8")}" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" referrerpolicy="strict-origin-when-cross-origin"></iframe>
<div id="f"><p>${esc(failed)}</p><a href="https://www.youtube.com/watch?v=$id" target="_top">${esc(open)}</a></div>
<script>(function(){var p=document.getElementById('p'),f=document.getElementById('f'),st=null,heard=0,qa=${if (qa) "true" else "false"};
function log(s){if(qa)console.log('camsyt '+s)}
function show(on,why){f.style.display=on?'flex':'none';log((on?'panel ':'clear ')+why)}
window.addEventListener('message',function(e){if(e.source!==p.contentWindow)return;var d;try{d=typeof e.data==='string'?JSON.parse(e.data):e.data}catch(x){return}
if(!d||!d.event)return;if(!heard++)log('heard '+d.event);
if(d.event==='onError'){log('error '+d.info);show(true,'error '+d.info)}
else if(d.event==='onReady')log('ready');
else{var s=d.event==='onStateChange'?d.info:(d.info&&typeof d.info.playerState==='number'?d.info.playerState:null);
if(s!==null&&s!==st){st=s;log('state '+s);if(s===1&&f.style.display==='flex')show(false,'playing')}}});
function listen(){try{p.contentWindow.postMessage(JSON.stringify({event:'listening',id:1,channel:'widget'}),'*')}catch(x){}}
p.addEventListener('load',function(){log('frame load');listen();var n=0,t=setInterval(function(){if(heard||++n>20)clearInterval(t);else listen()},250)});
setTimeout(function(){if(st!==1&&st!==2&&st!==3)show(true,'timeout state '+st+' heard '+heard)},8000)})();</script>
</body></html>"""
}

/**
 * The system WebView for one stream (architect, "Run videos play inside both apps", applied to the cameras): created here only once
 * play was tapped, destroyed when it leaves composition; JavaScript only, no JS bridge, no file or content access, third-party
 * cookies off, navigation kept to youtube-nocookie and its media hosts. Fullscreen through the WebChromeClient's custom view.
 * The page itself shows the failure panel ([playerHtml]); the QA log gets its readings and the web view's errors.
 */
@Composable
private fun CamWebPlayer(id: String, modifier: Modifier) {
    val context = LocalContext.current
    val failed = stringResource(R.string.app_cam_play_failed)
    val open = stringResource(R.string.app_cam_open_youtube)
    val rtl = androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
    val chrome = remember(id) {
        object : android.webkit.WebChromeClient() {
            private var full: android.view.View? = null
            private var cb: CustomViewCallback? = null
            private fun decor() = (context as? android.app.Activity)?.window?.decorView as? android.view.ViewGroup
            override fun onShowCustomView(view: android.view.View, callback: CustomViewCallback) {
                val d = decor() ?: run { callback.onCustomViewHidden(); return }
                full = view; cb = callback
                view.setBackgroundColor(android.graphics.Color.BLACK)
                d.addView(view, android.view.ViewGroup.LayoutParams(android.view.ViewGroup.LayoutParams.MATCH_PARENT, android.view.ViewGroup.LayoutParams.MATCH_PARENT))
            }
            override fun onHideCustomView() {
                full?.let { v -> decor()?.removeView(v) }; full = null
                cb?.onCustomViewHidden(); cb = null
            }
            // qa only: the page's readings (state, error codes, the panel) and YouTube's own console lines
            override fun onConsoleMessage(m: android.webkit.ConsoleMessage): Boolean {
                if (Qa.enabled) { val t = m.message(); Qa.log(if (t.startsWith("camsyt ")) "redesign cams yt ${t.removePrefix("camsyt ")}" else "redesign cams console ${m.messageLevel()} ${t.take(160)}") }
                return true
            }
        }
    }
    val web = remember(id) {
        val variant = CamQa.variant
        val seen = java.util.Collections.synchronizedSet(HashSet<String>())
        android.webkit.WebView(context).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.mediaPlaybackRequiresUserGesture = false
            settings.setSupportMultipleWindows(false)
            setBackgroundColor(android.graphics.Color.BLACK)
            android.webkit.CookieManager.getInstance().setAcceptThirdPartyCookies(this, variant == "3p")
            webViewClient = object : android.webkit.WebViewClient() {
                override fun shouldOverrideUrlLoading(view: android.webkit.WebView, request: android.webkit.WebResourceRequest): Boolean {
                    val u = request.url
                    if (u.scheme == "https" && playerHost(u.host)) { Qa.log("redesign cams nav ok ${u.host} main=${request.isForMainFrame}"); return false }
                    Qa.log("redesign cams nav out ${u.scheme}://${u.host}${u.path?.take(40)} main=${request.isForMainFrame}")
                    if (u.scheme == "https" || u.scheme == "http") openMta(view.context, u.toString())
                    return true
                }
                // qa only (temporary): each host the page reaches, once
                override fun shouldInterceptRequest(view: android.webkit.WebView, request: android.webkit.WebResourceRequest): android.webkit.WebResourceResponse? {
                    if (Qa.enabled) request.url.host?.let { h -> if (seen.add(h)) Qa.log("redesign cams host $h") }
                    return null
                }
                override fun onReceivedError(view: android.webkit.WebView, request: android.webkit.WebResourceRequest, error: android.webkit.WebResourceError) {
                    Qa.log("redesign cams error ${error.errorCode} ${error.description} ${request.url.host}${request.url.path?.take(40)} main=${request.isForMainFrame}")
                }
                override fun onReceivedHttpError(view: android.webkit.WebView, request: android.webkit.WebResourceRequest, r: android.webkit.WebResourceResponse) {
                    Qa.log("redesign cams http ${r.statusCode} ${request.url.host}${request.url.path?.take(40)} main=${request.isForMainFrame}")
                }
                override fun onPageFinished(view: android.webkit.WebView, url: String?) { Qa.log("redesign cams player loaded") }
                // the player's renderer died (or was killed): the app goes on; this web view is not used again
                override fun onRenderProcessGone(view: android.webkit.WebView, detail: android.webkit.RenderProcessGoneDetail): Boolean {
                    Qa.log("redesign cams player gone crash=${detail.didCrash()}"); return true
                }
            }
            webChromeClient = chrome
            Qa.log("redesign cams variant '${variant}'")
            loadDataWithBaseURL(PLAYER_BASE, playerHtml(id, failed, open, rtl, Qa.enabled, if (variant == "yt") "www.youtube.com" else "www.youtube-nocookie.com"), "text/html", "utf-8", null)
        }
    }
    androidx.compose.runtime.DisposableEffect(web) {
        onDispose {
            chrome.onHideCustomView()
            web.stopLoading(); web.loadUrl("about:blank"); (web.parent as? android.view.ViewGroup)?.removeView(web); web.destroy()
        }
    }
    androidx.compose.ui.viewinterop.AndroidView(factory = { web }, modifier = modifier)
}

/** MTA's cameras page, or a camera's stream on YouTube, in the phone's browser or app (the in-app player is [CamWebPlayer]). */
private fun openMta(context: android.content.Context, url: String) {
    runCatching { context.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(url)).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) }
}
