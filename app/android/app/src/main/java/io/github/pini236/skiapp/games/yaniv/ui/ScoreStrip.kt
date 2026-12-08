package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.TextUnit
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.games.yaniv.Wheels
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


/**
 * The way to the limit under a window: a thin track, filled in the seat's colour from the start side, its last 50 points hatched at
 * the end side; a seat that is out is grey.
 */
@Composable
internal fun LimitLine(total: Int, limit: Int, color: Color, modifier: Modifier) {
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    Canvas(modifier) {
        val w = size.width; val h = size.height
        fun x(v: Float) = if (rtl) w - v else v
        val r = CornerRadius(h / 2f)
        drawRoundRect(Y.cream.copy(alpha = .16f), cornerRadius = r)
        val hatchFrom = w * ((limit - 50f) / limit).coerceIn(0f, 1f)
        var hx = hatchFrom
        while (hx < w) { drawLine(Y.cream.copy(alpha = .55f), Offset(x(hx), h), Offset(x(hx + h * 1.1f), 0f), 1.dp.toPx()); hx += h * 1.5f }
        val f = (total.toFloat() / limit).coerceIn(0f, 1f)
        if (f > 0f) { val fw = (w * f).coerceAtLeast(h); drawRoundRect(color, Offset(if (rtl) w - fw else 0f, 0f), Size(fw, h), r) }
        else drawCircle(color, h * .75f, Offset(x(h * .75f), h / 2f))
    }
}

/** The seat's name over its window: my own as a cream label (`אני`), the others in cream; the shape always beside it, at the start. */
@Composable
private fun SeatHead(seat: Int, name: String, family: FontFamily, me: Boolean, fontSize: TextUnit, shape: Dp, modifier: Modifier = Modifier) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        SeatShape(seat, shape)
        if (me) Text(name, Modifier.clip(RoundedCornerShape(6.dp)).background(Y.cream).padding(horizontal = 6.dp, vertical = 1.dp), fontFamily = family, fontWeight = FontWeight.ExtraBold,
            fontSize = fontSize, color = Y.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
        else Text(name, Modifier.weight(1f, fill = false), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = fontSize, color = Y.cream.copy(alpha = .92f), maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** The leader's eight-point star, on the window's top end corner. */
@Composable
private fun LeadStar(size: Dp, modifier: Modifier = Modifier) {
    Canvas(modifier.size(size)) { star(Offset(this.size.width / 2f, this.size.height / 2f), this.size.width / 2f, Y.amber) }
}

/** What changed this round, under a window: `+21` in cream, `0` and an exact landing (`○ −68`) in amber, a caught caller in red. */
@Composable
private fun ChangeText(ch: String, family: FontFamily, fontSize: TextUnit, caught: Boolean) {
    val col = when { caught -> Y.red; ch.startsWith("0") || ch.contains('○') -> Y.amber; else -> Y.cream }
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Text(ch, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = fontSize, color = col, maxLines = 1)
    }
}

/**
 * The strip (in play, the top band): one window per seat in seat order, me first at the start side; over each window the seat's
 * shape and name, under it the line of the way to the limit (for 7 seconds after a deal, what changed instead). The leader has the
 * star on the window's corner and an amber frame, only once someone has points; the last 50 points are hatched; a seat that is out is
 * grey with the word `בחוץ`. [endSlot] (the pause control) closes the band at the end side.
 */
@Composable
fun ScoreStrip(
    bank: WheelBank, names: List<String>, totals: List<Int>, out: List<Boolean>, limit: Int, family: FontFamily,
    changes: List<String?> = emptyList(), caught: Int? = null, counting: Int? = null, endSlot: @Composable () -> Unit = {}, a11y: (Int) -> String,
) {
    val n = names.size
    val lead = Wheels.leaders(totals, out)
    val outWord = stringResource(R.string.yaniv_u_out)
    BoxWithConstraints(Modifier.fillMaxWidth().padding(horizontal = 10.dp)) {
        val gap = 4.dp
        val per = (maxWidth - 56.dp - gap * (n - 1)) / n
        val design = when (n) { 2, 3 -> 34.dp; 4 -> 32.dp; 5 -> 29.dp; else -> 24.dp }
        val numeral = minOf(design, per / 2.06f)
        val nameSp = if (n >= 5) 11.sp else 12.sp
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(gap), verticalAlignment = Alignment.Bottom) {
                for (i in 0 until n) {
                    val isLead = i in lead
                    val ch = changes.getOrNull(i)
                    Column(Modifier.weight(1f).clearAndSetSemantics { contentDescription = a11y(i) }, horizontalAlignment = Alignment.CenterHorizontally) {
                        SeatHead(i, names[i], family, i == 0, nameSp, 10.dp, Modifier.height(20.dp))
                        Box(Modifier.padding(top = 3.dp)) {
                            WheelWindow({ bank.anims[i].value }, numeral, family, lead = isLead, hatched = !out[i] && totals[i] >= limit - 50, out = out[i], red = counting == i && caught == i)
                            if (isLead) LeadStar(15.dp, Modifier.align(Alignment.TopEnd).offset(x = 6.dp, y = (-7).dp))
                        }
                        Box(Modifier.padding(top = 4.dp).fillMaxWidth().height(14.dp), contentAlignment = Alignment.Center) {
                            when {
                                ch != null -> ChangeText(ch, family, 11.sp, caught == i)
                                out[i] -> Text(outWord, fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 10.sp, color = Y.cream.copy(alpha = .7f), maxLines = 1)
                                else -> LimitLine(totals[i], limit, Y.seat[i % Y.seat.size], Modifier.fillMaxWidth(.86f).height(4.dp))
                            }
                        }
                    }
                }
            }
            Box(Modifier.padding(start = 8.dp)) { endSlot() }
        }
    }
}

