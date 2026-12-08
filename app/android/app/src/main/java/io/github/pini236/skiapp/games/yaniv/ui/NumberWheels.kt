package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.games.yaniv.Wheels

/** The drum's geometry is in [Wheels] (games/yaniv/Wheels.kt, a plain Kotlin file with a unit test). */
@Composable
fun NumberWheels(
    value: Float,
    modifier: Modifier = Modifier,
    wheels: Int = 3,
    numeralSp: TextUnit = 30.sp,
    windowHeights: Float = 1.12f,           // 1.12 numerals high in the strip, 1.56 in the full view
    ink: Color = Y.ink,
    paper: Color = Y.paper,
    frame: Color = Y.paper2,
    family: FontFamily = FontFamily.Default,
    blurred: Boolean = false,               // a wheel faster than 26 numerals a second shows streaks instead of numerals
    hatched: Boolean = false,               // the last 50 points: hatched bands top and bottom
    pale: Color = Y.ink.copy(alpha = .22f),
    width: Dp,
    height: Dp,
) {
    val measurer = rememberTextMeasurer()
    val style = TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = numeralSp, color = ink)
    Canvas(modifier.size(width, height)) {
        val w = size.width; val h = size.height
        drawRect(paper, size = size)
        val numH = h / windowHeights                       // the height of one numeral's slot
        val wheelW = w / wheels
        val pos = Wheels.positions(value, wheels)
        for (k in 0 until wheels) {
            val col = wheels - 1 - k                       // the units wheel is the last column
            val x0 = col * wheelW
            val isPale = Wheels.pale(value, k)
            clipRect(x0, 0f, x0 + wheelW, h) {
                if (!blurred || k > 0) {
                    for (n in Wheels.numerals(pos[k])) {
                        val layout = measurer.measure(n.digit.toString(), style)
                        val cx = x0 + wheelW / 2f - layout.size.width / 2f
                        val cy = h / 2f + n.dy * numH - layout.size.height / 2f
                        val a = if (isPale) n.alpha * 0.22f / 1f else n.alpha
                        translate(cx, cy) {
                            scale(1f, n.sy.coerceAtLeast(0.05f), pivot = Offset(layout.size.width / 2f, layout.size.height / 2f)) {
                                drawText(layout, color = ink.copy(alpha = a.coerceIn(0f, 1f)))
                            }
                        }
                    }
                } else {
                    // streaks: a few soft bars instead of numerals
                    for (i in 0 until 5) drawRect(ink.copy(alpha = .16f), Offset(x0 + wheelW * .3f, h * (0.12f + i * 0.17f)), Size(wheelW * .4f, h * .05f))
                }
            }
        }
        // warm paper shade at the top and bottom of the drum (not metal, no glow)
        drawRect(Brush.verticalGradient(0f to paper.copy(alpha = .85f), .28f to Color.Transparent, .72f to Color.Transparent, 1f to paper2.copy(alpha = .9f)), size = size)
        if (hatched) {
            val bandH = h * .13f; var x = -bandH
            while (x < w + bandH) {
                drawLine(Y.red.copy(alpha = .5f), Offset(x, bandH), Offset(x + bandH, 0f), 2f)
                drawLine(Y.red.copy(alpha = .5f), Offset(x, h), Offset(x + bandH, h - bandH), 2f)
                x += 7f
            }
        }
        drawRect(frame, size = size, style = androidx.compose.ui.graphics.drawscope.Stroke(width = 2f))
    }
}
