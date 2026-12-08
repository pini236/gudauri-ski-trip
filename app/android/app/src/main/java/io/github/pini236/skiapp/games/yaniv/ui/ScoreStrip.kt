package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.AnimationVector1D
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.roundToInt

/** What the wheels do besides turning: the clicks and knocks, and the buzz of my own wheel. Implemented by the screen. */
interface WheelFx {
    fun point(seat: Int, up: Boolean, tenth: Boolean, kind: WheelKind, k: Int)
    fun stop(seat: Int, kind: WheelKind)
}

enum class WheelKind { UP, THIRTY, DOWN }

/**
 * One animated counter per seat. The wheels only display the engine's score: every [turn] ends exactly on the number the
 * engine gave, and nothing here decides a score.
 */
class WheelBank(val n: Int, initial: List<Int>) {
    val anims = List(n) { Animatable(initial.getOrElse(it) { 0 }.toFloat()) }

    suspend fun snap(seat: Int, to: Int) { anims[seat].snapTo(to.toFloat()) }

    /** Turns the seat's wheel to [to]: fast first and slow at the end (UP), an even pace for the thirty (THIRTY), a free backward run (DOWN). */
    suspend fun turn(seat: Int, to: Int, kind: WheelKind, fx: WheelFx, calm: Boolean) {
        val a = anims[seat]; val from = a.value
        val pts = abs(to - from).roundToInt()
        if (pts == 0) return
        if (calm) { a.snapTo(to.toFloat()); fx.point(seat, to > from, false, kind, 0); fx.stop(seat, kind); return }
        val up = to > from
        var last = if (up) floor(from).toInt() else ceil(from).toInt()
        var k = 0
        val onFrame: Animatable<Float, AnimationVector1D>.() -> Unit = {
            val cur = if (up) floor(value).toInt() else ceil(value).toInt()
            while ((up && last < cur) || (!up && last > cur)) {
                last += if (up) 1 else -1; k++
                fx.point(seat, up, (if (up) last else last + 1) % 10 == 0, kind, k)
            }
        }
        when (kind) {
            WheelKind.UP -> {
                val dur = minOf(1000, 300 + 18 * pts)
                a.animateTo(to + 0.2f, tween(dur, easing = CubicBezierEasing(.15f, .75f, .25f, 1f)), block = onFrame)  // fast first, slow at the end, a fifth past the stop
                a.animateTo(to.toFloat(), tween(150, easing = CubicBezierEasing(.3f, 0f, .3f, 1f)))
            }
            WheelKind.THIRTY -> a.animateTo(to.toFloat(), tween(31 * pts, easing = LinearEasing), block = onFrame)
            WheelKind.DOWN -> a.animateTo(to.toFloat(), tween(minOf(1100, 500 + 5 * pts), easing = LinearEasing), block = onFrame)
        }
        a.snapTo(to.toFloat())
        fx.stop(seat, kind)
    }
}

/** The seat's colour index: seat 0 is the circle (mine); every other seat keeps its own colour and shape. */
internal fun seatIndex(seat: Int) = seat

/** The way to the limit: a thin line, its last 50 points hatched. */
@Composable
private fun LimitLine(total: Int, limit: Int, color: Color, modifier: Modifier) {
    Canvas(modifier) {
        val w = size.width; val h = size.height
        drawRect(Color(0x33F7EFD9), size = size)
        val f = (total.toFloat() / limit).coerceIn(0f, 1f)
        drawRect(color, size = androidx.compose.ui.geometry.Size(w * f, h))
        val hatchFrom = w * ((limit - 50f) / limit).coerceIn(0f, 1f)
        var x = hatchFrom
        while (x < w) { drawLine(Color(0xCCF7EFD9), Offset(x, h), Offset(x + h, 0f), 1f); x += h * 1.4f }
    }
}

/**
 * The strip (in play): one paper window per seat in seat order, me first; over it the seat's shape and name, under it the line of
 * the way to the limit. The leader has the eight-point star and an amber frame; a seat in its last 50 points has hatched bands; a seat
 * that passed the limit is grey. Numerals and windows read left to right.
 */
@Composable
fun ScoreStrip(
    bank: WheelBank, names: List<String>, totals: List<Int>, out: List<Boolean>, limit: Int, family: FontFamily, meLabel: String,
    changes: List<String?> = emptyList(), a11y: (Int) -> String,
) {
    val n = names.size
    val live = totals.indices.filter { !out[it] }
    val lead = live.minOfOrNull { totals[it] }
    val numeral = when (n) { 2, 3 -> 34; 4 -> 32; 5 -> 29; else -> 24 }
    val windowH = (numeral * 1.5f).dp
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
            for (i in 0 until n) {
                val v = bank.anims[i].value
                val isLead = !out[i] && lead != null && totals[i] == lead
                val last50 = !out[i] && totals[i] >= limit - 50
                Column(Modifier.weight(1f).semantics(mergeDescendants = true) { contentDescription = a11y(i) }, horizontalAlignment = Alignment.CenterHorizontally) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                        SeatShape(seatIndex(i), 11.dp)
                        Text(if (i == 0) meLabel else names[i], Modifier.padding(start = 3.dp).weight(1f, fill = false), fontFamily = family, fontWeight = FontWeight.Bold,
                            fontSize = 10.sp, color = if (i == 0) Y.cream else Y.cream.copy(alpha = .85f), maxLines = 1, overflow = TextOverflow.Ellipsis)
                        if (isLead) Canvas(Modifier.padding(start = 2.dp).size(11.dp)) { star(Offset(size.width / 2f, size.height / 2f), size.width / 2f, Y.amber) }
                    }
                    Box(Modifier.padding(top = 2.dp).fillMaxWidth().clip(RoundedCornerShape(6.dp))
                        .border(if (isLead) 2.dp else 1.dp, if (isLead) Y.amber else Color.Transparent, RoundedCornerShape(6.dp))) {
                        NumberWheels(v, Modifier.fillMaxWidth().height(windowH), wheels = 3, numeralSp = numeral.sp, family = family,
                            paper = if (out[i]) Color(0xFFC9C3B2) else Y.paper, hatched = last50, blurred = false)
                    }
                    LimitLine(totals[i], limit, if (out[i]) Color(0xFF8C8A80) else Y.seat[seatIndex(i) % Y.seat.size], Modifier.padding(top = 3.dp).fillMaxWidth().height(4.dp))
                    val ch = changes.getOrNull(i)
                    if (ch != null) Text(ch, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 11.sp, color = if (ch.startsWith("+")) Y.amber else Y.cream, maxLines = 1)
                }
            }
        }
    }
}
