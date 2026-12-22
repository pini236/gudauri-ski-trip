package io.github.pini236.skiapp.redesign

import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.em
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import androidx.compose.foundation.gestures.detectTapGestures
import io.github.pini236.skiapp.home.Around
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.qa.Qa
import androidx.compose.ui.layout.onSizeChanged
import io.github.pini236.skiapp.trip.Trip
import io.github.pini236.skiapp.ui.Icons

/** What each tile of the menu does (UX pass part 1). Null: the tile is not shown. */
internal class MenuActions(
    val onTrip: () -> Unit,
    val onSkipass: () -> Unit,
    val onGroup: (List<io.github.pini236.skiapp.group.GroupSummary>?) -> Unit,
    val onFood: (() -> Unit)?,
    val onGames: (() -> Unit)?,
    val onDays: (() -> Unit)?,
    val onLifts: () -> Unit,
    val onAccount: (() -> Unit)?,
    val onSettings: (() -> Unit)?,
    val onLanguage: (() -> Unit)?,
    /** P.28: a new meetup from the group tile; null for a guest or a user with no group's meetups to set */
    val onMeet: (() -> Unit)? = null,
    /** useful places (canvas page svc): null when services.json is missing; [usefulLine] is the tile's live line */
    val onUseful: (() -> Unit)? = null,
    val usefulLine: String? = null,
    /** MTA's live cameras: null when there are none */
    val onCams: (() -> Unit)? = null,
    val camsLine: String? = null,
)

/**
 * The menu (UX pass part 1, boards MN1 to MN6): everything that is not the mountain, in one bottom sheet: the trip as a
 * small boarding pass, six tiles with one live line each, and the account, the settings and the language. It opens over
 * the mountain with no camera flight; a drag down, back, or a touch on the mountain closes it.
 */
