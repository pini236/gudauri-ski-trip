package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.qa.Qa
import java.time.Instant
import java.time.format.DateTimeFormatter

/**
 * The panel of a date's film (board DD51): the clock, the descents and the metres down so far, and under them the ridge of the
 * recorded time, with a seam where nothing was recorded. The film's moment ([filmT]) is never inside a seam. A drag moves the
 * film, a tap stops it or lets it run. The panel of one recording is in [DayMountain].
 */
@Composable
internal fun DateFilmPanel(d: DateDay, film: DayPaint.Film, filmT: Long, night: Boolean, ink: Color, muted: Color, glass: Color, rule: Color,
                           onSeek: (Float) -> Unit, onTap: () -> Unit, modifier: Modifier = Modifier) {
    val dens = LocalContext.current.resources.displayMetrics.density
    val desc = remember(d) { d.day.chapters.flatMap { it.items }.filterIsInstance<DayModel.Descent>() }
    val n = desc.count { it.t0 <= filmT }
    val drop = desc.sumOf { x -> if (filmT >= x.t1) x.dropM else if (filmT <= x.t0) 0.0 else x.dropM * (filmT - x.t0) / (x.t1 - x.t0).coerceAtLeast(1) }
    val nf = remember { java.text.NumberFormat.getIntegerInstance() }
    val ramp = if (night) DayPaint.NIGHT else DayPaint.DAY
    val (lo, hi) = remember(d) { heights(d) }
    val seek by rememberUpdatedState(onSeek); val tap by rememberUpdatedState(onTap)
    val part = d.recs.indexOfLast { DayScreen.span(it).first <= filmT }
    LaunchedEffect(d, part) { Qa.log("redesign date film recording ${part + 1} of ${d.recs.size}") }
    Column(modifier.navigationBarsPadding().padding(8.dp).fillMaxWidth()
        .shadow(16.dp, RoundedCornerShape(24.dp)).clip(RoundedCornerShape(24.dp)).background(glass).border(1.dp, rule, RoundedCornerShape(24.dp))
        .padding(horizontal = 16.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(18.dp)) {
            Text(DateTimeFormatter.ofPattern("HH:mm").format(Instant.ofEpochMilli(filmT).atZone(d.zone(filmT))), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = ink)
            for ((v, k) in listOf(nf.format(n) to pluralStringResource(R.plurals.app_day_sum_descents_n, n), metres(drop) to stringResource(R.string.app_rec_m_down))) {
                Column { Text(v, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = ink); Text(k, fontFamily = Gudi, fontSize = 12.sp, color = muted) }
            }
        }
        // the strip is light or dark by the film's hour, the card by the app's: what is drawn on the strip goes by the strip
        val on = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233)
        val dots = remember(dens) { PathEffect.dashPathEffect(floatArrayOf(1.5f * dens, 3f * dens)) }
        Canvas(Modifier.fillMaxWidth().height(72.dp).clip(RoundedCornerShape(12.dp)).background(if (night) Color(0x1FFFFFFF) else Color(0xFFF6F3FD))
            .pointerInput(d) { detectTapGestures { tap() } }
            .pointerInput(d) {
                detectHorizontalDragGestures { ch, _ -> seek(film.of(DayScreen.Axis(d.pieces, size.width.toFloat(), DayScreen.SEAM_STRIP * dens).time(ch.position.x.coerceIn(0f, size.width.toFloat())))) }
            }) {
            val axis = DayScreen.Axis(d.pieces, size.width, DayScreen.SEAM_STRIP * dens)
            fun py(e: Float) = size.height - 6 * dens - (e - lo) / (hi - lo).coerceAtLeast(1f) * (size.height - 14 * dens)
            // each recording's ground, faint, and its descents in the speed light up to the film's moment; nothing joins two of them
            for (p in d.read) {
                val tr = p.paint.track
                if (tr.t.size < 2) continue
                val area = Path().apply { moveTo(axis.x(tr.t[0]), size.height); for (i in tr.t.indices) lineTo(axis.x(tr.t[i]), py(p.elev[i])); lineTo(axis.x(tr.t.last()), size.height); close() }
                drawPath(area, Color(0xFF000000.toInt() or ramp[0]), alpha = .35f)
                for (i in 0 until tr.t.size - 1) {
                    if (tr.t[i] > filmT) break
                    val a = Offset(axis.x(tr.t[i]), py(p.elev[i])); val b = Offset(axis.x(tr.t[i + 1]), py(p.elev[i + 1]))
                    if (tr.down[i]) drawLine(Color(0xFF000000.toInt() or ramp[tr.band[i]]), a, b, 2.2f * dens)
                    else drawLine(if (night) Color(0xFFC9D5E2) else Color(0xFF22303F), a, b, 1f * dens, pathEffect = dots, alpha = .7f)
                }
            }
            drawSeams(d, axis, 6 * dens, size.height, on.copy(alpha = .6f), dens) { _, _ -> }
            val cx = axis.x(filmT)
            drawLine(on, Offset(cx, 0f), Offset(cx, size.height), 1.6f * dens)
        }
    }
}
