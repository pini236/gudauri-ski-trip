package io.github.pini236.skiapp.games.yaniv.ui

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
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
import androidx.compose.ui.semantics.onClick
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
    resumed: Boolean, onNewGame: () -> Unit, onExit: () -> Unit, keep: Boolean = true,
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
    var counting by remember { mutableStateOf<Int?>(null) }   // the seat whose wheels are turning in the reveal
    var caughtSeat by remember { mutableStateOf<Int?>(null) } // a caught caller (red frame and change)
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
    fun save() { if (!keep) return; if (!isOver()) store.saveGame(MODE, s.toJson()) else store.clearGame(MODE) }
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
            counting = seat; if (seat == r.caller && r.assaf) caughtSeat = seat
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
        counting = null
        for (seat in 0 until n) bank.snap(seat, g.players[seat].total)
        if (isOver()) {
            val w = winnerNow()
            if (w == 0) sounds.win() else sounds.lose()
            if (keep) Telemetry.event("game_end", mapOf("game" to "yaniv", "mode" to MODE, "seats" to n, "rounds" to s.roundsPlayed, "result" to (if (w == 0) "won" else "lost")))
            // the result stays on the phone: a win is the engine's own winner (null: I went out before the table had one)
            if (keep) store.record = store.record.finished(YSetup.MODE_BOTS, g.winner)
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
    LaunchedEffect(Unit) { if (!resumed && g.phase == Phase.IDLE) { s.deal(); sounds.shuffle(); if (keep) { Telemetry.event("game_start", mapOf("game" to "yaniv", "mode" to MODE, "seats" to n)); GamesMemory.markStarted(ctx, "yaniv") }; save(); bump() } else if (g.phase == Phase.REVEAL) { s.deal(); save(); bump() } }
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
        // a tap moves this one card only (G-6): a second tap puts it back, a card that can join is added, any other card starts a new choice
        hintOn = false
        if (card in sel) { sel.remove(card); sounds.putBack(); return }
        haptics.tick(.25f)
        if (sel.isNotEmpty() && card in Yaniv.joinable(hand, sel.toList(), g.opts)) { sel.add(card); sounds.join(); return }
        sel.clear(); sel.add(card); sounds.pick()
    }
    /** A long press lifts the best group that holds the card (the prototype's 380 ms press). */
    fun pickBest(card: String) {
        if (g.turn != 0 || g.phase != Phase.THROW) return
        val best = Yaniv.bestThrowWith(g.players[0].hand, card, g.opts) ?: return
        hintOn = false; sel.clear(); sel.addAll(best.cards); if (best.cards.size > 1) sounds.join() else sounds.pick(); haptics.click(.6f)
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
    val fam = fonts.body
    val myTurn = g.turn == 0 && (g.phase == Phase.THROW || g.phase == Phase.TAKE) && rv == null && !over

    Box(Modifier.fillMaxSize().background(Y.cloth)) {
        Cloth(medallion = null)
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding()) {
            // the strip of number wheels, me first; the pause control closes it at the end side
            VSpace(26)
            ScoreStrip(bank, names, totals, outs, g.opts.limit, fam, changes.toList(), caught = caughtSeat, counting = counting,
                endSlot = { Ctl(GIcon.PAUSE, stringResource(R.string.yaniv_u_pause)) { sheet = "pause" } }) { i -> "${names[i]} ${totals[i]}" }
            VSpace(14)
            // the opponents: a name label each (shape and name; lit on its turn), its hand as small fanned backs below
            Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp), horizontalArrangement = Arrangement.SpaceEvenly) {
                for (i in 1 until n) {
                    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                        val turn = g.turn == i && g.phase != Phase.REVEAL && !over && rv == null
                        SeatChip(i, names[i], fam, Modifier.widthIn(max = 118.dp).graphicsLayer { alpha = if (outs[i]) .45f else 1f }, turn = turn, breathe = !calm)
                        val cnt = if (outs[i]) 0 else g.players[i].hand.size
                        FannedBacks(cnt, Modifier.padding(top = 10.dp))
                    }
                }
            }
            bubble?.let { (seat, line) ->
                Row(Modifier.padding(horizontal = 24.dp, vertical = 6.dp).clip(RoundedCornerShape(14.dp)).background(Y.cream).padding(horizontal = 12.dp, vertical = 7.dp).align(Alignment.CenterHorizontally),
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    SeatShape(seat, 13.dp)
                    Text(names[seat], fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 13.sp, color = Y.ink, maxLines = 1)
                    Text(line, fontFamily = fam, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = Y.ink, maxLines = 2)
                }
            }
            // the middle of the table: the medallion, the deck and the pile
            Box(Modifier.weight(1f).fillMaxWidth().clickable(enabled = legal && myTurnThrow, indication = null, interactionSource = null) { tryThrow() }, contentAlignment = Alignment.Center) {
                Medallion(Modifier.fillMaxSize())
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(horizontalArrangement = Arrangement.spacedBy(30.dp), verticalAlignment = Alignment.CenterVertically) {
                        // the deck: a small stack, its count under it in small grey
                        val deckGlow = myTurnTake && (g.deck.isNotEmpty() || g.buried.isNotEmpty())
                        val deckA11y = stringResource(R.string.yaniv_deck_a11y)
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Box(Modifier.semantics { contentDescription = deckA11y; role = Role.Button }.clickable(enabled = deckGlow) { takeFrom("deck") }) {
                                if (g.deck.size > 2) CardBack(56.dp, Modifier.offset(3.dp, 4.dp))
                                if (g.deck.size > 1) CardBack(56.dp, Modifier.offset(1.5.dp, 2.dp))
                                CardBack(56.dp, Modifier.then(if (deckGlow) Modifier.border(3.dp, Y.amber, RoundedCornerShape(7.dp)) else Modifier))
                            }
                            Text("${g.deck.size}", Modifier.padding(top = 10.dp).clearAndSetSemantics { }, fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Y.cream.copy(alpha = .5f))
                        }
                        // the pile: the previous throw (what may be taken glows), then my own throw
                        val throwA11y = stringResource(R.string.yaniv_throw_a11y)
                        Row(Modifier.padding(bottom = 22.dp).then(if (legal && myTurnThrow) Modifier.border(2.dp, Y.amber, RoundedCornerShape(10.dp)).padding(3.dp) else Modifier.padding(5.dp))
                            .semantics { contentDescription = throwA11y; role = Role.Button }.clickable(enabled = legal && myTurnThrow) { tryThrow() },
                            horizontalArrangement = Arrangement.spacedBy(5.dp), verticalAlignment = Alignment.CenterVertically) {
                            g.prev?.cards?.forEach { c -> val ok = c in takeable
                                CardFace(c, 56.dp, fam, Modifier.clickable(enabled = ok) { takeFrom(c) }, glow = ok) }
                            g.cur?.cards?.forEach { c -> CardFace(c, 56.dp, fam) }
                            if (g.prev == null && g.cur == null) Box(Modifier.size(56.dp, 82.dp).border(1.dp, Y.cream.copy(alpha = .25f), RoundedCornerShape(7.dp)))
                        }
                    }
                }
                // whose turn: mine, a cream chip over the hand
                if (myTurn && !(hintOn && sel.isNotEmpty()))
                    Text(stringResource(R.string.yaniv_u_turn), Modifier.align(Alignment.BottomCenter).padding(bottom = 6.dp).clip(RoundedCornerShape(14.dp)).background(Y.cream).padding(horizontal = 18.dp, vertical = 7.dp),
                        fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 16.sp, color = Y.ink)
            }
            // my hand: left to right in rising order, as on printed cards
            BoxWithConstraints(Modifier.fillMaxWidth().padding(top = 4.dp).height(140.dp).pointerInput(sel.size, legal) {
                var dy = 0f
                detectDragGestures(onDragStart = { dy = 0f }, onDrag = { _, d -> dy += d.y }, onDragEnd = { if (dy < -84.dp.toPx() && legal) tryThrow(); dy = 0f }, onDragCancel = { dy = 0f })
            }) {
                val cw = ((maxWidth - 24.dp - 6.dp * (hand.size - 1).coerceAtLeast(0)) / hand.size.coerceAtLeast(1)).coerceAtMost(68.dp)
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(Modifier.align(Alignment.BottomCenter).padding(bottom = 6.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.Bottom) {
                        for (c in hand) {
                            val chosen = c in sel; val rise = c in joinable
                            val name = cardName(c)
                            val chosenA11y = stringResource(R.string.yaniv_chosen_a11y)
                            CardFace(c, cw, fam, Modifier.offset(0.dp, if (chosen) (-26).dp else if (rise) (-12).dp else 0.dp)
                                .semantics { contentDescription = name; role = Role.Button; if (chosen) stateDescription = chosenA11y; onClick { tap(c); true } }
                                .pointerInput(c, myTurnThrow) { if (myTurnThrow) detectTapGestures(onTap = { tap(c) }, onLongPress = { pickBest(c) }) }, ring = rise, glow = chosen, lifted = chosen)
                        }
                    }
                }
            }
            // the call at the thumb, the hand's total and the sort control (left hand: mirrored)
            Row(Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 26.dp).height(64.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                val callSlot: @Composable () -> Unit = {
                    if (canCall) {
                        val callA11y = stringResource(R.string.yaniv_call_a11y, handSum)
                        Text(stringResource(R.string.yaniv_u_yaniv), Modifier.rotate(-4f).drawBehind { drawRoundRect(GK.edge, Offset(0f, 3.dp.toPx()), size, CornerRadius(12.dp.toPx())) }
                            .clip(RoundedCornerShape(12.dp)).background(Y.cream).semantics { contentDescription = callA11y; role = Role.Button }
                            .clickable { call() }.padding(horizontal = 26.dp, vertical = 6.dp), fontFamily = fonts.shout, fontSize = 38.sp, color = Y.ink)
                    }
                }
                val sortSlot: @Composable () -> Unit = {
                    Ctl(GIcon.SORT, stringResource(if (store.sortBySuit) R.string.yaniv_u_sortsuit else R.string.yaniv_u_sortrank)) { store.sortBySuit = !store.sortBySuit; bump() }
                }
                if (!left) { Box(Modifier.weight(1f), contentAlignment = Alignment.CenterStart) { callSlot() }; SumLabel(handSum, canCall, fam); sortSlot() }
                else { sortSlot(); SumLabel(handSum, canCall, fam); Box(Modifier.weight(1f), contentAlignment = Alignment.CenterEnd) { callSlot() } }
            }
        }
        // my slapdown window: the stamp and its bar
        if (g.phase == Phase.SLAP && g.turn == 0 && rv == null) {
            Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(stringResource(R.string.yaniv_u_slap), Modifier.rotate(-5f).clip(RoundedCornerShape(12.dp)).background(Y.cream).semantics { role = Role.Button }.clickable {
                    val evs = runCatching { s.act(Action.Slap) }.getOrNull(); if (evs != null) { play(evs, 0); sel.clear(); save(); bump() }
                }.padding(horizontal = 28.dp, vertical = 12.dp), fontFamily = fonts.shout, fontSize = 40.sp, color = Y.ink)
                Box(Modifier.padding(top = 10.dp).width(200.dp).height(5.dp).clip(RoundedCornerShape(3.dp)).background(Y.cream.copy(alpha = .25f))) { Box(Modifier.fillMaxSize(slapLeft / 2500f).background(Y.amber)) }
            }
        }
        // the reveal
        val r = rv
        if (r != null) RevealLayer(r, names, rvShown, rvStamp, rvDone, over, winnerSeat, fonts, calm) { if (over) { sheet = "end" } else nextRound() }
        // sheets: the pause sheet holds the round table
        when (sheet) {
            "pause" -> Sheet(fam, stringResource(R.string.yaniv_u_pause), { sheet = null }) {
                SheetRow(stringResource(R.string.yaniv_u_cont), fam) { sheet = null }
                SheetRow(stringResource(R.string.yaniv_u_table), fam) { sheet = "table" }
                Toggle(stringResource(R.string.yaniv_u_sound), FxPrefs.sound(ctx), fam) { FxPrefs.set(ctx, "sound", it); bump() }
                Toggle(stringResource(R.string.yaniv_u_haptic), FxPrefs.haptics(ctx), fam) { FxPrefs.set(ctx, "haptics", it); bump() }
                Toggle(stringResource(R.string.yaniv_u_left), store.leftHand, fam) { store.leftHand = it; bump() }
                Toggle(stringResource(R.string.yaniv_u_calm), store.calm, fam) { store.calm = it; bump() }
                SheetRow(stringResource(R.string.yaniv_u_newgame), fam) { sheet = null; if (keep) store.clearGame(MODE); onNewGame() }
                SheetRow(stringResource(R.string.yaniv_u_exit), fam) { sheet = null; onExit() }
            }
            "table" -> Sheet(fam, stringResource(R.string.yaniv_u_table), { sheet = null }) { RoundTable(s.history, names, totals, outs, g.opts.limit, fam) }
            "end" -> {}
        }
        if (over && rvDone && sheet == "end") EndLayer(totals, outs, s.roundsPlayed, names, winnerSeat, g.opts.limit, fonts, onNewGame = { if (keep) store.clearGame(MODE); onNewGame() }, onExit = { if (keep) store.clearGame(MODE); onExit() })
    }
}

/** An opponent's hand: small red backs fanned and tilted, overlapping, centred under the name label. */
@Composable
private fun FannedBacks(count: Int, modifier: Modifier = Modifier) {
    val w = 22.dp; val stepX = 9.dp
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Box(modifier.width(w + stepX * (count - 1).coerceAtLeast(0) + 8.dp).height(w * 1.47f + 10.dp)) {
            for (c in 0 until count) {
                val t = if (count <= 1) 0f else c / (count - 1f) - .5f
                CardBack(w, Modifier.offset(x = 4.dp + stepX * c, y = 5.dp + (6.dp * (t * t * 2f))).rotate(t * 22f))
            }
        }
    }
}
