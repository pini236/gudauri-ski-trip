package io.github.pini236.skiapp.redesign

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.BuildConfig
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.Runs
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.ui.LiveNumbers
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import io.github.pini236.skiapp.dayrec.upload.DayUpload
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.map.Sky
import io.github.pini236.skiapp.qa.Qa
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/** What the day of a recording shows now. */
private sealed interface Shown {
    data object Reading : Shown
    /** One recording: its own screen, as it always was. */
    class One(val file: File, val ridge: Boolean) : Shown
    class Merged(val day: DateDay) : Shown
}

/**
 * The day of [file]'s date (step B, boards DD50 to DD65), only with the list by date. One recording in the day: today's
 * [DayMountain] of it, with the delete line its page gets (DD23). Several: the merged day. A day never stays open without a
 * recording. Everything is read again when it opens; a delete puts the day together again from the recordings that are left.
 */
@Composable
internal fun DayOfDate(file: File, scene: MapScene, mode: DayNight.Mode, haptics: Haptics, onSample: () -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    // with whose date it is: what a page that did not come back after a restart had saved is given to the next page that opens
    var saved by rememberSaveable(file.path) { mutableStateOf<String?>(null) }
    var shown by remember(file) { mutableStateOf<Shown>(Shown.Reading) }
    var again by remember(file) { mutableIntStateOf(0) }
    LaunchedEffect(file, again) {
        withContext(Dispatchers.Default) {
            // the recorder closes the day that was just stopped, and writes its result; wait for it, up to a minute (as its own screen)
            var waited = 0
            while (DayRec.recording && (DayRec.current == null || DayRec.current == file) && waited < 200) { delay(300); waited++ }
            val d = DateDay.savedDate(saved, file) ?: DateDay.dateOf(file)?.also { saved = DateDay.toSave(it, file) }
            val files = if (d == null) emptyList() else DateDay.files(DayRec.store(context).dir, d)
            if (d == null || files.size < 2) { shown = Shown.One(files.firstOrNull() ?: file, false); return@withContext }
            fun running(f: File) = f == DayRec.current
            val elev = { x: Float, y: Float -> scene.terrain.elev(x, y) }
            // the result alone: opening a date never runs the counters of the moments (the recorder and the list do, once per recording)
            fun result(f: File) = runCatching { DayAnalysis.write(DayAnalysis.analyzer(context), DayAnalysis.version(context), f) }.getOrNull()?.let { r -> runCatching { JSONObject(r.readText()) }.getOrNull() }
            // one recording after another, so only one log is in memory; what is slow is shown as it comes (DD65)
            val began = System.currentTimeMillis()
            val rules = DateStory.rules(context)
            val done = HashMap<File, DateDay.Part>()
            var waiting: Map<File, DateDay.Part>? = null
            // the emulator's run holds the date after its first recording (qa.redesign date:wait, until date:go)
            val hold = BuildConfig.DEBUG && RedesignQa.cmd == "date:wait"
            for ((i, f) in files.withIndex()) {
                while (hold && i > 0 && RedesignQa.cmd != "date:go") delay(200)
                currentCoroutineContext().ensureActive()
                done[f] = DateDay.part(f, if (running(f)) null else result(f), waiting = false, running = running(f), share = files.size, elev = elev)
                if (done.size < files.size && (hold || System.currentTimeMillis() - began > SLOW_MS)) {
                    val w = waiting ?: files.filter { it !in done }.associateWith { DateDay.part(it, null, waiting = true, running = running(it), share = files.size, elev = elev) }.also { waiting = it }
                    val day = DateDay(d, files.map { done[it] ?: w.getValue(it) }, rules)
                    if (day.page == DayScreen.Page.MERGED && day.numbers != null) shown = Shown.Merged(day)
                }
            }
            val day = DateDay(d, files.map { done.getValue(it) }, rules)
            if (day.page == DayScreen.Page.MERGED && day.ready) { day.film; day.story } // made here, not on the first frame that asks
            val self = done[file]?.rec
            shown = when {
                // it was opened by a recording that is not of the day (no descents): its own end screen, as before
                again == 0 && self != null && day.recs.none { it.id == self.id } -> Shown.One(file, false)
                day.page == DayScreen.Page.MERGED -> Shown.Merged(day)
                else -> Shown.One(day.parts.firstOrNull()?.file ?: file, false)
            }
            Qa.log("redesign date day $d ${day.recs.joinToString(",") { it.state.name.lowercase() }} points ${day.paint.points}")
        }
    }
    val merged = (shown as? Shown.Merged)?.day
    // the one being recorded now is read once it ends
    val now = merged?.parts?.firstOrNull { it.rec.state == DaysByDate.State.RUNNING }?.file
    LaunchedEffect(now) { if (now != null) { while (DayRec.current == now || DayRec.finishing) delay(2_000); again++ } }

    val delete = { f: File ->
        DayRec.store(context).delete(f)
        // the last picture and film that were shared, whichever recording they were of
        for (n in listOf("day.png", "day.mp4")) File(File(context.cacheDir, "share"), n).delete()
        if (RunDone.pending(context)?.id == DaysByDate.idOf(f)) RunDone.clear(context)
        DayUpload.deleted(context)
        val left = merged?.without(DaysByDate.idOf(f))
        Qa.log("redesign date deleted ${DaysByDate.idOf(f)} left ${left?.recs?.size ?: 0} ${left?.numbers?.let { "${it.descents} ${Math.round(it.dropM)}" } ?: "-"}")
        when (left?.page) {
            DayScreen.Page.MERGED -> shown = Shown.Merged(left)
            DayScreen.Page.ONE -> shown = Shown.One(left.parts[0].file, true)
            else -> onBack()
        }
    }
    when (val s = shown) {
        Shown.Reading -> {
            BackHandler { onBack() }
            val night = remember(mode) { Sky.at(DayNight.lightTime(System.currentTimeMillis(), mode)).dark }
            Box(Modifier.fillMaxSize().background(if (night) Color(0xFF0A1322) else Color(0xFFF2F5F9)), contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.app_day_loading), fontFamily = Gudi, fontSize = 15.sp, color = if (night) Color(0xB3EAF0F7) else Color(0xFF5B6B7B))
            }
        }
        is Shown.One -> DayMountain(s.file, false, scene, mode, haptics, openRidge = s.ridge, onSample = onSample, onDelete = { delete(s.file) }, onBack = onBack)
        is Shown.Merged -> DayMountain(file, false, scene, mode, haptics, onSample = onSample, date = s.day, onDeleteOf = delete, onBack = onBack)
    }
}

