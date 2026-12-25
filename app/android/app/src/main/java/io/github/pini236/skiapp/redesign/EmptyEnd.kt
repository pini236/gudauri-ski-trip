package io.github.pini236.skiapp.redesign

import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.SampleDay
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.qa.Qa
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/** What an ended recording with no descents says (EM1 to EM4): pure, so it is tested. */
internal object EmptyRules {
    /** The sample card's numbers: a whole number of km/h, metres rounded to tens. */
    fun roundKmh(k: Double?): Int = Math.round(k ?: 0.0).toInt()
    fun roundTens(m: Double): Int = (Math.round(m / 10.0) * 10).toInt()
    /** "In Gudauri" when at least one reading is inside the resort's area; no location: neither (shown as a dash). */
    fun where(located: Boolean, anyInside: Boolean): Boolean? = if (!located) null else anyInside
    /** "Today" is said only of a recording that ended today (the resort's date); the list opens old ones here too. */
    fun today(endMs: Long, nowMs: Long, zone: ZoneId): Boolean =
        Instant.ofEpochMilli(endMs).atZone(zone).toLocalDate() == Instant.ofEpochMilli(nowMs).atZone(zone).toLocalDate()
    /** How long it was, by date (DD25, DD29): "12:04", and from an hour hours and minutes, "3:28". */
    fun length(ms: Long): String {
        val min = ms.coerceAtLeast(0L) / 60_000L
        return if (min < 60) io.github.pini236.skiapp.dayrec.ui.LiveNumbers.elapsed(ms) else "%d:%02d".format(java.util.Locale.ROOT, min / 60, min % 60)
    }
    /** An older one's date and hours (DD20): "Tue · 12.1 · 08:41–08:53"; the end's date when it is another one. */
    fun dated(startMs: Long, endMs: Long, zone: ZoneId, locale: java.util.Locale): String {
        val a = Instant.ofEpochMilli(startMs).atZone(zone); val b = Instant.ofEpochMilli(endMs).atZone(zone); val hm = DateTimeFormatter.ofPattern("HH:mm")
        val next = if (a.toLocalDate() == b.toLocalDate()) "" else " (\u2066" + DateTimeFormatter.ofPattern("d.M", locale).format(b) + "\u2069)"
        return DateTimeFormatter.ofPattern("EEE · d.M", locale).format(a) + " · \u2066" + hm.format(a) + "–" + hm.format(b) + "\u2069" + next
    }
}

/**
 * The end of a recording with no descents (handoff 2026-11-25-redesign-empty-end): what there was (time, location, where), and a sample
 * day's numbers, to show what a real day gives. "Back to the mountain" and the X leave (the recording stays in "my days");
 * "delete" takes two touches. By date (part A2): after Stop one more line says where it was kept (DD25, DD27); opened later, its
 * date and hours, "back", and no sample (DD20). [away]: descents and metres down of a recording outside Gudauri (DD29).
 */
