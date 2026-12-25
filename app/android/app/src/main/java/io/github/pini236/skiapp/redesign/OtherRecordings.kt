package io.github.pini236.skiapp.redesign

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.upload.DayUpload
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.map.Sky
import io.github.pini236.skiapp.qa.Qa
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.roundToInt

/**
 * "Other recordings" (part A2 of design/handoff/2026-12-24-days-by-date, boards DD12 to DD15, DD20, DD29): the recordings that
 * are not a ski day in Gudauri, behind one entry of the list. Which ones they are is decided in [DaysByDate.hidden]; nothing here
 * deletes a recording by itself.
 */
private fun line(name: String, vararg d: String): ImageVector = ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f).apply {
    for (p in d) addPath(PathParser().parsePathString(p).toNodes(), stroke = SolidColor(Color.Black), strokeLineWidth = 1.8f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round)
}.build()

private const val PIN_PATH = "M12 21s-6.5-6.4-6.5-11.2a6.5 6.5 0 0 1 13 0C18.5 14.6 12 21 12 21z"
private val FILES by lazy { line("files", "M7 8h10a3 3 0 0 1 3 3v6a3 3 0 0 1-3 3H7a3 3 0 0 1-3-3v-6a3 3 0 0 1 3-3z", "M7 5h10") }
private val PIN by lazy { line("pin", PIN_PATH, "M14.4 9.8a2.4 2.4 0 1 1-4.8 0a2.4 2.4 0 1 1 4.8 0z") }
// the same pin in dashes: a vector's stroke has no dash of its own
private val PIN_OUT by lazy {
    line("pin-out", "M5.5 9.8a6.5 6.5 0 0 1 1.1-3.6", "M9.2 3.9a6.5 6.5 0 0 1 5.6 0", "M17.4 6.2a6.5 6.5 0 0 1 1.1 3.6", "M17.6 13.1a19 19 0 0 1-1.9 3.3",
        "M13.7 19.1L12 21l-1.7-1.9", "M8.3 16.4a19 19 0 0 1-1.9-3.3", "M13 9.8a1 1 0 1 1-2 0a1 1 0 1 1 2 0z")
}
private val PIN_NONE by lazy {
    line("pin-none", "M8 4.6a6.5 6.5 0 0 1 10.5 5.2c0 1.8-.9 3.8-2.1 5.6", "M14.3 18.4C13 20 12 21 12 21s-6.5-6.4-6.5-11.2c0-.8.1-1.5.4-2.2", "M3.5 3.5l17 17")
}

@Composable
private fun RoundIcon(icon: ImageVector, k: SheetInk, quiet: Boolean) {
    Box(Modifier.size(40.dp).clip(CircleShape).background(if (quiet) k.line else k.acc.copy(alpha = .14f)), contentAlignment = Alignment.Center) {
        Icon(icon, null, Modifier.size(22.dp), tint = if (quiet) k.ink2 else k.acc)
    }
}

/** The entry at the end of the dates: its name, what is in it, and how many. */
@Composable
internal fun OthersEntry(n: Int, k: SheetInk, glass: Color, rtl: Boolean, onClick: () -> Unit) {
    val name = stringResource(R.string.app_md_other); val sub = stringResource(R.string.app_md_other_sub)
    val said = "$name, $sub, " + pluralStringResource(R.plurals.app_md_recs, n, n)
    Row(Modifier.fillMaxWidth().heightIn(min = 64.dp).clip(RoundedCornerShape(20.dp)).background(glass).border(1.dp, k.line, RoundedCornerShape(20.dp))
        .semantics(mergeDescendants = true) { contentDescription = said; role = Role.Button }.clickable { Qa.log("redesign others entry $n"); onClick() }
        .padding(horizontal = 14.dp, vertical = 12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
        RoundIcon(FILES, k, quiet = false)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink)
            Text(sub, fontFamily = Gudi, fontSize = 12.sp, color = k.ink2)
        }
        Box(Modifier.heightIn(min = 28.dp).widthIn(min = 28.dp).clip(RoundedCornerShape(14.dp)).background(k.acc.copy(alpha = .14f)).padding(horizontal = 8.dp, vertical = 4.dp), contentAlignment = Alignment.Center) {
            Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.acc)
        }
        Text(if (rtl) "‹" else "›", fontFamily = Gudi, fontSize = 20.sp, color = k.ink2)
    }
}