/** Longer than this and the recordings that are ready are shown while the others are analysed. */
private const val SLOW_MS = 1_500L

/** "35 min", or "1:05 h" from an hour. */
@Composable
private fun length(minutes: Int) = if (minutes < 60) stringResource(R.string.app_rec_minutes, minutes)
    else stringResource(R.string.app_md_dur_h, (minutes / 60).toString(), "%02d".format(Locale.ROOT, minutes % 60))

/** Hours read left to right in every language. */
internal fun ltr(s: String) = "\u2066$s\u2069"

/** The hours of a recording of [date], "09:30–12:58", with the date of its end when it is another one. */
internal fun hoursOf(r: DaysByDate.Rec, date: String): String {
    val s = DayScreen.span(r); val from = DaysByDate.hm(s.first, r.tz)
    if (r.state == DaysByDate.State.RUNNING || r.end == null) return ltr(from)
    val end = DaySummary.dayOf(s.last, r.tz)
    return ltr("$from–${DaysByDate.hm(s.last, r.tz)}" + if (end != date) " (${short(end)})" else "")
}
private fun short(date: String) = LocalDate.parse(date).let { "${it.dayOfMonth}.${it.monthValue}" }

/** The date's hours for the mountain's title: the first recording's beginning to the last end. */
internal fun hoursOf(d: DateDay): String {
    val last = d.recs.filter { it.end != null && it.state != DaysByDate.State.RUNNING }.maxByOrNull { DayScreen.span(it).last } ?: return ltr(DaysByDate.hm(DayScreen.span(d.recs[0]).first, d.recs[0].tz))
    val end = DaySummary.dayOf(DayScreen.span(last).last, last.tz)
    return "${DaysByDate.hm(DayScreen.span(d.recs[0]).first, d.recs[0].tz)}–${DaysByDate.hm(DayScreen.span(last).last, last.tz)}" + if (end != d.date) " (${short(end)})" else ""
}

