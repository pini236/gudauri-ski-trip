package io.github.pini236.skiapp.redesign

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.live.Live
import io.github.pini236.skiapp.live.LiveRules
import io.github.pini236.skiapp.live.LiveShare
import io.github.pini236.skiapp.live.LiveState
import io.github.pini236.skiapp.live.PeopleMarks
import io.github.pini236.skiapp.live.Pos
import io.github.pini236.skiapp.live.Share
import io.github.pini236.skiapp.meet.MeetPlan
import io.github.pini236.skiapp.meet.Station
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.server.Groups
import io.github.pini236.skiapp.ui.Icons
import kotlinx.coroutines.delay
import kotlin.math.hypot
import kotlin.math.roundToInt

/**
 * Group live location on the mountain (canvas page `grp`, GL3 to GL15; docs/ARCHITECTURE.md M-15): the pill, the members'
 * circles, the group on the mountain, the person card, hide and report. What is drawn is the server's answer
 * ([LiveShare]); the phone only ages it and places it ([PeopleMarks]).
 */
internal class LiveUi(val live: LiveShare) {
    /** The group on the mountain (GL7): the head bar, the list, the person card. */
    var mode by mutableStateOf(false)
    var group by mutableStateOf<String?>(null)
    var person by mutableStateOf<String?>(null)
    /** The three dots (GL14) and the report (GL15) for a member (user id). */
    var actions by mutableStateOf<String?>(null)
    var report by mutableStateOf<String?>(null)
    /** The card asked for from the group sheet's box ("join the map"), for this group. */
    var card by mutableStateOf<String?>(null)
    fun close() { mode = false; person = null; actions = null; report = null }
}

/** Asks from the group sheet's box: open the card for a group, or the group on the mountain (handled by the mountain). */
internal object LiveAsk {
    var card by mutableStateOf<String?>(null)
    var mode by mutableStateOf<String?>(null)
    /** The `שיתוף מיקום` sheet (GL27), from the group box line, the group mode sheet and settings. */
    var sheet by mutableStateOf(false)
    /** The emulator's scenes only (live:card*): the checks the card opens with, and a press's results (GL25). */
    var qaChecked: Set<String>? = null
    var qaResults: Map<String, Boolean>? = null
    /** The group the group page shows now (the emulator's box scenes key their stand-in shares on it). */
    @Volatile var shownGroup: String? = null
    /** The runs the group box's small map draws (set by the mountain screen, which holds the scene). */
    @Volatile var runs: io.github.pini236.skiapp.data.Runs? = null
    /** The share pill and its new-member line in root pixels while on screen: the mountain's names are not drawn under it. */
    var pillBox by mutableStateOf<androidx.compose.ui.geometry.Rect?>(null)
    /** Bumped by every scene: the mountain drops the card it holds open, so the next scene's card opens fresh. */
    var qaGen by mutableStateOf(0)
}

@Composable
internal fun rememberLiveUi(): LiveUi {
    val context = LocalContext.current
    val ui = remember { LiveUi(Live.of(context)) }
    // read on open and on every return to the foreground (the shares and blocks; positions only while sharing)
    DisposableEffect(ui) {
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_RESUME) ui.live.refresh() }
        life?.addObserver(obs)
        onDispose { life?.removeObserver(obs) }
    }
    LaunchedEffectQa { c -> if (c.startsWith("live:")) LiveQa.apply(ui, c.removePrefix("live:")) }
    return ui
}

/** The clock the ages are drawn by: ticks every 5 s (stale at 60 s, gone at 10 minutes). */
@Composable
internal fun rememberLiveNow(): Long {
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) { while (true) { delay(5_000); now = System.currentTimeMillis() } }
    return now
}

private fun Pos.x() = Geo.x(lonE4 / 1e4)
private fun Pos.y() = Geo.y(latE4 / 1e4)

/** "near Kudebi": the nearest meeting station within 800 m of the point, from the site's data on the phone. */
internal fun nearStation(plan: MeetPlan?, p: Pos): Station? {
    plan ?: return null
    val x = p.x(); val y = p.y()
    return plan.stations.minByOrNull { hypot(it.x - x, it.y - y) }?.takeIf { hypot(it.x - x, it.y - y) <= 800f }
}

@Composable
private fun distText(m: Double): String =
    if (m < 1000) stringResource(R.string.app_loc_m, ((m / 10).roundToInt() * 10).toString())
    else stringResource(R.string.app_loc_km, String.format(java.util.Locale.ROOT, "%.1f", m / 1000))

@Composable
private fun agoText(age: LiveRules.Age, ageS: Long): String = when (age) {
    LiveRules.Age.Live -> if (ageS < 15) stringResource(R.string.app_loc_now) else stringResource(R.string.app_loc_ago_s, ageS.toString())
    is LiveRules.Age.LastSeen -> stringResource(R.string.app_loc_ago_m, age.minutes.toString())
}

@Composable
private fun placeLine(plan: MeetPlan?, p: Pos): String? = nearStation(plan, p)?.let { stringResource(R.string.app_loc_near, "⁦${it.name}⁩") }