/** The screen behind the entry: flat, the newest first. [list]: null while it loads. A swipe shows a row's delete (two taps). */
@Composable
internal fun OtherRecordings(list: List<DaysByDate.Other>?, k: SheetInk, glass: Color, red: Color, rtl: Boolean, locale: Locale, haptics: Haptics, swiped: String?, sure: String?,
                             onSwipe: (String?) -> Unit, onOpen: (String) -> Unit, onDelete: (String) -> Unit, onBack: () -> Unit) {
    BackHandler { onBack() }
    // the last one was deleted: there is no entry any more, and nothing to show here
    LaunchedEffect(list) { if (list != null) { Qa.log("redesign others open ${list.size}"); if (list.isEmpty()) onBack() } }
    LazyColumn(Modifier.fillMaxSize().statusBarsPadding(), contentPadding = PaddingValues(start = 14.dp, end = 14.dp, top = 72.dp, bottom = 32.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        items(list.orEmpty(), key = { it.id }) { o ->
            OtherRow(o, k, glass, red, rtl, locale, open = swiped == o.id, asked = sure == o.id, onSwipe = { onSwipe(if (it) o.id else null) },
                onOpen = { haptics.tick(.3f); Qa.log("redesign others row ${o.where.name.lowercase()} ${o.descents}"); onOpen(o.id) }, onDelete = { onDelete(o.id) })
        }
    }
    Row(Modifier.statusBarsPadding().padding(8.dp).fillMaxWidth().heightIn(min = 48.dp)
        .shadow(10.dp, RoundedCornerShape(24.dp)).clip(RoundedCornerShape(24.dp)).background(glass).border(1.dp, k.line, RoundedCornerShape(24.dp)),
        verticalAlignment = Alignment.CenterVertically) {
        val back = stringResource(R.string.app_g_back)
        Box(Modifier.size(48.dp).clickable(role = Role.Button) { onBack() }.semantics { contentDescription = back }, contentAlignment = Alignment.Center) {
            Text(if (rtl) "›" else "‹", fontFamily = Gudi, fontSize = 20.sp, color = k.ink)
        }
        Text(stringResource(R.string.app_md_other), Modifier.weight(1f).semantics { heading() }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
    }
}

@Composable
private fun OtherRow(o: DaysByDate.Other, k: SheetInk, glass: Color, red: Color, rtl: Boolean, locale: Locale, open: Boolean, asked: Boolean,
                     onSwipe: (Boolean) -> Unit, onOpen: () -> Unit, onDelete: () -> Unit) {
    val reveal = with(LocalDensity.current) { 112.dp.toPx() }
    // the row follows the finger toward the start of the line, and its delete shows at the end (absoluteOffset: offset mirrors in Hebrew)
    val dir = if (rtl) 1f else -1f
    var drag by remember(open) { mutableFloatStateOf(if (open) reveal else 0f) }
    val short = DateTimeFormatter.ofPattern("d.M", locale)
    val day = DateTimeFormatter.ofPattern("EEE · d.M", locale).format(LocalDate.parse(o.date))
    val where = when (o.where) {
        DaysByDate.Where.IN -> stringResource(R.string.app_empty_where_in) + " · " + stringResource(R.string.app_md_rec_none).replaceFirstChar { it.lowercase(locale) }
        DaysByDate.Where.OUT -> stringResource(R.string.app_empty_where_out) + if (o.descents > 0) " · " + pluralStringResource(R.plurals.app_md_runs, o.descents, o.descents) else ""
        DaysByDate.Where.NONE -> stringResource(R.string.app_md_loc_none)
    }
    val hours = "\u2066" + o.from + (o.to?.let { "–$it" } ?: "") + "\u2069" + (o.toDate?.let { " (\u2066" + short.format(LocalDate.parse(it)) + "\u2069)" } ?: "")
    val length = o.minutes?.let { m -> if (m < 60) stringResource(R.string.app_rec_minutes, m) else stringResource(R.string.app_md_dur_h, (m / 60).toString(), "%02d".format(Locale.ROOT, m % 60)) }
    val said = listOfNotNull(day, where, hours, length).joinToString(", ")
    Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp))) {
        if (drag > 0f) Box(Modifier.matchParentSize().background(red.copy(alpha = .14f)), contentAlignment = Alignment.CenterEnd) {
            Text(stringResource(if (asked) R.string.app_days_delete_sure else R.string.app_days_delete),
                Modifier.width(112.dp).fillMaxHeight().clickable(role = Role.Button) { onDelete() }.padding(horizontal = 10.dp, vertical = 12.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = red)
        }
        Row(Modifier.absoluteOffset { IntOffset((dir * drag).roundToInt(), 0) }.fillMaxWidth().heightIn(min = 64.dp).clip(RoundedCornerShape(20.dp)).background(glass)
            .border(1.dp, k.line, RoundedCornerShape(20.dp))
            .draggable(rememberDraggableState { dx -> drag = (drag + dir * dx).coerceIn(0f, reveal) }, Orientation.Horizontal,
                onDragStopped = { val shown = drag > reveal / 2; drag = if (shown) reveal else 0f; onSwipe(shown) })
            .semantics(mergeDescendants = true) { contentDescription = said; role = Role.Button }
            .clickable { if (drag > 0f) { drag = 0f; onSwipe(false) } else onOpen() }
            .padding(horizontal = 14.dp, vertical = 12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            RoundIcon(when (o.where) { DaysByDate.Where.IN -> PIN; DaysByDate.Where.OUT -> PIN_OUT; DaysByDate.Where.NONE -> PIN_NONE }, k, quiet = o.where != DaysByDate.Where.IN)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(day, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink)
                Text(where, fontFamily = Gudi, fontSize = 13.sp, color = k.ink)
                Text(listOfNotNull(hours, length).joinToString(" · "), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2)
            }
            Text(if (rtl) "‹" else "›", fontFamily = Gudi, fontSize = 20.sp, color = k.ink2)
        }
    }
}

