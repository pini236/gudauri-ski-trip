package io.github.pini236.skiapp.redesign

import androidx.compose.ui.draw.drawBehind
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.ui.LiveNumbers
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.qa.Qa
import kotlinx.coroutines.launch
import androidx.compose.foundation.gestures.draggable
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import java.util.Locale

/**
 * The completion round, part 1 (design/handoff/2026-11-21-redesign-day-gaps): the live screen's sheets when you are not
 * skiing or riding. Android's sheet (section 8): full width from the bottom, rounded only on top, an opaque surface at
 * 92 % with no blur, a border only on top.
 */
internal class SheetInk(val night: Boolean) {
    /** Text on red (part 5, section 1): white by day, dark at night, where red is light. */
    val onRed get() = if (night) Color(0xFF1B0705) else Color.White
    val ink = if (night) Color(0xFFEAF5F3) else Color(0xFF0A1F26)
    val ink2 = if (night) Color(0xFFA3C0C2) else Color(0xFF3F5A61)
    val line = if (night) Color(0xFF2B535B) else Color(0xFFC5D4D2)
    val surf = if (night) Color(0xFF07222A) else Color(0xFFF1F6F5)
    val good = if (night) Color(0xFF4FD893) else Color(0xFF148046)
    val acc = if (night) Color(0xFF63E0D2) else Color(0xFF0A7A73)
    /** The words on the accent (a chosen tab or chip, R03, R13): white by day, dark at night on the light one (contrast). */
    val onAcc = if (night) Color(0xFF0A1F26) else Color.White
    val veil = if (night) Color(0xA6030F14) else Color(0x8C07272D)
    val halo = if (night) Color(0xF2030F14) else Color(0xF2FFFFFF)
    val red = if (night) Color(0xFFFF776A) else Color(0xFFC4261D)
    /** A block standing on the ground ([surf]), and the stronger line of a box that is typed in. */
    val plate = if (night) Color(0xFF0E3039) else Color.White
    val line2 = if (night) Color(0xFF6E979C) else Color(0xFF7F989A)
    val ridgeFill = if (night) Color(0x2963E0D2) else Color(0x290A7A73)
    val ridgeLift = if (night) Color(0xFFA3C0C2) else Color(0xFF3F5A61)
}

