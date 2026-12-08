package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.runtime.getValue
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * The games' family components (design/games-page/project/g.css, lines 62 to 86): the corner control `ctl`, the title stamp `stampT`,
 * the segmented switch `seg`, the label `lb`, the row `rr`, and the cream button `btnc`. Built once here for Yaniv; אליאס may take them.
 */
object GK {
    val veil = Color(0x80050818)          // rgba(5,8,24,.5): the dark field of a control
    val veilRow = Color(0x6B050818)        // rgba(5,8,24,.42): a row
    val hair = Color(0x4DF7EFD9)           // rgba(247,239,217,.3): the hairline frame
    val hairRow = Color(0x42F7EFD9)        // .26
    val edge = Color(0xFFBFB28C)           // the paper edge under a cream block
    val label = Color(0xD1F7EFD9)          // .82
}

enum class GIcon { BACK, FWD, RULES, PAUSE, SORT, PENCIL }

/** A line icon on a 24 unit grid, drawn in [color]; the back chevron points to the start side (right in Hebrew). */
@Composable
fun GameIcon(icon: GIcon, size: Dp, color: Color, modifier: Modifier = Modifier) {
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    Canvas(modifier.size(size)) {
        val u = this.size.minDimension / 24f
        val st = Stroke(width = (if (icon == GIcon.PAUSE) 2.8f else 2.3f) * u, cap = StrokeCap.Round, join = StrokeJoin.Round)
        fun line(x1: Float, y1: Float, x2: Float, y2: Float) = drawLine(color, Offset(x1 * u, y1 * u), Offset(x2 * u, y2 * u), st.width, StrokeCap.Round)
        when (icon) {
            GIcon.BACK -> {
                val p = Path().apply { if (rtl) { moveTo(9 * u, 5 * u); lineTo(16 * u, 12 * u); lineTo(9 * u, 19 * u) } else { moveTo(15 * u, 5 * u); lineTo(8 * u, 12 * u); lineTo(15 * u, 19 * u) } }
                drawPath(p, color, style = st)
            }
            GIcon.FWD -> {
                val p = Path().apply { if (rtl) { moveTo(15 * u, 5 * u); lineTo(8 * u, 12 * u); lineTo(15 * u, 19 * u) } else { moveTo(9 * u, 5 * u); lineTo(16 * u, 12 * u); lineTo(9 * u, 19 * u) } }
                drawPath(p, color, style = st)
            }
            GIcon.RULES -> {
                line(4f, 7f, 14f, 7f); line(18f, 7f, 20f, 7f); line(4f, 17f, 6f, 17f); line(10f, 17f, 20f, 17f)
                drawCircle(color, 2f * u, Offset(16 * u, 7 * u), style = Stroke(2.1f * u)); drawCircle(color, 2f * u, Offset(8 * u, 17 * u), style = Stroke(2.1f * u))
            }
            GIcon.PAUSE -> { line(9f, 6f, 9f, 18f); line(15f, 6f, 15f, 18f) }
            GIcon.SORT -> {
                line(4f, 7f, 13f, 7f); line(4f, 12f, 11f, 12f); line(4f, 17f, 9f, 17f)
                line(18f, 5f, 18f, 19f)
                drawPath(Path().apply { moveTo(14.5f * u, 15.5f * u); lineTo(18 * u, 19 * u); lineTo(21.5f * u, 15.5f * u) }, color, style = st)
            }
            GIcon.PENCIL -> drawPath(Path().apply { moveTo(4 * u, 20 * u); lineTo(8 * u, 20 * u); lineTo(19 * u, 9 * u); lineTo(15 * u, 5 * u); lineTo(4 * u, 16 * u); close() }, color,
                style = Stroke(2f * u, cap = StrokeCap.Round, join = StrokeJoin.Round))
        }
    }
}

/** `ctl`: a 48 dp dark square with a hairline cream frame (radius 14) and one icon; the words are for the screen reader only. */
@Composable
fun Ctl(icon: GIcon, a11y: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Box(modifier.size(48.dp).clip(shape).background(GK.veil).border(1.dp, GK.hair, shape)
        .semantics { role = Role.Button; contentDescription = a11y }.clickable { onClick() }, contentAlignment = Alignment.Center) {
        GameIcon(icon, 22.dp, Y.cream)
    }
}

/**
 * `stampT`: the game's name as a cream ink stamp on the cloth: a thick outer line, a band of cloth, a thin inner line, Suez One, tilted
 * four degrees, on a faint dark field.
 */
@Composable
fun StampTitle(text: String, fonts: YFonts, modifier: Modifier = Modifier, textSize: TextUnit = 64.sp) {
    Text(text, modifier.rotate(-4f).drawBehind {
        val r = 14.dp.toPx(); val o = 4.dp.toPx()
        drawRoundRect(Y.night.copy(alpha = .28f), cornerRadius = CornerRadius(r))
        drawRoundRect(Y.cream, Offset(o / 2, o / 2), Size(size.width - o, size.height - o), CornerRadius(r - o / 2), style = Stroke(o))
        val i = o + 3.dp.toPx() + .75.dp.toPx()
        drawRoundRect(Y.cream, Offset(i, i), Size(size.width - 2 * i, size.height - 2 * i), CornerRadius((r - i).coerceAtLeast(3.dp.toPx())), style = Stroke(1.5.dp.toPx()))
    }.padding(start = 30.dp, end = 30.dp, top = 8.dp, bottom = 4.dp), fontFamily = fonts.shout, fontSize = textSize, color = Y.cream, maxLines = 1, softWrap = false)
}