@Composable
internal fun BoxScope.EmptyEnd(startMs: Long, endMs: Long, located: Boolean, anyInside: Boolean, night: Boolean, haptics: Haptics, onSample: () -> Unit,
                               away: Pair<Int, Double>? = null, onDelete: () -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    val zone = ZoneId.of(DayParams.TZ)
    val ink = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233)
    val muted = if (night) Color(0xB3EAF0F7) else Color(0xFF5B6B7B)
    val glass = if (night) Color(0xEB0F1828) else Color(0xF5FFFFFF)
    val rule = if (night) Color(0x33FFFFFF) else Color(0x1F0E2233)
    val accent = if (night) Color(0xFFB79CFF) else Color(0xFF6B3FD4)
    val warn = if (night) Color(0xFFFFB454) else Color(0xFFB45F06)
    val red = if (night) Color(0xFFFF7468) else Color(0xFFD1342B)
    // the sample day's numbers (the same day as "my days" shows), computed off the main thread
    var sample by remember { mutableStateOf<DayModel.Summary?>(null) }
    LaunchedEffect(Unit) {
        sample = withContext(Dispatchers.Default) {
            runCatching {
                val f = DayAnalysis.ensure(context, SampleDay.file(context)) ?: return@runCatching null
                DayModel.build(JSONObject(f.readText()), zone).summary
            }.getOrNull()
        }
    }
    var sure by remember { mutableStateOf(false) }
    LaunchedEffect(sure) { if (sure) { delay(3000); sure = false } }
    val hm = DateTimeFormatter.ofPattern("HH:mm")
    val today = remember(endMs) { EmptyRules.today(endMs, System.currentTimeMillis(), zone) }
    val byDate = DaysByDate.on()
    val later = byDate && (remember(endMs) { DaysByDate.later } || !today)
    val whenText = if (today && !later) stringResource(R.string.app_empty_when, hm.format(Instant.ofEpochMilli(endMs).atZone(zone)))
        else EmptyRules.dated(startMs, endMs, zone, context.resources.configuration.locales[0])
    val title = stringResource(if (away != null) R.string.app_empty_where_out else R.string.app_empty_title)
    val back = stringResource(if (later) R.string.app_g_back else R.string.app_vill_back)
    // from 1.6 the facts and the buttons go one under the other, and what does not fit scrolls
    val big = byDate && LocalDensity.current.fontScale >= 1.6f
    LaunchedEffect(later) { if (byDate) Qa.log("redesign empty end ${if (later) "later" else "saved"} ${if (away != null) "away" else if (!located) "nowhere" else if (anyInside) "in" else "out"}") }
    val exampleTag = stringResource(R.string.app_day_sample)

    // the top: the X, and (not by date: the boards have it on the sample's card alone) the example tag
    Row(Modifier.align(Alignment.TopCenter).statusBarsPadding().padding(horizontal = 12.dp, vertical = 8.dp).fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(44.dp).clip(CircleShape).background(glass).border(1.dp, rule, CircleShape).semantics { contentDescription = back; role = Role.Button }
            .clickable { haptics.tick(.3f); onBack() }, contentAlignment = Alignment.Center) {
            if (later) Text(if (LocalLayoutDirection.current == LayoutDirection.Rtl) "›" else "‹", fontFamily = Gudi, fontSize = 20.sp, color = ink)
            else Canvas(Modifier.size(16.dp)) {
                val s = Stroke(2.dp.toPx(), cap = StrokeCap.Round)
                drawLine(ink, Offset(0f, 0f), Offset(size.width, size.height), s.width, StrokeCap.Round)
                drawLine(ink, Offset(size.width, 0f), Offset(0f, size.height), s.width, StrokeCap.Round)
            }
        }
        Box(Modifier.weight(1f))
        if (!byDate) Row(Modifier.height(32.dp).clip(RoundedCornerShape(16.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(16.dp)).padding(horizontal = 12.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(stringResource(R.string.app_empty_sample_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = ink)
            Text(exampleTag, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = accent)
        }
    }

    // the sheet
    Column(Modifier.align(Alignment.BottomCenter).then(if (big) Modifier.statusBarsPadding().padding(top = 60.dp) else Modifier).fillMaxWidth().shadow(16.dp, RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
        .clip(RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)).background(glass).then(if (big) Modifier.verticalScroll(rememberScrollState()) else Modifier).navigationBarsPadding()
        .padding(start = 20.dp, end = 20.dp, top = 10.dp, bottom = 30.dp), horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Box(Modifier.width(40.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(rule))
        Text(title, Modifier.semantics { heading() }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 24.sp, color = ink, textAlign = TextAlign.Center)
        val saved = byDate && !later
        if (!saved) Text(whenText, fontFamily = Gudi, fontSize = 15.sp, color = muted, textAlign = TextAlign.Center)
        else Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(whenText, fontFamily = Gudi, fontSize = 15.sp, color = muted, textAlign = TextAlign.Center)
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Canvas(Modifier.size(16.dp)) {
                    val u = size.width / 24; val w = 2.4f * u
                    drawLine(muted, Offset(5 * u, 12.5f * u), Offset(9.5f * u, 17 * u), w, StrokeCap.Round); drawLine(muted, Offset(9.5f * u, 17 * u), Offset(19 * u, 7.5f * u), w, StrokeCap.Round)
                }
                Text(stringResource(R.string.app_md_saved_other), Modifier.weight(1f, fill = false), fontFamily = Gudi, fontSize = 13.sp, color = muted)
            }
        }

        // three facts in one frame
        val where = EmptyRules.where(located, anyInside)
        val length = Triple("⁦" + (endMs - startMs).coerceAtLeast(0L).let { if (byDate) EmptyRules.length(it) else io.github.pini236.skiapp.dayrec.ui.LiveNumbers.elapsed(it) } + "⁩", stringResource(R.string.app_empty_rec), ink)
        val facts = if (away != null) listOf(length,
            Triple(away.first.toString(), pluralStringResource(R.plurals.app_day_sum_descents_n, away.first), ink),
            Triple(metres(away.second), stringResource(R.string.app_rec_m_down), ink))
        else listOf(length,
            Triple(stringResource(if (located) R.string.app_empty_loc_found else R.string.app_empty_loc_none), stringResource(R.string.app_empty_loc), if (located) ink else warn),
            Triple(when (where) { true -> stringResource(R.string.app_empty_where_in); false -> stringResource(R.string.app_empty_where_out); null -> "—" }, stringResource(R.string.app_empty_where), ink),
        )
        if (big) Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).border(1.dp, rule, RoundedCornerShape(18.dp)).padding(horizontal = 14.dp, vertical = 6.dp)) {
            for ((v, label, c) in facts) Column(Modifier.fillMaxWidth().padding(vertical = 6.dp).clearAndSetSemantics { contentDescription = "$v, $label" }) {
                Text(v, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = c)
                Text(label, fontFamily = Gudi, fontSize = 12.5.sp, color = muted)
            }
        } else Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min).clip(RoundedCornerShape(18.dp)).border(1.dp, rule, RoundedCornerShape(18.dp))) {
            facts.forEachIndexed { i, (v, label, c) ->
                if (i > 0) Box(Modifier.fillMaxHeightPx().width(1.dp).background(rule))
                Column(Modifier.weight(1f).padding(vertical = 12.dp, horizontal = 6.dp).clearAndSetSemantics { contentDescription = "$v, $label" },
                    horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(v, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = c, textAlign = TextAlign.Center)
                    Text(label, fontFamily = Gudi, fontSize = 12.5.sp, color = muted, textAlign = TextAlign.Center)
                }
            }
        }

        // the sample day: a touch opens it
        val sa = stringResource(R.string.app_empty_sample_a11y)
        val tint = if (night) Color(0x1FB79CFF) else Color(0x176B3FD4)
        val tintLine = if (night) Color(0x47B79CFF) else Color(0x386B3FD4)
        if (!later) Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(tint).border(1.dp, tintLine, RoundedCornerShape(18.dp))
            .semantics { contentDescription = sa; role = Role.Button }.clickable { haptics.tick(.3f); onSample() }.padding(horizontal = 14.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(stringResource(R.string.app_empty_sample_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = ink)
                Text(exampleTag, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = accent)
            }
            sample?.let { sm ->
                val kmh = EmptyRules.roundKmh(sm.maxKmh); val m = java.text.NumberFormat.getIntegerInstance().format(EmptyRules.roundTens(sm.dropM))
                // the arguments by the order of the placeholders in the Hebrew text: {kmh}, {m}, {n}
                Text(pluralStringResource(R.plurals.app_empty_sample_line, sm.descents, kmh.toString(), m, sm.descents.toString()),
                    fontFamily = Gudi, fontSize = 13.5.sp, color = muted)
            }
        }

        // the buttons: back to the mountain, delete (two touches)
        val deleteText = stringResource(if (sure) R.string.app_empty_delete_confirm else R.string.app_days_delete)
        if (big) Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for ((text, act) in listOf(back to { haptics.tick(.4f); onBack() }, deleteText to { haptics.tick(.4f); if (sure) onDelete() else sure = true })) {
                val main = text == back
                Box(Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(26.dp)).then(if (main) Modifier.background(accent) else Modifier.border(BorderStroke(1.5.dp, rule), RoundedCornerShape(26.dp)))
                    .semantics { role = Role.Button }.clickable { act() }.padding(horizontal = 14.dp, vertical = 8.dp), contentAlignment = Alignment.Center) {
                    Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = if (!main) red else if (night) Color(0xFF0F1828) else Color.White, textAlign = TextAlign.Center)
                }
            }
        } else Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Box(Modifier.weight(1f).height(52.dp).clip(RoundedCornerShape(26.dp)).background(accent).semantics { role = Role.Button }
                .clickable { haptics.tick(.4f); onBack() }, contentAlignment = Alignment.Center) {
                Text(back, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = if (night) Color(0xFF0F1828) else Color.White, maxLines = 1)
            }
            Box(Modifier.weight(1f).height(52.dp).clip(RoundedCornerShape(26.dp)).border(BorderStroke(1.5.dp, rule), RoundedCornerShape(26.dp)).semantics { role = Role.Button }
                .clickable { haptics.tick(.4f); if (sure) onDelete() else sure = true }, contentAlignment = Alignment.Center) {
                Text(deleteText, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = red, maxLines = 1)
            }
        }
    }
}

private fun Modifier.fillMaxHeightPx(): Modifier = this.then(Modifier.fillMaxHeight())