@Composable
internal fun LiveSheet(k: SheetInk, opaque: Boolean = false, fill: Boolean = false, head: Head? = null, content: @Composable () -> Unit) {
    val top = sheetShape()
    val tab = isTabletUi()
    val stands = head != null && !bigText()
    // opaque: no line, tag or name of the mountain shows through (the designer, 24.11.2026); [opaque] is kept for the callers
    // that asked for it before. On a tablet the side panel (part 8). [head]: the section's enamel, its pin over the edge
    SheetPlace { m ->
    Box(m.let { if (fill && !tab) it.fillMaxHeight() else it }) {
    // [fill]: down to the screen's bottom from where it starts (the group, R03 to R06: no mountain under it)
    Column(Modifier.fillMaxWidth().padding(top = if (stands) PIN_OVER.dp else 0.dp).let { if (fill && !tab) it.fillMaxHeight() else it }.shadow(12.dp, top).clip(top).background(k.surf)
        .let { if (tab) it else it.navigationBarsPadding() }) {
        if (head != null) SheetHead(head, top)
        else Box(Modifier.align(Alignment.CenterHorizontally).padding(top = 10.dp).size(40.dp, 4.dp).clip(CircleShape).background(k.line2))
        Column(Modifier.padding(start = 16.dp, end = 16.dp, top = if (head != null) 14.dp else 12.dp, bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) { content() }
    }
    if (stands) HeadPin(head!!.pin)
    }
    }
}

/** The day so far as four numbers (P01): descents, metres down, km skied, top speed (a dash before the first descent). */
@Composable
internal fun DayFour(stats: Analyzer.Stats?, k: SheetInk) {
    val cells = listOf(
        (stats?.descents?.toString() ?: "0") to pluralStringResource(R.plurals.app_day_sum_descents_n, stats?.descents ?: 0),
        metres(stats?.dropM ?: 0.0) to stringResource(R.string.app_rec_m_down),
        "%.1f".format(Locale.ROOT, (stats?.skiDistM ?: 0.0) / 1000) to stringResource(R.string.app_rec_km_ski),
        (stats?.maxKmh?.takeIf { stats.descents > 0 }?.let { LiveNumbers.maxKmh(it) } ?: "—") to stringResource(R.string.app_rec_kmh_max),
    )
    // the top speed is read as one item (part 8, section 2): "68.3 kilometers per hour, top speed"
    val speed = stats?.maxKmh?.takeIf { stats.descents > 0 }?.let { stringResource(R.string.app_sr_speed_max, LiveNumbers.maxKmh(it)) }
    @Composable fun cell(i: Int, m: Modifier) {
        val (v, l) = cells[i]
        Column(m.let { if (i > 0 && !(i == 2 && bigText())) it.wireStart(k.line) else it }.clearAndSetSemantics { contentDescription = if (i == 3 && speed != null) speed else "$v $l" }) {
            Text(v, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(27f), color = k.ink, maxLines = 1)
            Text(l, fontFamily = Gudi, fontSize = 12.5.sp, lineHeight = 14.sp, color = k.ink2, modifier = Modifier.padding(top = 2.dp), maxLines = 2)
        }
    }
    // in large text the four numbers go to two rows of two (part 8, section 1)
    if (bigText()) Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        for (r in 0..1) Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) { cell(r * 2, Modifier.weight(1f)); cell(r * 2 + 1, Modifier.weight(1f)) }
    } else Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        for (i in cells.indices) cell(i, Modifier.weight(1f))
    }
}

/**
 * The ridge of the day so far (P01): time left to right in every language, height from the day's low to its high with
 * 40 m of margin; descents in the speed light, rides dotted, the rest faint; your dot at the right end. No future.
 * [elev] per point of [paint]'s track.
 */
@Composable
internal fun MiniRidge(paint: DayPaint.Day?, elev: FloatArray?, night: Boolean, k: SheetInk, onTap: () -> Unit) {
    val ramp = if (night) DayPaint.NIGHT else DayPaint.DAY
    val desc = stringResource(R.string.app_rec_ridge_a11y)
    Canvas(Modifier.fillMaxWidth().height(58.dp).clip(RoundedCornerShape(8.dp))
        .semantics { contentDescription = desc; role = Role.Button }.clickable { Qa.log("redesign rec ridge"); onTap() }) {
        val tr = paint?.track ?: return@Canvas
        if (elev == null || tr.t.size < 2 || elev.size != tr.t.size) return@Canvas
        val lo = elev.min() - 40f; val hi = elev.max() + 40f
        val t0 = tr.t.first(); val span = (tr.t.last() - t0).coerceAtLeast(1).toFloat()
        val dot = 6.5f * density
        fun px(t: Long) = (t - t0) / span * (size.width - dot * 2)
        fun py(e: Float) = size.height - (e - lo) / (hi - lo) * size.height
        val area = Path().apply { moveTo(px(tr.t[0]), size.height); for (i in tr.t.indices) lineTo(px(tr.t[i]), py(elev[i])); lineTo(px(tr.t.last()), size.height); close() }
        drawPath(area, k.ridgeFill)
        val lift = { t: Long -> paint.liftT.any { t >= it[0] && t <= it[1] } }
        for (i in 0 until tr.t.size - 1) {
            val a = Offset(px(tr.t[i]), py(elev[i])); val b = Offset(px(tr.t[i + 1]), py(elev[i + 1]))
            when {
                tr.down[i] -> drawLine(Color(0xFF000000.toInt() or ramp[tr.band[i]]), a, b, 2.4f * density, cap = StrokeCap.Round)
                lift(tr.t[i]) -> drawLine(k.ridgeLift, a, b, 1.3f * density, pathEffect = PathEffect.dashPathEffect(floatArrayOf(1f * density, 3.4f * density)))
                else -> drawLine(k.ink, a, b, 1f * density, alpha = .55f)
            }
        }
        val end = Offset(px(tr.t.last()), py(elev.last()))
        drawCircle(Color.White, 6.5f * density, end); drawCircle(Color(0xFF2F7BFF), 4.5f * density, end)
    }
}