@Composable
internal fun BoxScope.MenuSheet(
    scene: MapScene, around: Around?, night: Boolean, haptics: Haptics, liftsLine: String, status: io.github.pini236.skiapp.status.LiftStatus?, offline: Boolean, meetNow: Pair<String, String>?,
    food: Int, actions: MenuActions, onClose: () -> Unit,
) {
    val k = remember(night) { SheetInk(night) }
    val ctx = LocalContext.current
    val nf = remember { java.text.NumberFormat.getIntegerInstance() }
    val enter = remember { Animatable(0f) }
    LaunchedEffect(Unit) { enter.animateTo(1f, tween(if (io.github.pini236.skiapp.ui.Motion.reduced(ctx)) 1 else 250)); Qa.log("redesign menu open") }
    androidx.activity.compose.BackHandler { onClose() }
    LaunchedEffect(Unit) { if (Hints.next(ctx, Hints.VILLAGE) == -1 && Hints.next(ctx, Hints.MENU) == 0) Hints.setNext(ctx, Hints.MENU, -1) }
    // the veil over the mountain; a touch on it closes the menu
    Box(Modifier.fillMaxSize().alpha(enter.value).background(if (night) Color(0x73030F14) else Color(0x6607272D))
        .pointerInput(Unit) { detectTapGestures { onClose() } })
    val groups by produceState<List<io.github.pini236.skiapp.group.GroupSummary>?>(
        GroupListCache.read(ctx)?.map { r -> GroupListCache.dates(ctx)[r.id].let { io.github.pini236.skiapp.group.GroupSummary(r.id, r.name, it?.first, it?.second) } }, around?.people) {
        val fresh = runCatching { around?.people?.api?.myGroups() }.getOrNull()
        if (fresh != null) {
            GroupListCache.writeDates(ctx, fresh)
            val old = GroupListCache.read(ctx).orEmpty().associateBy { it.id }
            GroupListCache.write(ctx, fresh.map { io.github.pini236.skiapp.group.MyGroup(it.id, it.name, old[it.id]?.members, old[it.id]?.admin == true) })
        }
        value = fresh ?: value
    }
    var groupWaiting by remember { mutableStateOf(false) }
    LaunchedEffect(groups, groupWaiting) { if (groupWaiting && groups != null) { groupWaiting = false; actions.onGroup(groups) } }
    // my days: how many, and the ski distance summed from the saved results (the same files the days list reads)
    val daysInfo by produceState(0 to 0.0) { value = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
        runCatching {
            val files = io.github.pini236.skiapp.dayrec.DayRec.store(ctx).days()
            var m = 0.0
            for (f in files) runCatching { m += org.json.JSONObject(io.github.pini236.skiapp.dayrec.DayStore.resultOf(f).readText()).optJSONObject("stats")?.optDouble("ski_dist_m", 0.0) ?: 0.0 }
            files.size to m
        }.getOrDefault(0 to 0.0) } }
    val days = daysInfo.first
    // the group tile's circles: the members of my first group, from the phone's copy (no wait on the network)
    val members by produceState<List<Pair<String, String>>>(emptyList(), groups) {
        val id = groups?.firstOrNull()?.id
        value = if (id == null) emptyList() else kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            runCatching { around?.people?.api?.watch(id)?.now?.group?.members?.map { it.userId to it.name } }.getOrNull().orEmpty() }
    }
    val waiting by produceState(false, groups) {
        value = if (!groups.isNullOrEmpty()) false else kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            runCatching { around?.people?.api?.pendingRequests()?.isNotEmpty() == true }.getOrDefault(false) }
    }
    val me = remember(around?.people) { runCatching { around?.people?.api?.me() }.getOrNull()?.takeIf { it.registered || it.name != null } }
    val wx = io.github.pini236.skiapp.weather.LocalWeather.current
    val temp = wx.usable?.now("goodaura", wx.local)?.temp
    val menuName = stringResource(R.string.app_dock_menu)
    var acted by remember { androidx.compose.runtime.mutableIntStateOf(0) }
    Column(Modifier.align(Alignment.BottomCenter).sheetWidth().alpha(enter.value)
        .semantics { contentDescription = menuName }
        .pointerInput(Unit) { detectVerticalDragGestures(onDragStart = { acted = 0 }) { _, dy -> if (acted == 0 && dy > 18f) { acted = 1; onClose() } } }
        .navigationBarsPadding().padding(start = 8.dp, end = 8.dp, bottom = 10.dp)
        .shadow(16.dp, MOSAIC, clip = false).clip(MOSAIC).background(Enamel.METAL).padding(4.dp).clip(RoundedCornerShape(26.dp))
        .heightIn(max = 760.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(3.dp)) {
        val t = around?.trip
        val pr = around?.prices?.takeIf { it.valid(around.today) }
        val tripPrice = around?.let { tripSkipass(it, t) }
        val passLine = when {
            pr == null -> stringResource(R.string.weather_none)
            tripPrice != null && t != null -> t.skiDayCount().let { n -> pluralStringResource(R.plurals.app_vill_pass_trip, n, n.toString(), "\u2066${nf.format(tripPrice)} ₾\u2069") }
            else -> pr.daily(false)?.let { stringResource(R.string.app_vill_pass_day, "\u2066${nf.format(it)} ₾\u2069") } ?: stringResource(R.string.weather_none)
        }
        val g = groups
        // push (PU6, PU13): the requests waiting in the groups I run, after a meetup now and before today's lines
        val waitingN = io.github.pini236.skiapp.push.Push.total
        val pick = io.github.pini236.skiapp.push.PushRules.tileLine(meetNow != null, waitingN)
        // group live location (GL2): "3 on the mountain now", from the server's shares only
        val liveShare = io.github.pini236.skiapp.live.Live.of(ctx)
        val liveState by liveShare.state.collectAsState()
        val onMountain = remember(liveState, g) { g.orEmpty().flatMap { liveShare.onMap(liveState, it.id) }.map { it.userId }.toSet().size }
        // precedence for an admin (push round 2): a meetup now, then requests, then the live location line
        val groupLine = when {
            meetNow != null -> stringResource(R.string.app_vill_grp_meet, meetNow.first, meetNow.second)
            pick == io.github.pini236.skiapp.push.PushRules.TileLine.REQUESTS -> pluralStringResource(R.plurals.app_push_tile_n, waitingN, waitingN.toString())
            onMountain > 0 -> pluralStringResource(R.plurals.app_loc_menu_sub, onMountain, onMountain.toString())
            g == null && around?.people != null -> null // still loading: a bar, never "none"
            g.isNullOrEmpty() -> if (waiting) stringResource(R.string.join_pending_title) else stringResource(R.string.app_menu_grp_none)
            g.size == 1 -> if (members.isNotEmpty()) pluralStringResource(R.plurals.app_menu_grp_no_meet, members.size, members.size.toString()) else g[0].name
            else -> pluralStringResource(R.plurals.app_vill_grp_n, g.size, g.size.toString())
        }
        // the lifts tile: a fresh report with the temperature; before the season the opening date and the days left
        val ov = around?.opening
        val liftsText = when {
            offline -> stringResource(R.string.app_now_offline)
            // the opening is set only while the season is not live (Season.decide), so a fresh all-closed report keeps the count
            ov != null && ov.days > 0 -> pluralStringResource(R.plurals.app_menu_lifts_pre, ov.days, io.github.pini236.skiapp.season.shortDate(ov.open), ov.days.toString())
            status != null && status.fresh -> stringResource(R.string.app_menu_lifts_now, status.open.toString(), status.names.size.toString(), io.github.pini236.skiapp.weather.deg(temp))
            else -> liftsLine
        }
        val requests = if (waitingN > 0) pluralStringResource(R.plurals.app_push_tile_a11y, waitingN, waitingN.toString()) else null
        val pass = MTile(Pin.PASS, stringResource(R.string.app_skipass_title), passLine, null, actions.onSkipass)
        val group = MTile(Pin.GROUP, stringResource(R.string.app_grp_title), groupLine, "group", { if (g == null && around?.people != null) groupWaiting = true else actions.onGroup(g) }, busy = groupWaiting,
            end = if (FoodMap.meetPillShown(g?.size ?: 0, actions.onMeet != null)) ({ MeetPill(haptics, actions.onMeet!!) }) else null, count = waitingN, a11y = requests)
        val lifts = MTile(Pin.LIFTS, stringResource(R.string.app_menu_lifts), liftsText, null, actions.onLifts)
        val foodT = actions.onFood?.takeIf { food > 0 }?.let { MTile(Pin.FOOD, stringResource(R.string.app_vill_food), pluralStringResource(R.plurals.app_menu_food_n, food, food.toString()), null, it) }
        val games = actions.onGames?.let { MTile(Pin.GAMES, stringResource(R.string.app_cabin_title), pluralStringResource(R.plurals.app_menu_games_n, around?.games ?: 0, (around?.games ?: 0).toString()), null, it) }
        val daysT = actions.onDays?.let { MTile(Pin.DAYS, stringResource(R.string.app_days_title),
            if (days > 0) pluralStringResource(R.plurals.app_menu_days_n, days, io.github.pini236.skiapp.dayrec.ui.LiveNumbers.km(daysInfo.second), days.toString()) else stringResource(R.string.app_menu_days_none), null, it) }
        val useful = actions.onUseful?.let { MTile(Pin.USEFUL, stringResource(R.string.app_menu_useful), actions.usefulLine, null, it) }
        val cams = actions.onCams?.let { MTile(Pin.CAMS, stringResource(R.string.app_cams_title), actions.camsLine, null, it) }
        val big = bigText()
        // the mosaic: rows of a two-column and a four-column part, the enamels held by the metal between them; a part that is off
        // leaves its room to its neighbour. The rows share the screen's height, 134 on a tall phone and never under 104
        val h = ((LocalConfiguration.current.screenHeightDp - 150 - 24 - 48 - 60) / 5).coerceIn(104, 134).dp
        var at = 0
        @Composable fun row(vararg cells: Pair<MTile?, Float>) {
            val on = cells.filter { it.first != null }
            if (big) { for ((m, _) in on) { Cell(m!!, Modifier.fillMaxWidth().heightIn(min = 92.dp), haptics, at++, tall = false) }; return }
            if (on.isEmpty()) return
            Row(Modifier.fillMaxWidth().height(h), horizontalArrangement = Arrangement.spacedBy(3.dp)) { for ((m, w) in on) Cell(m!!, Modifier.weight(w).fillMaxHeight(), haptics, at++, tall = true) }
        }
        // WN13: "new this season", the first row while something is announced; opens the shelf on its lens
        io.github.pini236.skiapp.whatsnew.WhatsNewMenuTile(haptics) { io.github.pini236.skiapp.whatsnew.WhatsNewChrome.openLens(); onClose() }
        TripCells(around, haptics, if (big) null else h, actions.onTrip); at += 2
        row(pass to 3f, group to 3f)
        row(lifts to 4f, foodT to 2f)
        row(games to 3f, daysT to 3f)
        row(useful to 3f, cams to 3f)
        Row(Modifier.fillMaxWidth().height(if (big) 60.dp else 48.dp), horizontalArrangement = Arrangement.spacedBy(3.dp)) {
            actions.onAccount?.let { Foot(Icons.user, stringResource(R.string.app_menu_account), haptics, Modifier.weight(1f), it,
                lead = me?.let { m -> ({ Av(m.name, m.userId, 24) }) }) }
            actions.onSettings?.let { Foot(Icons.gear, stringResource(R.string.about_settings), haptics, Modifier.weight(1f), it) }
            actions.onLanguage?.let { Foot(Icons.globe, io.github.pini236.skiapp.i18n.Lang.current(ctx.resources).name, haptics, Modifier.weight(1f), it) }
        }
    }
    HintSequence(Hints.MENU, listOf(HintStep("trip", R.string.app_hint_trip, 16f), HintStep("group", R.string.app_hint_group, 16f)), ready = true, night = night, again = Hints.again)
}

