package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.games.yaniv.Reveal
import io.github.pini236.skiapp.games.yaniv.Yaniv
import io.github.pini236.skiapp.games.yaniv.YanivSession
import io.github.pini236.skiapp.games.yaniv.Scoreboard
import io.github.pini236.skiapp.games.yaniv.RoundRec

@Composable internal fun VSpace(h: Int) = Spacer(Modifier.height(h.dp))

/**
 * The blue printed cloth (design/games-page/project/Cloth.dc.html): a field of four-petal flowers and dots in cream at 8 percent on a
 * 52 dp grid, a printed border (a zigzag between two lines) at the top and the bottom, one warm lamp over the lower middle and a dark
 * vignette. [medallion]: the round medallion where the deck and the throws meet, centred at that fraction of the height (null: none;
 * the table draws its own in the middle of the table, [Medallion]).
 */
@Composable
internal fun Cloth(medallion: Float? = .56f) {
    Spacer(Modifier.fillMaxSize().drawWithCache {
        // built once per size: the two borders and the light; nothing is allocated while drawing
        val line = Y.cream.copy(alpha = .3f)
        fun zig(top: Float) = Path().apply {
            val zs = 4.dp.toPx(); var zx = 0f; var up = true
            moveTo(0f, top + 11.dp.toPx())
            while (zx < size.width) { zx += zs; lineTo(zx, top + (if (up) 5 else 11).dp.toPx()); up = !up }
        }
        val tops = floatArrayOf(6.dp.toPx(), size.height - 22.dp.toPx())
        val zigs = tops.map { zig(it) }
        val lamp = Brush.radialGradient(listOf(Y.amber.copy(alpha = .17f), Color.Transparent), Offset(size.width / 2f, size.height * .66f), size.width * .78f)
        val vignette = Brush.radialGradient(0f to Color.Transparent, .42f to Color.Transparent, 1f to Y.night.copy(alpha = .66f), center = Offset(size.width / 2f, size.height / 2f), radius = size.height * .62f)
        val step = 52.dp.toPx(); val ink = Y.cream.copy(alpha = .08f)
        val rx = 3.4.dp.toPx(); val ry = 7.dp.toPx(); val off = 9.dp.toPx(); val c1 = 2.6.dp.toPx(); val c2 = 1.8.dp.toPx()
        val stroke = Stroke(1.4.dp.toPx()); val hair = 1.dp.toPx()
        onDrawBehind {
            drawRect(Y.cloth)
            var y = 0f
            while (y < size.height + step) {
                var x = 0f
                while (x < size.width + step) {
                    val cx = x + step / 2f; val cy = y + step / 2f
                    drawOval(ink, Offset(cx - rx, cy - off - ry), Size(2 * rx, 2 * ry)); drawOval(ink, Offset(cx - rx, cy + off - ry), Size(2 * rx, 2 * ry))
                    drawOval(ink, Offset(cx - off - ry, cy - rx), Size(2 * ry, 2 * rx)); drawOval(ink, Offset(cx + off - ry, cy - rx), Size(2 * ry, 2 * rx))
                    drawCircle(ink, c1, Offset(cx, cy)); drawCircle(ink, c2, Offset(x, y))
                    x += step
                }
                y += step
            }
            for (k in 0..1) {
                val t = tops[k]
                drawLine(line, Offset(0f, t), Offset(size.width, t), hair); drawLine(line, Offset(0f, t + 16.dp.toPx()), Offset(size.width, t + 16.dp.toPx()), hair)
                drawPath(zigs[k], line, style = stroke)
            }
            medallion?.let { drawMedallion(Offset(size.width / 2f, size.height * it)) }
            drawRect(lamp); drawRect(vignette)
        }
    })
}

/** The medallion, "the middle of the table": a hairline ring (330 dp), a dashed ring inside it and a garland of petals between them. */
internal fun DrawScope.drawMedallion(c: Offset) {
    val r1 = 165.dp.toPx(); val r2 = 148.dp.toPx()
    drawCircle(Y.cream.copy(alpha = .14f), r1, c, style = Stroke(1.dp.toPx()))
    drawCircle(Y.cream.copy(alpha = .12f), r2, c, style = Stroke(1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(5.dp.toPx(), 4.dp.toPx()))))
    val petal = Y.cream.copy(alpha = .06f)
    val pr = 128.dp.toPx(); val pw = 5.dp.toPx(); val ph = 12.dp.toPx()
    for (k in 0 until 20) {
        val a = (k * 18f)
        rotate(a, c) { drawOval(petal, Offset(c.x - pw, c.y - pr - ph), Size(2 * pw, 2 * ph)) }
    }
    drawCircle(Y.cream.copy(alpha = .1f), 108.dp.toPx(), c, style = Stroke(1.dp.toPx()))
}

/** The medallion alone, centred in its box: the table's middle, where the deck and the pile lie. */
@Composable
internal fun Medallion(modifier: Modifier) {
    Canvas(modifier) { drawMedallion(Offset(size.width / 2f, size.height / 2f)) }
}