private fun metresBetween(a: Pos?, b: Pos): Double? = a?.let { LiveRules.metres(LiveRules.Point(it.latE4, it.lonE4, 10), LiveRules.Point(b.latE4, b.lonE4, 10)) }

/**
 * The pill (GL5, GL3, GL6, GL13): on the mountain whenever the phone shares, and the only place the sender runs from:
 * it tells [LiveShare.setVisible] while it is on screen and the app is in front (no-go 3).
 */
@Composable
internal fun LiveSharePill(ui: LiveUi, s: LiveState, now: Long, k: SheetInk, haptics: Haptics) {
    val live = ui.live
    val context = LocalContext.current
    val sharing = live.sharing(s, now)
    val paused = live.paused(s, now)
    val notice = s.notice
    // the one-time lines that outlive the pill (trip over, I left): said once, then gone
    if (!sharing && !paused) {
        val line = when (notice) {
            LiveState.Notice.TripOver -> stringResource(R.string.app_loc_trip_over)
            is LiveState.Notice.Left -> stringResource(R.string.app_loc_left_group, "⁦${notice.groupName}⁩")
            else -> null
        } ?: return
        LaunchedEffect(notice) { Qa.log("redesign live notice ${if (notice is LiveState.Notice.Left) "left" else "over"}"); delay(6_000); live.clearNotice() }
        Row(Modifier.heightIn(min = 36.dp).shadow(6.dp, RoundedCornerShape(18.dp), clip = false).clip(RoundedCornerShape(18.dp)).background(k.surf.copy(alpha = 1f))
            .border(1.dp, k.line, RoundedCornerShape(18.dp)).semantics { liveRegion = LiveRegionMode.Polite }.padding(horizontal = 12.dp, vertical = 8.dp)) {
            Text(line, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = k.ink)
        }
        return
    }
    // sending only while this pill is on screen and the app is in front
    DisposableEffect(sharing) {
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e ->
            when (e) {
                androidx.lifecycle.Lifecycle.Event.ON_RESUME -> live.setVisible(sharing)
                androidx.lifecycle.Lifecycle.Event.ON_PAUSE -> live.setVisible(false)
                else -> {}
            }
        }
        life?.addObserver(obs)
        if (life == null) live.setVisible(sharing)
        onDispose { life?.removeObserver(obs); live.setVisible(false) }
    }
    val active = live.activeGroups(s, now)
    val joined = notice as? LiveState.Notice.Joined
    LaunchedEffect(joined) { if (joined != null) { Qa.log("redesign live joined"); delay(8_000); live.clearNotice() } }
    val dashed = paused || s.send == LiveState.Send.NO_PERMISSION || s.send == LiveState.Send.OFFLINE
    val text = when {
        paused -> stringResource(R.string.app_loc_paused)
        s.send == LiveState.Send.NO_PERMISSION -> stringResource(R.string.app_loc_no_perm)
        s.send == LiveState.Send.OFFLINE -> stringResource(R.string.app_loc_offline)
        s.send == LiveState.Send.OUTSIDE -> stringResource(R.string.app_loc_outside)
        active.size > 1 -> stringResource(R.string.app_loc_pill_n, active.size.toString())
        else -> stringResource(R.string.app_loc_pill, "⁦${active.firstOrNull()?.name.orEmpty()}⁩")
    }
    LaunchedEffect(text) { Qa.log("redesign live pill ${s.send.name.lowercase()}${if (paused) " paused" else ""}") }
    val shape = RoundedCornerShape(22.dp)
    val bg = if (dashed) k.surf.copy(alpha = 1f) else k.ink
    val fg = if (dashed) k.ink else (if (k.night) Color(0xFF0F1828) else Color.White)
    val pillA = stringResource(R.string.app_loc_pill_a11y, text)
    DisposableEffect(Unit) { onDispose { LiveAsk.pillBox = null } }
    Column(Modifier.onGloballyPositioned { LiveAsk.pillBox = it.boundsInRoot() },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
    Row(Modifier.heightIn(min = 44.dp).shadow(6.dp, shape, clip = false).clip(shape).background(bg)
        .let { m -> if (dashed) m.dashedBorder(k.ink2, 22.dp) else m },
        verticalAlignment = Alignment.CenterVertically) {
        // the body opens the group on the mountain
        Row(Modifier.heightIn(min = 44.dp).semantics(mergeDescendants = true) { contentDescription = pillA; role = Role.Button }
            .clickable { haptics.tick(.3f); ui.mode = true; ui.group = ui.group ?: active.firstOrNull()?.id; Qa.log("redesign live mode open") }
            .padding(start = 12.dp, end = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Box(Modifier.size(10.dp).clip(CircleShape).background(if (dashed) k.ink2 else YOU_BLUE).border(1.5.dp, Color.White, CircleShape))
            Text(text, Modifier.widthIn(max = 220.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = fg, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Box(Modifier.width(1.dp).height(20.dp).background(if (dashed) k.line else fg.copy(alpha = .3f)))
        when {
            s.send == LiveState.Send.NO_PERMISSION && !paused -> {
                val st = stringResource(R.string.app_loc_settings)
                Box(Modifier.heightIn(min = 44.dp).semantics { role = Role.Button }.clickable {
                    runCatching {
                        context.startActivity(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.fromParts("package", context.packageName, null)))
                    }
                }.padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                    Text(st, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.acc)
                }
            }
            paused -> {
                val r = stringResource(R.string.app_loc_resume)
                Box(Modifier.heightIn(min = 44.dp).semantics { role = Role.Button; contentDescription = r }.clickable {
                    haptics.tick(.3f); live.pauseAll(false); Qa.log("redesign live resume")
                }.padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                    Text(r, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.acc)
                }
            }
            else -> {
                val pa = stringResource(R.string.app_loc_pause_a11y)
                Box(Modifier.size(44.dp).semantics { role = Role.Button; contentDescription = pa }.clickable {
                    haptics.tick(.3f); live.pauseAll(true); Qa.log("redesign live pause")
                }, contentAlignment = Alignment.Center) {
                    Canvas(Modifier.size(14.dp)) {
                        val w = size.width * .28f
                        drawRect(fg, Offset(size.width * .12f, 0f), androidx.compose.ui.geometry.Size(w, size.height))
                        drawRect(fg, Offset(size.width * .6f, 0f), androidx.compose.ui.geometry.Size(w, size.height))
                    }
                }
            }
        }
    }
    // GL6: the new member is no longer the pill's text but one line under it (two lines in ru and ka), once
    if (joined != null && !paused) {
        val jm = live.groupMembers(joined.groupId).firstOrNull { it.name == joined.name }
        Row(Modifier.widthIn(max = 300.dp).shadow(4.dp, RoundedCornerShape(16.dp), clip = false).clip(RoundedCornerShape(16.dp)).background(k.surf.copy(alpha = 1f))
            .border(1.dp, k.line, RoundedCornerShape(16.dp)).semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite }
            .padding(horizontal = 10.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Av(joined.name, jm?.userId, 22)
            Text(stringResource(R.string.app_loc_joined, "⁦${joined.name}⁩"), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 12.5.sp,
                color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
    }
    }
}

private fun Modifier.dashedBorder(c: Color, r: androidx.compose.ui.unit.Dp): Modifier = this.drawWithContent {
    drawContent()
    val w = 1.5.dp.toPx()
    drawRoundRect(c, topLeft = Offset(w / 2, w / 2), size = androidx.compose.ui.geometry.Size(size.width - w, size.height - w),
        cornerRadius = androidx.compose.ui.geometry.CornerRadius(r.toPx()), style = Stroke(w, pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx()))))
}

/**
 * The members on the mountain (GL5, GL7, GL11): their circles with first names, placed by [PeopleMarks] every frame on the
 * pose the stage draws with; stale grey and dashed after 60 s, gone after 10 minutes; my dot stays on top (WhereDot).
 */
@Composable
internal fun BoxScope.LivePeopleOnMountain(ui: LiveUi, s: LiveState, now: Long, view: Stage, plan: MeetPlan?, night: Boolean, haptics: Haptics, chipTopDp: Float = 108f) {
    val live = ui.live
    val people = remember(s, now, ui.mode, ui.group) { live.people(s, now, if (ui.mode) ui.group else null) }
    if (people.isEmpty()) return
    val k = remember(night) { SheetInk(night) }
    val reduced = io.github.pini236.skiapp.ui.Motion.reduced(LocalContext.current)
    // each point moves to its new place in 300 ms with no trail; reduced motion: a cut (the fade is the mark's own)
    val geo = remember { HashMap<String, FloatArray>() }
    for (p in people) key(p.userId) {
        val la by animateFloatAsState((p.pos.latE4 / 1e4).toFloat(), tween(if (reduced) 0 else 300), label = "la")
        val lo by animateFloatAsState((p.pos.lonE4 / 1e4).toFloat(), tween(if (reduced) 0 else 300), label = "lo")
        geo[p.userId] = floatArrayOf(Geo.x(lo.toDouble()), Geo.y(la.toDouble()))
    }
    val mine = live.myPos(s)
    var size by remember { mutableStateOf(IntSize.Zero) }
    var out by remember { mutableStateOf<Pair<PeopleMarks.Out, Map<String, Offset>>?>(null) }
    var lastSig by remember { mutableStateOf("") }
    val dens = LocalDensity.current.density
    LaunchedEffect(people, view, mine) {
        while (true) {
            withFrameNanos { }
            if (size.width == 0) continue
            val at = HashMap<String, Offset>()
            val ins = ArrayList<PeopleMarks.In>(people.size)
            for (p in people) {
                val g = geo[p.userId] ?: continue
                val q = view.toScreen(g[0], g[1]) ?: continue
                at[p.userId] = Offset(q[0], q[1])
                ins += PeopleMarks.In(p.userId, q[0] / dens, q[1] / dens, p.ageS)
            }
            val me = mine?.let { view.toScreen(it.x(), it.y()) }
            val w = size.width / dens; val h = size.height / dens
            val o = PeopleMarks.place(0f, chipTopDp, w, h - 84f, w / 2f, h / 2f, me?.get(0)?.div(dens), me?.get(1)?.div(dens), ins)
            out = o to at
            // the emulator reads what was placed (counts and the first mark in dp, never a position on the ground)
            val sig = "${o.marks.size} off ${o.off.size} seen ${at.size}/${people.size} first ${o.marks.firstOrNull()?.let { "${it.x.roundToInt()},${it.y.roundToInt()}" }} screen ${w.roundToInt()}x${h.roundToInt()}"
            if (sig != lastSig) { lastSig = sig; Qa.log("redesign live marks $sig") }
        }
    }
    val byId = remember(people) { people.associateBy { it.userId } }
    Box(Modifier.matchParentSize().onSizeChanged { size = it })
    val placed = out
    // screen px from the stage: children start at the absolute top left, in Hebrew too (RTL would start them at the right)
    if (placed != null) Box(Modifier.matchParentSize(), contentAlignment = androidx.compose.ui.AbsoluteAlignment.TopLeft) {
        val o = placed.first; val at = placed.second
        for (id in o.order) {
            if (id == "me") continue
            val m = o.marks.firstOrNull { it.front == id } ?: continue
            val p = byId[id] ?: continue
            key(id) { PersonMark(ui, m, p, plan, mine, k, haptics, view, at, byId) }
        }
        // the edge chip for the chosen member when they are off screen (decision 109's rule)
        val sel = ui.person?.takeIf { it in o.off }?.let { byId[it] }
        val q = sel?.let { at[it.userId] }
        if (sel != null && q != null) {
            val w = size.width / dens; val h = size.height / dens
            val chip = MapLabels.chip(w, chipTopDp, h - 84f, 140f, 40f, 0f, q.x / dens, q.y / dens)
            if (chip != null) {
                val a = stringResource(R.string.app_loc_off_screen_a11y, sel.name)
                Row(Modifier.absoluteOffset { IntOffset((chip.x * dens).roundToInt(), (chip.y * dens).roundToInt()) }.height(40.dp).shadow(6.dp, RoundedCornerShape(20.dp), clip = false)
                    .clip(RoundedCornerShape(20.dp)).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, RoundedCornerShape(20.dp))
                    .semantics(mergeDescendants = true) { contentDescription = a; role = Role.Button }
                    .clickable { haptics.tick(.3f); val g = geo[sel.userId]; if (g != null) view.framePoints(g, .25f, .55f, 400f) }
                    .padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Av(sel.name, sel.userId, 24)
                    Text(sel.firstName, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.ink, maxLines = 1)
                    Text("➜", Modifier.rotate(chip.arrowDeg.toFloat()), fontSize = 13.sp, color = k.ink)
                }
            }
        }
    }
}

@Composable
private fun PersonMark(ui: LiveUi, m: PeopleMarks.Mark, p: LiveShare.Person, plan: MeetPlan?, mine: Pos?, k: SheetInk, haptics: Haptics, view: Stage,
                       at: Map<String, Offset>, byId: Map<String, LiveShare.Person>) {
    val dens = LocalDensity.current.density
    val chosen = ui.person == p.userId
    val sz = if (chosen) 40 else 30
    val stale = m.stale
    val more = m.n - 1
    val name = if (more > 0) stringResource(R.string.app_loc_more_n, p.firstName, more.toString()) else p.firstName
    val where = placeLine(plan, p.pos) ?: ""
    val ago = agoText(p.age, p.ageS)
    val dist = metresBetween(mine, p.pos)?.let { distText(it) } ?: ""
    val a11y = if (stale) listOf(p.name, stringResource(R.string.app_loc_stale), ago).joinToString(", ")
        else stringResource(R.string.app_loc_member_a11y, p.name, where, ago, dist)
    val half = sz / 2f
    var logged by remember { mutableStateOf(false) }
    Column(Modifier.absoluteOffset { IntOffset(((m.x - 45f) * dens).roundToInt(), ((m.y - half) * dens).roundToInt()) }.width(90.dp)
        .onGloballyPositioned { c -> if (!logged) { logged = true; val b = c.boundsInRoot(); Qa.log("redesign live mark at ${(b.left / dens).roundToInt()},${(b.top / dens).roundToInt()} ${(b.width / dens).roundToInt()}x${(b.height / dens).roundToInt()}") } }
        .alpha(if (stale) .5f else 1f), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(sz.dp).semantics { contentDescription = a11y; role = Role.Button }.clickable {
            haptics.tick(.3f)
            if (more > 0) {
                // a stack: a tap zooms to the people in it
                val pts = m.ids.mapNotNull { id -> byId[id]?.pos }.flatMap { listOf(it.x(), it.y()) }.toFloatArray()
                view.framePoints(pts, .25f, .55f, 150f); Qa.log("redesign live stack zoom ${m.n}")
            } else { ui.person = p.userId; ui.group = p.groupId; ui.mode = true; Qa.log("redesign live person") }
        }, contentAlignment = Alignment.Center) {
            Box(Modifier.size(sz.dp).let { if (chosen) it.border(3.dp, k.acc, CircleShape) else it.border(2.dp, Color.White, CircleShape) }.padding(if (chosen) 3.dp else 2.dp)) {
                Av(p.name, p.userId, sz - (if (chosen) 6 else 4))
            }
            if (stale) Canvas(Modifier.size(sz.dp)) {
                drawCircle(Color.White, size.minDimension / 2 - 1.dp.toPx(), style = Stroke(2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 3.dp.toPx()))))
            }
            if (more > 0) Box(Modifier.align(Alignment.TopEnd).offset(x = 8.dp, y = (-6).dp).size(20.dp).clip(CircleShape).background(k.ink).border(1.5.dp, Color.White, CircleShape),
                contentAlignment = Alignment.Center) {
                Text("\u2066+$more\u2069", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 10.sp, color = if (k.night) Color(0xFF0F1828) else Color.White)
            }
        }
        if (m.named || chosen) {
            val tagBg = if (chosen) k.ink else k.halo
            val tagFg = if (chosen) (if (k.night) Color(0xFF0F1828) else Color.White) else if (stale) k.ink2 else k.ink
            Text(name, Modifier.padding(top = 2.dp).clip(RoundedCornerShape(8.dp)).background(tagBg.copy(alpha = if (chosen) 1f else .82f)).padding(horizontal = 6.dp, vertical = 1.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = tagFg, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

/**
 * The group on the mountain (GL7 to GL10): the head bar with X, then a sheet: the group chips (two groups), the list by
 * distance, the quiet line; or the person card (GL8). Screen reader order: the bar, the list, then the map.
 */
@Composable
internal fun BoxScope.LiveGroupMode(ui: LiveUi, s: LiveState, now: Long, view: Stage, plan: MeetPlan?, night: Boolean, haptics: Haptics,
                                    onMeet: (Station) -> Unit) {
    if (!ui.mode) return
    val live = ui.live
    val k = remember(night) { SheetInk(night) }
    val active = live.activeGroups(s, now)
    val gid = ui.group?.takeIf { g -> active.any { it.id == g } } ?: active.firstOrNull()?.id
    if (gid == null) { LaunchedEffect(Unit) { ui.close() }; return }
    val g = active.first { it.id == gid }
    val people = remember(s, now, gid) { live.people(s, now, gid) }
    val mine = live.myPos(s)
    val sorted = remember(people, mine) { people.sortedBy { metresBetween(mine, it.pos) ?: Double.MAX_VALUE } }
    androidx.activity.compose.BackHandler { if (ui.report != null) ui.report = null else if (ui.actions != null) ui.actions = null else if (ui.person != null) ui.person = null else ui.close() }
    // the head bar (the meetup mode's pattern): "{group} · {n} on the mountain" and X
    Row(Modifier.align(Alignment.TopCenter).fillMaxWidth().statusBarsPadding().padding(horizontal = 12.dp, vertical = 8.dp).heightIn(min = 52.dp)
        .shadow(10.dp, RoundedCornerShape(26.dp), clip = false).clip(RoundedCornerShape(26.dp)).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, RoundedCornerShape(26.dp))
        .padding(start = 16.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(stringResource(R.string.app_loc_mode_bar, "⁦${g.name}⁩", (people.size + 1).toString()), Modifier.weight(1f).semantics { liveRegion = LiveRegionMode.Polite },
            fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
        val close = stringResource(R.string.common_close)
        Box(Modifier.size(52.dp).semantics { contentDescription = close; role = Role.Button }.clickable { haptics.tick(.3f); ui.close(); Qa.log("redesign live mode close") },
            contentAlignment = Alignment.Center) { Text("✕", fontFamily = Gudi, fontSize = 16.sp, color = k.ink) }
    }
    val chosen = ui.person?.let { id -> people.firstOrNull { it.userId == id } }
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().heightIn(max = 420.dp)) {
        LiveSheet(k) {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                if (chosen != null) PersonCard(ui, chosen, plan, mine, k, haptics, view, onMeet)
                else {
                    Text(stringResource(R.string.app_loc_mode_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                    LiveShareLine(live, s, now, k) { haptics.tick(.3f); ui.close(); LiveAsk.sheet = true; Qa.log("redesign live sheet open") }
                    if (active.size > 1) Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (x in active) {
                            val on = x.id == gid
                            Box(Modifier.heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).background(if (on) k.acc else k.line)
                                .semantics { role = Role.Tab }.clickable { ui.group = x.id }.padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
                                Text(x.name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (on) k.onAcc else k.ink, maxLines = 1)
                            }
                        }
                    }
                    for (p in sorted) PersonRow(p, plan, mine, k) { haptics.tick(.3f); ui.person = p.userId; Qa.log("redesign live person") }
                    val q = live.notOnMap(s, gid, now)
                    if (q > 0) Small(pluralStringResource(R.plurals.app_loc_quiet, q, q.toString()), k)
                }
            }
        }
    }
    ui.actions?.let { id -> people.firstOrNull { it.userId == id } }?.let { LiveMemberActions(ui, it, k, haptics) }
    ui.report?.let { id -> people.firstOrNull { it.userId == id } }?.let { LiveReport(ui, it, g, k, haptics) }
}

@Composable
private fun PersonRow(p: LiveShare.Person, plan: MeetPlan?, mine: Pos?, k: SheetInk, onClick: () -> Unit) {
    val stale = p.age is LiveRules.Age.LastSeen
    val where = placeLine(plan, p.pos)
    val ago = agoText(p.age, p.ageS)
    val line = if (stale) listOf(stringResource(R.string.app_loc_stale), ago).joinToString(" · ") else listOfNotNull(where, ago).joinToString(" · ")
    val dist = metresBetween(mine, p.pos)?.let { distText(it) }
    Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onClick),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.alpha(if (stale) .5f else 1f)) { Av(p.name, p.userId, 36) }
        Column(Modifier.weight(1f)) {
            Text(p.name, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = if (stale) k.ink2 else k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Small(line, k)
        }
        if (dist != null) Text(dist, fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2, maxLines = 1)
    }
}

