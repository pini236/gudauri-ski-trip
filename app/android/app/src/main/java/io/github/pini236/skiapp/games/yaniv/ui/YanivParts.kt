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

/** The blue printed cloth: a field of small flowers and dots, two borders, one warm lamp over the lower middle, a dark vignette. */
@Composable
internal fun Cloth() {
    Canvas(Modifier.fillMaxSize()) {
        drawRect(Brush.verticalGradient(0f to Y.clothDeep, .55f to Y.cloth, 1f to Y.clothDeep), size = size)
        val step = 52.dp.toPx(); val ink = Y.cream.copy(alpha = .07f)
        var y = step / 2f; var row = 0
        while (y < size.height) {
            var x = if (row % 2 == 0) step / 2f else step; 
            while (x < size.width) {
                drawCircle(ink, 3.dp.toPx(), Offset(x, y))
                for (k in 0 until 4) { val a = k * Math.PI / 2; drawCircle(ink, 2.dp.toPx(), Offset(x + (9.dp.toPx() * Math.cos(a)).toFloat(), y + (9.dp.toPx() * Math.sin(a)).toFloat())) }
                x += step
            }
            y += step / 2f; row++
        }
        drawLine(Y.cream.copy(alpha = .14f), Offset(0f, 8.dp.toPx()), Offset(size.width, 8.dp.toPx()), 2f)
        drawLine(Y.cream.copy(alpha = .14f), Offset(0f, size.height - 8.dp.toPx()), Offset(size.width, size.height - 8.dp.toPx()), 2f)
        drawRect(Brush.radialGradient(listOf(Y.amber.copy(alpha = .20f), Color.Transparent), Offset(size.width / 2f, size.height * .72f), size.width * .9f), size = size)
        drawRect(Brush.radialGradient(listOf(Color.Transparent, Y.night.copy(alpha = .55f)), Offset(size.width / 2f, size.height / 2f), size.height * .75f), size = size)
    }
}

@Composable
internal fun Pill(label: String, family: FontFamily, onClick: () -> Unit) {
    Text(label, Modifier.height(44.dp).clip(RoundedCornerShape(22.dp)).border(1.dp, Y.cream.copy(alpha = .5f), RoundedCornerShape(22.dp))
        .semantics { role = Role.Button }.clickable { onClick() }.padding(horizontal = 16.dp, vertical = 12.dp), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Y.cream, maxLines = 1)
}

@Composable
internal fun SumLabel(sum: Int, callable: Boolean, family: FontFamily) {
    val hs = stringResource(R.string.yaniv_u_handsum)
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Text("$sum", Modifier.semantics { contentDescription = "$hs $sum" }, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 27.sp, color = if (callable) Y.cream else Y.cream.copy(alpha = .55f))
    }
}

@Composable
internal fun cardName(code: String): String {
    if (Yaniv.isJoker(code)) return stringResource(R.string.yaniv_suit_x)
    val suit = stringResource(when (code[1]) { 'S' -> R.string.yaniv_suit_s; 'H' -> R.string.yaniv_suit_h; 'D' -> R.string.yaniv_suit_d; else -> R.string.yaniv_suit_c })
    val rank = when (code[0]) { 'T' -> "10"; else -> code[0].toString() }
    return stringResource(R.string.yaniv_card_a11y, rank, suit)
}