/** The ridge of a date and its timeline, over all its recordings (boards DD52, DD53, DD54, DD60, DD62, DD65, DD67). The page of one recording is [DayRidge]. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun DateRidge(d: DateDay, runs: Runs?, night: Boolean, haptics: Haptics, onDelete: (File) -> Unit,
                       /** The story of the date and its picture; null while they wait (DD65), or there is nothing to tell. */
                       onShare: (() -> Unit)?, onBack: () -> Unit) {
    val places = io.github.pini236.skiapp.places.LocalPlaces.current
    val dens = LocalContext.current.resources.displayMetrics.density
    val bg = if (night) Color(0xFF0A1322) else Color(0xFFF2F5F9)
    val ink = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233)
    val muted = if (night) Color(0xB3EAF0F7) else Color(0xFF5B6B7B)
    val glass = if (night) Color(0xEB0F1828) else Color(0xF5FFFFFF)
    val rule = if (night) Color(0x33FFFFFF) else Color(0x1F0E2233)
    val ramp = if (night) DayPaint.NIGHT else DayPaint.DAY
    val tc = TlColors(ink, muted, rule, glass, night)
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val groups = remember(d, places) { d.rows(runs, places?.places.orEmpty()) }
    // the rows of the day one after another, to know which one ends its recording
    val flat = remember(groups) { groups.flatMap { it.rows } }
    LaunchedEffect(d) { Qa.log("redesign date ridge ${flat.size} seams ${d.pieces.count { it.seam }} heads ${groups.size} cut ${flat.count { it is DayScreen.Cut }} nothing ${flat.count { it is DayScreen.Blank }}") }
    // one descent as a film, from its own recording
    var film by remember(d) { mutableStateOf<Pair<DateDay.Part, DayModel.Descent>?>(null) }
    BackHandler(film != null) { film = null }

    val listState = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val rowTimes = remember(groups) { buildList<Long?> { add(null); add(null); add(null); for (g in groups) { add(null); g.rows.forEach { add(it.t) } } } }
    LaunchedEffect(RedesignQa.seq) {
        when (RedesignQa.cmd) {
            "ridge:end" -> { listState.scrollToItem(rowTimes.size); Qa.log("redesign day ridge end") }
            // the last row of the first recording under the strip, and the first head with a date
            "ridge:seam" -> { val i = rowTimes.indexOf(flat.indices.firstOrNull { DayScreen.ends(flat, it) }?.let { flat[it].t }); if (i > 0) listState.scrollToItem(i - 1, -(180 * dens).toInt()); Qa.log("redesign day ridge seam") }
            "ridge:midnight" -> { val i = 3 + groups.takeWhile { it.date == null }.sumOf { it.rows.size + 1 }; listState.scrollToItem((i - 2).coerceAtLeast(0), -(140 * dens).toInt()); Qa.log("redesign day ridge midnight") }
        }
    }
    val showStrip by remember { derivedStateOf { listState.firstVisibleItemIndex >= 2 } }
    val stripAlpha by animateFloatAsState(if (showStrip && d.pieces.isNotEmpty()) 1f else 0f, label = "dateStrip")
    val window by remember(rowTimes) { derivedStateOf {
        val vis = listState.layoutInfo.visibleItemsInfo.map { it.index }.filter { it < rowTimes.size && rowTimes[it] != null }
        val next = vis.maxOrNull()?.let { m -> rowTimes.drop(m + 1).firstOrNull { it != null } }
        DayTimelineRules.window(vis.map { rowTimes[it]!! }, next, d.paint.t0, d.paint.t1)
    } }

    Box(Modifier.fillMaxSize().background(bg)) {
        LazyColumn(state = listState, modifier = Modifier.fillMaxSize().statusBarsPadding().then(if (film != null) Modifier.clearAndSetSemantics { } else Modifier),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 72.dp, bottom = 40.dp)) {
            item { d.numbers?.let { n -> FourNumbers(n.descents, if (n.holeOnly) null else n.distM, n.dropM, n.hours, tc) } }
            item { if (d.pieces.isNotEmpty()) DateChart(d, night, ramp, tc) }
            item { d.numbers?.let { n -> WhereBar(n.where, ramp, tc) } }
            for (g in groups) {
                item {
                    if (g.date == null) ChapterHead(if (g.part == 0) R.string.app_day_morning else R.string.app_day_noon, g.descents, tc)
                    else DateHead(g.date, g.descents, tc)
                }
                items(g.rows) { r ->
                    when (r) {
                        is DayScreen.Cut -> CutRow(r, tc)
                        is DayScreen.Blank -> BlankRow(r, tc)
                        is DayScreen.Unread -> UnreadRow(r, tc)
                        is DayScreen.Own -> {
                            val ends = remember(flat, r) { DayScreen.ends(flat, flat.indexOf(r)) }
                            OwnRow(r, d, runs, ramp, if (ends) tc.noLine() else tc) { p, x -> haptics.tick(.3f); film = p to x }
                            if (ends) Spacer(Modifier.height(12.dp))
                        }
                    }
                }
            }
            item { RecordingsOfDay(d, tc, haptics, onDelete) }
        }
        // the top pill: back, and the ridge of the day with its date
        Row(Modifier.statusBarsPadding().padding(horizontal = 8.dp, vertical = 8.dp).fillMaxWidth().height(48.dp)
            .shadow(10.dp, RoundedCornerShape(24.dp)).clip(RoundedCornerShape(24.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(24.dp)),
            verticalAlignment = Alignment.CenterVertically) {
            val back = stringResource(R.string.app_g_back)
            Box(Modifier.size(48.dp).clickable(role = Role.Button) { onBack() }.semantics { contentDescription = back }, contentAlignment = Alignment.Center) {
                Text(if (rtl) "›" else "‹", fontFamily = Gudi, fontSize = 20.sp, color = ink)
            }
            Text(stringResource(R.string.app_ridge_title) + " · " + dateText(d.date), Modifier.weight(1f).padding(end = if (onShare == null) 16.dp else 0.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = ink, maxLines = 2)
            // as on the page of one recording ([DayRidge])
            if (onShare != null) Text(stringResource(R.string.app_day_share), Modifier.padding(end = 6.dp).clip(RoundedCornerShape(18.dp)).clickable(role = Role.Button) { onShare() }
                .padding(horizontal = 12.dp, vertical = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = ink)
        }
        if (stripAlpha > 0.01f && film == null) DateStrip(d, ramp, tc, window,
            Modifier.statusBarsPadding().padding(start = 16.dp, end = 16.dp, top = 64.dp).graphicsLayer { alpha = stripAlpha; translationY = -8.dp.toPx() * (1f - stripAlpha) }) { t ->
            DayTimelineRules.scrollTarget(rowTimes, t)?.let { i -> haptics.tick(.2f); scope.launch { listState.animateScrollToItem(i, -(52 * dens).toInt()) } }
        }
        film?.let { (p, x) -> RunFilm(x, segOf(p.segs, x), p.segs, p.paint, runs, night, haptics) { film = null } }
    }
}

internal fun dateText(date: String): String = LocalDate.parse(date).let { "${it.dayOfMonth}.${it.monthValue}.${it.year}" }

/** The head of the rows after midnight (DD62): their date, as the day's list writes it. */
@Composable
internal fun DateHead(date: String, descents: Int, c: TlColors) {
    val locale = LocalContext.current.resources.configuration.locales[0]
    Row(Modifier.padding(top = 14.dp, bottom = 4.dp), verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(DateTimeFormatter.ofPattern("EEE", locale).format(LocalDate.parse(date)) + " · " + ltr(short(date)), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = c.muted)
        Text(pluralStringResource(R.plurals.app_md_runs, descents, descents), fontFamily = Gudi, fontSize = 12.sp, color = c.muted)
    }
}

@Composable
private fun OwnRow(r: DayScreen.Own, d: DateDay, runs: Runs?, ramp: IntArray, c: TlColors, onFilm: (DateDay.Part, DayModel.Descent) -> Unit) {
    fun at(t: Long) = DaysByDate.hm(t, r.rec.tz)
    when (val x = r.row) {
        is DayTimelineRules.Lift -> LiftRowView(x, r.at, c)
        is DayTimelineRules.Queue -> QueueRowView(x, r.at, c)
        is DayTimelineRules.Walk -> WalkRowView(x, r.at, c)
        is DayTimelineRules.Break -> BreakRowView(x, r.at, at(x.t0 + x.minutes * 60_000L), c)
        is DayTimelineRules.Descent -> {
            val p = d.part(r.rec.id)
            val strip = remember(p, x) { DayTimelineRules.strip(p.paint.track.t, p.paint.track.band, x.d.t0, x.d.t1, 32) }
            DescentRowView(x, r.at, x.gapAt?.let { at(it) }, runs, strip, ramp,
                x.d.maxAt?.let { m -> if (x.d.t1 > x.d.t0) ((m - x.d.t0) * 32 / (x.d.t1 - x.d.t0)).toInt().coerceIn(0, 31) else -1 } ?: -1, c) { onFilm(p, x.d) }
        }
    }
}

/** The recording before the gap was cut (DD54): its tag alone. */
@Composable
private fun CutRow(r: DayScreen.Cut, c: TlColors) {
    TimelineLine(r.at, Node.Off, c.muted, c.muted, dotted = false, c = c, modifier = Modifier.semantics(mergeDescendants = true) { }, hollow = true) {
        val col = Color(if (c.night) 0xFFFFB454 else 0xFFB45F06)
        Text(stringResource(R.string.app_md_cut, r.at), Modifier.padding(top = 4.dp).clip(RoundedCornerShape(10.dp)).background(col.copy(alpha = .14f)).padding(horizontal = 8.dp, vertical = 2.dp),
            fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.5.sp, color = col)
    }
}

/** A recording in the gap with nothing to show (DD67): why, in the words of "Other recordings", and its hours. Not a button. */
@Composable
private fun BlankRow(r: DayScreen.Blank, c: TlColors) {
    TimelineLine(r.at, Node.Off, c.muted, c.muted, dotted = false, c = c, modifier = Modifier.semantics(mergeDescendants = true) { }, hollow = true) {
        Text(stringResource(when (r.why) { DayScreen.Why.NO_DESCENTS -> R.string.app_md_rec_none; DayScreen.Why.NO_LOCATION -> R.string.app_md_loc_none }),
            fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = c.ink)
        Text(ltr(r.at + (r.to?.let { "–$it" } ?: "")), fontFamily = Gudi, fontSize = 13.sp, color = c.muted)
    }
}

/** A recording that is not analysed (DD65, DD67): "processing", or only its hours when that failed or it is being recorded now. */
@Composable
private fun UnreadRow(r: DayScreen.Unread, c: TlColors) {
    val hours = ltr(r.at + (r.to?.let { "–$it" } ?: ""))
    if (r.rec.state == DaysByDate.State.FAILED) {
        TimelineLine(r.at, Node.Off, c.muted, c.muted, dotted = false, c = c, modifier = Modifier.semantics(mergeDescendants = true) { }, hollow = true) {
            Text(hours, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = c.ink)
        }
        return
    }
    TimelineLine(r.at, Node.Wait, c.muted, c.muted, dotted = false, c = c, modifier = Modifier.semantics(mergeDescendants = true) { }, hollow = true) {
        if (r.rec.state == DaysByDate.State.PENDING) Text(stringResource(R.string.app_day_loading), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = c.ink)
        Text(hours, fontFamily = Gudi, fontSize = 13.sp, color = c.muted, modifier = Modifier.padding(top = if (r.rec.state == DaysByDate.State.PENDING) 0.dp else 4.dp))
    }
}

private val RED = Color(0xFFD1342B)

/** "Recordings of the day" (DD60): one at a time, two taps, and the second only within three seconds. */
@Composable
private fun RecordingsOfDay(d: DateDay, c: TlColors, haptics: Haptics, onDelete: (File) -> Unit) {
    var sure by remember(d) { mutableStateOf<String?>(null) }
    LaunchedEffect(sure) { if (sure != null) { delay(3_000); sure = null } }
    val red = if (c.night) Color(0xFFFF8A80) else RED
    Text(stringResource(R.string.app_day_recs), Modifier.padding(top = 18.dp, bottom = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = c.ink)
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.glass)) {
        d.parts.forEachIndexed { i, p ->
            val r = p.rec
            if (i > 0) Box(Modifier.fillMaxWidth().height(1.dp).background(c.rule))
            Row(Modifier.fillMaxWidth().heightIn(min = 60.dp).padding(start = 14.dp, end = 6.dp, top = 8.dp, bottom = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Column(Modifier.weight(1f).semantics(mergeDescendants = true) { }, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(hoursOf(r, d.date), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = c.ink)
                    if (r.state == DaysByDate.State.OK) Text(pluralStringResource(R.plurals.app_md_runs, r.descents, r.descents) + " · " + metres(r.dropM) + " " + stringResource(R.string.app_rec_m_down), fontFamily = Gudi, fontSize = 13.sp, color = c.muted)
                }
                if (r.state != DaysByDate.State.RUNNING) {
                    val armed = sure == r.id
                    Box(Modifier.heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).then(if (armed) Modifier.background(RED) else Modifier)
                        .clickable(role = Role.Button) { if (armed) { sure = null; haptics.tick(.4f); onDelete(p.file) } else { haptics.tick(.3f); sure = r.id } }
                        .qaPlace("date recording $i ${if (armed) "armed" else "rest"}").padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
                        Text(stringResource(if (armed) R.string.app_empty_delete_confirm else R.string.app_days_delete), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = if (armed) Color.White else red)
                    }
                }
            }
        }
    }
}