/** The person card (GL8): the name and place, two numbers, `שנינו על המפה`, `מפגש כאן` and the three dots. */
@Composable
private fun PersonCard(ui: LiveUi, p: LiveShare.Person, plan: MeetPlan?, mine: Pos?, k: SheetInk, haptics: Haptics, view: Stage, onMeet: (Station) -> Unit) {
    val where = placeLine(plan, p.pos)
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Av(p.name, p.userId, 44)
        Column(Modifier.weight(1f)) {
            Text(p.name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (where != null) Small(where, k)
        }
        val more = stringResource(R.string.app_loc_more_a11y)
        Box(Modifier.size(44.dp).semantics { contentDescription = more; role = Role.Button }.clickable { haptics.tick(.3f); ui.actions = p.userId; Qa.log("redesign live actions") },
            contentAlignment = Alignment.Center) { androidx.compose.material3.Icon(Icons.more, null, Modifier.size(22.dp), tint = k.ink) }
    }
    Row(horizontalArrangement = Arrangement.spacedBy(24.dp)) {
        metresBetween(mine, p.pos)?.let { d ->
            Column { Text(distText(d), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = k.ink); Small(stringResource(R.string.app_loc_from_you), k) }
        }
        Column { Text(agoText(p.age, p.ageS), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = k.ink); Small(stringResource(R.string.app_loc_updated), k) }
    }
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        SecondaryButton(stringResource(R.string.app_loc_both), k, Modifier.weight(1f)) {
            haptics.tick(.3f)
            val pts = listOfNotNull(mine, p.pos).flatMap { listOf(it.x(), it.y()) }.toFloatArray()
            view.framePoints(pts, .2f, .55f, 300f); Qa.log("redesign live both")
        }
        nearStation(plan, p.pos)?.let { st ->
            AccButton(stringResource(R.string.app_loc_meet_here), k, Modifier.weight(1f)) { haptics.tick(.3f); ui.close(); onMeet(st); Qa.log("redesign live meet") }
        }
    }
}

