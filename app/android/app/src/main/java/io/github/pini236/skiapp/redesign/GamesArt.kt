package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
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
 * cropped to fill and clipped to the box (the crop and the vignette reach past it; G-16). אליאס is our own red drawing only; the real box picture never enters the app (architect condition 9).
 */
private val Cream = Color(0xFFF7EFD9); private val Ink = Color(0xFF1A1B25); private val Paper = Color(0xFFFBF5E6); private val SnowC = Color(0xFFF7FAFD)

/** Text is measured at density 1, so N.sp is N units of the 140 x 100 box, as in the SVG boards. */
private val Box1 = Density(1f, 1f)

private inline fun DrawScope.viewBox(content: DrawScope.() -> Unit) {
    val s = maxOf(size.width / 140f, size.height / 100f)
    translate((size.width - 140f * s) / 2f, (size.height - 100f * s) / 2f) { scale(s, s, Offset.Zero) { content() } }
}

/** The cloth's printed flowers (the boards' 26-unit pattern): four petals and a dot, plus a speck at the tile corners. */
private fun DrawScope.flowers(c: Color) {
    val a = .1f
    var y = -26f
    while (y < 126f) {
        var x = -26f
        while (x < 166f) {
            drawOval(c, Offset(x + 11.3f, y + 5f), Size(3.4f, 7f), alpha = a); drawOval(c, Offset(x + 11.3f, y + 14f), Size(3.4f, 7f), alpha = a)
            drawOval(c, Offset(x + 5f, y + 11.3f), Size(7f, 3.4f), alpha = a); drawOval(c, Offset(x + 14f, y + 11.3f), Size(7f, 3.4f), alpha = a)
            drawCircle(c, 1.3f, Offset(x + 13f, y + 13f), alpha = a); drawCircle(c, .9f, Offset(x, y), alpha = a)
            x += 26f
        }
        y += 26f
    }
}

/** The lamp's warm pool and the dark vignette at the edges (the boards' two radial gradients). */
private fun DrawScope.lampAndVignette(lamp: Color, lampA: Float, lc: Offset, lr: Float, vig: Color, vigA: Float, vigFrom: Float, vc: Offset, vr: Float) {
    drawRect(Brush.radialGradient(0f to lamp.copy(alpha = lampA), 1f to lamp.copy(alpha = 0f), center = lc, radius = lr), Offset(-20f, -20f), Size(180f, 140f))
    drawRect(Brush.radialGradient(vigFrom to vig.copy(alpha = 0f), 1f to vig.copy(alpha = vigA), center = vc, radius = vr), Offset(-20f, -20f), Size(180f, 140f))
}

private fun DrawScope.rr(x: Float, y: Float, w: Float, h: Float, r: Float, c: Color, a: Float = 1f) = drawRoundRect(c, Offset(x, y), Size(w, h), CornerRadius(r), alpha = a)

