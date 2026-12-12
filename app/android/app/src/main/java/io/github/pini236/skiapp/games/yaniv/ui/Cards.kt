package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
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


/** An eight-point star (the joker; the leader of the score). */
internal fun DrawScope.star(center: Offset, r: Float, color: Color, inner: Float = .45f) {
    val p = Path()
    for (i in 0 until 16) {
        val rr = if (i % 2 == 0) r else r * inner; val a = -PI / 2 + i * PI / 8
        val x = center.x + (rr * cos(a)).toFloat(); val y = center.y + (rr * sin(a)).toFloat()
        if (i == 0) p.moveTo(x, y) else p.lineTo(x, y)
    }
    p.close(); drawPath(p, color)
}

/**
 * A card front as Pini approved it on the stills (8.12.2026, design/games-yaniv/faces/): drawn K, Q and J (two-way, in a panel
 * with a printed lattice), number cards with their pips, the ace in a ring, and a jester for the joker; the corner index is the
 * Rubik outline set in from the edge by [CardGeometry] (corners.html shows the measured margins). All paths come from
 * [CardArt], parsed once per glyph, suit and card and kept; nothing is built in the draw.
 */
@Composable
fun CardFace(code: String, width: Dp, family: FontFamily, modifier: Modifier = Modifier, lifted: Boolean = false, glow: Boolean = false, ring: Boolean = false) {
    val height = width * 1.47f
    val shape = RoundedCornerShape(width * .11f)
    Box(modifier.size(width, height).drawBehind {
        // a short shadow when it lies, a longer one when lifted
        val d = (if (lifted || glow) 5 else 2).dp.toPx()
        drawRoundRect(Y.night.copy(alpha = if (lifted || glow) .38f else .3f), Offset(0f, d), size, CornerRadius(width.toPx() * .11f))
    }.clip(shape).background(Y.paper).border(if (glow || ring) 3.dp else 1.dp, when { glow -> Y.amber; ring -> Y.cream; else -> Y.paper2 }, shape)) {
        Canvas(Modifier.fillMaxSize()) {
            val u = size.width / 100f
            withTransform({ scale(u, u, Offset.Zero) }) { drawFront(code) }
        }
    }
}

private val GOLD = Color(0xFFE8B54A)
private val GOLD2 = Color(0xFFB8770B)
private val SKIN = Color(0xFFF7E0C6)
private val JRED = Color(0xFFE2472F)
private val JBLUE = Color(0xFF2456C9)
private val TINT2 = Color(0xFFF4A890)
private fun mix(a: Color, b: Color, t: Float) = Color(a.red + (b.red - a.red) * t, a.green + (b.green - a.green) * t, a.blue + (b.blue - a.blue) * t)

/** The colour of a role (CardArt.ROLES) on a card whose suit ink is [suit]. */
private fun role(i: Int, suit: Color): Color = when (i) {
    0 -> suit; 1 -> mix(Y.paper, suit, .22f); 2 -> mix(Y.paper, suit, .07f); 3 -> Y.ink; 4 -> Y.paper
    5 -> GOLD; 6 -> GOLD2; 7 -> SKIN; 8 -> JRED; 9 -> JBLUE; else -> TINT2
}
private fun role(name: String, suit: Color) = role(CardArt.ROLES.indexOf(name), suit)

/** The parsed paths, filled on first use and kept (draws only read them). */
private object FrontPaths {
    class Layer(val path: Path, val fill: Int, val stroke: Int, val style: Stroke?)
    private val glyphs = HashMap<String, Path>()
    private val suits = HashMap<Char, Path>()
    private val layers = HashMap<String, List<Layer>>()
    val lattice: Path by lazy { parse(CardArt.LATTICE) }
    val latticeStroke = Stroke(.45f)
    val ringStroke = Stroke(.8f)
    val dotted = Stroke(.4f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(1f, 1.6f)))
    val courtFrame = Stroke(1.3f)
    val jokerFrame = Stroke(1.2f)
    fun parse(d: String): Path = PathParser().parsePathString(d).toPath()
    fun glyph(k: String) = glyphs.getOrPut(k) { parse(CardArt.GLYPHS.getValue(k).d) }
    fun suit(s: Char) = suits.getOrPut(s) { parse(CardArt.SUITS.getValue(s)) }
    fun layers(code: String): List<Layer> = layers.getOrPut(code) {
        CardArt.LAYERS.getValue(code).split(';').map { l ->
            val p = l.split(',', limit = 4)
            val sw = p[2].toFloat()
            Layer(parse(p[3]), p[0].toInt(), p[1].toInt(), if (p[1].toInt() >= 0) Stroke(sw, cap = StrokeCap.Round, join = StrokeJoin.Round) else null)
        }
    }
}

private fun DrawScope.mark(m: CardGeometry.Mark, suit: Color) {
    val c = role(m.role, suit)
    if (m.glyph != null) withTransform({ translate(m.x, m.y); scale(m.k, m.k, Offset.Zero) }) { drawPath(FrontPaths.glyph(m.glyph), c) }
    else withTransform({ translate(m.x, m.y); scale(if (m.flip) -m.k else m.k, if (m.flip) -m.k else m.k, Offset.Zero); translate(-12f, -12f) }) { drawPath(FrontPaths.suit(m.suit), c) }
}

private fun DrawScope.layers(code: String, suit: Color) {
    for (l in FrontPaths.layers(code)) {
        if (l.fill >= 0) drawPath(l.path, role(l.fill, suit))
        if (l.style != null) drawPath(l.path, role(l.stroke, suit), style = l.style)
    }
}

