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
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import io.github.pini236.skiapp.games.yaniv.ui.Cloth
import io.github.pini236.skiapp.games.yaniv.ui.GK
import io.github.pini236.skiapp.games.yaniv.ui.SeatShape
import io.github.pini236.skiapp.games.yaniv.ui.WheelWindow
import io.github.pini236.skiapp.games.yaniv.ui.Y
import io.github.pini236.skiapp.games.yaniv.ui.rememberYFonts
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

// the games' design language (decision 96, design/games-explain/DESIGN-LANGUAGE.md): the family's printed cloth, paper, ink, and the
// family's seat colours and shapes for the teams (never red: red is Assaf's)
internal val CLOTH = Y.cloth
internal val PAPER = Y.paper
internal val PAPER_EDGE = Y.paper2
internal val INK = Y.ink
internal val INK_MUTED = Color(0xFF5E5A52)
/** Orange circle, blue square, green pentagon, violet diamond: Yaniv's seats 0, 2, 4 and 3. */
private val TEAM_SEAT = intArrayOf(0, 2, 4, 3)
internal val TEAM_COLORS = List(4) { Y.seat[TEAM_SEAT[it]] }
/** The same teams' ink, for marks and numbers on paper. */
internal val TEAM_INK = listOf(Color(0xFFC9610F), Color(0xFF2456C9), Color(0xFF17824F), Color(0xFF6E46C8))

/** The game's cloth, full screen: Yaniv's printed cloth (one family; the games page raises the same cloth from the tile). */
@Composable
internal fun ExplainCloth(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize().background(CLOTH)) { Cloth(medallion = null) }
}

/** The text styles: Rubik for everything, as the rest of the games. */
@Composable internal fun heading(size: Int = 30) = TextStyle(fontFamily = rememberYFonts().body, fontWeight = FontWeight.ExtraBold, fontSize = size.sp, lineHeight = (size * 1.08f).sp)
@Composable internal fun body(size: Int = 16, bold: Boolean = false) = TextStyle(fontFamily = rememberYFonts().body, fontWeight = if (bold) FontWeight.Bold else FontWeight.Medium, fontSize = size.sp, lineHeight = (size * 1.35f).sp)
@Composable internal fun shout(size: Int) = TextStyle(fontFamily = rememberYFonts().shout, fontSize = size.sp, lineHeight = (size * 1.05f).sp)