/** The three dots (GL14): hide from each other (two taps, server-enforced, every group) and report. */
@Composable
private fun BoxScope.LiveMemberActions(ui: LiveUi, p: LiveShare.Person, k: SheetInk, haptics: Haptics) {
    var confirm by remember(p.userId) { mutableStateOf(false) }
    Box(Modifier.matchParentSize().background(Color(0x61060B16)).clickable { ui.actions = null })
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth()) {
        LiveSheet(k) {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(p.name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                ActionRow(if (confirm) stringResource(R.string.app_loc_hide_confirm) else stringResource(R.string.app_loc_hide, "⁦${p.firstName}⁩"),
                    stringResource(R.string.app_loc_hide_sub), k, danger = confirm) {
                    haptics.tick(.3f)
                    if (!confirm) confirm = true else { ui.live.block(p.userId); ui.actions = null; ui.person = null; Qa.log("redesign live block") }
                }
                ActionRow(stringResource(R.string.app_loc_report, "⁦${p.firstName}⁩"), null, k, danger = true) { haptics.tick(.3f); ui.actions = null; ui.report = p.userId; Qa.log("redesign live report") }
            }
        }
    }
}

@Composable
private fun ActionRow(title: String, sub: String?, k: SheetInk, danger: Boolean, onClick: () -> Unit) {
    Column(Modifier.fillMaxWidth().heightIn(min = 54.dp).semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onClick).padding(vertical = 8.dp)) {
        Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = if (danger) k.red else k.ink)
        if (sub != null) Small(sub, k)
    }
}