@Composable
internal fun ArtYaniv(modifier: Modifier) {
    val ld = androidx.compose.ui.platform.LocalLayoutDirection.current; val fonts = rememberYFonts(); val tm = rememberTextMeasurer(); val name = stringResource(R.string.yaniv_name)
    Canvas(modifier.clipToBounds()) {
        drawRect(Color(0xFF1A2A6C))
        viewBox {
            flowers(Cream)
            lampAndVignette(Color(0xFFFFC27A), .34f, Offset(70f, 64f), 76f, Color(0xFF050818), .6f, .45f, Offset(70f, 50f), 95f)
            translate(70f, 50f) { scale(.84f, .84f, Offset.Zero) { translate(-70f, -54f) {
                // two printed rings round the deck
                drawCircle(Cream, 46f, Offset(70f, 56f), alpha = .14f, style = Stroke(.8f))
                drawCircle(Cream, 41f, Offset(70f, 56f), alpha = .12f, style = Stroke(.6f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(2f, 2.4f))))
                translate(70f, 84f) {
                    for (deg in listOf(-24f, -11f, 16f)) rotate(deg, Offset.Zero) {
                        rr(-17f, -52f, 34f, 50f, 4f, Color(0xFFE2472F))
                        // the back's fine lattice (a 6-unit grid turned 45 degrees) inside its cream frame
                        clipRect(-14.2f, -49.2f, 14.2f, -4.8f) {
                            var k = -60f
                            while (k < 60f) {
                                drawLine(Cream.copy(alpha = .38f), Offset(k - 30f, -60f), Offset(k + 30f, 0f), .6f)
                                drawLine(Cream.copy(alpha = .38f), Offset(k + 30f, -60f), Offset(k - 30f, 0f), .6f)
                                k += 6f * 1.4142f
                            }
                        }
                        drawRoundRect(Cream, Offset(-14.2f, -49.2f), Size(28.4f, 44.4f), CornerRadius(2.2f), style = Stroke(.8f))
                        drawCircle(Color(0xFFE2472F), 5.2f, Offset(0f, -27f)); drawCircle(Cream, 5.2f, Offset(0f, -27f), style = Stroke(.9f)); drawCircle(Cream, 1.8f, Offset(0f, -27f))
                    }
                    rotate(3f, Offset.Zero) {
                        rr(-17f, -52f, 34f, 50f, 4f, Paper)
                        drawRoundRect(Color(0xFFEFE5CC), Offset(-17f, -52f), Size(34f, 50f), CornerRadius(4f), style = Stroke(.8f))
                        drawRoundRect(Ink, Offset(-14.2f, -49.2f), Size(28.4f, 44.4f), CornerRadius(2.2f), alpha = .18f, style = Stroke(.5f))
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
    Canvas(modifier.clipToBounds()) {
        drawRect(Color(0xFFC93A2A))
        viewBox {
            flowers(Color(0xFFFFE9DC))
            lampAndVignette(Color(0xFFFF8A5C), .45f, Offset(70f, 58f), 80f, Color(0xFF4A0C06), .55f, .42f, Offset(70f, 52f), 96f)
            translate(70f, 52f) { scale(.84f, .84f, Offset.Zero) { translate(-70f, -54f) {
                translate(70f, 59f) { rotate(-3f, Offset.Zero) {
                    rr(-52f, -32f, 104f, 70f, 9f, Color(0xFF7E1A10), .55f); rr(-52f, -36f, 104f, 70f, 9f, Color(0xFFA92719))
                    drawRoundRect(Color(0xFFFFE9DC), Offset(-48f, -32f), Size(96f, 62f), CornerRadius(6f), alpha = .55f, style = Stroke(.9f))
                } }
                translate(70f, 55f) { rotate(4f, Offset.Zero) {
                    rr(-40f, -25f, 80f, 52f, 4.5f, Color(0xFFEFE5CC))
                    rr(-40f, -26f, 80f, 51f, 4.5f, Paper)
                    drawRoundRect(Ink, Offset(-36.5f, -22.5f), Size(73f, 44f), CornerRadius(2.5f), alpha = .2f, style = Stroke(.6f))
                    // the game's name on the card, large, as the Yaniv card carries its name (not sample words)
                    val r = tm.measure(name, TextStyle(fontFamily = fonts.shout, fontSize = 26.sp, color = Ink), layoutDirection = LayoutDirection.Rtl, density = Box1)
                    val k = minOf(1f, 70f / r.size.width)
                    scale(k, k, Offset.Zero) { drawText(r, topLeft = Offset(-r.size.width / 2f, -r.size.height / 2f)) }
                } }
                translate(113f, 30f) { rotate(9f, Offset.Zero) {
                    rr(-13f, -13f, 26f, 26f, 4f, Paper, .95f)
                    drawRoundRect(Ink, Offset(-13f, -13f), Size(26f, 26f), CornerRadius(4f), style = Stroke(2.2f))
                    drawRoundRect(Ink, Offset(-10f, -10f), Size(20f, 20f), CornerRadius(2f), style = Stroke(.7f))
                    drawPath(Path().apply { moveTo(-6f, .5f); lineTo(-1.4f, 5.4f); lineTo(6.4f, -5f) }, Ink, style = Stroke(3f, cap = StrokeCap.Round))
                } }
                // a little snow lying on the card's top edge
                drawPath(Path().apply { moveTo(36f, 31f); cubicTo(40f, 24f, 48f, 25f, 52f, 28f); cubicTo(56f, 24f, 63f, 26f, 64f, 31f); cubicTo(60f, 33f, 52f, 30f, 46f, 33f); cubicTo(42f, 34f, 38f, 34f, 36f, 31f); close() }, SnowC)
            } } }
            // the snow on top, its soft blue edge and two icicles
            translate(0f, -3f) {
            val edge = Path().apply {
                moveTo(-10f, 12f); cubicTo(-2f, 15f, 6f, 20f, 16f, 17f); cubicTo(24f, 15f, 30f, 11f, 40f, 14f); cubicTo(50f, 17f, 56f, 22f, 68f, 17f)
                cubicTo(78f, 13f, 84f, 10f, 96f, 14f); cubicTo(106f, 18f, 114f, 21f, 124f, 15f); cubicTo(132f, 11f, 140f, 12f, 150f, 16f)
            }
            val snow = Path().apply { addPath(edge); lineTo(150f, -10f); lineTo(-10f, -10f); close() }
            drawPath(snow, SnowC)
            drawPath(edge, Color(0xFFB9CBE0), alpha = .7f, style = Stroke(.8f))
            drawPath(Path().apply { moveTo(26f, 15f); quadraticTo(28f, 15f, 28f, 19f); quadraticTo(28f, 23f, 26f, 23f); quadraticTo(24f, 23f, 24f, 19f); quadraticTo(24f, 15f, 26f, 15f); close()
                moveTo(104f, 17f); quadraticTo(105.8f, 17f, 105.8f, 20.5f); quadraticTo(105.8f, 24f, 104f, 24f); quadraticTo(102.2f, 24f, 102.2f, 20.5f); quadraticTo(102.2f, 17f, 104f, 17f); close() }, SnowC)
            }
            for ((x, y) in listOf(22f to 46f, 48f to 38f, 118f to 52f, 96f to 70f, 30f to 76f, 126f to 78f, 74f to 30f)) drawCircle(Color.White, 1f, Offset(x, y), alpha = .85f)
        }
    }
}