/** The hand's total beside the sort control: an outlined dark box with cream numerals; a cream block with ink when a call is possible. */
@Composable
internal fun SumLabel(sum: Int, callable: Boolean, family: FontFamily) {
    val hs = stringResource(R.string.yaniv_u_handsum)
    val shape = RoundedCornerShape(16.dp)
    Box(Modifier.heightIn(min = 60.dp).widthIn(min = 64.dp).clip(shape).background(if (callable) Y.cream else GK.veil).border(1.dp, if (callable) Y.cream else GK.hair, shape)
        .clearAndSetSemantics { contentDescription = "$hs $sum" }.padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
            Text("$sum", fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 27.sp, color = if (callable) Y.ink else Y.cream, style = androidx.compose.ui.text.TextStyle(fontFeatureSettings = "tnum"))
        }
    }
}

@Composable
internal fun cardName(code: String): String {
    if (Yaniv.isJoker(code)) return stringResource(R.string.yaniv_suit_x)
    val suit = stringResource(when (code[1]) { 'S' -> R.string.yaniv_suit_s; 'H' -> R.string.yaniv_suit_h; 'D' -> R.string.yaniv_suit_d; else -> R.string.yaniv_suit_c })
    val rank = when (code[0]) { 'T' -> "10"; else -> code[0].toString() }
    return stringResource(R.string.yaniv_card_a11y, rank, suit)
}

/** A bottom sheet on a dark scrim (deep cloth, a hairline top edge, radius 24); a tap on the scrim or the back button closes it. */
@Composable
internal fun Sheet(family: FontFamily, title: String, onClose: () -> Unit, content: @Composable () -> Unit) {
    val shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp)
    Box(Modifier.fillMaxSize().background(Y.night.copy(alpha = .6f)).clickable(indication = null, interactionSource = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }) { onClose() }) {
        Column(Modifier.align(Alignment.BottomCenter).fillMaxWidth().clip(shape).background(Y.clothDeep)
            .drawBehind { drawLine(Y.cream.copy(alpha = .4f), Offset(24.dp.toPx(), 0f), Offset(size.width - 24.dp.toPx(), 0f), 1.dp.toPx()) }
            .pointerInput(Unit) { detectTapGestures { } }
            .navigationBarsPadding().verticalScroll(rememberScrollState()).padding(start = 16.dp, end = 16.dp, top = 20.dp, bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(title, Modifier.padding(bottom = 4.dp), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 20.sp, color = Y.cream)
            content()
        }
    }
}

@Composable
internal fun SheetRow(label: String, family: FontFamily, onClick: () -> Unit) {
    Text(label, Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(12.dp)).background(Y.cream.copy(alpha = .10f)).semantics { role = Role.Button }.clickable { onClick() }.padding(horizontal = 14.dp, vertical = 13.dp),
        fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream)
}

@Composable
internal fun Toggle(label: String, on: Boolean, family: FontFamily, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(12.dp)).background(Y.cream.copy(alpha = .06f))
        .semantics { role = Role.Switch; contentDescription = label; stateDescription = if (on) "on" else "off" }.clickable { onChange(!on) }.padding(horizontal = 14.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream)
        Box(Modifier.size(46.dp, 26.dp).clip(RoundedCornerShape(13.dp)).background(if (on) Y.red else Y.cream.copy(alpha = .25f)).padding(3.dp)) {
            Box(Modifier.size(20.dp).align(if (on) Alignment.CenterEnd else Alignment.CenterStart).clip(RoundedCornerShape(10.dp)).background(Y.cream))
        }
    }
}

/**
 * The round table sheet (score README, "Full"): the windows in a grid with places and the last round's change, then every round's gains
 * per seat in seat order from the start side (me first), the totals last; zeros in amber, a caught caller in red.
 */
@Composable
internal fun RoundTable(history: List<RoundRec>, names: List<String>, totals: List<Int>, outs: List<Boolean>, limit: Int, family: FontFamily) {
    val n = names.size
    val last = history.lastOrNull()
    val prev = if (history.size >= 2) history[history.size - 2].after else List(n) { 0 }
    val changes: List<String?> = List(n) { i ->
        val l = last ?: return@List null
        val g = l.gains.getOrNull(i) ?: return@List null
        val after = l.after.getOrNull(i); val before = prev.getOrNull(i) ?: 0
        val gain = if (g > 0) "+$g" else "0"
        if (l.landing && after != null && after != before + g) "$gain ○ ${after - before - g}".replace("-", "−") else gain
    }
    FullView(totals, names, outs, limit, family, changes, caught = last?.takeIf { it.assaf }?.caller)
    if (history.isEmpty()) return
    val head = Y.cream.copy(alpha = .7f)
    Column(Modifier.padding(top = 14.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            Text(stringResource(R.string.yaniv_u_round), Modifier.width(52.dp), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = head)
            for (i in 0 until n) Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                SeatShape(i, 14.dp)
                Text(names[i], fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Y.cream.copy(alpha = .85f), maxLines = 1, overflow = TextOverflow.Ellipsis, textAlign = TextAlign.Center)
            }
        }
        Box(Modifier.fillMaxWidth().padding(vertical = 4.dp).height(1.dp).background(Y.cream.copy(alpha = .25f)))
        history.forEachIndexed { ri, h ->
            Row(Modifier.fillMaxWidth()) {
                Text("${ri + 1}", Modifier.width(52.dp), fontFamily = family, fontSize = 13.sp, color = head)
                for (i in 0 until n) {
                    val g = h.gains.getOrNull(i)
                    val col = when { g == null -> Y.cream.copy(alpha = .3f); h.assaf && i == h.caller -> Y.red; g == 0 -> Y.amber; else -> Y.cream }
                    Text(g?.toString() ?: "–", Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = col, textAlign = TextAlign.Center)
                }
            }
        }
        Row(Modifier.fillMaxWidth().padding(top = 6.dp)) {
            Text(stringResource(R.string.yaniv_u_total), Modifier.width(52.dp), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp, color = Y.cream)
            for (i in 0 until n) Text("${totals[i]}", Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = Y.cream, textAlign = TextAlign.Center)
        }
    }
}

