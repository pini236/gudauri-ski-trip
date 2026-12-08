package io.github.pini236.skiapp.game.explain

import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.ui.Ski
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

// one look, the same in both themes: a printed cloth under a lamp, paper cards, ink (the games' own language, decision 96)
internal val CLOTH = Color(0xFF1B2A41)
internal val CLOTH_LAMP = Color(0xFF2C4263)
internal val PAPER = Color(0xFFF6EFE0)
internal val PAPER_EDGE = Color(0xFFD9CFB8)
internal val INK = Color(0xFF13233A)
internal val INK_MUTED = Color(0xFF5B6678)
internal val TEAM_COLORS = listOf(Color(0xFFC8352B), Color(0xFF2F6DB5), Color(0xFF2E8B57), Color(0xFFE08A1E))

/** The game's cloth, full screen: one colour under a lamp. The games page raises the same cloth from the tile, so the two must be one drawing. */
@Composable
internal fun ExplainCloth(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize().background(CLOTH).drawBehind {
        drawRect(Brush.radialGradient(listOf(CLOTH_LAMP, CLOTH), center = Offset(size.width / 2, size.height * .25f), radius = size.maxDimension * .8f))
    })
}

/** The explaining screen's text styles: the app's display and text fonts. */
@Composable internal fun heading(size: Int = 30) = TextStyle(fontFamily = Ski.type.display, fontWeight = FontWeight.Bold, fontSize = size.sp, lineHeight = (size * 1.05f).sp)
@Composable internal fun body(size: Int = 16, bold: Boolean = false) = TextStyle(fontFamily = Ski.type.text, fontWeight = if (bold) FontWeight.Bold else FontWeight.Normal, fontSize = size.sp, lineHeight = (size * 1.35f).sp)

