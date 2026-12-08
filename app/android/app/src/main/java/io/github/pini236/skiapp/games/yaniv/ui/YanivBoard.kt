package io.github.pini236.skiapp.games.yaniv.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.game.GamesMemory
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.Scoreboard
import io.github.pini236.skiapp.games.yaniv.Yaniv
import io.github.pini236.skiapp.telemetry.Telemetry
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private const val MODE = "real"

/**
 * Real cards, we keep score: no cards and no bots. Who called, each hand's total, and the same engine path (scoreFromSums) gives the
 * round: the wheels turn, a caught caller is stamped, undo takes the last round back. Seats are shapes, or the typed names.
 */
@Composable
fun YanivBoard(b: Scoreboard, names: List<String>, store: YanivStore, fonts: YFonts, haptics: Haptics, sounds: YanivSounds, onNewGame: () -> Unit, onExit: () -> Unit) {
    val n = b.n; val g = b.g; val fam = fonts.body
    val ver = remember { mutableIntStateOf(0) }
    ver.intValue
    var caller by remember { mutableIntStateOf(-1) }
    val sums = remember { mutableStateListOf<String>().also { l -> repeat(n) { l.add("") } } }
    val changes = remember { mutableStateListOf<String?>().also { l -> repeat(n) { l.add(null) } } }
    var stamp by remember { mutableIntStateOf(0) }
    var sheet by remember { mutableStateOf<String?>(null) }
    val bank = remember { WheelBank(n, List(n) { g.players[it].total }) }
    val scope = rememberCoroutineScope()
    val calm = store.calm
    val fx = remember {
        object : WheelFx {
            var last = 0L
            override fun point(seat: Int, up: Boolean, tenth: Boolean, kind: WheelKind, k: Int) { val now = System.nanoTime() / 1_000_000; if (now - last >= 38) { if (up) sounds.wheelTick(k) else sounds.wheelDown(k); last = now } }
            override fun stop(seat: Int, kind: WheelKind) { sounds.wheelStop(); haptics.thud(.5f) }
        }
    }
    val ctx = LocalContext.current
    var counted by remember { mutableStateOf(false) }       // a game taken back by undo and finished again is one game
    LaunchedEffect(Unit) { if (b.history.isEmpty()) { Telemetry.event("game_start", mapOf("game" to "yaniv", "mode" to "real_cards", "seats" to n)); GamesMemory.markStarted(ctx, "yaniv") } }
    BackHandler { sheet = if (sheet == null) "pause" else null }

    val active = (0 until n).filter { !g.players[it].out }
    val over = b.winner != null
    val maxHand = g.opts.yanivAt
    val parsed = active.associateWith { sums[it].toIntOrNull() }
    val callerOver = caller >= 0 && (parsed[caller] ?: 0) > maxHand
    val ready = caller in active && active.all { parsed[it] != null } && !callerOver
    val totals = List(n) { g.players[it].total }
    val outs = List(n) { g.players[it].out }

    fun record() {
        val r = b.submit(caller, active.associateWith { parsed[it] ?: 0 }) ?: return
        store.saveGame(MODE, b.toJson())
        Telemetry.event("game_round", mapOf("game" to "yaniv", "mode" to "real_cards", "seats" to n, "round" to b.history.size, "called" to (if (r.assaf) "assaf" else "yaniv")))
        caller = -1; for (i in 0 until n) sums[i] = ""
        ver.intValue++
        scope.launch {
            stamp = if (r.assaf) 2 else 1
            if (r.assaf) { sounds.assaf(); haptics.thud(1f) } else { sounds.callNotes(); haptics.click(.9f) }
            for (seat in r.order) {
                val gain = r.gains[seat] ?: 0; val before = r.before[seat] ?: continue
                changes[seat] = if (gain > 0) "+$gain" else "0"
                if (gain > 0) bank.turn(seat, before + gain, if (seat == r.caller && r.assaf) WheelKind.THIRTY else WheelKind.UP, fx, calm) else sounds.zero()
                r.landings.firstOrNull { it.p == seat }?.let { sounds.landingBell(); delay(250); bank.turn(seat, it.to, WheelKind.DOWN, fx, calm) }
                if (seat in r.out) { sounds.wheelLock(); sounds.out() }
            }
            for (i in 0 until n) bank.snap(i, g.players[i].total)
            if (b.winner != null) {
                sounds.win(); store.clearGame(MODE)
                if (!counted) { counted = true; store.record = store.record.finished(YSetup.MODE_REAL, b.winner) }
                Telemetry.event("game_end", mapOf("game" to "yaniv", "mode" to "real_cards", "seats" to n, "rounds" to b.history.size, "result" to "finished"))
                sheet = "end"
            }
            delay(1800); stamp = 0
        }
    }

    Box(Modifier.fillMaxSize().background(Y.clothDeep)) {
        Cloth()
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(vertical = 6.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                Pill(stringResource(R.string.yaniv_u_pause), fam) { sheet = "pause" }
                Text(stringResource(R.string.yaniv_sb_dealer, names[b.dealer]), Modifier.weight(1f).padding(horizontal = 8.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .85f), textAlign = TextAlign.Center)
                Pill(stringResource(R.string.yaniv_u_table), fam) { sheet = "table" }
            }
            ScoreStrip(bank, names, totals, outs, g.opts.limit, fam, stringResource(R.string.yaniv_u_me), changes.toList()) { i -> "${names[i]} ${totals[i]}" }
            Box(Modifier.fillMaxWidth().height(70.dp), contentAlignment = Alignment.Center) {
                if (stamp == 1) Text(stringResource(R.string.yaniv_u_yaniv), Modifier.rotate(-4f).clip(RoundedCornerShape(12.dp)).background(Y.cream).padding(horizontal = 24.dp, vertical = 6.dp), fontFamily = fonts.shout, fontSize = 38.sp, color = Y.redDeep)
                if (stamp == 2) Text(stringResource(R.string.yaniv_u_assaf), Modifier.rotate(5f).clip(RoundedCornerShape(12.dp)).background(Y.red).padding(horizontal = 24.dp, vertical = 6.dp), fontFamily = fonts.shout, fontSize = 44.sp, color = Y.cream)
            }
            // who called
            Text(stringResource(R.string.yaniv_sb_who), Modifier.padding(horizontal = 16.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f))
            Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                for (i in active) {
                    val on = caller == i
                    Row(Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(24.dp)).background(if (on) Y.cream else Color.Transparent).border(1.dp, Y.cream.copy(alpha = .45f), RoundedCornerShape(24.dp))
                        .semantics { role = Role.RadioButton }.clickable { caller = i; sounds.pick() }.padding(horizontal = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                        SeatShape(i, 14.dp)
                        Text(names[i], Modifier.padding(start = 4.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = if (on) Y.ink else Y.cream, maxLines = 1)
                    }
                }
            }
            // the hand totals, seat by seat
            Text(stringResource(R.string.yaniv_sb_sums), Modifier.padding(horizontal = 16.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f))
            for (i in active) {
                val bad = i == caller && callerOver
                Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp).height(52.dp).clip(RoundedCornerShape(12.dp)).background(Y.cream.copy(alpha = .08f)).border(if (bad) 2.dp else 0.dp, if (bad) Y.red else Color.Transparent, RoundedCornerShape(12.dp)).padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    SeatShape(i, 18.dp)
                    Text(names[i], Modifier.padding(horizontal = 10.dp).weight(1f), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Y.cream, maxLines = 1)
                    if (bad) Text(stringResource(R.string.yaniv_sb_over, maxHand), Modifier.padding(end = 8.dp), fontFamily = fam, fontSize = 12.sp, color = Y.red)
                    BasicTextField(sums[i], { v -> sums[i] = v.filter { it.isDigit() }.take(3) }, Modifier.width(70.dp).clip(RoundedCornerShape(8.dp)).background(Y.paper).padding(8.dp),
                        singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        textStyle = TextStyle(fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 22.sp, color = Y.ink, textAlign = TextAlign.Center), cursorBrush = SolidColor(Y.ink))
                }
            }
            Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                if (b.canUndo()) Text(stringResource(R.string.yaniv_u_undo), Modifier.height(52.dp).clip(RoundedCornerShape(26.dp)).border(1.dp, Y.cream.copy(alpha = .5f), RoundedCornerShape(26.dp)).semantics { role = Role.Button }
                    .clickable { b.undoLast(); store.saveGame(MODE, b.toJson()); scope.launch { for (i in 0 until n) bank.snap(i, g.players[i].total); for (i in 0 until n) changes[i] = null }; ver.intValue++ }.padding(horizontal = 20.dp, vertical = 14.dp),
                    fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Y.cream)
                Text(stringResource(R.string.yaniv_sb_save), Modifier.weight(1f).height(52.dp).clip(RoundedCornerShape(26.dp)).background(if (ready) Y.red else Y.cream.copy(alpha = .2f)).semantics { role = Role.Button }
                    .clickable(enabled = ready) { record() }.padding(vertical = 14.dp), fontFamily = fonts.shout, fontSize = 22.sp, color = if (ready) Y.cream else Y.cream.copy(alpha = .5f), textAlign = TextAlign.Center)
            }
        }
        when (sheet) {
            "pause" -> Sheet(fam, stringResource(R.string.yaniv_u_pause), { sheet = null }) {
                SheetRow(stringResource(R.string.yaniv_u_cont), fam) { sheet = null }
                Toggle(stringResource(R.string.yaniv_u_calm), store.calm, fam) { store.calm = it; ver.intValue++ }
                SheetRow(stringResource(R.string.yaniv_u_newgame), fam) { sheet = null; store.clearGame(MODE); onNewGame() }
                SheetRow(stringResource(R.string.yaniv_u_exit), fam) { sheet = null; onExit() }
            }
            "table" -> Sheet(fam, stringResource(R.string.yaniv_u_table), { sheet = null }) { RoundTable(b.history, names, totals, fam) }
            "end" -> EndLayer(totals, outs, b.history.size, names, b.winner ?: 0, fonts, onNewGame = { store.clearGame(MODE); onNewGame() }, onExit = { store.clearGame(MODE); onExit() })
        }
    }
}