/**
 * The reveal on a dark scrim: the call's stamp, the hands one by one with their sums (the caller first), the red stamp for an Assaf, and a
 * button when the wheels have turned. The wheels themselves stay in the strip above.
 */
@Composable
internal fun RevealLayer(r: Reveal, names: List<String>, shown: Int, stamp: Int, done: Boolean, over: Boolean, winner: Int, fonts: YFonts, calm: Boolean, onNext: () -> Unit) {
    Box(Modifier.fillMaxSize().background(Y.night.copy(alpha = .78f)).pointerInput(Unit) { detectTapGestures { } }) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(top = 140.dp, start = 14.dp, end = 14.dp, bottom = 16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.height(86.dp), contentAlignment = Alignment.Center) {
                if (stamp >= 1) Text(stringResource(R.string.yaniv_u_yaniv), Modifier.rotate(-4f).clip(RoundedCornerShape(12.dp)).background(Y.cream).padding(horizontal = 26.dp, vertical = 8.dp), fontFamily = fonts.shout, fontSize = 46.sp, color = Y.redDeep)
                if (stamp >= 2) Text(stringResource(R.string.yaniv_u_assaf), Modifier.rotate(5f).clip(RoundedCornerShape(12.dp)).background(Y.red).padding(horizontal = 26.dp, vertical = 10.dp), fontFamily = fonts.shout, fontSize = 56.sp, color = Y.cream)
            }
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                for ((idx, seat) in r.order.withIndex()) {
                    if (idx >= shown) break
                    val hand = r.hands?.get(seat) ?: emptyList()
                    val caught = seat == r.caller && r.assaf && stamp >= 2
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Y.cream.copy(alpha = .07f)).border(if (caught) 2.dp else 0.dp, if (caught) Y.red else Color.Transparent, RoundedCornerShape(12.dp)).padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                            SeatShape(seat, 16.dp)
                            Text(names[seat], Modifier.padding(horizontal = 8.dp).width(64.dp), fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(3.dp)) { hand.forEach { CardFace(it, 36.dp, fonts.body) } }
                            Text("${r.sums[seat] ?: 0}", fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 24.sp, color = if (seat in r.lowest || (!r.assaf && seat == r.caller)) Y.amber else Y.cream)
                        }
                    }
                }
            }
            if (done) BtnC(if (over) stringResource(R.string.yaniv_u_cont) else stringResource(R.string.yaniv_u_next), fonts.body, Modifier.padding(top = 10.dp)) { onNext() }
        }
    }
}

/** The end: who won as a stamp, the full view of the wheels (seats that are out are grey), and one tap to play again. */
@Composable
internal fun EndLayer(totals: List<Int>, outs: List<Boolean>, rounds: Int, names: List<String>, winner: Int, limit: Int, fonts: YFonts, onNewGame: () -> Unit, onExit: () -> Unit) {
    Box(Modifier.fillMaxSize().background(Y.night.copy(alpha = .9f)).pointerInput(Unit) { detectTapGestures { } }) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(horizontal = 16.dp, vertical = 20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            VSpace(24)
            StampTitle(if (winner == 0) stringResource(R.string.yaniv_u_won) else stringResource(R.string.yaniv_winner_is, names[winner]), fonts, textSize = 40.sp)
            VSpace(28)
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                FullView(totals, names, outs, limit, fonts.body)
                Text("${stringResource(R.string.yaniv_u_rounds)}: $rounds", fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Y.cream.copy(alpha = .75f))
            }
            VSpace(12)
            BtnC(stringResource(R.string.yaniv_u_again), fonts.body) { onNewGame() }
            Text(stringResource(R.string.yaniv_u_exit), Modifier.padding(top = 6.dp).heightIn(min = 48.dp).semantics { role = Role.Button }.clickable { onExit() }.padding(horizontal = 40.dp, vertical = 13.dp),
                fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream)
        }
    }
}