/** The last line of the page of one recording (DD23, DD24). */
@Composable
internal fun DeleteOne(c: TlColors, onDelete: () -> Unit) {
    var sure by remember { mutableStateOf(false) }
    LaunchedEffect(sure) { if (sure) { delay(3_000); sure = false } }
    val red = if (c.night) Color(0xFFFF8A80) else RED
    Box(Modifier.padding(top = 18.dp).fillMaxWidth().heightIn(min = 48.dp).clip(RoundedCornerShape(16.dp)).background(if (sure) RED else Color.Transparent)
        .clickable(role = Role.Button) { if (sure) onDelete() else sure = true }.qaPlace("one recording ${if (sure) "armed" else "rest"}").padding(horizontal = 14.dp, vertical = 12.dp), contentAlignment = Alignment.Center) {
        Text(stringResource(if (sure) R.string.app_days_delete_sure else R.string.app_md_rec_delete), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = if (sure) Color.White else red, textAlign = TextAlign.Center)
    }
}

/** Where a button is, for the emulator's touches; only in a debug build. */
private fun Modifier.qaPlace(what: String): Modifier = if (!BuildConfig.DEBUG) this else onGloballyPositioned { p ->
    if (RedesignQa.cmd != "ridge:end") return@onGloballyPositioned
    val o = p.positionInRoot(); Qa.log("redesign place $what ${(o.x + p.size.width / 2).toInt()} ${(o.y + p.size.height / 2).toInt()}")
}