/** One front on the 100 x 147 grid (the canvas is already scaled to it). */
private fun DrawScope.drawFront(code: String) {
    val joker = code[0] == 'X'
    // the jokers take a suit's ink for their figure: the red one the hearts', the other the diamonds'
    val suit = if (joker) (if (code[1] == '2') Y.diamond else Y.heart) else Y.suitColor(code)
    val center = Offset(CardGeometry.CX, CardGeometry.CY)
    val pTL = Offset(CardGeometry.PANEL_X, CardGeometry.PANEL_Y)
    val pSize = Size(CardGeometry.PANEL_W, CardGeometry.PANEL_H)
    val pR = CornerRadius(2f)
    val pRight = CardGeometry.PANEL_X + CardGeometry.PANEL_W
    val pBottom = CardGeometry.PANEL_Y + CardGeometry.PANEL_H
    if (joker) {
        drawRoundRect(mix(Y.paper, GOLD, .16f), pTL, pSize, pR)
        clipRect(CardGeometry.PANEL_X, CardGeometry.PANEL_Y, pRight, pBottom) { layers(code, suit) }
        drawRoundRect(GOLD2, pTL, pSize, pR, style = FrontPaths.jokerFrame)
    } else when (code[0]) {
        'J', 'Q', 'K' -> {
            drawRoundRect(role(2, suit), pTL, pSize, pR)
            clipRect(CardGeometry.PANEL_X, CardGeometry.PANEL_Y, pRight, pBottom) { drawPath(FrontPaths.lattice, suit.copy(alpha = .13f), style = FrontPaths.latticeStroke) }
            // the upper half, then the same turned over about the card's centre
            clipRect(CardGeometry.PANEL_X, CardGeometry.PANEL_Y, pRight, CardGeometry.CY) { layers(code, suit) }
            withTransform({ rotate(180f, center) }) { clipRect(CardGeometry.PANEL_X, CardGeometry.PANEL_Y, pRight, CardGeometry.CY) { layers(code, suit) } }
            drawRoundRect(suit, pTL, pSize, pR, style = FrontPaths.courtFrame)
        }
        'A' -> {
            drawCircle(suit, 25f, center, style = FrontPaths.ringStroke)
            drawCircle(suit, 22.6f, center, style = FrontPaths.dotted)
            for (m in CardGeometry.field(code)) mark(m, suit)
        }
        else -> for (m in CardGeometry.field(code)) mark(m, suit)
    }
    val corner = CardGeometry.corner(code)
    for (m in corner) mark(m, suit)
    withTransform({ rotate(180f, center) }) { for (m in corner) mark(m, suit) }
}

/**
 * A card back, as Pini approved it on the stills (8.12.2026, design/games-yaniv/cards-wheels/board.html, "excellent: keep it"):
 * a paper border, a red field, a cream frame, a fine cream lattice, four cream-ringed studs in the corners and an oval medallion
 * with an eight-point star. Drawn on a 100 x 147 grid.
 */
@Composable
fun CardBack(width: Dp, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(width * .11f)
    Box(modifier.size(width, width * 1.47f).clip(shape).background(Y.paper).border(1.dp, Y.paper2, shape)) {
        Canvas(Modifier.fillMaxSize()) {
            val u = size.width / 100f
            fun o(x: Float, y: Float) = Offset(x * u, y * u)
            fun sz(w: Float, h: Float) = Size(w * u, h * u)
            val hair = (.8f * u).coerceAtLeast(.6f)
            drawRoundRect(Y.red, o(5f, 5f), sz(90f, 137f), CornerRadius(7f * u))
            drawRoundRect(Y.cream, o(9f, 9f), sz(82f, 129f), CornerRadius(4f * u), style = Stroke((1.1f * u).coerceAtLeast(.8f)))
            val field = Path().apply { addRoundRect(androidx.compose.ui.geometry.RoundRect(11.5f * u, 11.5f * u, 88.5f * u, 135.5f * u, CornerRadius(2.5f * u))) }
            clipPath(field) {
                var x = -140f
                while (x <= 240f) {
                    drawLine(Y.cream.copy(alpha = .42f), o(x, 0f), o(x + 147f, 147f), hair)
                    drawLine(Y.cream.copy(alpha = .42f), o(x, 147f), o(x + 147f, 0f), hair)
                    x += 7f
                }
            }
            drawRoundRect(Y.cream, o(11.5f, 11.5f), sz(77f, 124f), CornerRadius(2.5f * u), style = Stroke((.6f * u).coerceAtLeast(.5f)))
            for ((cx, cy) in listOf(18f to 18f, 82f to 18f, 18f to 129f, 82f to 129f)) {
                drawCircle(Y.red, 4.2f * u, o(cx, cy)); drawCircle(Y.cream, 4.2f * u, o(cx, cy), style = Stroke(hair))
                drawCircle(Y.cream, 1.4f * u, o(cx, cy))
            }
            drawOval(Y.red, o(28f, 46.5f), sz(44f, 54f))
            drawOval(Y.cream, o(28f, 46.5f), sz(44f, 54f), style = Stroke((1.1f * u).coerceAtLeast(.8f)))
            drawOval(Y.cream, o(31.5f, 50f), sz(37f, 47f), style = Stroke((.6f * u).coerceAtLeast(.5f)))
            star(o(50f, 73.5f), 15f * u, Y.cream, inner = .55f)
            drawCircle(Y.red, 4f * u, o(50f, 73.5f))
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
