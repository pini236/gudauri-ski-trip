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

/** The size of one window: [wheels] numerals side by side, tight, with a small paper margin; [heights] numerals high. */
class WheelMetrics(val width: Dp, val height: Dp)

/** What a window measures at a numeral size given in dp (the numerals do not grow with the system text size: the band is already full). */
@Composable
fun wheelMetrics(numeral: Dp, family: FontFamily, wheels: Int = 3, heights: Float = 1.12f): WheelMetrics {
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    return remember(numeral, family, wheels, heights, density) {
        val style = TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = with(density) { numeral.toSp() }, fontFeatureSettings = "tnum")
        val l = measurer.measure("0", style)
        with(density) {
            val digit = l.size.width.toDp() * 0.98f
            WheelMetrics(digit * wheels + numeral * 0.24f, l.size.height.toDp() * 0.86f * heights)
        }
    }
}

/**
 * One paper window on a drum of [wheels] wheels (design/games-yaniv/score/README.md, decision 104): the numerals sit tight as one
 * number (`047`, the leading zero pale), each wheel turning on its cylinder ([Wheels] holds the geometry and has a unit test), with a
 * warm paper shade at the top and bottom so it reads as wheels, not glass. It only DISPLAYS [value] (the engine's score), read while
 * drawing, so a turning drum redraws without recomposing the screen.
 * Marks, none by colour alone: [lead] (an amber frame; the star is drawn by the caller on the corner), [hatched] (the last 50 points: ink
 * hatching top and bottom), [out] (grey paper), [red] (a caught caller while the thirty is added), [ochre] (an exact landing).
 */
@Composable
fun WheelWindow(
    value: () -> Float, numeral: Dp, family: FontFamily, modifier: Modifier = Modifier, wheels: Int = 3, heights: Float = 1.12f,
    lead: Boolean = false, hatched: Boolean = false, out: Boolean = false, red: Boolean = false, ochre: Boolean = false, blurred: Boolean = false,
) {
    val m = wheelMetrics(numeral, family, wheels, heights)
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    val style = remember(numeral, family, density) { TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = with(density) { numeral.toSp() }, fontFeatureSettings = "tnum") }
    // the ten numerals measured once per size: nothing is measured while the drum turns
    val glyphs = remember(style) { List(10) { measurer.measure(it.toString(), style) } }
    val ink = if (ochre) Y.joker else Y.ink
    val paper = if (out) Color(0xFFC9C3B2) else Y.paper
    Canvas(modifier.size(m.width, m.height)) {
        val w = size.width; val h = size.height
        val r = CornerRadius(h * .17f)
        // a short shadow on the cloth, then the paper
        drawRoundRect(Y.night.copy(alpha = .45f), Offset(0f, 2.dp.toPx()), size, r)
        drawRoundRect(paper, cornerRadius = r)
        val clip = Path().apply { addRoundRect(androidx.compose.ui.geometry.RoundRect(0f, 0f, w, h, r)) }
        clipPath(clip) {
            val padX = (w - glyphs[0].size.width * 0.98f * wheels) / 2f
            val slotW = (w - 2 * padX) / wheels
            val numH = h / heights                                 // the height of one numeral's slot
            val v = value()
            val pos = Wheels.positions(v, wheels)
            // the drum's wheels: a hairline between them, the paper a touch darker at each wheel's sides
            for (k in 1 until wheels) { val x = padX + k * slotW; drawLine(Y.ink.copy(alpha = .07f), Offset(x, 0f), Offset(x, h), 1.dp.toPx()) }
            for (k in 0 until wheels) {
                val col = wheels - 1 - k                           // the units wheel is the last column: numbers read left to right
                val x0 = padX + col * slotW
                val pale = Wheels.pale(v, k)
                if (blurred && k == 0) {                           // faster than 26 numerals a second: streaks, not numerals
                    for (i in 0 until 5) drawRect(ink.copy(alpha = .16f), Offset(x0 + slotW * .28f, h * (.12f + i * .17f)), Size(slotW * .44f, h * .05f))
                    continue
                }
                for (n in Wheels.numerals(pos[k])) {
                    val g = glyphs[n.digit]
                    val cx = x0 + slotW / 2f - g.size.width / 2f
                    val cy = h / 2f + n.dy * numH - g.size.height / 2f
                    val a = (if (pale) n.alpha * .2f else n.alpha).coerceIn(0f, 1f)
                    translate(cx, cy) {
                        scale(1f, n.sy.coerceAtLeast(.05f), pivot = Offset(g.size.width / 2f, g.size.height / 2f)) { drawText(g, color = ink.copy(alpha = a)) }
                    }
                }
            }
            // warm paper shade at the top and bottom of the drum (not metal, no glow)
            val shade = Color(0xFF5A4A2E)
            drawRect(Brush.verticalGradient(0f to shade.copy(alpha = .34f), .26f to Color.Transparent, .74f to Color.Transparent, 1f to shade.copy(alpha = .38f)), size = size)
            if (hatched) {                                         // the last 50 points: ink hatching in bands at the top and bottom
                val band = h * .12f; val step = 4.5.dp.toPx(); var x = -band
                while (x < w + band) {
                    drawLine(Y.ink.copy(alpha = .78f), Offset(x, band), Offset(x + band, 0f), 1.6.dp.toPx())
                    drawLine(Y.ink.copy(alpha = .78f), Offset(x, h), Offset(x + band, h - band), 1.6.dp.toPx())
                    x += step
                }
            }
        }
        // the frame: an ink hairline, or the mark's frame drawn on the paper's edge
        when {
            red -> drawRoundRect(Y.red, cornerRadius = r, style = Stroke(2.5.dp.toPx()))
            lead -> drawRoundRect(Y.amber, Offset(1.25.dp.toPx(), 1.25.dp.toPx()), Size(w - 2.5.dp.toPx(), h - 2.5.dp.toPx()), r, style = Stroke(2.5.dp.toPx()))
            else -> drawRoundRect(Y.ink.copy(alpha = .45f), cornerRadius = r, style = Stroke(1.dp.toPx()))
        }
    }
}
