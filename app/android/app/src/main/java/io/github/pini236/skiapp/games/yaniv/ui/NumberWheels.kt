package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.github.pini236.skiapp.games.yaniv.Wheels

/** The size of one window: [wheels] wheel cells side by side in an ink body, each a paper cylinder [heights] numerals high. */
class WheelMetrics(val width: Dp, val height: Dp, val cell: Dp, val gap: Dp, val padX: Dp, val padY: Dp)

/** The width of a window in numerals for [wheels] wheels (Rubik's tabular digit is about 0.6 of the size): callers size a band with it. */
fun wheelWidthRatio(wheels: Int): Float = 0.72f * wheels + 0.29f

/** What a window measures at a numeral size given in dp (the numerals do not grow with the system text size: the band is already full). */
@Composable
fun wheelMetrics(numeral: Dp, family: FontFamily, wheels: Int = 2, heights: Float = 1.12f): WheelMetrics {
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    return remember(numeral, family, wheels, heights, density) {
        val style = TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = with(density) { numeral.toSp() }, fontFeatureSettings = "tnum")
        val l = measurer.measure("0", style)
        with(density) {
            val cell = l.size.width.toDp() + numeral * 0.12f
            val gap = numeral * 0.05f; val padX = numeral * 0.12f; val padY = numeral * 0.15f
            WheelMetrics(cell * wheels + gap * (wheels - 1) + padX * 2, numeral * heights + padY * 2, cell, gap, padX, padY)
        }
    }
}

/**
 * One counter window (approved by Pini on the stills, 8.12.2026, design/games-yaniv/cards-wheels/board.html): an ink body holding
 * one paper wheel per digit, each a cylinder (darker at its top and bottom, bright at the middle) with the neighbouring numerals
 * peeking squeezed above and below ([Wheels] holds the geometry and has a unit test). No leading zeros: `47` is two wheels, the
 * window grows a wheel past 99 (the caller passes [wheels] = [Wheels.count] of the engine's total; a wheel not yet reached is blank).
 * It only DISPLAYS [value] (the engine's score), read while drawing, so a turning drum redraws without recomposing the screen.
 * Marks, none by colour alone: [lead] (an amber frame; the star is drawn by the caller on the corner), [danger] (the last 50 points:
 * the body and the numerals red), [out] (grey paper), [red] (a caught caller while the thirty is added: a red body), [ochre] (an
 * exact landing).
 */
@Composable
fun WheelWindow(
    value: () -> Float, numeral: Dp, family: FontFamily, modifier: Modifier = Modifier, wheels: Int = 2, heights: Float = 1.12f,
    lead: Boolean = false, danger: Boolean = false, out: Boolean = false, red: Boolean = false, ochre: Boolean = false, blurred: Boolean = false,
) {
    val m = wheelMetrics(numeral, family, wheels, heights)
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    val style = remember(numeral, family, density) { TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = with(density) { numeral.toSp() }, fontFeatureSettings = "tnum") }
    // the ten numerals measured once per size: nothing is measured while the drum turns
    val glyphs = remember(style) { List(10) { measurer.measure(it.toString(), style) } }
    val hot = (danger || red) && !out
    val ink = when { ochre -> Y.joker; hot -> Y.red; else -> Y.ink }
    val body = when { out -> Color(0xFF5B5A60); hot -> Y.red; else -> Y.ink }
    val paper = if (out) Color(0xFFC9C3B2) else Y.paper
    val rim = Color(0xFF8C7A55)
    Canvas(modifier.size(m.width, m.height)) {
        val w = size.width; val h = size.height
        val r = CornerRadius(h * .16f)
        // a short shadow on the cloth, then the body
        drawRoundRect(Y.night.copy(alpha = .45f), Offset(0f, 2.dp.toPx()), size, r)
        drawRoundRect(body, cornerRadius = r)
        val cellW = m.cell.toPx(); val gap = m.gap.toPx(); val padX = m.padX.toPx(); val padY = m.padY.toPx()
        val cellH = h - 2 * padY
        val numH = cellH / heights                                 // the height of one numeral's slot
        val v = value()
        val pos = Wheels.positions(v, wheels)
        val cyl = Brush.verticalGradient(0f to rim, .22f to paper, .5f to (if (out) paper else Color(0xFFFFFDF6)), .78f to paper, 1f to rim, startY = padY, endY = padY + cellH)
        for (k in 0 until wheels) {
            val col = wheels - 1 - k                               // the units wheel is the last column: numbers read left to right
            val x0 = padX + col * (cellW + gap)
            val cellR = CornerRadius(cellW * .12f)
            drawRoundRect(cyl, Offset(x0, padY), Size(cellW, cellH), cellR)
            val clip = Path().apply { addRoundRect(androidx.compose.ui.geometry.RoundRect(x0, padY, x0 + cellW, padY + cellH, cellR)) }
            clipPath(clip) {
                if (blurred && k == 0) {                           // faster than 26 numerals a second: streaks, not numerals
                    for (i in 0 until 5) drawRect(ink.copy(alpha = .16f), Offset(x0 + cellW * .28f, padY + cellH * (.12f + i * .17f)), Size(cellW * .44f, cellH * .05f))
                } else for (n in Wheels.numerals(pos[k])) {
                    if (!Wheels.shown(k, n.index)) continue
                    val g = glyphs[n.digit]
                    val cx = x0 + cellW / 2f - g.size.width / 2f
                    val cy = h / 2f + n.dy * numH - g.size.height / 2f
                    // the neighbours peek faintly; the numeral at the window is full ink
                    val a = (n.alpha * (.55f + .45f * ((n.sy - .66f) / .34f).coerceIn(0f, 1f))).coerceIn(0f, 1f)
                    translate(cx, cy) {
                        scale(1f, n.sy.coerceAtLeast(.05f), pivot = Offset(g.size.width / 2f, g.size.height / 2f)) { drawText(g, color = ink.copy(alpha = a)) }
                    }
                }
            }
        }
        // the frame: the leader's amber ring, or a hairline of light on the body's edge
        if (lead) drawRoundRect(Y.amber, Offset(1.25.dp.toPx(), 1.25.dp.toPx()), Size(w - 2.5.dp.toPx(), h - 2.5.dp.toPx()), r, style = Stroke(2.5.dp.toPx()))
        else drawRoundRect(Color.White.copy(alpha = .12f), cornerRadius = r, style = Stroke(1.dp.toPx()))
    }
}