/** A chip: the family's segment. Chosen is cream, weight 800 and the printed edge under it; never a fill alone. */
@Composable
internal fun Chip(text: String, selected: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(12.dp)
    Row(modifier.heightIn(min = 46.dp).widthIn(min = 46.dp)
        .drawBehind { if (selected) drawRoundRect(GK.edge, Offset(0f, 3.dp.toPx()), size, CornerRadius(12.dp.toPx())) }
        .clip(shape).background(if (selected) Y.cream else GK.veil).border(1.dp, if (selected) Y.cream else GK.hair, shape)
        .clickable(role = Role.RadioButton, onClick = onClick).padding(horizontal = 14.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
        Text(text, style = body(15, true).copy(fontWeight = if (selected) FontWeight.ExtraBold else FontWeight.Bold), color = if (selected) INK else Y.cream)
    }
}

/** A big button: a raised block of [fill] with the printed edge under it, which closes when it is pressed. */
@Composable
internal fun Button(text: String, fill: Color, onFace: Color, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    val down by src.collectIsPressedAsState()
    val shape = RoundedCornerShape(16.dp)
    if (fill == Y.cream) { io.github.pini236.skiapp.game.GameGo(text, modifier, onClick); return }
    Row(modifier.heightIn(min = 56.dp).offset(y = if (down) 4.dp else 0.dp)
        .drawBehind { if (!down) drawRoundRect(if (fill == Y.cream) GK.edge else Y.night.copy(alpha = .45f), Offset(0f, 4.dp.toPx()), size, CornerRadius(14.dp.toPx())) }
        .clip(shape).background(fill).clickable(interactionSource = src, indication = null, role = Role.Button, onClick = onClick).padding(horizontal = 20.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
        Text(text, style = body(18, true).copy(fontWeight = FontWeight.ExtraBold), color = onFace, textAlign = TextAlign.Center)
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
 * search the fixtures prove (ExplainRules.fitSize), measured with the real font (Rubik, as drawn).
 */
@Composable
internal fun FitText(text: String, widthDp: Float, heightDp: Float, lo: Int, hi: Int, color: Color, modifier: Modifier = Modifier) {
    val tm = rememberTextMeasurer(); val d = LocalDensity.current
    val family = rememberYFonts().body
    val size = remember(text, widthDp, heightDp, lo, hi, family) {
        val wPx = (widthDp * d.density).toInt().coerceAtLeast(10); val hPx = heightDp * d.density
        ExplainRules.fitSize(lo, hi) { s ->
            val r = tm.measure(text, TextStyle(fontFamily = family, fontWeight = FontWeight.Black, fontSize = s.sp, lineHeight = (s * 1.08f).sp, textAlign = TextAlign.Center),
                constraints = Constraints(maxWidth = wPx), maxLines = 2)
            !r.didOverflowWidth && !r.hasVisualOverflow && r.size.height <= hPx
        }
    }
    Text(text, modifier, color = color, textAlign = TextAlign.Center, maxLines = 2,
        style = TextStyle(fontFamily = family, fontWeight = FontWeight.Black, fontSize = size.sp, lineHeight = (size * 1.08f).sp, textAlign = TextAlign.Center))
}

/**
 * The score: Yaniv's number wheels, two wheels in a 3 dp frame of the team's colour (design/games-yaniv/score/README.md, decision 104).
 * It only displays [value], the engine's score, turning one numeral a point; [still] puts the number in place.
 */
@Composable
internal fun ScoreWheel(value: Int, color: Color, px: Int, still: Boolean, modifier: Modifier = Modifier) {
    val pos by animateFloatAsState(value.toFloat(), animationSpec = if (still) tween(0) else tween(300 + 170 * 3), label = "wheel")
    val shape = RoundedCornerShape(10.dp)
    Box(modifier.clip(shape).background(color).padding(3.dp)) {
        WheelWindow({ pos }, px.dp, rememberYFonts().body, wheels = 2)
    }
}

/** The team's mark: the family's seat shape in its colour (orange circle, blue square, green pentagon, violet diamond). */
@Composable
internal fun TeamMark(i: Int, modifier: Modifier = Modifier) { SeatShape(TEAM_SEAT[i % 4], 22.dp, modifier) }

/**
 * A team's stamp card on paper (radius 24, a soft lower edge): at the start side the team's mark and name over its number wheels; then
 * a box for every word up to the target, in rows of one third of the target that fill from the start side, so the LAST box of each
 * row is a station (dashed ink with a ring) or the summit (an ink triangle). Boxes have radius 4 and an ink edge; a won word fills the
 * next box in the team's colour with an ink check. The cards never re-sort.
 */
/** The games' paper card (the `paper` style of g.css): radius 24, a soft darker edge under it on the cloth. */
internal fun Modifier.paperCard(): Modifier = this
    .drawBehind { drawRoundRect(Y.night.copy(alpha = .35f), Offset(0f, 5.dp.toPx()), size, CornerRadius(24.dp.toPx())) }
    .clip(RoundedCornerShape(24.dp)).background(PAPER)

/** A hairline between two rows on a paper card. */
internal fun Modifier.paperRule(first: Boolean): Modifier = if (first) this else drawBehind { drawLine(INK.copy(alpha = .14f), Offset(0f, 0f), Offset(size.width, 0f), 1.dp.toPx()) }

@Composable
internal fun StampCard(i: Int, name: String, score: Int, target: Int, active: Boolean, still: Boolean, description: String, modifier: Modifier = Modifier) {
    val color = TEAM_COLORS[i % 4]
    val shape = RoundedCornerShape(24.dp)
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    Row(modifier.fillMaxWidth()
        .drawBehind { drawRoundRect(Y.night.copy(alpha = .35f), Offset(0f, 5.dp.toPx()), size, CornerRadius(24.dp.toPx())) }
        .clip(shape).background(PAPER).border(if (active) 3.dp else 0.dp, if (active) color else Color.Transparent, shape).padding(14.dp)
        .semantics(mergeDescendants = true) { contentDescription = description },
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                TeamMark(i, Modifier.size(15.dp))
                Text(name, Modifier.widthIn(max = 96.dp), style = body(14, true).copy(fontWeight = FontWeight.ExtraBold), color = INK, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            }
            ScoreWheel(score, color, 30, still)
        }
        BoxWithConstraints(Modifier.weight(1f)) {
            val b = remember(target, maxWidth) { ExplainRules.boxes(target, maxWidth.value.toInt()) }
            val sizeDp = max(8, b.size)
            val filled by animateFloatAsState(score.toFloat(), animationSpec = if (still) tween(0) else tween(300 + 170 * 3), label = "boxes")
            Canvas(Modifier.fillMaxWidth().height(((sizeDp + 3) * b.rows).dp)) {
                val u = density; val s = sizeDp * u; val gap = 3 * u
                val r = CornerRadius(4 * u)
                for (n in 0 until target) {
                    val col = n % b.perRow; val row = n / b.perRow
                    val x = if (rtl) size.width - (col + 1) * (s + gap) + gap else col * (s + gap)
                    val y = row * (s + gap)
                    val done = n < floor(filled).toInt()
                    val summit = n == target - 1
                    val station = !summit && ((n + 1) == b.stationBoxes[0] || (n + 1) == b.stationBoxes[1])
                    if (done) drawRoundRect(color, Offset(x, y), Size(s, s), r)
                    if (station && !done) drawRoundRect(INK, Offset(x, y), Size(s, s), r, style = Stroke(1.4f * u, pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.5f * u, 2.5f * u))))
                    else drawRoundRect(INK.copy(alpha = if (done) .9f else .55f), Offset(x, y), Size(s, s), r, style = Stroke(1.2f * u))
                    if (done && s >= 12 * u) {
                        val p = Path().apply { moveTo(x + s * .25f, y + s * .52f); lineTo(x + s * .43f, y + s * .7f); lineTo(x + s * .76f, y + s * .3f) }
                        drawPath(p, INK, style = Stroke(2f * u))
                    }
                    if (station && !done) drawCircle(INK, s * .16f, Offset(x + s / 2, y + s / 2), style = Stroke(1.3f * u))
                    if (summit && !done) drawPath(Path().apply { moveTo(x + s / 2, y + s * .2f); lineTo(x + s * .82f, y + s * .76f); lineTo(x + s * .18f, y + s * .76f); close() }, INK)
                }
            }
        }
    }
}

/**
 * The snowball clock (K1, K4): no number on screen; the ball's place on the slope is the clock. Three trees stand as gates on the
 * course, the part already rolled is a solid packed line and the rest is a dashed trail; the ball grows as it rolls; the last five
 * seconds turn amber. [elapsed] is read when drawing only, so a frame redraws the canvas without recomposing the screen.
 */
@Composable
internal fun SnowClock(seconds: Int, elapsed: () -> Float, modifier: Modifier = Modifier) {
    val ch = 110
    Canvas(modifier.fillMaxWidth().height((ch * 0.9f).dp)) {
        val k = size.width / 342f
        val t = (elapsed() / seconds).coerceIn(0f, 1f)
        val b = ExplainRules.snowball(seconds, ch, t.toDouble())
        val a = Offset(330f * k, 18f * k); val m = Offset(128f * k, (ch * .44f).toInt() * k); val z = Offset(20f * k, (ch - 8f) * k)
        val late = seconds - elapsed() in 0f..5f
        val line = if (late) Y.amber else Y.cream
        val course = Path().apply { moveTo(a.x, a.y); lineTo(m.x, m.y); lineTo(z.x, z.y) }
        drawPath(course, line.copy(alpha = .35f), style = Stroke(2f * density, pathEffect = PathEffect.dashPathEffect(floatArrayOf(8f * density, 7f * density))))
        val c = Offset(b.cx.toFloat() * k, b.cy.toFloat() * k); val r = b.r.toFloat() * k
        // the rolled part: solid and thick, from the top to the ball
        val rolled = Path().apply { moveTo(a.x, a.y); if (c.x < m.x) { lineTo(m.x, m.y) }; lineTo(c.x, c.y) }
        drawPath(rolled, line.copy(alpha = .9f), style = Stroke(4f * density, cap = androidx.compose.ui.graphics.StrokeCap.Round))
        // three trees as gates along the course
        for (f in floatArrayOf(.25f, .5f, .75f)) {
            val p = if (f < .5f) a + (m - a) * (f / .5f) else m + (z - m) * ((f - .5f) / .5f)
            val tx = p.x; val ty = p.y - 6f * density; val th = 16f * density
            drawPath(Path().apply { moveTo(tx, ty - th); lineTo(tx + th * .42f, ty); lineTo(tx - th * .42f, ty); close() }, Y.club.copy(alpha = if (t >= f) .55f else 1f))
            drawLine(Y.cream.copy(alpha = .6f), Offset(tx, ty), Offset(tx, ty + 4f * density), 2f * density)
        }
        drawCircle(Color(0x44000000), r, c + Offset(0f, 3f * density))
        drawCircle(Color.White, r, c)
        rotate(b.rot.toFloat(), c) {
            drawArc(PAPER_EDGE, 20f, 70f, false, Offset(c.x - r * .62f, c.y - r * .62f), Size(r * 1.24f, r * 1.24f), style = Stroke(r * .08f))
            drawArc(PAPER_EDGE, 200f, 60f, false, Offset(c.x - r * .38f, c.y - r * .38f), Size(r * .76f, r * .76f), style = Stroke(r * .07f))
        }
        if (late) drawCircle(Y.amber, r + 3f * density, c, style = Stroke(2f * density))
    }
}

internal fun secondsLabel(left: Float): Int = max(0, ceil(left.toDouble()).toInt())
internal fun nearEnd(left: Float): Boolean = abs(left) < 5f && min(left, 5f) > 0f
