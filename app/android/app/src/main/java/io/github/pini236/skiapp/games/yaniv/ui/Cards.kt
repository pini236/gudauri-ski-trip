package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.AbsoluteAlignment
import androidx.compose.foundation.layout.absolutePadding
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.games.yaniv.Yaniv
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** The four shapes of the suits, drawn (never by colour alone): spade, heart, diamond, club. */
internal fun DrawScope.suitShape(suit: Char, center: Offset, r: Float, color: Color) {
    val p = Path()
    when (suit) {
        'H' -> {
            p.moveTo(center.x, center.y + r)
            p.cubicTo(center.x - r * 1.5f, center.y - r * .1f, center.x - r * .8f, center.y - r * 1.2f, center.x, center.y - r * .45f)
            p.cubicTo(center.x + r * .8f, center.y - r * 1.2f, center.x + r * 1.5f, center.y - r * .1f, center.x, center.y + r)
        }
        'D' -> {
            p.moveTo(center.x, center.y - r * 1.05f); p.lineTo(center.x + r * .8f, center.y); p.lineTo(center.x, center.y + r * 1.05f); p.lineTo(center.x - r * .8f, center.y)
        }
        'S' -> {
            p.moveTo(center.x, center.y - r)
            p.cubicTo(center.x + r * 1.6f, center.y + r * .2f, center.x + r * .9f, center.y + r * 1.0f, center.x, center.y + r * .35f)
            p.cubicTo(center.x - r * .9f, center.y + r * 1.0f, center.x - r * 1.6f, center.y + r * .2f, center.x, center.y - r)
            p.moveTo(center.x - r * .2f, center.y + r * .5f); p.lineTo(center.x - r * .35f, center.y + r * 1.15f); p.lineTo(center.x + r * .35f, center.y + r * 1.15f); p.lineTo(center.x + r * .2f, center.y + r * .5f)
        }
        else -> { // club: three circles and a stem
            drawCircle(color, r * .52f, Offset(center.x, center.y - r * .5f)); drawCircle(color, r * .52f, Offset(center.x - r * .55f, center.y + r * .3f))
            drawCircle(color, r * .52f, Offset(center.x + r * .55f, center.y + r * .3f))
            p.moveTo(center.x - r * .2f, center.y + r * .3f); p.lineTo(center.x - r * .38f, center.y + r * 1.1f); p.lineTo(center.x + r * .38f, center.y + r * 1.1f); p.lineTo(center.x + r * .2f, center.y + r * .3f)
        }
    }
    p.close()
    drawPath(p, color)
}

private fun rankLabel(code: String): String = when (code[0]) { 'T' -> "10"; else -> code[0].toString() }

/** An eight-point star (the joker; the leader of the score). */
internal fun DrawScope.star(center: Offset, r: Float, color: Color) {
    val p = Path()
    for (i in 0 until 16) {
        val rr = if (i % 2 == 0) r else r * .45f; val a = -PI / 2 + i * PI / 8
        val x = center.x + (rr * cos(a)).toFloat(); val y = center.y + (rr * sin(a)).toFloat()
        if (i == 0) p.moveTo(x, y) else p.lineTo(x, y)
    }
    p.close(); drawPath(p, color)
}

/**
 * One card face on warm paper (design/games-yaniv/DESIGN-LANGUAGE.md, "The cards"): a hairline frame inside the edge; the numeral and a
 * small suit in the top start corner. Number cards: one large suit at the bottom end; the ace: one large suit in the middle. Court cards:
 * the lower part is a field of the suit's ink with the suit in paper colour and a paper line inside it, the letter stays in the corner
 * with one, two or three small diamonds beside it (J, Q, K). The joker: an ochre eight-point star and a small `0`.
 */