/** The support address of the stores and the policy (`site/support.html`). */
internal const val SUPPORT_EMAIL = "pinisagent@gmail.com"

/** Report (GL15): three reasons, "also hide from each other" on by default; an email with the name, the group and the reason, never a position. */
@Composable
private fun BoxScope.LiveReport(ui: LiveUi, p: LiveShare.Person, g: Groups.Group, k: SheetInk, haptics: Haptics) {
    val context = LocalContext.current
    var reason by remember(p.userId) { mutableStateOf(0) }
    var hide by remember(p.userId) { mutableStateOf(true) }
    val reasons = listOf(R.string.app_loc_r_harass, R.string.app_loc_r_unknown, R.string.app_loc_r_other).map { stringResource(it) }
    val subject = stringResource(R.string.app_loc_report_mail_subject)
    Box(Modifier.matchParentSize().background(Color(0x61060B16)).clickable { ui.report = null })
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth()) {
        LiveSheet(k) {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(stringResource(R.string.app_loc_report, "⁦${p.firstName}⁩"), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                Small(stringResource(R.string.app_loc_report_sub, "⁦${p.firstName}⁩"), k)
                reasons.forEachIndexed { i, r ->
                    val on = reason == i
                    Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).semantics(mergeDescendants = true) { role = Role.RadioButton }
                        .clickable { reason = i }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Box(Modifier.size(20.dp).clip(CircleShape).border(2.dp, if (on) k.acc else k.ink2, CircleShape).padding(4.dp).clip(CircleShape).background(if (on) k.acc else Color.Transparent))
                        Text(r, fontFamily = Gudi, fontSize = 15.sp, color = k.ink)
                    }
                }
                Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).semantics(mergeDescendants = true) { role = Role.Checkbox }.clickable { hide = !hide },
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Box(Modifier.size(20.dp).clip(RoundedCornerShape(4.dp)).border(2.dp, if (hide) k.acc else k.ink2, RoundedCornerShape(4.dp)).background(if (hide) k.acc else Color.Transparent))
                    Text(stringResource(R.string.app_loc_report_hide), fontFamily = Gudi, fontSize = 15.sp, color = k.ink)
                }
                AccButton(stringResource(R.string.app_loc_report_send), k) {
                    haptics.tick(.3f)
                    // the name, the group and the reason: never a position, never an id
                    val body = "${p.name}\n${g.name}\n${reasons[reason]}"
                    runCatching {
                        context.startActivity(android.content.Intent(android.content.Intent.ACTION_SENDTO, android.net.Uri.parse("mailto:$SUPPORT_EMAIL"))
                            .putExtra(android.content.Intent.EXTRA_SUBJECT, subject).putExtra(android.content.Intent.EXTRA_TEXT, body))
                    }
                    if (hide) ui.live.block(p.userId)
                    ui.report = null; if (hide) ui.person = null
                    Qa.log("redesign live report sent${if (hide) " hide" else ""}")
                }
            }
        }
    }
}