/**
 * The full view (the round table sheet, the end of the game): the same windows, larger, in a grid of two or three columns; at each
 * head the seat's shape and name and its place (the leader's star in place of 1); under each window the line and the round's change.
 */
@Composable
fun FullView(totals: List<Int>, names: List<String>, out: List<Boolean>, limit: Int, family: FontFamily, changes: List<String?> = emptyList(), caught: Int? = null) {
    val n = names.size
    val lead = Wheels.leaders(totals, out)
    val places = Wheels.places(totals, out)
    val cols = when (n) { 1, 2 -> n; 4 -> 2; else -> 3 }
    val outWord = stringResource(R.string.yaniv_u_out)
    val placeA11y = stringResource(R.string.yaniv_u_place)
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        val gap = 10.dp
        val cellW = (maxWidth - gap * (cols - 1)) / cols
        val numeral = minOf(if (n <= 2) 70.dp else 47.dp, (cellW - 22.dp) / 2.06f)
        Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(gap)) {
            for (rowSeats in (0 until n).chunked(cols)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(gap, Alignment.CenterHorizontally)) {
                    for (i in rowSeats) {
                        val isLead = i in lead
                        val shape = RoundedCornerShape(18.dp)
                        Column(Modifier.width(cellW).clip(shape).background(if (isLead) Y.amber.copy(alpha = .06f) else Y.night.copy(alpha = .35f))
                            .border(if (isLead) 1.5.dp else 1.dp, if (isLead) Y.amber.copy(alpha = .85f) else Y.cream.copy(alpha = .22f), shape)
                            .clearAndSetSemantics { contentDescription = "${names[i]}, ${totals[i]}, $placeA11y ${places[i]}" + (changes.getOrNull(i)?.let { ", $it" } ?: "") }
                            .padding(10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                            Row(Modifier.fillMaxWidth().height(24.dp), verticalAlignment = Alignment.CenterVertically) {
                                SeatHead(i, names[i], family, i == 0, 14.sp, 15.dp, Modifier.weight(1f))
                                if (isLead) LeadStar(20.dp)
                                else Box(Modifier.size(22.dp).border(1.5.dp, Y.cream.copy(alpha = .8f), CircleShape), contentAlignment = Alignment.Center) {
                                    Text("${places[i]}", fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 11.sp, color = Y.cream)
                                }
                            }
                            WheelWindow({ totals[i].toFloat() }, numeral, family, Modifier.padding(top = 8.dp), heights = 1.56f, lead = isLead,
                                hatched = !out[i] && totals[i] >= limit - 50, out = out[i], ochre = changes.getOrNull(i)?.contains('○') == true)
                            Row(Modifier.fillMaxWidth().padding(top = 8.dp).height(18.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                if (out[i]) Text(outWord, Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Y.cream.copy(alpha = .75f))
                                else LimitLine(totals[i], limit, Y.seat[i % Y.seat.size], Modifier.weight(1f).height(5.dp))
                                changes.getOrNull(i)?.let { ChangeText(it, family, 15.sp, caught == i) }
                            }
                        }
                    }
                }
            }
        }
    }
}
