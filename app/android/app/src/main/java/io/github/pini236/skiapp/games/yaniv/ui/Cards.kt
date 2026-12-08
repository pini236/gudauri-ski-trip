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
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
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

/** One card face on warm paper: the numeral and a small suit at the top start, one large suit at the end. */
@Composable
fun CardFace(code: String, width: Dp, family: FontFamily, modifier: Modifier = Modifier, lifted: Boolean = false, glow: Boolean = false, ring: Boolean = false) {
    val height = width * 1.47f
    val shape = RoundedCornerShape(width * .12f)
    val col = Y.suitColor(code)
    val frame = when { glow -> Y.amber; ring -> Y.cream; else -> Y.paper2 }
    Box(modifier.size(width, height).clip(shape).background(Y.paper).border(if (glow || ring) 3.dp else 1.dp, frame, shape)) {
        if (Yaniv.isJoker(code)) {
            Canvas(Modifier.fillMaxSize()) { star(Offset(size.width / 2f, size.height * .42f), size.width * .32f, Y.joker) }
            Text("0", Modifier.align(Alignment.BottomCenter).padding(bottom = height * .08f), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = (width.value * .4f).sp, color = Y.joker)
        } else {
            Text(rankLabel(code), Modifier.align(Alignment.TopStart).padding(start = width * .1f, top = height * .03f), fontFamily = family, fontWeight = FontWeight.ExtraBold,
                fontSize = (width.value * (if (code[0] == 'T') .32f else .4f)).sp, color = col)
            Canvas(Modifier.fillMaxSize()) {
                val s = code[1]
                suitShape(s, Offset(size.width * .22f, size.height * .42f), size.width * .09f, col)
                suitShape(s, Offset(size.width * .62f, size.height * .72f), size.width * .22f, col)
            }
            // the court cards add a filled lower half and one to three diamonds (never colour alone)
            val court = when (code[0]) { 'J' -> 1; 'Q' -> 2; 'K' -> 3; else -> 0 }
            if (court > 0) Canvas(Modifier.fillMaxSize()) {
                drawRect(col.copy(alpha = .12f), Offset(0f, size.height * .55f), androidx.compose.ui.geometry.Size(size.width, size.height * .45f))
                for (i in 0 until court) drawPath(Path().apply { val cx = size.width * (.5f + (i - (court - 1) / 2f) * .16f); val cy = size.height * .2f
                    moveTo(cx, cy - size.width * .06f); lineTo(cx + size.width * .045f, cy); lineTo(cx, cy + size.width * .06f); lineTo(cx - size.width * .045f, cy); close() }, col)
            }
        }
    }
}

/** A card back: red with a cream printed lattice. */
@Composable
fun CardBack(width: Dp, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(width * .12f)
    Box(modifier.size(width, width * 1.47f).clip(shape).background(Y.red).border(1.dp, Y.redDeep, shape)) {
        Canvas(Modifier.fillMaxSize().padding(width * .09f)) {
            val step = size.width / 3f
            drawRect(Y.cream.copy(alpha = .55f), style = Stroke(1.5f))
            var x = 0f
            while (x <= size.width) { drawLine(Y.cream.copy(alpha = .35f), Offset(x, 0f), Offset(x - size.height * .4f, size.height), 1.2f); drawLine(Y.cream.copy(alpha = .35f), Offset(x, 0f), Offset(x + size.height * .4f, size.height), 1.2f); x += step }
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