/** A bottom sheet on a dark scrim; a tap on the scrim or the back button closes it. */
@Composable
internal fun Sheet(family: FontFamily, title: String, onClose: () -> Unit, content: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize().background(Y.night.copy(alpha = .6f)).clickable(indication = null, interactionSource = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }) { onClose() }) {
        Column(Modifier.align(Alignment.BottomCenter).fillMaxWidth().clip(RoundedCornerShape(topStart = 20.dp, topEnd = 20.dp)).background(Y.clothDeep)
            .border(1.dp, Y.cream.copy(alpha = .25f), RoundedCornerShape(topStart = 20.dp, topEnd = 20.dp)).pointerInput(Unit) { detectTapGestures { } }
            .navigationBarsPadding().padding(16.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(title, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = Y.cream)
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

/** A sheet row of the round table: the gains per seat per round, then the totals; zeros in amber, a caught caller in red. */
@Composable
internal fun RoundTable(history: List<RoundRec>, names: List<String>, totals: List<Int>, family: FontFamily) {
    val n = names.size
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Row(Modifier.fillMaxWidth()) {
                Text("", Modifier.width(26.dp))
                for (i in 0 until n) Text(names[i], Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = Y.cream.copy(alpha = .8f), maxLines = 1, overflow = TextOverflow.Ellipsis, textAlign = TextAlign.Center)
            }
            history.forEachIndexed { ri, h ->
                Row(Modifier.fillMaxWidth()) {
                    Text("${ri + 1}", Modifier.width(26.dp), fontFamily = family, fontSize = 12.sp, color = Y.cream.copy(alpha = .6f))
                    for (i in 0 until n) {
                        val g = h.gains.getOrNull(i)
                        val col = when { g == null -> Y.cream.copy(alpha = .3f); g == 0 -> Y.amber; h.assaf && i == h.caller -> Y.red; else -> Y.cream }
                        Text(g?.toString() ?: "–", Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = col, textAlign = TextAlign.Center)
                    }
                }
            }
            Row(Modifier.fillMaxWidth().padding(top = 6.dp)) {
                Text("Σ", Modifier.width(26.dp), fontFamily = family, fontSize = 13.sp, color = Y.cream.copy(alpha = .7f))
                for (i in 0 until n) Text("${totals[i]}", Modifier.weight(1f), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 17.sp, color = Y.cream, textAlign = TextAlign.Center)
            }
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
            if (done) Text(if (over) stringResource(R.string.yaniv_u_cont) else stringResource(R.string.yaniv_u_next), Modifier.padding(top = 10.dp).clip(RoundedCornerShape(28.dp)).background(Y.cream).semantics { role = Role.Button }.clickable { onNext() }.padding(horizontal = 36.dp, vertical = 14.dp),
                fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = Y.ink)
        }
    }
}

/** The end: who won, the standings with the wheels, and one tap to play again. */
@Composable
internal fun EndLayer(totals: List<Int>, outs: List<Boolean>, rounds: Int, names: List<String>, winner: Int, fonts: YFonts, onNewGame: () -> Unit, onExit: () -> Unit) {
    val n = names.size
    Box(Modifier.fillMaxSize().background(Y.night.copy(alpha = .9f)).pointerInput(Unit) { detectTapGestures { } }) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            VSpace(30)
            Text(if (winner == 0) stringResource(R.string.yaniv_u_won) else stringResource(R.string.yaniv_winner_is, names[winner]), Modifier.rotate(-3f).clip(RoundedCornerShape(14.dp)).background(Y.cream).padding(horizontal = 28.dp, vertical = 14.dp),
                fontFamily = fonts.shout, fontSize = 40.sp, color = Y.redDeep, textAlign = TextAlign.Center)
            VSpace(26)
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                val order = (0 until n).sortedWith(compareBy({ outs[it] }, { totals[it] }))
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    order.forEachIndexed { place, seat ->
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                            Text("${place + 1}", Modifier.width(28.dp), fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 20.sp, color = Y.cream)
                            SeatShape(seat, 18.dp)
                            Text(if (seat == 0) stringResource(R.string.yaniv_u_me) else names[seat], Modifier.padding(start = 8.dp).weight(1f), fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            NumberWheels(totals[seat].toFloat(), Modifier.width(96.dp).height(46.dp), wheels = 3, numeralSp = 30.sp, family = fonts.body, paper = if (outs[seat]) Color(0xFFC9C3B2) else Y.paper)
                        }
                    }
                }
                Text("${stringResource(R.string.yaniv_u_rounds)}: $rounds", fontFamily = fonts.body, fontSize = 14.sp, color = Y.cream.copy(alpha = .7f))
            }
            Text(stringResource(R.string.yaniv_u_again), Modifier.clip(RoundedCornerShape(28.dp)).background(Y.cream).semantics { role = Role.Button }.clickable { onNewGame() }.padding(horizontal = 40.dp, vertical = 14.dp), fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = Y.ink)
            VSpace(8)
            Text(stringResource(R.string.yaniv_u_exit), Modifier.clip(RoundedCornerShape(28.dp)).semantics { role = Role.Button }.clickable { onExit() }.padding(horizontal = 40.dp, vertical = 12.dp), fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream)
        }
    }
}