/**
 * One recording by date, in place of a direct call to the day's screen: with a reading in Gudauri, [day] as it is (it ends in
 * [EmptyEnd] when there are no descents); without one, the end screen here: our mountain has no ground there, and a log with no
 * location has no result for the day's screen to read. Whatever could not be analysed goes to [day], which says so as before.
 */
@Composable
internal fun OtherDay(file: File, id: String, scene: MapScene, mode: DayNight.Mode, haptics: Haptics, onSample: () -> Unit, onBack: () -> Unit, day: @Composable () -> Unit) {
    val later = rememberSaveable(id) { DaysByDate.opened == id }
    var away by remember(file) { mutableStateOf<Boolean?>(null) }
    LaunchedEffect(file) { away = withContext(Dispatchers.IO) { !DaysByDate.anyInside(file) } }
    CompositionLocalProvider(LocalOpenedLater provides later) {
        when (away) {
            null -> Box(Modifier.fillMaxSize().background(Color(0xFF0A1322)))
            false -> day()
            true -> AwayEnd(file, scene, mode, haptics, onSample, onBack, onOther = { away = false })
        }
    }
}

@Composable
private fun AwayEnd(file: File, scene: MapScene, mode: DayNight.Mode, haptics: Haptics, onSample: () -> Unit, onBack: () -> Unit, onOther: () -> Unit) {
    val context = LocalContext.current
    val time = remember(mode) { DayNight.lightTime(System.currentTimeMillis(), mode) }
    val night = remember(time) { Sky.at(time).dark }
    var rec by remember(file) { mutableStateOf<DaysByDate.Rec?>(null) }
    LaunchedEffect(file) {
        val r = withContext(Dispatchers.Default) {
            // the recorder closes this day and writes its result after the tap; wait for it, up to a minute (as the day's screen)
            var waited = 0
            while (DayRec.recording && (DayRec.current == null || DayRec.current == file) && waited < 200) { delay(300); waited++ }
            val result = runCatching { DayAnalysis.ensure(context, file) }.getOrNull()?.let { runCatching { JSONObject(it.readText()) }.getOrNull() }
            runCatching { DaysByDate.of(file, DayLog.read(file), result, running = file == DayRec.current, record = false) }.getOrNull()
        }
        if (r != null && DaysByDate.hidden(r)) rec = r else onOther()
    }
    // the mountain behind it, bare, as behind any recording with no descents
    val view = remember { LiveView(context, scene) }
    DisposableEffect(Unit) {
        val life = (context as? LifecycleOwner)?.lifecycle
        val obs = LifecycleEventObserver { _, e -> if (e == Lifecycle.Event.ON_PAUSE) view.onPause() else if (e == Lifecycle.Event.ON_RESUME) view.onResume() }
        life?.addObserver(obs)
        onDispose { life?.removeObserver(obs); view.release() }
    }
    SideEffect { view.setTime(time) }
    LaunchedEffect(night) { view.showDay(DayPaint.Day(emptyList(), emptyList(), t0 = 0L, t1 = 1L), night, frame = false) }
    BackHandler { onBack() }
    Box(Modifier.fillMaxSize()) {
        AndroidView(factory = { view }, modifier = Modifier.fillMaxSize())
        val r = rec
        if (r != null) EmptyEnd(r.first ?: r.start, r.end ?: r.stopAt ?: r.start, r.first != null, r.inside, night, haptics, onSample = onSample,
            away = if (r.descents > 0) r.descents to r.dropM else null,
            onDelete = { DayRec.store(context).delete(file); DayUpload.deleted(context); onBack() }, onBack = onBack)
        else Text(stringResource(R.string.app_day_loading), Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(8.dp).fillMaxWidth()
            .clip(RoundedCornerShape(24.dp)).background(if (night) Color(0xEB0F1828) else Color(0xF5FFFFFF)).padding(16.dp),
            fontFamily = Gudi, fontSize = 15.sp, color = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233), textAlign = TextAlign.Center)
    }
}