/** A chip of the setup rows: 44 high, straight corners (the app's chips). */
@Composable
internal fun Chip(text: String, selected: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    Row(modifier.heightIn(min = 44.dp).widthIn(min = 44.dp)
        .background(if (selected) PAPER else Color.Transparent).border(1.5.dp, if (selected) PAPER else PAPER.copy(alpha = .45f))
        .clickable(role = Role.RadioButton, onClick = onClick).padding(horizontal = 12.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
        Text(text, style = body(15, true), color = if (selected) INK else PAPER)
    }
}

/** A big button; [fill] the colour of its face. */
@Composable
internal fun Button(text: String, fill: Color, onFace: Color, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Row(modifier.heightIn(min = 52.dp).background(fill).clickable(role = Role.Button, onClick = onClick).padding(horizontal = 18.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
        Text(text, style = body(18, true), color = onFace, textAlign = TextAlign.Center)
    }
}

/**
 * Draws [content] turned a quarter turn inside its (portrait) window: the forehead screen, held in landscape. The window
 * and the activity keep their orientation (architect condition 4); only this one screen is laid out in landscape. [flip]
 * turns it the other way (the phone's top edge to the left).
 */
internal fun Modifier.quarterTurn(flip: Boolean): Modifier = layout { m, c ->
    val p = m.measure(Constraints(minWidth = c.minHeight, maxWidth = c.maxHeight, minHeight = c.minWidth, maxHeight = c.maxWidth))
    layout(p.height, p.width) { p.placeWithLayer((p.height - p.width) / 2, (p.width - p.height) / 2) { rotationZ = if (flip) -90f else 90f } }
}

/**
 * The text of a word card at the largest size that fits (22 to [hi] sp for a card, 40 to 150 for the forehead), the
 * search the fixtures prove (ExplainRules.fitSize), measured with the real font.
 */
@Composable
internal fun FitText(text: String, widthDp: Float, heightDp: Float, lo: Int, hi: Int, color: Color, modifier: Modifier = Modifier) {
    val tm = rememberTextMeasurer(); val d = LocalDensity.current
    val family = Ski.type.display
    val size = remember(text, widthDp, heightDp, lo, hi) {
        val wPx = (widthDp * d.density).toInt().coerceAtLeast(10); val hPx = heightDp * d.density
        ExplainRules.fitSize(lo, hi) { s ->
            val r = tm.measure(text, TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = s.sp, lineHeight = (s * 1.08f).sp, textAlign = TextAlign.Center),
                constraints = Constraints(maxWidth = wPx))
            !r.didOverflowWidth && r.size.height <= hPx
        }
    }
    Text(text, modifier, color = color, textAlign = TextAlign.Center,
        style = TextStyle(fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = size.sp, lineHeight = (size * 1.08f).sp, textAlign = TextAlign.Center))
}

/**
 * The paper drum of two numerals (the number wheels, design/games-yaniv/score/README.md): it only displays [value], the
 * engine's score. It turns one numeral a point; a pale zero in the empty tens wheel. [still] puts the number in place.
 */
@Composable
internal fun ScoreWheel(value: Int, color: Color, px: Int, still: Boolean, modifier: Modifier = Modifier) {
    val pos by animateFloatAsState(value.toFloat(), animationSpec = if (still) tween(0) else tween(300 + 170 * 3), label = "wheel")
    val h = px * 1.15f; val w = px * .62f
    val paint = remember { Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = Typeface.DEFAULT_BOLD; textAlign = Paint.Align.CENTER } }
    Canvas(modifier.size((w * 2 + 6).dp, h.dp).clipToBounds()) {
        val u = density
        val ones = pos; val tens = floor(pos / 10f) + max(0f, (pos % 10f) - 9f)
        paint.textSize = px * u * .95f
        for (k in 0..1) {
            val x0 = k * (w + 6) * u; val ww = w * u; val hh = h * u
            drawRect(PAPER, Offset(x0, 0f), Size(ww, hh))
            drawRect(color, Offset(x0, 0f), Size(ww, hh), style = Stroke(2.5f * u))
            drawIntoCanvas { c ->
                val nc = c.nativeCanvas
                val p = if (k == 0) tens else ones
                val base = floor(p).toInt(); val fr = p - base
                for (j in -1..2) {
                    val n = base + j
                    val y = hh / 2 + (j - fr) * hh * .9f + paint.textSize * .35f
                    if (n < 0) continue
                    val digit = if (k == 0) n % 10 else n % 10
                    val pale = k == 0 && n == 0
                    paint.color = if (pale) android.graphics.Color.argb(70, 19, 35, 58) else android.graphics.Color.rgb(19, 35, 58)
                    nc.drawText(digit.toString(), x0 + ww / 2, y, paint)
                }
            }
        }
    }
}

/** The team's mark: a circle, a square, a triangle or a diamond in its colour. */
@Composable
internal fun TeamMark(i: Int, modifier: Modifier = Modifier) {
    Canvas(modifier.size(22.dp)) {
        val c = TEAM_COLORS[i % 4]; val s = this.size.minDimension
        when (i % 4) {
            0 -> drawCircle(c, s / 2)
            1 -> drawRect(c, Offset(s * .1f, s * .1f), Size(s * .8f, s * .8f))
            2 -> drawPath(Path().apply { moveTo(s / 2, 0f); lineTo(s, s); lineTo(0f, s); close() }, c)
            else -> drawPath(Path().apply { moveTo(s / 2, 0f); lineTo(s, s / 2); lineTo(s / 2, s); lineTo(0f, s / 2); close() }, c)
        }
    }
}

/**
 * A team's stamp card: its mark and name, the score on the wheel, and a box for every word up to the target, in rows of
 * one third of the target (so a row ends at a station or at the summit); the station boxes are dashed with a ring, the
 * summit box carries a triangle; a won word fills the next box with a check. The cards never re-sort.
 */
