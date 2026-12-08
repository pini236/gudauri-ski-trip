package io.github.pini236.skiapp.games.yaniv.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.FxPrefs
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.game.GamesMemory
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.Action
import io.github.pini236.skiapp.games.yaniv.Ev
import io.github.pini236.skiapp.games.yaniv.Phase
import io.github.pini236.skiapp.games.yaniv.Reveal
import io.github.pini236.skiapp.games.yaniv.Yaniv
import io.github.pini236.skiapp.games.yaniv.YanivSession
import io.github.pini236.skiapp.i18n.Lang
import io.github.pini236.skiapp.telemetry.Telemetry
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

private const val MODE = "bots"

/** The table against the phone's players: the hand, the deck and the pile, the strip of number wheels, the call, the reveal and the end. */
@Composable
fun YanivTable(
    s: YanivSession, names: List<String>, store: YanivStore, fonts: YFonts, haptics: Haptics, sounds: YanivSounds,
    resumed: Boolean, onNewGame: () -> Unit, onExit: () -> Unit,
) {
    val ctx = LocalContext.current
    val lang = remember { Lang.current(ctx.resources).tag }
    val g = s.g
    val n = s.n
    val ver = remember { mutableIntStateOf(0) }
    fun bump() { ver.intValue++ }
    val sel = remember { mutableStateListOf<String>() }
    var sheet by remember { mutableStateOf<String?>(null) }
    var rv by remember { mutableStateOf<Reveal?>(null) }
    var rvShown by remember { mutableIntStateOf(0) }
    var rvStamp by remember { mutableIntStateOf(0) }       // 0 none, 1 the call, 2 Assaf
    var rvDone by remember { mutableStateOf(false) }
    var bubble by remember { mutableStateOf<Pair<Int, String>?>(null) }
    var slapLeft by remember { mutableIntStateOf(0) }       // milliseconds left in my slapdown window (0: none)
    var hintOn by remember { mutableStateOf(false) }
    val changes = remember { mutableStateListOf<String?>().also { l -> repeat(n) { l.add(null) } } }
    val bank = remember { WheelBank(n, List(n) { g.players[it].total }) }
    val calm = store.calm
    val left = store.leftHand
    val scope = rememberCoroutineScope()
    ver.intValue // read: the table redraws when the game changes

    val fx = remember {
        object : WheelFx {
            var lastSnd = 0L; var lastHap = 0L
            override fun point(seat: Int, up: Boolean, tenth: Boolean, kind: WheelKind, k: Int) {
                val now = System.nanoTime() / 1_000_000
                when (kind) {
                    WheelKind.THIRTY -> { if (tenth) { sounds.wheelTen(k / 10); if (k / 10 >= 3) haptics.thud(1f) } else if (now - lastSnd >= 28) { sounds.wheelTick(k); lastSnd = now } }
                    WheelKind.DOWN -> if (now - lastSnd >= 38) { sounds.wheelDown(k); lastSnd = now }
                    WheelKind.UP -> if (now - lastSnd >= 38) { if (tenth) sounds.wheelTok() else sounds.wheelTick(k); lastSnd = now }
                }
                if (seat == 0 && kind != WheelKind.THIRTY && now - lastHap >= 64) { haptics.tick(.35f); lastHap = now }
            }
            override fun stop(seat: Int, kind: WheelKind) { sounds.wheelStop(); if (seat == 0) haptics.thud(.6f) }
        }
    }

    // read fresh each time: the reveal runs in a coroutine that outlives the composition that started it
    fun isOver() = s.finished || g.players[0].out
    fun winnerNow(): Int = g.winner ?: (0 until n).minByOrNull { g.players[it].total } ?: 0
    val over = isOver()
    val winnerSeat = winnerNow()
    fun save() { if (!isOver()) store.saveGame(MODE, s.toJson()) else store.clearGame(MODE) }
    fun say(seat: Int, event: String) {
        if (lang != "he" && lang != "en") return
        val persona = s.personas.getOrNull(seat) ?: return
        if (!s.spoke.add(seat) && event != "champ") return
        val res = YanivRes.LINES["$persona.$event"] ?: return
        bubble = seat to ctx.getString(res)
    }
    fun play(evs: List<Ev>, by: Int) {
        for (e in evs) when (e) {
            is Ev.Thrown -> { sounds.put(e.cards.size); if (by == 0) haptics.click(.7f) }
            is Ev.Draw -> sounds.take()
            is Ev.Pick -> sounds.take()
            is Ev.Reshuffle -> sounds.shuffle()
            is Ev.SlapWindow -> if (by == 0) { sounds.slapOpen(); slapLeft = 2500 }
            is Ev.Slapped -> { sounds.slap(); haptics.click(1f); if (by != 0 && s.rnd.nextInt(10) < 6) say(by, "slap") }
            else -> {}
        }
    }
    suspend fun playReveal(r: Reveal) {
        rv = r; rvShown = 0; rvStamp = 0; rvDone = false; sel.clear(); slapLeft = 0
        val order = r.order
        delay(250)
        sounds.callNotes(); haptics.click(.9f); delay(250); sounds.stamp(); haptics.thud(.8f); rvStamp = 1
        if (r.caller != 0) say(r.caller, "call")
        delay(if (calm) 300 else 900)
        for ((idx, seat) in order.withIndex()) {
            if (idx == order.lastIndex && order.size > 2) { sounds.heart(); delay(400); delay(240) }
            rvShown = idx + 1
            val hand = r.hands?.get(seat) ?: emptyList()
            var run = 0
            for (c in hand) { run += Yaniv.value(c); sounds.flipTick(run); delay(if (calm) 30 else 90) }
            delay(if (calm) 200 else 600)
        }
        if (r.assaf) {
            delay(240); rvStamp = 2; sounds.assaf(); haptics.thud(1f); delay(if (calm) 400 else 1200)
            r.catchers.drop(1).forEach { sounds.secondCatcher(); haptics.thud(.7f); delay(250) }
            if (r.caller != 0) say(r.caller, "caught")
            r.lowest.firstOrNull { it != 0 }?.let { say(it, "catch") }
        } else { sounds.safe(); delay(700); if (r.caller != 0) say(r.caller, "win") }
        // the wheels, the caller first
        val seats = r.order
        for (seat in seats) {
            val before = r.before[seat] ?: continue
            val gain = r.gains[seat] ?: 0
            val land = r.landings.firstOrNull { it.p == seat }
            changes[seat] = if (gain > 0) "+$gain" else "0"
            if (seat == r.caller && r.assaf) {
                val own = r.sums[seat] ?: 0
                if (own > 0) bank.turn(seat, before + own, WheelKind.UP, fx, calm)
                delay(190)
                bank.turn(seat, before + gain, WheelKind.THIRTY, fx, calm)
            } else if (gain > 0) bank.turn(seat, before + gain, WheelKind.UP, fx, calm)
            else { sounds.zero(); delay(160) }
            if (land != null) { sounds.landingBell(); haptics.click(1f); delay(250); bank.turn(seat, land.to, WheelKind.DOWN, fx, calm); changes[seat] = "${if (gain > 0) "+$gain" else "0"} ○ ${land.to - land.from}" }
            if (seat in r.out) { sounds.wheelLock(); sounds.out(); if (seat == 0) haptics.thud(1f) else haptics.click(.8f); say(seat, "out") }
            delay(120)
        }
        for (seat in 0 until n) bank.snap(seat, g.players[seat].total)
        if (isOver()) {
            val w = winnerNow()
            if (w == 0) sounds.win() else sounds.lose()
            Telemetry.event("game_end", mapOf("game" to "yaniv", "mode" to MODE, "seats" to n, "rounds" to s.roundsPlayed, "result" to (if (w == 0) "won" else "lost")))
            // the result stays on the phone: a win is the engine's own winner (null: I went out before the table had one)
            store.record = store.record.finished(YSetup.MODE_BOTS, g.winner)
        }
        save(); rvDone = true
    }

    // the turn loop: one bot action per run; a new state restarts it
    LaunchedEffect(ver.intValue, sheet, rv != null) {
        if (sheet != null || rv != null || over) return@LaunchedEffect
        when (g.phase) {
            Phase.THROW, Phase.TAKE -> {
                if (g.turn == 0) {
                    if (!store.shown && g.phase == Phase.THROW && sel.isEmpty()) {          // the first hand teaches by light: the best group lifts by itself
                        delay(650)
                        Yaniv.bestThrow(g.players[0].hand, g.opts)?.let { t -> sel.clear(); sel.addAll(t.cards); sounds.pick(); hintOn = true }
                    }
                    return@LaunchedEffect
                }
                delay(if (g.phase == Phase.TAKE) (if (calm) 120 else 420).toLong() else (if (calm) 200 else s.thinkMs().coerceAtMost(1500)).toLong())
                val by = g.turn
                val evs = s.act(s.botAction())
                play(evs, by)
                evs.filterIsInstance<Ev.Round>().firstOrNull()?.let { bump(); scope.launch { playReveal(it.r) }; return@LaunchedEffect }
                save(); bump()
            }
            Phase.SLAP -> {
                if (g.turn == 0) return@LaunchedEffect
                delay(350)
                val by = g.turn
                play(s.act(s.botAction()), by); save(); bump()
            }
            else -> {}
        }
    }
    // my slapdown window: four ticks in 2.5 seconds, the last two harder; then it passes
    LaunchedEffect(g.phase, g.turn, ver.intValue) {
        if (g.phase != Phase.SLAP || g.turn != 0) { slapLeft = 0; return@LaunchedEffect }
        slapLeft = 2500
        for (i in 0 until 4) { delay(625); sounds.clockTick(i >= 2); slapLeft = 2500 - (i + 1) * 625 }
        if (g.phase == Phase.SLAP && g.turn == 0) { s.act(Action.NoSlap); sel.clear(); save(); bump() }
    }
    // what just changed stays under the wheels for 7 seconds after the next deal
    LaunchedEffect(g.round) { if (changes.any { it != null } && g.phase == Phase.THROW) { delay(7000); for (i in 0 until n) changes[i] = null } }
    LaunchedEffect(Unit) { if (!resumed && g.phase == Phase.IDLE) { s.deal(); sounds.shuffle(); Telemetry.event("game_start", mapOf("game" to "yaniv", "mode" to MODE, "seats" to n)); GamesMemory.markStarted(ctx, "yaniv"); save(); bump() } else if (g.phase == Phase.REVEAL) { s.deal(); save(); bump() } }
    LaunchedEffect(bubble) { if (bubble != null) { delay(2400); bubble = null } }

    BackHandler { sheet = if (sheet == null) "pause" else null }

    fun nextRound() {
        rv = null; rvDone = false; rvStamp = 0; rvShown = 0
        s.deal(); sounds.shuffle(); save(); bump()
    }

    fun tryThrow() {
        if (g.turn != 0 || g.phase != Phase.THROW || sel.isEmpty() || Yaniv.classify(sel.toList(), g.opts) == null) return
        val cards = sel.toList(); sel.clear()
        val evs = s.act(Action.Throw(cards)); play(evs, 0); store.shown = true; hintOn = false; save(); bump()
    }
    fun takeFrom(from: String) {
        if (g.turn != 0 || g.phase != Phase.TAKE) return
        val evs = runCatching { s.act(Action.Take(from)) }.getOrNull() ?: return
        play(evs, 0); save(); bump()
    }
    fun call() {
        if (!Yaniv.canCall(g, 0)) return
        val evs = s.act(Action.Call); bump()
        evs.filterIsInstance<Ev.Round>().firstOrNull()?.let { scope.launch { playReveal(it.r) } }
    }
    fun tap(card: String) {
        if (g.turn != 0 || g.phase != Phase.THROW) return
        val hand = g.players[0].hand
        if (card in sel) { sel.remove(card); sounds.putBack(); return }
        haptics.tick(.25f)
        if (sel.isNotEmpty() && card in Yaniv.joinable(hand, sel.toList(), g.opts)) { sel.add(card); sounds.join(); return }
        val best = Yaniv.bestThrowWith(hand, card, g.opts)
        sel.clear(); if (best != null) sel.addAll(best.cards) else sel.add(card); sounds.pick()
    }

    val hand = g.players[0].hand.let { h -> if (store.sortBySuit) h.sortedWith(compareBy<String>({ "SHDC".indexOf(Yaniv.suit(it) ?: 'X') }, { Yaniv.rank(it) })) else h.sortedBy { Yaniv.rank(it) } }
    val myTurnThrow = g.turn == 0 && g.phase == Phase.THROW && rv == null && !over
    val myTurnTake = g.turn == 0 && g.phase == Phase.TAKE && rv == null && !over
    val legal = sel.isNotEmpty() && Yaniv.classify(sel.toList(), g.opts) != null
    val joinable = if (sel.isNotEmpty() && myTurnThrow) Yaniv.joinable(hand, sel.toList(), g.opts) else emptyList()
    val canCall = myTurnThrow && Yaniv.canCall(g, 0)
    val handSum = Yaniv.sum(hand)
    val takeable = if (myTurnTake) Yaniv.takeable(g.prev) else emptyList()
    val totals = List(n) { g.players[it].total }
    val outs = List(n) { g.players[it].out }
    val meLabel = stringResource(R.string.yaniv_u_me)
    val fam = fonts.body

    Box(Modifier.fillMaxSize().background(Y.clothDeep)) {
        Cloth()
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding()) {
            // the top row: pause, the limit, sort
            Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                Pill(stringResource(R.string.yaniv_u_pause), fam) { sheet = "pause" }
                Text(stringResource(R.string.yaniv_u_upto) + " " + g.opts.limit, Modifier.weight(1f).padding(horizontal = 8.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f), textAlign = TextAlign.Center)
                Pill(stringResource(R.string.yaniv_u_table), fam) { sheet = "table" }
            }
            ScoreStrip(bank, names, totals, outs, g.opts.limit, fam, meLabel, changes.toList()) { i -> "${names[i]} ${totals[i]}" }
            VSpace(6)
            // the opponents' hands
            Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp), horizontalArrangement = Arrangement.SpaceEvenly) {
                for (i in 1 until n) {
                    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                        val turn = g.turn == i && g.phase != Phase.REVEAL && !over
                        Box(Modifier.size(26.dp).clip(CircleShape).border(if (turn) 2.dp else 0.dp, if (turn) Y.amber else Color.Transparent, CircleShape), contentAlignment = Alignment.Center) { SeatShape(i, 16.dp) }
                        val cnt = if (outs[i]) 0 else g.players[i].hand.size
                        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                            Box(Modifier.padding(top = 3.dp).height(32.dp).width((14 * cnt + 14).dp)) { for (c in 0 until cnt) CardBack(18.dp, Modifier.offset((c * 14).dp, 0.dp)) }
                        }
                    }
                }
            }
            bubble?.let { (seat, line) ->
                Text("${names[seat]}: $line", Modifier.padding(horizontal = 24.dp, vertical = 4.dp).clip(RoundedCornerShape(12.dp)).background(Y.paper).padding(horizontal = 12.dp, vertical = 6.dp).align(Alignment.CenterHorizontally),
                    fontFamily = fam, fontSize = 13.sp, color = Y.ink, maxLines = 2)
            }
            // the table: the deck, and the pile
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(horizontalArrangement = Arrangement.spacedBy(18.dp), verticalAlignment = Alignment.CenterVertically) {
                        // the deck
                        val deckGlow = myTurnTake && (g.deck.isNotEmpty() || g.buried.isNotEmpty())
                        val deckA11y = stringResource(R.string.yaniv_deck_a11y)
                        Box(Modifier.semantics { contentDescription = deckA11y; role = Role.Button }.clickable(enabled = deckGlow) { takeFrom("deck") }, contentAlignment = Alignment.Center) {
                            CardBack(54.dp, Modifier.then(if (deckGlow) Modifier.border(3.dp, Y.amber, RoundedCornerShape(7.dp)) else Modifier))
                            Text("${g.deck.size}", fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 16.sp, color = Y.cream)
                        }
                        // the pile: the previous throw (what may be taken glows), then my own throw
                        val throwA11y = stringResource(R.string.yaniv_throw_a11y)
                        Row(Modifier.then(if (legal && myTurnThrow) Modifier.border(2.dp, Y.amber, RoundedCornerShape(10.dp)).padding(3.dp) else Modifier.padding(5.dp))
                            .semantics { contentDescription = throwA11y; role = Role.Button }.clickable(enabled = legal && myTurnThrow) { tryThrow() },
                            horizontalArrangement = Arrangement.spacedBy(5.dp), verticalAlignment = Alignment.CenterVertically) {
                            g.prev?.cards?.forEach { c -> val ok = c in takeable
                                CardFace(c, 54.dp, fam, Modifier.clickable(enabled = ok) { takeFrom(c) }, glow = ok) }
                            g.cur?.cards?.forEach { c -> CardFace(c, 54.dp, fam) }
                            if (g.prev == null && g.cur == null) Box(Modifier.size(54.dp, 79.dp).border(1.dp, Y.cream.copy(alpha = .25f), RoundedCornerShape(7.dp)))
                        }
                    }
                }
            }
            // the call, and the sum
            Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp), verticalAlignment = Alignment.CenterVertically) {
                val callSlot: @Composable () -> Unit = {
                    if (canCall) {
                        val callA11y = stringResource(R.string.yaniv_call_a11y, handSum)
                        Text(stringResource(R.string.yaniv_u_yaniv), Modifier.rotate(-4f).clip(RoundedCornerShape(10.dp)).background(Y.cream).semantics { contentDescription = callA11y; role = Role.Button }
                            .clickable { call() }.padding(horizontal = 22.dp, vertical = 10.dp), fontFamily = fonts.shout, fontSize = 30.sp, color = Y.redDeep)
                    }
                }
                val sortSlot: @Composable () -> Unit = {
                    Pill(stringResource(if (store.sortBySuit) R.string.yaniv_u_sortsuit else R.string.yaniv_u_sortrank), fam) { store.sortBySuit = !store.sortBySuit; bump() }
                }
                if (left) { callSlot(); Box(Modifier.weight(1f), contentAlignment = Alignment.Center) { SumLabel(handSum, canCall, fam) }; sortSlot() }
                else { sortSlot(); Box(Modifier.weight(1f), contentAlignment = Alignment.Center) { SumLabel(handSum, canCall, fam) }; callSlot() }
            }
            if (myTurnThrow && sel.isEmpty() && !hintOn) Text(stringResource(R.string.yaniv_u_turn), Modifier.align(Alignment.CenterHorizontally).padding(top = 2.dp), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Y.amber)
            // my hand: left to right in rising order, as on printed cards
            BoxWithConstraints(Modifier.fillMaxWidth().padding(top = 6.dp, bottom = 12.dp).height(150.dp).pointerInput(sel.size, legal) {
                var dy = 0f
                detectDragGestures(onDragStart = { dy = 0f }, onDrag = { _, d -> dy += d.y }, onDragEnd = { if (dy < -84.dp.toPx() && legal) tryThrow(); dy = 0f }, onDragCancel = { dy = 0f })
            }) {
                val cw = ((maxWidth - 24.dp - 4.dp * (hand.size - 1).coerceAtLeast(0)) / hand.size.coerceAtLeast(1)).coerceAtMost(68.dp)
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(Modifier.align(Alignment.BottomCenter), horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.Bottom) {
                        for (c in hand) {
                            val chosen = c in sel; val rise = c in joinable
                            val name = cardName(c)
                            val chosenA11y = stringResource(R.string.yaniv_chosen_a11y)
                            CardFace(c, cw, fam, Modifier.offset(0.dp, if (chosen) (-26).dp else if (rise) (-12).dp else 0.dp)
                                .semantics { contentDescription = name; role = Role.Button; if (chosen) stateDescription = chosenA11y }
                                .clickable(enabled = myTurnThrow) { tap(c) }, ring = rise, glow = chosen)
                        }
                    }
                }
            }
        }
        // my slapdown window: the stamp and its bar
        if (g.phase == Phase.SLAP && g.turn == 0 && rv == null) {
            Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(stringResource(R.string.yaniv_u_slap), Modifier.rotate(-5f).clip(RoundedCornerShape(12.dp)).background(Y.red).clickable {
                    val evs = runCatching { s.act(Action.Slap) }.getOrNull(); if (evs != null) { play(evs, 0); sel.clear(); save(); bump() }
                }.padding(horizontal = 28.dp, vertical = 14.dp), fontFamily = fonts.shout, fontSize = 40.sp, color = Y.cream)
                Box(Modifier.padding(top = 10.dp).width(200.dp).height(5.dp).background(Y.cream.copy(alpha = .25f))) { Box(Modifier.fillMaxSize(slapLeft / 2500f).background(Y.amber)) }
            }
        }
        // the reveal
        val r = rv
        if (r != null) RevealLayer(r, names, rvShown, rvStamp, rvDone, over, winnerSeat, fonts, calm) { if (over) { sheet = "end" } else nextRound() }
        // sheets
        when (sheet) {
            "pause" -> Sheet(fam, stringResource(R.string.yaniv_u_pause), { sheet = null }) {
                SheetRow(stringResource(R.string.yaniv_u_cont), fam) { sheet = null }
                Toggle(stringResource(R.string.yaniv_u_sound), FxPrefs.sound(ctx), fam) { FxPrefs.set(ctx, "sound", it); bump() }
                Toggle(stringResource(R.string.yaniv_u_haptic), FxPrefs.haptics(ctx), fam) { FxPrefs.set(ctx, "haptics", it); bump() }
                Toggle(stringResource(R.string.yaniv_u_left), store.leftHand, fam) { store.leftHand = it; bump() }
                Toggle(stringResource(R.string.yaniv_u_calm), store.calm, fam) { store.calm = it; bump() }
                SheetRow(stringResource(R.string.yaniv_u_newgame), fam) { sheet = null; store.clearGame(MODE); onNewGame() }
                SheetRow(stringResource(R.string.yaniv_u_exit), fam) { sheet = null; onExit() }
            }
            "table" -> Sheet(fam, stringResource(R.string.yaniv_u_table), { sheet = null }) { RoundTable(s.history, names, totals, fam) }
            "end" -> {}
        }
        if (over && rvDone && sheet == "end") EndLayer(totals, outs, s.roundsPlayed, names, winnerSeat, fonts, onNewGame = { store.clearGame(MODE); onNewGame() }, onExit = { store.clearGame(MODE); onExit() })
    }
}