/** The ground and the lines of every recording, each on its own: nothing joins two of them. */
private fun DrawScope.drawTracks(d: DateDay, axis: DayScreen.Axis, py: (Float) -> Float, bottom: Float, ramp: IntArray, line: (Offset, Offset, Boolean, Int) -> Unit) {
    for (p in d.read) {
        val tr = p.paint.track
        if (tr.t.size < 2) continue
        val area = Path().apply { moveTo(axis.x(tr.t[0]), bottom); for (i in tr.t.indices) lineTo(axis.x(tr.t[i]), py(p.elev[i])); lineTo(axis.x(tr.t.last()), bottom); close() }
        drawPath(area, Color(0xFF000000.toInt() or ramp[0]), alpha = .30f)
        for (i in 0 until tr.t.size - 1) line(Offset(axis.x(tr.t[i]), py(p.elev[i])), Offset(axis.x(tr.t[i + 1]), py(p.elev[i + 1])), tr.down[i], tr.band[i])
    }
}

internal fun DrawScope.drawSeams(d: DateDay, axis: DayScreen.Axis, top: Float, bottom: Float, col: Color, dens: Float, label: (Int, Float) -> Unit) {
    val dash = PathEffect.dashPathEffect(floatArrayOf(3f * dens, 3f * dens))
    for (p in d.pieces) if (p.seam) {
        val a = axis.x(p.from) + 1f * dens; val b = axis.x(p.to) - 1f * dens
        for (x in listOf(a, b)) drawLine(col, Offset(x, top), Offset(x, bottom), 1f * dens, pathEffect = dash)
        p.minutes?.let { label(it, (a + b) / 2) }
    }
}