/** The emulator's scenes (qa/run.sh `live:*`): a group, its members and the server's answer, with no server. */
internal object LiveQa {
    private const val G = "qa-live"
    fun apply(ui: LiveUi, c: String) {
        val now = System.currentTimeMillis()
        val end = java.time.LocalDate.now().plusDays(10)
        LiveAsk.qaChecked = null; LiveAsk.qaResults = null; LiveAsk.sheet = false; LiveAsk.card = null; LiveAsk.qaGen++
        val until = now + 10 * 86_400_000L
        // the group page box (GL12, GL28) on the seeded group the emulator opens with people:group: its real id and members
        if (c == "box" || c == "boxempty" || c.startsWith("box:")) {
            val gid = LiveAsk.shownGroup
            if (gid == null) { Qa.log("redesign live qa box none"); return }
            Live.qaMe = "qa-me"
            // a second group, not shared, so the box shows "shared with 1 of 2 groups · Change" (GL28)
            Live.qaGroups = listOf(Groups.Group(gid, "Gudauri 2027", java.time.LocalDate.now(), end), Groups.Group("qa-work", "Work crew", null, end))
            Live.qaMembers = mapOf(gid to listOf(Groups.Member("qa-me", "Pini Z"), Groups.Member("qa-noa", "Noa Cohen"), Groups.Member("qa-dubi", "Dubi Albom"),
                Groups.Member("qa-tamar", "Tamar Avraham")))
            val ids = listOf("qa-me", "qa-noa", "qa-dubi", "qa-tamar")
            val shares = ids.map { Share(it, gid, now - 3_600_000, until, false) }
            // me, Noa, Dubi, Tamar; the small map crop scenes (17.12.2026): the village, the Kobi side, village to the Kudebi top, me and one near me
            val spots = when (c) {
                "box:village" -> listOf(424621 to 444851, 424709 to 444874, 424672 to 444840, 424645 to 444890)
                "box:kobi" -> listOf(425112 to 444928, 425317 to 444932, 425567 to 444975, 425440 to 444950)
                "box:spread" -> listOf(424621 to 444851, 424970 to 445075, 424712 to 444922, 424815 to 444981)
                "box:one" -> listOf(424711 to 444922, 424718 to 444930)
                else -> listOf(424712 to 444927, 424970 to 445075, 424817 to 444981, 424760 to 445010)
            }
            val pts = if (c == "boxempty") emptyList() else spots.mapIndexed { i, (la, lo) -> Pos(ids[i], la, lo, 20, now - 5_000) }
            ui.live.qaState(LiveState(shares = mapOf(gid to shares, "qa-work" to emptyList()), positions = pts, readAtMs = now))
            Qa.log("redesign live qa $c")
            return
        }
        Live.qaMe = "qa-me"
        val many = listOf(Groups.Group(G, "Gudauri 2027", java.time.LocalDate.now(), end), Groups.Group("qa-work", "Work crew", null, end),
            Groups.Group("qa-fam", "משפחה", null, end), Groups.Group("qa-club", "Ski club Haifa", null, end))
        val crew = listOf(Groups.Member("qa-me", "Pini Z"), Groups.Member("qa-noa", "Noa Cohen"), Groups.Member("qa-dubi", "Dubi Albom"),
            Groups.Member("qa-tamar", "Tamar Avraham"), Groups.Member("qa-yehuda", "Yehuda Hirsch"), Groups.Member("qa-moishi", "Moishi Bokchin"))
        Live.qaGroups = if (c.startsWith("card4") || c == "card0" || c == "cardfail" || c == "cardlater" || c == "sheet") many else listOf(many[0])
        Live.qaMembers = mapOf(G to crew,
            "qa-work" to listOf(Groups.Member("qa-me", "Pini Z"), Groups.Member("qa-avi", "Avi Levi"), Groups.Member("qa-dana", "Dana Mor"),
                Groups.Member("qa-itai", "Itai Bar"), Groups.Member("qa-rina", "Rina Sasson"), Groups.Member("qa-omer", "Omer Katz"),
                Groups.Member("qa-yael", "Yael Gat"), Groups.Member("qa-ron", "Ron Paz"), Groups.Member("qa-gil", "Gil Ofer")),
            "qa-fam" to listOf(Groups.Member("qa-me", "Pini Z"), Groups.Member("qa-miri", "Miri Z")),
            "qa-club" to listOf(Groups.Member("qa-me", "Pini Z")))
        fun sh(u: String, paused: Boolean = false, endMs: Long = until, g: String = G) = Share(u, g, now - 3_600_000, endMs, paused)
        // around New Gudauri and the Kudebi top, as the canvas's mock people stand
        fun pos(u: String, la: Int, lo: Int, ageS: Long) = Pos(u, la, lo, 20, now - ageS * 1000)
        val others = listOf(sh("qa-noa"), sh("qa-dubi"), sh("qa-tamar"))
        // me at the Goodaura bottom, Noa at the Kudebi top, Dubi and Tamar touching at the New Goodaura top (a stack)
        val pts = listOf(pos("qa-me", 424712, 444927, 3), pos("qa-noa", 424970, 445075, 8), pos("qa-dubi", 424817, 444981, 20), pos("qa-tamar", 424818, 444982, 240))
        val none = mapOf(G to others, "qa-work" to emptyList(), "qa-fam" to emptyList(), "qa-club" to emptyList<Share>())
        val s = when (c) {
            "card" -> LiveState(shares = mapOf(G to others))
            // round 3 (GL22 to GL26): four groups on one card; one left out; none; a failed press; a group joined later
            "card4" -> LiveState(shares = none)
            "card4out" -> { LiveAsk.qaChecked = setOf(G, "qa-fam", "qa-club"); LiveState(shares = none) }
            "card0" -> { LiveAsk.qaChecked = emptySet(); LiveState(shares = none) }
            "cardfail" -> { LiveAsk.qaResults = mapOf(G to true, "qa-work" to false, "qa-fam" to true, "qa-club" to true); LiveState(shares = none) }
            "cardlater" -> LiveState(shares = mapOf(G to others + sh("qa-me"), "qa-work" to listOf(sh("qa-me", g = "qa-work")),
                "qa-fam" to listOf(sh("qa-me", g = "qa-fam")), "qa-club" to emptyList()))
            // GL27: shared in two, paused in one, never agreed in one
            "sheet" -> { LiveAsk.sheet = true; LiveState(shares = mapOf(G to others + sh("qa-me"), "qa-work" to listOf(sh("qa-me", g = "qa-work")),
                "qa-fam" to listOf(sh("qa-me", paused = true, g = "qa-fam")), "qa-club" to emptyList()), positions = pts, readAtMs = now) }
            "on" -> LiveState(shares = mapOf(G to others + sh("qa-me")), positions = pts, readAtMs = now)
            "stale" -> LiveState(shares = mapOf(G to others + sh("qa-me")), positions = pts.map { if (it.userId == "qa-noa") it.copy(updatedAtMs = now - 240_000) else it }, readAtMs = now)
            "paused" -> LiveState(shares = mapOf(G to others + sh("qa-me", paused = true)))
            "over" -> LiveState(shares = mapOf(G to others + sh("qa-me", endMs = now - 1000)), notice = LiveState.Notice.TripOver)
            "joined" -> LiveState(shares = mapOf(G to others + sh("qa-me")), positions = pts, notice = LiveState.Notice.Joined(G, "Tamar Avraham"))
            "mode" -> { ui.mode = true; ui.group = G; LiveState(shares = mapOf(G to others + sh("qa-me")), positions = pts, readAtMs = now) }
            "person" -> { ui.mode = true; ui.group = G; ui.person = "qa-noa"; LiveState(shares = mapOf(G to others + sh("qa-me")), positions = pts, readAtMs = now) }
            else -> { Live.qaMe = null; Live.qaGroups = null; Live.qaMembers = null; ui.close(); ui.live.qaState(null); Qa.log("redesign live qa off"); return }
        }
        ui.live.qaState(s)
        Qa.log("redesign live qa $c")
    }
}