/** The wire at a cell's start, between it and the one before; the words stand 9 from it. */
internal fun Modifier.wireStart(c: Color): Modifier = this.drawBehind {
    val w = 2.dp.toPx(); drawRect(c, Offset(if (layoutDirection == androidx.compose.ui.unit.LayoutDirection.Rtl) size.width - w else 0f, 2.dp.toPx()), androidx.compose.ui.geometry.Size(w, size.height - 4.dp.toPx()))
}.padding(start = 9.dp)

/** A secondary button (52 high, a border on [k]'s line). */
@Composable
internal fun SecondaryButton(text: String, k: SheetInk, modifier: Modifier = Modifier, onClick: () -> Unit) = Second(text, k, modifier.widthIn(min = 52.dp), onClick = onClick)

/**
 * "Finish" outside a descent (section 2): held for a second, the fill growing right to left; let go before and nothing
 * happens. With a screen reader, a tap (the system then asks to confirm with its own double tap, which is the action).
 */
@Composable
internal fun HoldStop(k: SheetInk, haptics: Haptics, onStop: () -> Unit) {
    val scope = rememberCoroutineScope()
    val hold = remember { Animatable(0f) }
    val label = stringResource(R.string.app_rec_stop)
    Box(Modifier.heightIn(min = 52.dp).clip(Enamel.PLATE).border(2.dp, k.line, Enamel.PLATE)
        // a quick tap does nothing (it must be held); a screen reader's double tap is the action
        .semantics { role = Role.Button; contentDescription = label; onClick(label) { Qa.log("redesign rec sheet stop a11y"); onStop(); true } }
        .pointerInput(Unit) {
            awaitEachGesture {
                awaitFirstDown(requireUnconsumed = false)
                haptics.tick(.3f)
                val job = scope.launch { hold.animateTo(1f, tween(1000, easing = LinearEasing)); haptics.tick(.8f); Qa.log("redesign rec sheet hold done"); onStop() }
                waitForUpOrCancellation()?.consume()
                if (hold.value < 1f) { job.cancel(); scope.launch { hold.animateTo(0f, tween(200)) } }
            }
        }) {
        Box(Modifier.matchParentSize().padding(0.dp)) {
            Box(Modifier.align(Alignment.CenterEnd).fillMaxWidth(hold.value.coerceAtLeast(0.0001f)).height(52.dp).background(k.red.copy(alpha = .22f)))
        }
        Row(Modifier.align(Alignment.Center).padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Box(Modifier.size(13.dp).clip(RoundedCornerShape(3.dp)).background(k.red))
            Text(label, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink)
        }
    }
}

/** Recording with the notifications off (U04): the live screen's sheets show a line above their buttons. */
internal val LocalNoNotif = androidx.compose.runtime.staticCompositionLocalOf { false }

@Composable
private fun SeeAndStop(k: SheetInk, haptics: Haptics, onSee: () -> Unit, onStop: () -> Unit) {
    if (LocalNoNotif.current) {
        androidx.compose.runtime.LaunchedEffect(Unit) { Qa.log("redesign edge rec no notif") }
        StatusLine(stringResource(R.string.app_rec_no_notif), k, EdgeIcon.BELL_OFF)
    }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        SecondaryButton(stringResource(R.string.app_rec_see_day), k, Modifier.weight(1f)) { haptics.tick(.3f); Qa.log("redesign rec see day"); onSee() }
        HoldStop(k, haptics, onStop)
    }
}