/** The lowest and the highest ground of the date. */
internal fun heights(d: DateDay): Pair<Float, Float> = (d.read.minOfOrNull { p -> p.elev.minOrNull() ?: 0f } ?: 0f) to (d.read.maxOfOrNull { p -> p.elev.maxOrNull() ?: 1f } ?: 1f)

/** The ridge of the date (DD52): recorded time only, a seam where nothing was recorded, one top speed. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DateChart(d: DateDay, night: Boolean, ramp: IntArray, c: TlColors) {
    val dens = LocalContext.current.resources.displayMetrics.density
    val measurer = rememberTextMeasurer()
    val n = d.numbers
    val top = n?.maxId?.let { d.part(it) }
    val bubble = n?.maxAt?.let { stringResource(R.string.app_ridge_bubble, DaysByDate.hm(it, top?.rec?.tz), LiveNumbers.maxKmh(n.maxKmh)) }
    val breaks = d.read.flatMap { p -> p.day!!.chapters.flatMap { it.items }.filterIsInstance<DayModel.Rest>().filter { it.long } }.map { it to stringResource(R.string.app_rec_minutes, it.minutes) }
    val seams = d.pieces.filter { it.seam }.mapNotNull { it.minutes }.distinct().associateWith { length(it) }
    val (lo, hi) = remember(d) { heights(d) }
    val zone = remember(d) { ZoneId.of(d.recs[0].tz ?: io.github.pini236.skiapp.dayrec.DayParams.TZ) }
    val title = stringResource(R.string.app_dt_title)
    Canvas(Modifier.fillMaxWidth().height(176.dp).semantics { contentDescription = bubble ?: title }) {
        val axis = DayScreen.Axis(d.pieces, size.width, DayScreen.SEAM_CHART * dens)
        val y0 = 34 * dens; val bottom = size.height - 18 * dens
        fun py(e: Float) = bottom - (e - lo) / (hi - lo).coerceAtLeast(1f) * (bottom - y0)
        val small = TextStyle(fontFamily = Gudi, fontSize = 11.sp, color = c.muted)
        val halo = small.copy(shadow = Shadow(c.bg, Offset.Zero, 6f))
        // the top speed's bubble has its place first, and a length that would touch it or another length is left out: the timeline says them all
        val mt = n?.maxAt
        val tl = bubble?.let { measurer.measure(it, TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = Color.White)) }
        val pin = top?.takeIf { mt != null && it.elev.isNotEmpty() }?.let { p ->
            val k = p.paint.track.t.binarySearch(mt!!).let { if (it < 0) (-it - 1).coerceAtMost(p.elev.size - 1) else it }
            Offset(axis.x(mt), py(p.elev[k]))
        }
        val box = if (tl == null || pin == null) Rect.Zero else {
            val w = tl.size.width + 16 * dens; val h = tl.size.height + 6 * dens
            Rect(Offset((pin.x - w / 2).coerceIn(0f, (size.width - w).coerceAtLeast(0f)), (pin.y - 10 * dens - h).coerceAtLeast(0f)), Size(w, h))
        }
        val taken = arrayListOf(box)
        fun words(t: TextLayoutResult, at: Offset) {
            val r = Rect(at, Size(t.size.width.toFloat(), t.size.height.toFloat()))
            if (taken.any { !it.isEmpty && it.overlaps(r.inflate(2 * dens)) }) return
            taken += r; drawText(t, topLeft = at)
        }
        for (g in DayTimelineRules.gridLines(lo, hi)) {
            val y = py(g.toFloat())
            drawLine(c.rule, Offset(0f, y), Offset(size.width, y), 1f * dens)
            val tl = measurer.measure(String.format(Locale.ROOT, "%,d", g), halo)
            drawText(tl, topLeft = Offset(2 * dens, y - tl.size.height - 1 * dens))
        }
        for ((r, w) in breaks) {
            val x0 = axis.x(r.t0); val x1 = axis.x(r.t0 + r.minutes * 60_000L).coerceAtLeast(x0 + 2 * dens)
            drawRect(Color(0x2EF2C13D), Offset(x0, 0f), Size(x1 - x0, bottom))
            val w0 = measurer.measure(w, small)
            val cx = ((x0 + x1) / 2).coerceIn(w0.size.width / 2f, (size.width - w0.size.width / 2f).coerceAtLeast(w0.size.width / 2f))
            translate(cx - 7 * dens, 2 * dens) { drawNode(Node.Bench, c.muted, 14 * dens) }
            words(w0, Offset(cx - w0.size.width / 2f, 18 * dens))
        }
        val dots = PathEffect.dashPathEffect(floatArrayOf(1.5f * dens, 3.5f * dens))
        drawTracks(d, axis, ::py, bottom, ramp) { a, b, down, band ->
            if (down) {
                drawLine(if (night) Color(0xFF050A16) else Color.White, a, b, 4.6f * dens)
                drawLine(Color(0xFF000000.toInt() or ramp[band]), a, b, 2.6f * dens)
            } else drawLine(if (night) Color(0xFFC9D5E2) else Color(0xFF22303F), a, b, 1.2f * dens, pathEffect = dots, alpha = .75f)
        }
        drawSeams(d, axis, 26 * dens, bottom, c.muted, dens) { m, x ->
            val w0 = measurer.measure(seams[m] ?: "", small)
            words(w0, Offset((x - w0.size.width / 2f).coerceIn(0f, (size.width - w0.size.width).coerceAtLeast(0f)), 8 * dens))
        }
        // the hours, only where it was recorded, and none over another
        var free = 0f
        for (p in d.pieces) if (!p.seam) {
            var h = Instant.ofEpochMilli(p.from).atZone(zone).withMinute(0).withSecond(0).withNano(0).plusHours(1)
            while (h.toInstant().toEpochMilli() < p.to) {
                val x = axis.x(h.toInstant().toEpochMilli())
                val tl = measurer.measure(HOUR.format(h), small)
                val left = (x - tl.size.width / 2f).coerceIn(0f, size.width - tl.size.width)
                drawLine(c.rule, Offset(x, bottom), Offset(x, bottom + 3 * dens), 1f * dens)
                if (left >= free) { drawText(tl, topLeft = Offset(left, bottom + 4 * dens)); free = left + tl.size.width + 6 * dens }
                h = h.plusHours(1)
            }
        }
        if (mt != null && tl != null && pin != null) {
            drawLine(Color(0xFF0E2233), pin, Offset(pin.x, box.bottom), 1.2f * dens)
            drawRoundRect(Color(0xFF0E2233), box.topLeft, box.size, CornerRadius(box.height / 2))
            drawText(tl, topLeft = Offset(box.left + 8 * dens, box.top + 3 * dens))
            drawCircle(Color.White, 3.5f * dens, pin); drawCircle(Color(0xFF000000.toInt() or ramp[4]), 3.5f * dens, pin, style = Stroke(1.6f * dens))
        }
    }
    FlowRow(Modifier.padding(top = 4.dp, bottom = 12.dp), horizontalArrangement = Arrangement.spacedBy(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        LightScale(night, c.muted, width = 120.dp, lift = true)
        if (breaks.isNotEmpty()) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Box(Modifier.size(width = 18.dp, height = 10.dp).clip(RoundedCornerShape(3.dp)).background(Color(0x2EF2C13D)).border(1.dp, Color(0x66E2B13C), RoundedCornerShape(3.dp)))
            Text(stringResource(R.string.app_rec_break), fontFamily = Gudi, fontSize = 11.sp, color = c.muted)
        }
    }
}

private val HOUR = DateTimeFormatter.ofPattern("HH:mm", Locale.ROOT)

/** The scrolled ridge of the date (the strip of DD53), as [RidgeStrip] of one recording. */
@Composable
private fun DateStrip(d: DateDay, ramp: IntArray, c: TlColors, window: Pair<Long, Long>?, modifier: Modifier, onTap: (Long) -> Unit) {
    val title = stringResource(R.string.app_dt_title)
    val dens = LocalContext.current.resources.displayMetrics.density
    val (lo, hi) = remember(d) { heights(d) }
    Box(modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(16.dp)).background(c.glass).border(1.dp, c.rule, RoundedCornerShape(16.dp))
        .semantics { contentDescription = title }
        .pointerInput(d) { detectTapGestures { o -> onTap(DayScreen.Axis(d.pieces, size.width.toFloat(), DayScreen.SEAM_STRIP * dens).time(o.x)) } }) {
        Canvas(Modifier.fillMaxWidth().height(52.dp)) {
            val axis = DayScreen.Axis(d.pieces, size.width, DayScreen.SEAM_STRIP * dens)
            val top = 8 * dens; val bottom = size.height - 8 * dens
            drawTracks(d, axis, { e -> bottom - (e - lo) / (hi - lo).coerceAtLeast(1f) * (bottom - top) }, bottom, ramp) { a, b, down, band ->
                if (down) drawLine(Color(0xFF000000.toInt() or ramp[band]), a, b, 1.8f * dens) else drawLine(c.muted, a, b, 0.8f * dens)
            }
            drawSeams(d, axis, 6 * dens, bottom, c.muted, dens) { _, _ -> }
            window?.let { (a, b) ->
                val x0 = axis.x(a).coerceIn(0f, size.width - 2 * dens); val x1 = axis.x(b).coerceIn(x0 + 2 * dens, size.width)
                drawRoundRect(c.acc.copy(alpha = .14f), Offset(x0, 2 * dens), Size(x1 - x0, size.height - 4 * dens), CornerRadius(6 * dens))
                drawRoundRect(c.acc, Offset(x0, 2 * dens), Size(x1 - x0, size.height - 4 * dens), CornerRadius(6 * dens), style = Stroke(2 * dens))
            }
        }
    }
}
