package io.github.pini236.skiapp.redesign

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Moments
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.ui.MomentText
import io.github.pini236.skiapp.dayrec.ui.StoryData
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
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * Round 4 of the redesign (decision 84), board L06: the end of the day on the mountain. The live model with the day's
 * descents as lines of light coloured by speed, the rides as dotted lines, "here you flew" at the top speed, and a
 * card with the day's head and its three numbers. Test build only, behind DAYREC_UI as the day itself.
 *
 * What the board has and the language file does not yet ("the day in a minute", "the story", the Kobi chip, slow and
 * fast under the scale) is not invented: the replay button keeps today's words, and a touch on the card opens the
 * day's screen as it is (the story, the timeline, the records, the share), so nothing of today is lost.
 */
@Composable
internal fun DayMountain(file: File, sample: Boolean, scene: MapScene, mode: DayNight.Mode, haptics: Haptics,
                /** While recording (completion part 1, "see the day"): the day so far, from the live analysis, not written anywhere. */
                live: Boolean = false, openRidge: Boolean = false,
                /** From the card of one descent (P04): straight into the film, or into the picture to share. */
                openFilm: Boolean = false, openShare: Boolean = false,
                /** The example day, from the end of a recording with no descents. */
                onSample: () -> Unit = {},
                /** By date (step B): [date], the day of several recordings read together ([DayOfDate]); null, the day of [file] alone, as before. */
                date: DateDay? = null, onDeleteOf: (File) -> Unit = {},
                /** By date: the page of one recording ends with a line that deletes it. */
                onDelete: (() -> Unit)? = null, onBack: () -> Unit) {
    val context = LocalContext.current
    val zone = ZoneId.of(DayParams.TZ)
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) { while (true) { delay(60_000); now = System.currentTimeMillis() } }
    val time = DayNight.lightTime(now, mode)
    val night = remember(time) { Sky.at(time).dark }
    val view = remember { LiveView(context, scene) }
    DisposableEffect(Unit) {
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e ->
            when (e) {
                androidx.lifecycle.Lifecycle.Event.ON_PAUSE -> view.onPause()
                androidx.lifecycle.Lifecycle.Event.ON_RESUME -> view.onResume()
                else -> {}
            }
        }
        life?.addObserver(obs)
        Qa.log("redesign day open")
        onDispose { life?.removeObserver(obs); view.release(); Qa.log("redesign day closed") }
    }
    // the film of the day (board L08): on, playing, and its clock in ms
    var filming by remember { mutableStateOf(openFilm) }
    var playing by remember { mutableStateOf(openFilm) }
    var fms by remember { mutableStateOf(0f) }
    // the ridge of the day and its timeline (board L07), opened from the card
    var ridge by androidx.compose.runtime.saveable.rememberSaveable(file.path) { mutableStateOf(openRidge) }
    // the story of the day (board L10), from the ridge's "share"
    var story by androidx.compose.runtime.saveable.rememberSaveable(file.path) { mutableStateOf(openShare) }
    var shareOnly by androidx.compose.runtime.saveable.rememberSaveable(file.path) { mutableStateOf(openShare) }
    BackHandler { if (story) story = false else if (ridge) ridge = false else if (filming) { filming = false; playing = false } else onBack() }

    class Loaded(val paint: DayPaint.Day, val day: DayModel.Day, val story: StoryData?, val elev: FloatArray, val segs: List<JSONObject>)
    var loaded by remember(file) { mutableStateOf<Loaded?>(null) }
    var failed by remember(file) { mutableStateOf(false) }
    LaunchedEffect(file, date) {
        if (date != null) { loaded = Loaded(date.paint, date.day, date.story, FloatArray(0), emptyList()); return@LaunchedEffect }
        withContext(Dispatchers.Default) {
            // the recorder closes the day (and writes the result) after the tap; wait for it, up to a minute (as DayView)
            val result = if (live) DayRec.sofar?.let { runCatching { io.github.pini236.skiapp.dayrec.ResultJson.of(it, "", 0, if (DayRec.single) "run" else "day") }.getOrNull() }
            else {
                var waited = 0
                while (DayRec.recording && waited < 200) { delay(300); waited++ }
                val out = runCatching { DayAnalysis.ensure(context, file) }.getOrNull()
                out?.let { runCatching { JSONObject(it.readText()) }.getOrNull() }
            }
            if (result == null) { failed = true; return@withContext }
            val raw = result.optJSONArray("segments")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } } ?: emptyList()
            val segs = raw.map { DayPaint.Seg(it.optString("type"), it.optLong("t0"), it.optLong("t1")) }
            val pts = DayLog.read(file).points.map { DayPaint.Pt(it.t, Geo.x(it.lon), Geo.y(it.lat), it.speed?.let { s -> s * 3.6 }) }
            val paint = DayPaint.build(pts, segs)
            val tr = paint.track
            loaded = Loaded(paint, DayModel.build(result, zone), StoryData.read(DayStore.momentsOf(file)), FloatArray(tr.t.size) { scene.terrain.elev(tr.x[it], tr.y[it]) }, raw)
        }
    }
    val paint = loaded?.paint
    val film = remember(loaded) { loaded?.let { if (date == null) DayPaint.film(it.paint, it.day.summary.maxAt) else if (date.ready) date.film else null } }
    // the film runs on the frame clock; at its end it stays on the last moment (the whole day drawn)
    LaunchedEffect(filming, playing, film) {
        val f = film ?: return@LaunchedEffect
        if (!filming || !playing) return@LaunchedEffect
        if (fms >= f.length) fms = 0f
        var last = 0L
        while (fms < f.length) withFrameNanos { n -> if (last != 0L) fms = (fms + (n - last) / 1e6f).coerceAtMost(f.length); last = n }
        playing = false; Qa.log("redesign day film end")
    }
    val filmT = if (filming && film != null) film.at(fms) else null
    // the light of the moment: the film's hour while it runs (its shadows at most every 10 minutes of it, LiveView),
    // otherwise now; the lines in the colours of that light
    val lightT = filmT ?: time
    val lineNight = remember(lightT / 600_000) { Sky.at(lightT).dark }
    androidx.compose.runtime.SideEffect { view.setTime(lightT) }
    LaunchedEffect(filmT, paint) { val p = paint ?: return@LaunchedEffect
        view.dayReveal(filmT?.let { ((it - p.t0).toFloat() / (p.t1 - p.t0).coerceAtLeast(1)) }) }
    var framed by remember(paint) { mutableStateOf(false) }
    // a recording without descents (the designer, 23.11.2026): the mountain stays behind, with no lines on it
    val noRuns = date == null && loaded?.day?.summary?.descents == 0
    // every descent was in a hole of the recording (board DD64): no lines either, and no km, film, story or share; the timeline opens
    val holeOnly = loaded?.day?.holeOnly == true
    LaunchedEffect(paint, lineNight, noRuns, holeOnly) {
        if (paint == null) return@LaunchedEffect
        // an empty day still hides the runs and the cables, so the bare mountain stays behind the card
        if (noRuns || holeOnly || date != null && paint.lines.isEmpty()) view.showDay(DayPaint.Day(emptyList(), emptyList(), t0 = paint.t0, t1 = paint.t1), lineNight, frame = false)
        else { view.showDay(paint, lineNight, frame = !framed); framed = true }
    }
    // the emulator's held film moments (qa.redesign film:<s> of the film, or film:play and film:off)
    LaunchedEffect(RedesignQa.seq) {
        val c = RedesignQa.cmd
        when {
            date != null && !date.ready && (c.startsWith("film") || c.startsWith("story")) -> Qa.log("redesign date media waits") // DD65
            c == "ridge" -> { filming = false; playing = false; ridge = true }
            c == "ridge:off" -> ridge = false
            c == "story" -> story = true
            c == "story:off" -> story = false
            c == "film:off" -> { filming = false; playing = false; Qa.log("redesign day film off") }
            c == "film:play" -> { fms = 0f; filming = true; playing = true; Qa.log("redesign day film start") }
            c.startsWith("film:") -> c.removePrefix("film:").toFloatOrNull()?.let { sec -> playing = false; filming = true; fms = sec * 1000f; Qa.log("redesign day film held ${sec.toInt()}") }
        }
    }
    // a tap on the mountain stops the film or lets it run on
    LaunchedEffect(filming) { view.onTap = { _, _ -> if (filming) { playing = !playing; haptics.tick(.3f); Qa.log("redesign day film ${if (playing) "play" else "pause"}") } } }

    val ink = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233)
    val muted = if (night) Color(0xB3EAF0F7) else Color(0xFF5B6B7B)
    val glass = if (night) Color(0xEB0F1828) else Color(0xF5FFFFFF)
    val rule = if (night) Color(0x33FFFFFF) else Color(0x1F0E2233)
    // the button's violet: the scale's own (DayPaint), by day its third step, at night its second
    val accent = Color(0xFF000000.toInt() or (if (night) DayPaint.NIGHT[1] else DayPaint.DAY[2]))

    Box(Modifier.fillMaxSize()) {
        AndroidView(factory = { view }, modifier = Modifier.fillMaxSize())

        // "here you flew" at the top speed's place (board L06): a pin on the snow and its label above it
        val s = loaded?.day?.summary
        val measurer = rememberTextMeasurer()
        var pin by remember { mutableStateOf<Offset?>(null) }
        var dot by remember { mutableStateOf<Offset?>(null) }
        val ft = androidx.compose.runtime.rememberUpdatedState(filmT)
        // board L06: "and N more runs on the Kobi side ›" where the first of them starts, a tap turns the mountain there
        // (the board's rule: a descent with Kobi in its runs' names); gone once the camera looks from the Kobi side
        val kobi = remember(loaded) {
            loaded?.day?.chapters.orEmpty().flatMap { c -> c.items.filterIsInstance<DayModel.Descent>() }
                .filter { d -> d.runs.any { k -> k.contains("Kobi") || (scene.runs?.pistes?.firstOrNull { it.key == k }?.title?.contains("Kobi") == true) } }
        }
        var kobiAt by remember { mutableStateOf<Offset?>(null) }
        var onKobi by remember { mutableStateOf(false) }
        LaunchedEffect(s, paint) {
            val lat = s?.maxLat; val lon = s?.maxLon
            while (true) {
                withFrameNanos { }
                kobiAt = kobi.firstOrNull()?.let { d -> paint?.track?.at(d.t0) }?.let { q -> view.toScreen(q[0], q[1], 4f) }?.let { Offset(it[0], it[1]) }
                onKobi = view.onKobiSide()
                pin = if (lat == null || lon == null) null else view.toScreen(Geo.x(lon), Geo.y(lat), 4f)?.let { Offset(it[0], it[1]) }
                dot = ft.value?.let { tt -> paint?.track?.at(tt) }?.let { q -> view.toScreen(q[0], q[1], 4f) }?.let { Offset(it[0], it[1]) }
            }
        }
        val pinText = s?.maxKmh?.let { stringResource(R.string.app_film_top_speed, io.github.pini236.skiapp.dayrec.ui.LiveNumbers.maxKmh(it)) }
        val dens = LocalContext.current.resources.displayMetrics.density
        Canvas(Modifier.fillMaxSize()) {
            // the dot of the film (board L08): yours, blue with a halo, on the real line
            dot?.let { d -> drawCircle(Color(0x553B7BF0), 11f * dens, d); drawCircle(Color.White, 6.5f * dens, d); drawCircle(Color(0xFF2F6FE4), 4.5f * dens, d) }
            // "here you flew" once the film has passed it (all of it on the painted day)
            val maxAt = s?.maxAt
            if (filmT != null && maxAt != null && filmT < maxAt) return@Canvas
            val p = pin ?: return@Canvas
            if (pinText == null) return@Canvas
            val ring = Color(0xFF000000.toInt() or (if (night) DayPaint.NIGHT[4] else DayPaint.DAY[4]))
            drawCircle(Color.White, 5.5f * dens, p); drawCircle(ring, 5.5f * dens, p, style = Stroke(2.2f * dens))
            val tl = measurer.measure(pinText, TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Color.White))
            val w = tl.size.width + 20 * dens; val h = tl.size.height + 10 * dens
            val top = p.y - 14 * dens - h
            drawLine(Color(0xFF0E2233), Offset(p.x, p.y - 5.5f * dens), Offset(p.x, top + h), 1.5f * dens)
            drawRoundRect(Color(0xFF0E2233), Offset(p.x - w / 2, top), androidx.compose.ui.geometry.Size(w, h), androidx.compose.ui.geometry.CornerRadius(h / 2))
            drawText(tl, topLeft = Offset(p.x - tl.size.width / 2f, top + 5 * dens))
        }

        if (kobi.isNotEmpty() && !filming && !onKobi) kobiAt?.let { at ->
            val n = kobi.size
            val words = androidx.compose.ui.res.pluralStringResource(R.plurals.app_day_kobi_side, n, n)
            LaunchedEffect(n) { Qa.log("redesign day kobi tag $n") }
            Text("$words ›", Modifier.atScreen { androidx.compose.ui.unit.IntOffset(at.x.toInt() - 24.dp.roundToPx(), at.y.toInt() - 18.dp.roundToPx()) }
                .heightIn(min = 36.dp).clip(RoundedCornerShape(18.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(18.dp))
                .clickable(role = Role.Button) { haptics.tick(.3f); view.toKobi() }.padding(horizontal = 12.dp, vertical = 8.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = ink)
        }

        // the top: back, "your day", the date and the hours, and "example" for the sample day (board L06)
        val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
        // a recording with no descents ends in its own sheet, which draws its own top (the X and the example tag): this bar stays
        // away there, or the two stack and the tag covers the start of the date (the design reviewer's X7, 30.11.2026)
        val endSheet = !live && loaded != null && noRuns
        if (!endSheet) Row(Modifier.statusBarsPadding().padding(horizontal = 12.dp, vertical = 8.dp).fillMaxWidth().height(44.dp)
            .shadow(10.dp, RoundedCornerShape(22.dp)).clip(RoundedCornerShape(22.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(22.dp))
            .clickable(role = Role.Button) { haptics.tick(.3f); onBack() }.padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(if (rtl) "›" else "‹", fontFamily = Gudi, fontSize = 20.sp, color = ink)
            val dateS = if (date != null) dateText(date.date) else s?.let { x -> DateTimeFormatter.ofPattern("d.M.yyyy").format(Instant.ofEpochMilli(x.start).atZone(zone)) }
            val rangeS = if (date != null) hoursOf(date) else s?.let { x ->
                val hm = DateTimeFormatter.ofPattern("HH:mm")
                "${hm.format(Instant.ofEpochMilli(x.start).atZone(zone))}–${hm.format(Instant.ofEpochMilli(x.end).atZone(zone))}"
            }
            val dayWord = stringResource(R.string.app_day_title)
            // one line, the date is never cut: on overflow the time range goes first, then the title word
            var tier by remember(dateS, rangeS, dayWord) { mutableIntStateOf(0) }
            Text(DayTitleRules.text(dayWord, dateS, rangeS, tier), Modifier.weight(1f).padding(start = 44.dp), fontFamily = Gudi, fontSize = 14.sp, color = ink,
                maxLines = 1, softWrap = false, overflow = TextOverflow.Ellipsis,
                onTextLayout = { r -> val n = DayTitleRules.next(tier, r.hasVisualOverflow); if (n != tier) tier = n })
            if (sample) Text(stringResource(R.string.app_day_sample), Modifier.border(1.dp, rule, RoundedCornerShape(10.dp)).padding(horizontal = 8.dp, vertical = 2.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = ink)
        }

        // the film's panel (board L08): the clock, the descents and metres down so far, and the ridge of the day under it,
        // its cursor at the film's moment; a drag on the ridge moves the film, a tap stops it or lets it run
        val l = loaded
        if (filming && l != null && film != null && filmT != null && date != null) DateFilmPanel(date, film, filmT, lineNight, ink, muted, glass, rule,
            onSeek = { playing = false; fms = it }, onTap = { playing = !playing; haptics.tick(.3f) }, Modifier.align(Alignment.BottomCenter))
        else if (filming && l != null && film != null && filmT != null) {
            val zoneT = Instant.ofEpochMilli(filmT).atZone(zone)
            val desc = remember(l) { l.day.chapters.flatMap { it.items }.filterIsInstance<DayModel.Descent>() }
            val n = desc.count { it.t0 <= filmT }
            val drop = desc.sumOf { d -> if (filmT >= d.t1) d.dropM else if (filmT <= d.t0) 0.0 else d.dropM * (filmT - d.t0) / (d.t1 - d.t0).coerceAtLeast(1) }
            val nf = remember { java.text.NumberFormat.getIntegerInstance() }
            Column(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(8.dp).fillMaxWidth()
                .shadow(16.dp, RoundedCornerShape(24.dp)).clip(RoundedCornerShape(24.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(24.dp))
                .padding(horizontal = 16.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                    Text(DateTimeFormatter.ofPattern("HH:mm").format(zoneT), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = ink)
                    // the label beside a number in its plural form (part 7, section 6: "2 спуска", "1 descent")
                    for ((v, k) in listOf(nf.format(n) to pluralStringResource(R.plurals.app_day_sum_descents_n, n), metres(drop) to stringResource(R.string.app_rec_m_down))) {
                        Column { Text(v, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = ink); Text(k, fontFamily = Gudi, fontSize = 12.sp, color = muted) }
                    }
                }
                val tr = l.paint.track; val el = l.elev
                val ramp = if (lineNight) DayPaint.NIGHT else DayPaint.DAY
                val lo = remember(l) { el.minOrNull() ?: 0f }; val hi = remember(l) { el.maxOrNull() ?: 1f }
                val span = (l.paint.t1 - l.paint.t0).coerceAtLeast(1).toFloat()
                Canvas(Modifier.fillMaxWidth().height(72.dp).clip(RoundedCornerShape(12.dp)).background(if (lineNight) Color(0x1FFFFFFF) else Color(0xFFF6F3FD))
                    .pointerInput(film) {
                        detectTapGestures { playing = !playing; haptics.tick(.3f) }
                    }
                    .pointerInput(film) {
                        detectHorizontalDragGestures(onDragStart = { playing = false }) { ch, _ ->
                            val x = ch.position.x
                            fms = film.of(l.paint.t0 + ((x / size.width).coerceIn(0f, 1f) * span).toLong())
                        }
                    }) {
                    if (tr.t.size < 2) return@Canvas
                    fun px(t: Long) = ((t - l.paint.t0) / span) * size.width
                    fun py(e: Float) = size.height - 6 * dens - (e - lo) / (hi - lo).coerceAtLeast(1f) * (size.height - 14 * dens)
                    // the day's ground, faint, and its descents in the speed light up to the film's moment
                    val area = androidx.compose.ui.graphics.Path().apply {
                        moveTo(px(tr.t[0]), size.height); for (i in tr.t.indices) lineTo(px(tr.t[i]), py(el[i])); lineTo(px(tr.t.last()), size.height); close()
                    }
                    drawPath(area, Color(0xFF000000.toInt() or ramp[0]), alpha = .35f)
                    for (i in 0 until tr.t.size - 1) {
                        if (tr.t[i] > filmT) break
                        val a = Offset(px(tr.t[i]), py(el[i])); val b = Offset(px(tr.t[i + 1]), py(el[i + 1]))
                        if (tr.down[i]) drawLine(Color(0xFF000000.toInt() or ramp[tr.band[i]]), a, b, 2.2f * dens)
                        else drawLine(if (lineNight) Color(0xFFC9D5E2) else Color(0xFF22303F), a, b, 1f * dens, pathEffect = androidx.compose.ui.graphics.PathEffect.dashPathEffect(floatArrayOf(1.5f * dens, 3f * dens)), alpha = .7f)
                    }
                    val cx = px(filmT)
                    drawLine(ink, Offset(cx, 0f), Offset(cx, size.height), 1.6f * dens)
                }
            }
        }
        // the card (board L06): the day's head, its three numbers, the scale and the replay; a touch opens the day's screen
        // a recording with no descents ends in its own sheet (handoff 2026-11-25-redesign-empty-end)
        val emptyL = loaded
        if (!live && emptyL != null && noRuns) {
            val tr = emptyL.paint.track
            val sm = emptyL.day.summary
            LaunchedEffect(Unit) { Qa.log("redesign day no runs") }
            EmptyEnd(sm.start, sm.end, tr.t.isNotEmpty(), (tr.x.indices).any { io.github.pini236.skiapp.dayrec.IdleWatch.inside(tr.x[it], tr.y[it]) }, night, haptics,
                onSample = onSample, onDelete = { io.github.pini236.skiapp.dayrec.DayRec.store(context).delete(file); io.github.pini236.skiapp.dayrec.upload.DayUpload.deleted(context); onBack() }, onBack = onBack)
        }
        if (!filming && !(!live && emptyL != null && noRuns)) Column(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(8.dp).fillMaxWidth()
            .shadow(16.dp, RoundedCornerShape(24.dp)).clip(RoundedCornerShape(24.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(24.dp))
            .clickable(role = Role.Button, enabled = !noRuns) { haptics.tick(.3f); ridge = true }.padding(horizontal = 16.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Box(Modifier.align(Alignment.CenterHorizontally).width(40.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(rule))
            when {
                // no descents: the date and the hours, and the words of "my days" under them; no numbers, no scale, no buttons
                l != null && noRuns -> {
                    val sm = l.day.summary
                    val d = DateTimeFormatter.ofPattern("d.M.yyyy").format(Instant.ofEpochMilli(sm.start).atZone(zone))
                    val hm = DateTimeFormatter.ofPattern("HH:mm")
                    Text("\u2066$d · ${hm.format(Instant.ofEpochMilli(sm.start).atZone(zone))}–${hm.format(Instant.ofEpochMilli(sm.end).atZone(zone))}\u2069",
                        fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = ink)
                    Text(stringResource(R.string.app_day_empty), fontFamily = Gudi, fontSize = 15.sp, color = muted)
                    LaunchedEffect(Unit) { Qa.log("redesign day no runs") }
                }
                // nothing of the date is analysed: no number is said (DD65)
                l != null && date != null && date.numbers == null -> {
                    Text(stringResource(R.string.app_day_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 24.sp, color = ink, maxLines = 2)
                    if (!date.whole) Text(stringResource(R.string.app_day_loading), fontFamily = Gudi, fontSize = 14.sp, color = muted)
                }
                l != null -> {
                    val sm = l.day.summary
                    val locale = context.resources.configuration.locales[0]
                    if (holeOnly) LaunchedEffect(Unit) { Qa.log("redesign day no signal") }
                    val head = if (holeOnly) null else remember(l) {
                        val h = MomentText.head(l.story?.theme, sm.descents, sm.dropM, sm.distM, locale)
                        MomentText.Words(context, locale, group = true).render(h, Moments.seed("story.head", sm.start)).first
                    }
                    Text(head ?: stringResource(R.string.app_day_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 24.sp, color = ink, maxLines = 2)
                    val nf = remember { java.text.NumberFormat.getIntegerInstance() }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(20.dp), verticalAlignment = Alignment.Bottom) {
                        for ((v, k) in listOfNotNull(nf.format(sm.descents) to pluralStringResource(R.plurals.app_day_sum_descents_n, sm.descents), metres(sm.dropM) to stringResource(R.string.app_rec_m_down),
                            if (holeOnly) null else "%.1f".format(locale, sm.distM / 1000.0) to stringResource(R.string.app_rec_km_ski))) {
                            Column {
                                Text(v, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = ink)
                                Text(k, fontFamily = Gudi, fontSize = 12.sp, color = muted)
                            }
                        }
                        Box(Modifier.weight(1f))
                        // the scale, slow to fast
                        if (!holeOnly) LightScale(night, muted, modifier = Modifier.padding(bottom = 8.dp))
                    }
                    // board L06: "the day in a minute" with its play sign, the story, and the share
                    if (!holeOnly && (date == null || date.ready)) Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Row(Modifier.weight(1f).height(52.dp).clip(RoundedCornerShape(26.dp)).background(accent)
                            .clickable(role = Role.Button) { haptics.tick(.4f); fms = 0f; filming = true; playing = true; Qa.log("redesign day film start") },
                            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                            Canvas(Modifier.size(12.dp)) {
                                // the play sign points forward in time, left to right in every language
                                drawPath(androidx.compose.ui.graphics.Path().apply { moveTo(size.width * .1f, 0f); lineTo(size.width, size.height / 2); lineTo(size.width * .1f, size.height); close() }, Color.White)
                            }
                            Text(stringResource(R.string.app_day_minute), Modifier.padding(start = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Color.White, maxLines = 1)
                        }
                        if (l.story != null) {
                            for ((k, only) in listOf(R.string.app_day_story to false, R.string.app_day_share to true))
                                Text(stringResource(k), Modifier.height(52.dp).clip(RoundedCornerShape(26.dp)).border(1.5.dp, ink, RoundedCornerShape(26.dp))
                                    .clickable(role = Role.Button) { haptics.tick(.3f); shareOnly = only; story = true }.padding(horizontal = 16.dp).padding(top = 14.dp),
                                    fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = ink, textAlign = androidx.compose.ui.text.style.TextAlign.Center, maxLines = 1)
                        }
                    }
                }
                failed -> Text(stringResource(R.string.app_day_empty), fontFamily = Gudi, fontSize = 14.sp, color = muted)
                else -> Text(stringResource(R.string.app_day_loading), fontFamily = Gudi, fontSize = 14.sp, color = muted)
            }
        }
        val lr = l
        if (ridge && date != null) DateRidge(date, scene.runs, night, haptics, onDelete = onDeleteOf, onShare = if (date.story == null) null else ({ shareOnly = false; story = true }), onBack = { ridge = false })
        else if (ridge && lr != null) DayRidge(lr.paint, lr.elev, lr.day, lr.segs, scene.runs, night, sample, haptics, onShare = { story = true }, onDelete = if (live || sample) null else onDelete, onBack = { ridge = false })
        // the field testers' export of this day (test build only, once unlocked; nothing in the store build), over the ridge
        if (ridge && lr != null && !sample && date == null) Box(Modifier.align(Alignment.TopCenter).statusBarsPadding().padding(top = 64.dp)) {
            io.github.pini236.skiapp.fieldtools.FieldTools.DayExtras(file) { t, c ->
                Text(t, Modifier.heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).background(Color(0xE60E2233)).clickable(role = Role.Button, onClick = c)
                    .padding(horizontal = 16.dp, vertical = 12.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Color.White)
            }
        }
        val st = lr?.story
        if (story && lr != null && st != null) DayStory(st, lr.day.summary, lr.paint, date?.hide ?: offPiste(lr.segs), { if (date != null) null else runCatching { io.github.pini236.skiapp.dayrec.ui.readTrack(file) }.getOrNull() },
            scene.runs, night, sample, haptics, shareOnly = shareOnly, elev = scene.terrain::elev, day = lr.day, segs = lr.segs, date = date,
            onSeeMountain = { if (date != null) ridge = false; story = false; shareOnly = false; fms = 0f; filming = true; playing = true; Qa.log("redesign day film start") },
            onBack = { story = false; shareOnly = false })
    }
}

/** The off-piste stretches of the day's descents ([t0, t1]): never drawn in what is shared (board L11). */
internal fun offPiste(segs: List<org.json.JSONObject>): List<LongArray> = segs.flatMap { s ->
    val a = s.optJSONArray("offpiste") ?: return@flatMap emptyList()
    (0 until a.length()).map { val o = a.getJSONObject(it); longArrayOf(o.optLong("t0"), o.optLong("t1")) }
}