/** P01: standing (or walking), the day so far. */
@Composable
internal fun StandingSheet(walking: Boolean, stats: Analyzer.Stats?, paint: DayPaint.Day?, elev: FloatArray?, night: Boolean, k: SheetInk,
                           haptics: Haptics, onSee: () -> Unit, onRidge: () -> Unit, onStop: () -> Unit) {
    LiveSheet(k) {
        Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(stringResource(if (walking) R.string.app_rec_walking else R.string.app_rec_standing), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = k.ink)
            Text(stringResource(R.string.app_rec_day_so_far), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
        }
        DayFour(stats, k)
        MiniRidge(paint, elev, night, k, onRidge)
        SeeAndStop(k, haptics, onSee, onStop)
    }
}

/** P02: next to a lift. Only what is known: no "queue", no guess at a wait. */
@Composable
internal fun NearLiftSheet(lift: io.github.pini236.skiapp.data.Lift, name: String, standingS: Long, state: Pair<Boolean, String?>?, stats: Analyzer.Stats?,
                           k: SheetInk, haptics: Haptics, onSee: () -> Unit, onStop: () -> Unit) {
    LiveSheet(k) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(48.dp).enamel(Enamel.POMEGRANATE, CircleShape), contentAlignment = Alignment.Center) { LiftSign(Color.White) }
            Column(Modifier.weight(1f)) {
                Text(stringResource(R.string.app_rec_near_lift), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
                Text("⁦$name⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 25.sp, color = k.ink, maxLines = 1)
            }
            Column(horizontalAlignment = Alignment.End) {
                Text(LiveNumbers.elapsed(standingS * 1000), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 23.sp, color = k.ink)
                Text(stringResource(R.string.app_rec_here_for), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
            }
        }
        @Composable fun row(label: String, value: String, colour: Color) {
            Column {
                Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
                Row(Modifier.fillMaxWidth().heightIn(min = 40.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(label, Modifier.weight(1f), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
                    Text(value, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = colour)
                }
            }
        }
        val dur = lift.dur?.toDoubleOrNull()?.let { stringResource(R.string.app_rec_lift_ride, Math.round(it).toInt()) }
        val rise = lift.rise?.toDoubleOrNull()?.let { stringResource(R.string.app_rec_lift_rise, metres(it)) }
        val ride = listOfNotNull(dur, rise).joinToString(" · ")
        if (ride.isNotEmpty()) row(liftKind(lift.kind), ride, k.ink)
        when {
            state == null -> row(stringResource(R.string.app_rec_lift_state), stringResource(R.string.status_no_report), k.ink2)
            state.first -> row(stringResource(R.string.app_rec_lift_state), stringResource(R.string.app_rec_lift_open), k.good)
            else -> row(stringResource(R.string.app_rec_lift_state), stringResource(R.string.app_rec_lift_closed) + (state.second?.let { " · $it" } ?: ""), k.ink)
        }
        if (stats != null) row(stringResource(R.string.app_rec_day_so_far), stringResource(R.string.app_rec_day_line, stats.descents, metres(stats.dropM),
            "%.1f".format(Locale.ROOT, stats.skiDistM / 1000)), k.ink)
        SeeAndStop(k, haptics, onSee, onStop)
    }
}

/** P03: a break, after five minutes standing. Calm: the only number is how long. */
@Composable
internal fun BreakScreen(minutes: Long, stats: Analyzer.Stats?, paint: DayPaint.Day?, elev: FloatArray?, night: Boolean, k: SheetInk,
                         haptics: Haptics, onSee: () -> Unit, onRidge: () -> Unit, onStop: () -> Unit) {
    Box(Modifier.fillMaxSize().background(k.veil)) {
        Column(Modifier.align(Alignment.TopCenter).padding(top = 190.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Box(Modifier.size(60.dp).enamel(Enamel.PETROL, CircleShape), contentAlignment = Alignment.Center) { CupSign(Color.White) }
            Text(stringResource(R.string.app_rec_break), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 25.sp, color = k.ink,
                style = TextStyle(shadow = androidx.compose.ui.graphics.Shadow(k.halo, Offset.Zero, 16f)))
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(minutes.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(64f), color = k.ink,
                    style = TextStyle(shadow = androidx.compose.ui.graphics.Shadow(k.halo, Offset.Zero, 20f)))
                Text(stringResource(R.string.app_rec_minutes, minutes.toInt()).replace(minutes.toString(), "").trim(), fontFamily = Gudi, fontWeight = FontWeight.Medium,
                    fontSize = 17.sp, color = k.ink, modifier = Modifier.padding(bottom = 12.dp))
            }
        }
        Box(Modifier.align(Alignment.BottomCenter)) {
            LiveSheet(k) {
                Text(stringResource(R.string.app_rec_day_so_far), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
                DayFour(stats, k)
                MiniRidge(paint, elev, night, k, onRidge)
                Text(stringResource(R.string.app_rec_break_note), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2, textAlign = TextAlign.Start)
                SeeAndStop(k, haptics, onSee, onStop)
            }
        }
    }
}

/** The lift's sign: a cable and a cabin. */
@Composable
internal fun LiftSign(c: Color) = Canvas(Modifier.size(26.dp)) {
    val w = size.width; val s = 1.8f * density
    drawLine(c, Offset(0f, w * .22f), Offset(w, w * .08f), s, cap = StrokeCap.Round)
    drawLine(c, Offset(w * .5f, w * .15f), Offset(w * .5f, w * .36f), s)
    drawRoundRect(c, Offset(w * .26f, w * .36f), androidx.compose.ui.geometry.Size(w * .48f, w * .46f), androidx.compose.ui.geometry.CornerRadius(3f * density),
        style = androidx.compose.ui.graphics.drawscope.Stroke(s))
    drawLine(c, Offset(w * .26f, w * .56f), Offset(w * .74f, w * .56f), s)
}

/** A cup, for the break. */
@Composable
private fun CupSign(c: Color) = Canvas(Modifier.size(26.dp)) {
    val w = size.width; val s = 1.8f * density
    val st = androidx.compose.ui.graphics.drawscope.Stroke(s)
    drawRoundRect(c, Offset(w * .16f, w * .34f), androidx.compose.ui.geometry.Size(w * .52f, w * .48f), androidx.compose.ui.geometry.CornerRadius(4f * density), style = st)
    drawArc(c, -90f, 180f, false, Offset(w * .56f, w * .42f), androidx.compose.ui.geometry.Size(w * .24f, w * .24f), style = st)
    for (x in listOf(.32f, .48f)) drawLine(c, Offset(w * x, w * .12f), Offset(w * x, w * .24f), s, cap = StrokeCap.Round)
}

@Composable
internal fun liftKind(kind: String): String = when (kind) {
    "chair_lift" -> stringResource(R.string.lift_kind_chair_lift)
    "gondola" -> stringResource(R.string.lift_kind_gondola)
    "drag_lift" -> stringResource(R.string.lift_kind_drag_lift)
    "magic_carpet" -> stringResource(R.string.lift_kind_magic_carpet)
    "platter" -> stringResource(R.string.lift_kind_platter)
    "t_bar" -> stringResource(R.string.lift_kind_t_bar)
    else -> kind
}

/**
 * A row cut at a whole item (the designer, P04): the items in order, [sep] between them, as many as fit; when one does
 * not, [more] ("…") ends the row. Never a name cut in the middle.
 */
@Composable
internal fun WholeChain(n: Int, item: @Composable (Int) -> Unit, sep: @Composable () -> Unit, more: @Composable () -> Unit) {
    androidx.compose.ui.layout.Layout(content = {
        for (i in 0 until n) { if (i > 0) sep(); item(i) }
        more()
    }) { ms, c ->
        val loose = c.copy(minWidth = 0, minHeight = 0)
        val ps = ms.map { it.measure(loose) }
        val dots = ps.last(); val parts = ps.dropLast(1)
        val gap = 6.dp.roundToPx()
        val shown = ArrayList<androidx.compose.ui.layout.Placeable>()
        var w = 0
        var cut = false
        var i = 0
        while (i < parts.size) {
            // a group: the separator before an item (from the second) and the item
            val group = if (i == 0) listOf(parts[0]) else listOf(parts[i], parts[i + 1])
            val gw = group.sumOf { it.width } + gap * group.size - (if (i == 0) gap else 0)
            val last = i + group.size >= parts.size
            val room = c.maxWidth - (if (last) 0 else dots.width + gap)
            if (w + gw > room) { cut = true; break }
            shown += group; w += gw; i += group.size
        }
        if (cut) shown += dots
        val h = shown.maxOfOrNull { it.height } ?: 0
        layout(c.maxWidth, h) {
            var x = 0
            for ((j, p) in shown.withIndex()) { if (j > 0) x += gap; p.placeRelative(x, (h - p.height) / 2); x += p.width }
        }
    }
}

/**
 * Where a pulled sheet goes when the finger lets go (Pini, 24.11.2026: the sheet follows the finger and snaps to the
 * nearest state by where it is and how fast). [y] is how far it was pulled down (px, negative is up), [v] the speed
 * (px a second, down is positive), [h] the sheet's height. Down: past a third of the sheet, or a flick down. Up: 40 dp,
 * or a flick up. Else back.
 */
internal object PullRules {
    enum class To { DOWN, UP, BACK }
    const val FLICK_DP = 900f
    const val UP_DP = 40f
    fun settle(y: Float, v: Float, h: Float, dens: Float, canDown: Boolean, canUp: Boolean): To = when {
        canDown && (y > h / 3f || (v > FLICK_DP * dens && y > 0f)) -> To.DOWN
        canUp && (y < -UP_DP * dens || (v < -FLICK_DP * dens && y <= 0f)) -> To.UP
        else -> To.BACK
    }
    /** Whose is a pull of [dy] once past the slop: up when the sheet has an "up", down when it has a "down" and an inner list is at its top. */
    fun takes(dy: Float, canUp: Boolean, canDown: Boolean, atTop: Boolean): Boolean = if (dy < 0f) canUp else canDown && atTop
    enum class Axis { NONE, VERTICAL, HORIZONTAL }
    /** One axis per gesture, decided once at the first slop crossing in either axis: the larger movement wins (a tie is sideways). */
    fun axis(dx: Float, dy: Float, slop: Float): Axis = when {
        kotlin.math.max(kotlin.math.abs(dx), kotlin.math.abs(dy)) <= slop -> Axis.NONE
        kotlin.math.abs(dy) > kotlin.math.abs(dx) -> Axis.VERTICAL
        else -> Axis.HORIZONTAL
    }
    /** Up has no room to go: it gives a little and stops (a third of the pull, at most 48 dp). */
    fun shown(y: Float, dens: Float, canUp: Boolean): Float = if (y >= 0f) y else if (canUp) maxOf(y / 3f, -48f * dens) else maxOf(y / 6f, -16f * dens)
}

/**
 * The sheet follows the finger on the way down (and gives a little up), from anywhere on it, also after an inner list
 * reached its top; on release it goes down ([onDown]), up ([onUp]) or back, by [PullRules]. [closes]: [onDown] takes the
 * sheet away (it slides on from where the finger left it); else it comes back into place after.
 */
@Composable
internal fun Modifier.pullSheet(onDown: (() -> Unit)?, onUp: (() -> Unit)? = null, closes: Boolean = true): Modifier {
    if (onDown == null && onUp == null) return this
    val scope = rememberCoroutineScope()
    val dens = androidx.compose.ui.platform.LocalDensity.current.density
    val slop = androidx.compose.ui.platform.LocalViewConfiguration.current.touchSlop
    var y by remember { androidx.compose.runtime.mutableFloatStateOf(0f) }
    var h by remember { androidx.compose.runtime.mutableFloatStateOf(1f) }
    // how far an inner list is scrolled from its top (0 at the top): only then a pull down is the sheet's
    var inner by remember { androidx.compose.runtime.mutableFloatStateOf(0f) }
    val down = androidx.compose.runtime.rememberUpdatedState(onDown)
    val up = androidx.compose.runtime.rememberUpdatedState(onUp)
    val gone = androidx.compose.runtime.rememberUpdatedState(closes)
    fun release(v: Float) {
        val to = PullRules.settle(y, v, h, dens, down.value != null, up.value != null)
        Qa.log("redesign pull ${to.name.lowercase()} y=${y.toInt()} v=${v.toInt()} h=${h.toInt()}")
        scope.launch {
            when (to) {
                PullRules.To.DOWN -> {
                    if (gone.value) { androidx.compose.animation.core.animate(y, h, animationSpec = tween(160)) { a, _ -> y = a }; down.value?.invoke() }
                    else { down.value?.invoke(); androidx.compose.animation.core.animate(y, 0f, animationSpec = tween(220)) { a, _ -> y = a } }
                }
                PullRules.To.UP -> { up.value?.invoke(); androidx.compose.animation.core.animate(y, 0f, animationSpec = tween(220)) { a, _ -> y = a } }
                PullRules.To.BACK -> androidx.compose.animation.core.animate(y, 0f, animationSpec = androidx.compose.animation.core.spring(.8f, 500f)) { a, _ -> y = a }
            }
        }
    }
    // the inner list's place, learnt from what it scrolls (never taken from it)
    val watch = remember {
        object : androidx.compose.ui.input.nestedscroll.NestedScrollConnection {
            override fun onPostScroll(consumed: Offset, available: Offset, source: androidx.compose.ui.input.nestedscroll.NestedScrollSource): Offset {
                inner = minOf(0f, inner + consumed.y); if (available.y > 0f) inner = 0f
                return Offset.Zero
            }
        }
    }
    return this
        .onSizeChanged { h = it.height.toFloat().coerceAtLeast(1f) }
        // one gesture, read in the first pass outside the moving layer (the place on the screen): once past the slop it
        // is the sheet's (up with an "up", down at a list's top) and the sheet takes it, 1:1 and with its real speed; else
        // the sheet leaves it to what is inside (the review of 24.11, ח6: a list inside swallowed the pull)
        .pointerInput(Unit) {
            awaitEachGesture {
                val first = awaitFirstDown(requireUnconsumed = false, pass = androidx.compose.ui.input.pointer.PointerEventPass.Initial)
                val vt = androidx.compose.ui.input.pointer.util.VelocityTracker()
                vt.addPosition(first.uptimeMillis, Offset(0f, first.position.y))
                var mine: Boolean? = null; var from = 0f
                var locked = false
                while (true) {
                    val e = awaitPointerEvent(androidx.compose.ui.input.pointer.PointerEventPass.Initial)
                    val c = e.changes.firstOrNull { it.id == first.id } ?: break
                    // a busy phone hands over a whole pull in one or two events: its points in between count for the speed
                    for (hp in c.historical) vt.addPosition(hp.uptimeMillis, Offset(0f, hp.position.y))
                    vt.addPosition(c.uptimeMillis, Offset(0f, c.position.y))
                    val dy = c.position.y - first.position.y
                    if (!locked && mine == null) {
                        val ax = PullRules.axis(c.position.x - first.position.x, dy, slop)
                        if (ax == PullRules.Axis.HORIZONTAL) { mine = false; locked = true }
                        else if (ax == PullRules.Axis.VERTICAL) locked = true
                    }
                    if (mine == null && locked) {
                        mine = PullRules.takes(dy, up.value != null, down.value != null, inner >= -0.5f)
                        // only the slop is not the sheet's (not all the way the finger went by this event)
                        from = if (dy > 0f) slop else -slop
                    }
                    if (mine == true) { y = dy - from; c.consume() }
                    if (!c.pressed) { if (mine == true) release(vt.calculateVelocity().y); break }
                }
            }
        }
        .nestedScroll(watch)
        .graphicsLayer { translationY = PullRules.shown(y, dens, up.value != null) }
}