@Composable
internal fun StampCard(i: Int, name: String, score: Int, target: Int, active: Boolean, still: Boolean, description: String, modifier: Modifier = Modifier) {
    val color = TEAM_COLORS[i % 4]
    Column(modifier.fillMaxWidth().background(PAPER).border(if (active) 3.dp else 1.dp, if (active) color else PAPER_EDGE).padding(12.dp)
        .semantics(mergeDescendants = true) { contentDescription = description }) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            TeamMark(i)
            Text(name, Modifier.weight(1f), style = heading(24), color = INK, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            ScoreWheel(score, color, 34, still)
        }
        Spacer(Modifier.height(8.dp))
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val b = remember(target, maxWidth) { ExplainRules.boxes(target, maxWidth.value.toInt()) }
            val sizeDp = max(8, b.size)
            val filled by animateFloatAsState(score.toFloat(), animationSpec = if (still) tween(0) else tween(300 + 170 * 3), label = "boxes")
            Canvas(Modifier.fillMaxWidth().height(((sizeDp + 3) * b.rows).dp)) {
                val u = density; val s = sizeDp * u; val gap = 3 * u
                for (n in 0 until target) {
                    val col = n % b.perRow; val row = n / b.perRow
                    val x = col * (s + gap); val y = row * (s + gap)
                    val done = n < floor(filled).toInt()
                    val station = (n + 1) == b.stationBoxes[0] || (n + 1) == b.stationBoxes[1]
                    if (done) drawRect(color, Offset(x, y), Size(s, s))
                    else if (station) drawRect(color, Offset(x, y), Size(s, s), style = Stroke(1.5f * u, pathEffect = PathEffect.dashPathEffect(floatArrayOf(4f * u, 3f * u))))
                    else drawRect(PAPER_EDGE, Offset(x, y), Size(s, s), style = Stroke(1.2f * u))
                    if (done && s >= 14 * u) {
                        val p = Path().apply { moveTo(x + s * .25f, y + s * .52f); lineTo(x + s * .43f, y + s * .7f); lineTo(x + s * .76f, y + s * .3f) }
                        drawPath(p, PAPER, style = Stroke(2f * u))
                    }
                    if (station && !done) drawCircle(color, s * .12f, Offset(x + s / 2, y + s / 2))
                    if (n == target - 1) drawPath(Path().apply { moveTo(x + s / 2, y + s * .22f); lineTo(x + s * .78f, y + s * .74f); lineTo(x + s * .22f, y + s * .74f); close() }, if (done) PAPER else color)
                }
            }
        }
    }
}

/**
 * The snowball clock: the ball rolls down a short course and grows; the last five seconds are the steeper stretch.
 * [elapsed] is read when drawing only, so a frame redraws the canvas without recomposing the screen.
 */
@Composable
internal fun SnowClock(seconds: Int, elapsed: () -> Float, modifier: Modifier = Modifier) {
    val ch = 110
    Canvas(modifier.fillMaxWidth().height((ch * 0.9f).dp)) {
        val k = size.width / 342f
        val b = ExplainRules.snowball(seconds, ch, (elapsed() / seconds).toDouble())
        val course = Path().apply { moveTo(330f * k, 18f * k); lineTo(128f * k, (ch * .44f).toInt() * k); lineTo(20f * k, (ch - 8f) * k) }
        drawPath(course, PAPER.copy(alpha = .35f), style = Stroke(2f * density, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f * density, 8f * density))))
        val c = Offset(b.cx.toFloat() * k, b.cy.toFloat() * k); val r = b.r.toFloat() * k
        drawCircle(Color(0x33000000), r, c + Offset(0f, 3f * density))
        drawCircle(Color.White, r, c)
        rotate(b.rot.toFloat(), c) {
            drawArc(PAPER_EDGE, 20f, 70f, false, Offset(c.x - r * .62f, c.y - r * .62f), Size(r * 1.24f, r * 1.24f), style = Stroke(r * .08f))
            drawArc(PAPER_EDGE, 200f, 60f, false, Offset(c.x - r * .38f, c.y - r * .38f), Size(r * .76f, r * .76f), style = Stroke(r * .07f))
        }
    }
}

internal fun secondsLabel(left: Float): Int = max(0, ceil(left.toDouble()).toInt())
internal fun nearEnd(left: Float): Boolean = abs(left) < 5f && min(left, 5f) > 0f