/** `lb`: the label over a group of controls. */
@Composable
fun Lb(text: String, family: FontFamily, modifier: Modifier = Modifier) {
    Text(text, modifier.padding(horizontal = 4.dp), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = GK.label)
}

/**
 * `seg`: one dark band (radius 16, 50 high, 3 dp inside) with the options side by side; the chosen one is a cream block with ink in
 * weight 800 and a paper edge under it (so it is not told by colour alone).
 */
@Composable
fun Seg(options: List<String>, selected: Int, family: FontFamily, modifier: Modifier = Modifier, fontSize: TextUnit = 16.sp, onSelect: (Int) -> Unit) {
    val outer = RoundedCornerShape(16.dp); val inner = RoundedCornerShape(12.dp)
    Row(modifier.fillMaxWidth().heightIn(min = 50.dp).clip(outer).background(GK.veil).border(1.dp, GK.hair, outer).padding(3.dp), horizontalArrangement = Arrangement.spacedBy(3.dp)) {
        options.forEachIndexed { i, label ->
            val on = i == selected
            Box(Modifier.weight(1f).heightIn(min = 44.dp)
                .then(if (on) Modifier.drawBehind { drawRoundRect(GK.edge, Offset(0f, 2.dp.toPx()), size, CornerRadius(12.dp.toPx())) }.clip(inner).background(Y.cream) else Modifier.clip(inner))
                .semantics { role = Role.RadioButton; this.selected = on; contentDescription = label }.clickable { onSelect(i) }, contentAlignment = Alignment.Center) {
                Text(label, Modifier.padding(horizontal = 4.dp), fontFamily = family, fontWeight = if (on) FontWeight.ExtraBold else FontWeight.Bold, fontSize = fontSize,
                    color = if (on) Y.ink else Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis, textAlign = TextAlign.Center)
            }
        }
    }
}

/** `rr`: a dark row with a hairline frame (radius 14), at least [minH] high. */
@Composable
fun RowRR(modifier: Modifier = Modifier, minH: Dp = 48.dp, dashed: Boolean = false, content: @Composable RowScope.() -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Row(modifier.fillMaxWidth().heightIn(min = minH).clip(shape).background(GK.veilRow)
        .then(if (dashed) Modifier.drawBehind { drawDashedRound(GK.hairRow, 14.dp.toPx(), 1.dp.toPx()) } else Modifier.border(1.dp, GK.hairRow, shape))
        .padding(horizontal = 14.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp), content = content)
}

internal fun DrawScope.drawDashedRound(color: Color, r: Float, w: Float) {
    drawRoundRect(color, Offset(w / 2, w / 2), Size(size.width - w, size.height - w), CornerRadius(r), style = Stroke(w, pathEffect = androidx.compose.ui.graphics.PathEffect.dashPathEffect(floatArrayOf(5f * w, 4f * w))))
}

/** `btnc`: the one primary button: a cream block, 58 high, radius 16, ink 19 in weight 800, a paper edge under it that closes when pressed. */
@Composable
fun BtnC(label: String, family: FontFamily, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(16.dp)
    val src = androidx.compose.runtime.remember { androidx.compose.foundation.interaction.MutableInteractionSource() }
    val pressed by src.collectIsPressedAsState()
    Box(modifier.fillMaxWidth().padding(bottom = 3.dp).height(58.dp)
        .drawBehind { if (!pressed) drawRoundRect(GK.edge, Offset(0f, 3.dp.toPx()), size, CornerRadius(16.dp.toPx())) }
        .then(Modifier.padding(top = if (pressed) 2.dp else 0.dp))
        .clip(shape).background(Y.cream).semantics { role = Role.Button }.clickable(interactionSource = src, indication = null) { onClick() }, contentAlignment = Alignment.Center) {
        Text(label, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 19.sp, color = Y.ink, maxLines = 1)
    }
}

/**
 * A seat label (`seat`): a dark chip with a hairline frame, the seat's shape and the name (cut with an ellipsis). On the seat's turn the
 * frame is the seat's colour and breathes ([breathe] false: a still ring); the breath is read only while drawing, so nothing recomposes.
 */
@Composable
fun SeatChip(seat: Int, name: String, family: FontFamily, modifier: Modifier = Modifier, turn: Boolean = false, me: Boolean = false, breathe: Boolean = true) {
    val shape = RoundedCornerShape(12.dp)
    val ring = Y.seat[seat % Y.seat.size]
    val breath = if (turn && breathe) rememberInfiniteTransition(label = "turn").animateFloat(.45f, 1f, infiniteRepeatable(tween(900), RepeatMode.Reverse), label = "breath") else null
    Row(modifier.height(34.dp).clip(shape).background(if (me) Y.cream else Y.night.copy(alpha = .55f))
        .drawBehind {
            val w = (if (turn) 2 else 1).dp.toPx()
            drawRoundRect(if (turn) ring.copy(alpha = breath?.value ?: 1f) else GK.hair, Offset(w / 2, w / 2), Size(size.width - w, size.height - w), CornerRadius(12.dp.toPx() - w / 2), style = Stroke(w))
        }.padding(horizontal = 10.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(7.dp)) {
        SeatShape(seat, 14.dp)
        Text(name, Modifier.weight(1f, fill = false), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = if (me) Y.ink else Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}