private val MOSAIC = RoundedCornerShape(30.dp)
private val CELL = RoundedCornerShape(7.dp)

private class MTile(val pin: Pin, val title: String, val line: String?, val hint: String?, val onTap: () -> Unit, val busy: Boolean = false,
                    val end: (@Composable () -> Unit)? = null,
                    /** push (PU6): the requests waiting, at the title; [a11y] says it in words instead */
                    val count: Int = 0, val a11y: String? = null)

/** A cell comes up in its turn, 24 ms after the one before (nothing moves with reduced motion). */
@Composable
private fun Modifier.turn(i: Int): Modifier {
    val reduced = still()
    val a = remember { Animatable(if (reduced) 1f else 0f) }
    LaunchedEffect(Unit) { if (!reduced) { kotlinx.coroutines.delay(24L * i); a.animateTo(1f, tween(240)) } }
    return graphicsLayer { alpha = a.value; val s = .94f + .06f * a.value; scaleX = s; scaleY = s }
}

/** One enamel of the mosaic: its pin at the end's top, the title and the live line at the start's foot, never over one another. */
@Composable
private fun Cell(m: MTile, mod: Modifier, haptics: Haptics, i: Int, tall: Boolean) {
    val c = m.pin.c
    val src = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }
    BoxWithConstraints(mod.let { if (m.hint != null) it.hintTarget(m.hint) else it }.turn(i).sink(src, 2.dp).alpha(if (m.busy) .7f else 1f).enamel(c, CELL, 0.dp)
        .onSizeChanged { if (Qa.enabled) Qa.log("redesign menu tile h=" + it.height + " " + m.title) }
        .semantics(mergeDescendants = true) { role = Role.Button; m.a11y?.let { contentDescription = it } }
        .clickable(src, androidx.compose.material3.ripple()) { haptics.tick(.3f); m.onTap() }) {
        // a pin gives way to a title (or a line) that would reach it: it goes up and smaller, the words are never over it
        val meets = maxOf(m.title.length * 9.2f, minOf((m.line ?: "").length * 6.4f, maxWidth.value - 22f)) + 12f + 96f > maxWidth.value
        var textPx by remember { androidx.compose.runtime.mutableIntStateOf(0) }
        val words = with(androidx.compose.ui.platform.LocalDensity.current) { textPx.toDp() }
        if (tall) PinArt(m.pin, (maxHeight - if (meets) maxOf(words + 8.dp, 53.dp) else 40.dp).coerceIn(38.dp, 96.dp), Modifier.align(Alignment.TopEnd).padding(top = 5.dp, end = 6.dp))
        else PinArt(m.pin, 76.dp, Modifier.align(Alignment.CenterEnd).padding(end = 10.dp))
        m.end?.let { Box(Modifier.align(Alignment.TopStart).padding(start = 9.dp, top = 9.dp)) { it() } }
        Column(Modifier.align(if (tall) Alignment.BottomStart else Alignment.CenterStart).fillMaxWidth().onSizeChanged { textPx = it.height }.padding(start = 12.dp, end = if (tall) 10.dp else 96.dp, bottom = if (tall) 8.dp else 10.dp, top = if (tall) 0.dp else if (m.end != null) 50.dp else 10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                FitText(m.title, 18f, 13f, Enamel.on(c), Modifier.weight(1f, fill = false), maxLines = if (tall) 1 else 2)
                if (m.count > 0) PushCount(m.count, SheetInk(true), ring = Enamel.WIRE)
            }
            // a changed line cross-fades in place (150 ms), the frame never moves
            androidx.compose.animation.Crossfade(m.line, animationSpec = androidx.compose.animation.core.tween(150), label = "line") { line ->
                if (line == null) Box(Modifier.padding(vertical = 3.dp).size(90.dp, 10.dp).clip(CircleShape).background(Enamel.on(c).copy(alpha = .25f)))
                else Text(line, fontFamily = Gudi, fontSize = 12.5.sp, lineHeight = 15.sp, color = Enamel.on2(c), maxLines = if (tall) 2 else 3, overflow = TextOverflow.Ellipsis)
            }
        }
    }
}

