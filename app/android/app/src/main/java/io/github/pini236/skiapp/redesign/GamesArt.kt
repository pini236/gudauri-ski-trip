package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.games.yaniv.ui.rememberYFonts
import androidx.compose.ui.res.stringResource
import io.github.pini236.skiapp.R

/**
 * The two new tile pictures, drawn in code (0 bytes of image): ArtYaniv and ArtAliasA of design/games-page/project, a 140 x 100 box
 * cropped to fill. אליאס is our own red drawing only; the real box picture never enters the app (architect condition 9).
 */
private val Cream = Color(0xFFF7EFD9); private val Ink = Color(0xFF1A1B25); private val Paper = Color(0xFFFBF5E6); private val SnowC = Color(0xFFF7FAFD)

/** Text is measured at density 1, so N.sp is N units of the 140 x 100 box, as in the SVG boards. */
private val Box1 = Density(1f, 1f)

private inline fun DrawScope.viewBox(content: DrawScope.() -> Unit) {
    val s = maxOf(size.width / 140f, size.height / 100f)
    translate((size.width - 140f * s) / 2f, (size.height - 100f * s) / 2f) { scale(s, s, Offset.Zero) { content() } }
}

private fun DrawScope.rr(x: Float, y: Float, w: Float, h: Float, r: Float, c: Color, a: Float = 1f) = drawRoundRect(c, Offset(x, y), Size(w, h), CornerRadius(r), alpha = a)

@Composable
internal fun ArtYaniv(modifier: Modifier) {
    val ld = androidx.compose.ui.platform.LocalLayoutDirection.current; val fonts = rememberYFonts(); val tm = rememberTextMeasurer(); val name = stringResource(R.string.yaniv_name)
    Canvas(modifier) {
        drawRect(Color(0xFF1A2A6C))
        viewBox {
            drawCircle(Color(0xFFFFC27A), 78f, Offset(70f, 64f), alpha = .16f)
            translate(70f, 50f) { scale(.84f, .84f, Offset.Zero) { translate(-70f, -54f) {
                translate(70f, 84f) {
                    for (deg in listOf(-24f, -11f, 16f)) rotate(deg, Offset.Zero) {
                        rr(-17f, -52f, 34f, 50f, 4f, Color(0xFFE2472F))
                        drawRoundRect(Cream, Offset(-14.2f, -49.2f), Size(28.4f, 44.4f), CornerRadius(2.2f), style = Stroke(.8f))
                        drawCircle(Color(0xFFE2472F), 5.2f, Offset(0f, -27f)); drawCircle(Cream, 1.8f, Offset(0f, -27f))
                    }
                    rotate(3f, Offset.Zero) {
                        rr(-17f, -52f, 34f, 50f, 4f, Paper)
                        val p = Path().apply { moveTo(4f, -37f); relativeLineTo(6f, 8f); relativeLineTo(-6f, 8f); relativeLineTo(-6f, -8f); close() }
                        drawPath(p, Color(0xFF2456C9))
                        val seven = tm.measure("7", TextStyle(fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 10.5.sp, color = Color(0xFF2456C9)), density = Box1)
                        drawText(seven, topLeft = Offset(-9.5f - seven.size.width / 2f, -37.5f - seven.firstBaseline))
                        drawPath(Path().apply { moveTo(-9.5f, -34.5f); relativeLineTo(2.6f, 3.4f); relativeLineTo(-2.6f, 3.4f); relativeLineTo(-2.6f, -3.4f); close() }, Color(0xFF2456C9))
                    }
                }
                translate(70f, 76f) { rotate(-6f, Offset.Zero) {
                    rr(-33f, -12f, 66f, 24f, 5f, Cream)
                    drawRoundRect(Ink, Offset(-30.4f, -9.4f), Size(60.8f, 18.8f), CornerRadius(3f), style = Stroke(.8f))
                    val r = tm.measure(name, TextStyle(fontFamily = fonts.shout, fontSize = 19.sp, color = Ink), layoutDirection = ld, density = Box1)
                    drawText(r, topLeft = Offset(-r.size.width / 2f, -r.size.height / 2f))
                } }
            } } }
        }
    }
}

@Composable
internal fun ArtAlias(modifier: Modifier) {
    val tm = rememberTextMeasurer(); val fonts = rememberYFonts(); val name = stringResource(R.string.game_explain_name)
    Canvas(modifier) {
        drawRect(Color(0xFFC93A2A))
        viewBox {
            drawCircle(Color(0xFFFF8A5C), 80f, Offset(70f, 58f), alpha = .2f)
            translate(70f, 52f) { scale(.84f, .84f, Offset.Zero) { translate(-70f, -54f) {
                translate(70f, 59f) { rotate(-3f, Offset.Zero) {
                    rr(-52f, -32f, 104f, 70f, 9f, Color(0xFF7E1A10), .55f); rr(-52f, -36f, 104f, 70f, 9f, Color(0xFFA92719))
                    drawRoundRect(Color(0xFFFFE9DC), Offset(-48f, -32f), Size(96f, 62f), CornerRadius(6f), alpha = .55f, style = Stroke(.9f))
                } }
                translate(70f, 55f) { rotate(4f, Offset.Zero) {
                    rr(-40f, -26f, 80f, 51f, 4.5f, Paper)
                    // the game's name on the card, large, as the Yaniv card carries its name (not sample words)
                    val r = tm.measure(name, TextStyle(fontFamily = fonts.shout, fontSize = 26.sp, color = Ink), layoutDirection = LayoutDirection.Rtl, density = Box1)
                    val k = minOf(1f, 70f / r.size.width)
                    scale(k, k, Offset.Zero) { drawText(r, topLeft = Offset(-r.size.width / 2f, -r.size.height / 2f)) }
                } }
                translate(113f, 30f) { rotate(9f, Offset.Zero) {
                    rr(-13f, -13f, 26f, 26f, 4f, Paper, .95f)
                    drawRoundRect(Ink, Offset(-13f, -13f), Size(26f, 26f), CornerRadius(4f), style = Stroke(2.2f))
                    drawPath(Path().apply { moveTo(-6f, .5f); lineTo(-1.4f, 5.4f); lineTo(6.4f, -5f) }, Ink, style = Stroke(3f, cap = StrokeCap.Round))
                } }
            } } }
            // the snow on top
            val snow = Path().apply {
                moveTo(-10f, -13f); lineTo(-10f, 9f); cubicTo(-2f, 12f, 6f, 17f, 16f, 14f); cubicTo(24f, 12f, 30f, 8f, 40f, 11f); cubicTo(50f, 14f, 56f, 19f, 68f, 14f)
                cubicTo(78f, 10f, 84f, 7f, 96f, 11f); cubicTo(106f, 15f, 114f, 18f, 124f, 12f); cubicTo(132f, 8f, 140f, 9f, 150f, 13f); lineTo(150f, -13f); close()
            }
            drawPath(snow, SnowC)
            for ((x, y) in listOf(22f to 46f, 48f to 38f, 118f to 52f, 96f to 70f, 30f to 76f, 126f to 78f)) drawCircle(Color.White, 1f, Offset(x, y), alpha = .85f)
        }
    }
}