@Composable
fun CardFace(code: String, width: Dp, family: FontFamily, modifier: Modifier = Modifier, lifted: Boolean = false, glow: Boolean = false, ring: Boolean = false) {
    val height = width * 1.47f
    val shape = RoundedCornerShape(width * .12f)
    val col = Y.suitColor(code)
    val court = if (Yaniv.isJoker(code)) 0 else when (code[0]) { 'J' -> 1; 'Q' -> 2; 'K' -> 3; else -> 0 }
    Box(modifier.size(width, height).drawBehind {
        // a short shadow when it lies, a longer one when lifted
        val d = (if (lifted || glow) 5 else 2).dp.toPx()
        drawRoundRect(Y.night.copy(alpha = if (lifted || glow) .38f else .3f), Offset(0f, d), size, CornerRadius(width.toPx() * .12f))
    }.clip(shape).background(Y.paper).border(if (glow || ring) 3.dp else 1.dp, when { glow -> Y.amber; ring -> Y.cream; else -> Y.paper2 }, shape)) {
        Canvas(Modifier.fillMaxSize()) {
            val w = size.width; val h = size.height
            val inset = w * .045f
            drawRoundRect(Y.ink.copy(alpha = .14f), Offset(inset, inset), Size(w - 2 * inset, h - 2 * inset), CornerRadius(w * .08f), style = Stroke(.8.dp.toPx()))
        }
        if (Yaniv.isJoker(code)) {
            Canvas(Modifier.fillMaxSize()) { star(Offset(size.width / 2f, size.height * .42f), size.width * .32f, Y.joker) }
            Text("0", Modifier.align(Alignment.BottomCenter).padding(bottom = height * .08f), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = (width.value * .4f).sp, color = Y.joker)
        } else {
            Text(rankLabel(code), Modifier.align(AbsoluteAlignment.TopLeft).absolutePadding(left = width * .1f, top = height * .03f), fontFamily = family, fontWeight = FontWeight.ExtraBold,
                fontSize = (width.value * (if (code[0] == 'T') .32f else .4f)).sp, color = col)
            Canvas(Modifier.fillMaxSize()) {
                val s = code[1]; val w = size.width; val h = size.height
                if (court > 0) {
                    // the letter's diamonds, beside it on the same line
                    for (i in 0 until court) {
                        val cx = w * (.5f + i * .13f); val cy = h * .14f; val dw = w * .045f; val dh = w * .065f
                        drawPath(Path().apply { moveTo(cx, cy - dh); lineTo(cx + dw, cy); lineTo(cx, cy + dh); lineTo(cx - dw, cy); close() }, col)
                    }
                    // the field of the suit's ink, a paper line inside it, the suit in paper colour
                    val l = w * .08f; val t = h * .38f; val fw = w - 2 * l; val fh = h * .92f - t
                    drawRoundRect(col, Offset(l, t), Size(fw, fh), CornerRadius(w * .07f))
                    val li = w * .05f
                    drawRoundRect(Y.paper.copy(alpha = .85f), Offset(l + li, t + li), Size(fw - 2 * li, fh - 2 * li), CornerRadius(w * .04f), style = Stroke(1.dp.toPx()))
                    suitShape(s, Offset(w / 2f, t + fh / 2f), w * .16f, Y.paper)
                } else {
                    suitShape(s, Offset(w * .22f, h * .42f), w * .09f, col)
                    if (code[0] == 'A') suitShape(s, Offset(w * .5f, h * .62f), w * .22f, col)
                    else suitShape(s, Offset(w * .64f, h * .73f), w * .21f, col)
                }
            }
        }
    }
}

/** A card back: red, a cream frame inside the edge, a cream printed lattice and an eight-point rosette in the middle. */
@Composable
fun CardBack(width: Dp, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(width * .12f)
    Box(modifier.size(width, width * 1.47f).clip(shape).background(Y.red).border(1.dp, Y.cream.copy(alpha = .9f), shape)) {
        Canvas(Modifier.fillMaxSize()) {
            val w = size.width; val h = size.height; val m = w * .1f
            drawRoundRect(Y.cream.copy(alpha = .85f), Offset(m, m), Size(w - 2 * m, h - 2 * m), CornerRadius(w * .05f), style = Stroke((w * .028f).coerceAtLeast(1f)))
            clipRect(m, m, w - m, h - m) {
                val step = (w - 2 * m) / 4f; var x = m - h
                while (x <= w + h) {
                    drawLine(Y.cream.copy(alpha = .3f), Offset(x, m), Offset(x + h, m + h), (w * .014f).coerceAtLeast(.8f))
                    drawLine(Y.cream.copy(alpha = .3f), Offset(x, m + h), Offset(x + h, m), (w * .014f).coerceAtLeast(.8f))
                    x += step
                }
            }
            val c = Offset(w / 2f, h / 2f)
            drawCircle(Y.red, w * .2f, c)
            star(c, w * .17f, Y.cream)
            drawCircle(Y.red, w * .04f, c)
        }
    }
}

/** A seat's shape: circle, triangle, square, diamond, pentagon, hexagon, in the seat's colour. */
@Composable
fun SeatShape(index: Int, size: Dp, modifier: Modifier = Modifier) {
    val c = Y.seat[index % Y.seat.size]
    Canvas(modifier.size(size)) {
        val r = this.size.minDimension / 2f; val ctr = Offset(this.size.width / 2f, this.size.height / 2f)
        val sides = when (index % 6) { 0 -> 0; 1 -> 3; 2 -> 4; 3 -> 4; 4 -> 5; else -> 6 }
        if (sides == 0) drawCircle(c, r * .9f, ctr)
        else {
            val p = Path(); val rot = if (index % 6 == 2) PI / 4 else -PI / 2
            for (i in 0 until sides) { val a = rot + i * 2 * PI / sides; val x = ctr.x + (r * cos(a)).toFloat(); val y = ctr.y + (r * sin(a)).toFloat(); if (i == 0) p.moveTo(x, y) else p.lineTo(x, y) }
            p.close(); drawPath(p, c)
        }
    }
}