/** P.28: "+ מפגש" at the group cell's top; opens the existing meetup flow. */
@Composable
private fun MeetPill(haptics: Haptics, onMeet: () -> Unit) {
    val a11y = stringResource(R.string.app_menu_meet_btn_a11y)
    // 34 dp of layout only: Compose widens the pointer area of a clickable to the 48 dp minimum by itself
    Box(Modifier.height(34.dp).enamel(Enamel.PETROL, Enamel.TAG, 1.5.dp).clickable { haptics.tick(.3f); onMeet() }
        .semantics { contentDescription = a11y; role = Role.Button }.padding(horizontal = 10.dp), contentAlignment = Alignment.Center) {
        Text("+ " + stringResource(R.string.app_menu_meet_btn), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = Color.White, maxLines = 1)
    }
}

@Composable
private fun Foot(icon: ImageVector, text: String, haptics: Haptics, mod: Modifier, onTap: () -> Unit, lead: (@Composable () -> Unit)? = null) {
    Row(mod.fillMaxHeight().enamel(Enamel.PETROL, CELL, 0.dp)
        .semantics { role = Role.Button }.clickable { haptics.tick(.3f); onTap() }.padding(horizontal = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(7.dp, Alignment.CenterHorizontally)) {
        if (lead != null) lead() else Icon(icon, null, Modifier.size(20.dp), tint = Color.White)
        FitText(text, 15f, 11.5f, Color.White, Modifier.weight(1f, fill = false))
    }
}

/** The trip: lapis with the plane, and beside it, in saffron, how many days are left (or which ski day this is). One touch, one name. */
@Composable
private fun TripCells(around: Around?, haptics: Haptics, h: androidx.compose.ui.unit.Dp?, onTap: () -> Unit) {
    val t = around?.trip
    val c = Pin.TRIP.c
    val stage = t?.stage(java.time.LocalDateTime.now(io.github.pini236.skiapp.meet.Meet.GUDAURI))
    val src = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }
    Row(Modifier.fillMaxWidth().hintTarget("trip").let { if (h != null) it.height(h) else it.height(IntrinsicSize.Min).heightIn(min = 120.dp) }.turn(1).sink(src, 2.dp)
        .semantics(mergeDescendants = true) { role = Role.Button }.clickable(src, null) { haptics.tick(.3f); onTap() }, horizontalArrangement = Arrangement.spacedBy(3.dp)) {
        Box(Modifier.weight(4f).fillMaxHeight().enamel(c, CELL, 0.dp)) {
            if (h != null) PinArt(Pin.TRIP, (h - 34.dp).coerceIn(64.dp, 104.dp), Modifier.align(Alignment.TopEnd).padding(top = 3.dp, end = 3.dp))
            Column(Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(start = 12.dp, end = 10.dp, bottom = 8.dp, top = 8.dp)) {
                if (t == null) {
                    Text(stringResource(R.string.app_home_trip), fontFamily = Gudi, fontSize = 12.5.sp, color = Enamel.on2(c))
                    FitText(stringResource(R.string.trip_when_fly), 18f, 14f, Color.White)
                    Box(Modifier.padding(top = 6.dp).clip(Enamel.TAG).background(Enamel.SAFFRON).padding(horizontal = 12.dp, vertical = 5.dp)) {
                        Text("+ " + stringResource(R.string.app_menu_trip_add), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Enamel.INK)
                    }
                } else {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        Text(t.out.fromCode ?: t.out.from, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 20.sp, color = Color.White, maxLines = 1)
                        Icon(Icons.forward, null, Modifier.size(17.dp), tint = Color.White)
                        Text(t.out.toCode ?: t.out.to, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 20.sp, color = Color.White, maxLines = 1)
                    }
                    Text(pluralStringResource(R.plurals.app_vill_trip_dates, t.skiDayCount(), tripSpan(t.out.date, t.ret?.date), t.skiDayCount().toString()),
                        fontFamily = Gudi, fontSize = 12.5.sp, lineHeight = 15.sp, color = Enamel.on2(c), maxLines = if (h == null) 3 else 1, overflow = TextOverflow.Ellipsis)
                }
            }
        }
        val num: Int?; val word: String?
        when (stage) {
            is Trip.Stage.Before -> { num = stage.days; word = pluralStringResource(R.plurals.app_pass_days, stage.days) }
            is Trip.Stage.SkiDay -> { num = stage.n; word = stringResource(R.string.trip_ski_day_of, stage.n.toString(), stage.of.toString()) }
            else -> { num = null; word = null }
        }
        if (stage != null) Box(Modifier.weight(2f).fillMaxHeight().enamel(Enamel.SAFFRON, CELL, 0.dp)) {
            if (num == null) Icon(Icons.check, null, Modifier.align(Alignment.Center).size(38.dp), tint = Enamel.INK)
            else Column(Modifier.align(Alignment.BottomStart).padding(horizontal = 12.dp, vertical = 8.dp)) {
                Text(num.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(50f), lineHeight = 1.em, color = Enamel.INK, maxLines = 1)
                Text(word!!, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 12.5.sp, lineHeight = 14.sp, color = Enamel.on2(Enamel.SAFFRON), maxLines = 2)
            }
        }
    }
}
