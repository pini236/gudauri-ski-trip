package io.github.pini236.skiapp.games.yaniv.ui

import androidx.activity.compose.BackHandler
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.graphicsLayer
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
    var rvCards by remember { mutableIntStateOf(0) }       // cards turned up in the last row out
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
    val still = calm || remember { io.github.pini236.skiapp.ui.Motion.reduced(ctx) }   // no dust, ink or swing
    val firstCur = remember { g.cur }
    val left = store.leftHand
    val scope = rememberCoroutineScope()
    val stage = remember { CardStage() }
    val anchors = remember { mutableStateMapOf<String, Rect>() }
    var rootAt by remember { mutableStateOf(Offset.Zero) }
    val px = LocalDensity.current.density
    ver.intValue // read: the table redraws when the game changes
    // the deal: one card every 48 ms around the table, then my cards turn up 55 ms apart (MOTION.md); calm deals at once
    val dealCount = (0 until n).count { !g.players[it].out } * g.opts.handSize
    val dealMs = if (calm) 0 else dealCount * 48 + 250 + g.opts.handSize * 55 + 260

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
        for (i in 0 until n) changes[i] = null
        rv = r; rvShown = 0; rvCards = 0; rvStamp = 0; rvDone = false; sel.clear(); slapLeft = 0
        val order = r.order
        delay(250)
        sounds.callNotes(); haptics.click(.9f); delay(250); sounds.stamp(); haptics.thud(.8f); rvStamp = 1
        if (r.caller != 0) say(r.caller, "call")
        delay(if (calm) 300 else 900)
        // the hands, the caller first: one card at a time (100 ms for the caller, 135 for the others); before the last card of the last
        // hand nothing moves for 560 ms, and that hand turns up at 250 ms a card
        sounds.reveal()
        for ((idx, seat) in order.withIndex()) {
            val lastHand = idx == order.lastIndex && order.size > 2
            rvShown = idx + 1; rvCards = 0
            delay(if (calm) 80 else 260)
            val hand = r.hands?.get(seat) ?: emptyList()
            var run = 0
            for ((k, c) in hand.withIndex()) {
                if (lastHand && k == hand.lastIndex) { sounds.heart(); delay(if (calm) 240 else 560) }
                run += Yaniv.value(c); rvCards = k + 1; sounds.flipTick(run); if (seat == 0) haptics.tick(.3f)
                delay(if (calm) 40 else if (lastHand) 250 else if (idx == 0) 100 else 135)
            }
            delay(if (calm) 200 else 420)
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
                        delay(650L + (if (g.turns == 0) dealMs else 0))
                        Yaniv.bestThrow(g.players[0].hand, g.opts)?.let { t -> sel.clear(); sel.addAll(t.cards); sounds.pick(); hintOn = true }
                    }
                    return@LaunchedEffect
                }
                if (g.turns == 0 && g.phase == Phase.THROW) delay(dealMs.toLong())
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
    // the deal's sound: one card's flick every 48 ms while the cards fly (calm: the riffle alone)
    LaunchedEffect(g.round) { if (!calm && g.turns == 0 && g.phase == Phase.THROW) { delay(120); repeat(dealCount) { sounds.deal(it); delay(48) } } }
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
    fun doSlap() {
        if (g.phase != Phase.SLAP || g.turn != 0) return
        val evs = runCatching { s.act(Action.Slap) }.getOrNull(); if (evs != null) { play(evs, 0); sel.clear(); save(); bump() }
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

    Box(Modifier.fillMaxSize().background(Y.cloth).onGloballyPositioned { rootAt = it.positionInRoot() }) {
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
                        Box(Modifier.padding(top = 8.dp).size(72.dp, 40.dp).onGloballyPositioned { anchors.mark("seat$i", it.boundsInRoot()) })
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
            Box(Modifier.weight(1f).fillMaxWidth().onGloballyPositioned { anchors.mark("mid", it.boundsInRoot()) }
                .clickable(enabled = legal && myTurnThrow, indication = null, interactionSource = null) { tryThrow() }, contentAlignment = Alignment.Center) {
                Medallion(Modifier.fillMaxSize())
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(horizontalArrangement = Arrangement.spacedBy(TableGeo.GAP.dp), verticalAlignment = Alignment.CenterVertically) {
                        // the deck's place, exactly one deck card (TableGeo); the cards lie in the card layer, the count is the badge on its corner
                        val deckGlow = myTurnTake && (g.deck.isNotEmpty() || g.buried.isNotEmpty())
                        val deckA11y = stringResource(R.string.yaniv_deck_a11y)
                        Box(Modifier.size(TableGeo.DECK_W.dp, TableGeo.DECK_H.dp).onGloballyPositioned { anchors.mark("deck", it.boundsInRoot()) }
                            .semantics { contentDescription = deckA11y; role = Role.Button }.clickable(enabled = deckGlow, indication = null, interactionSource = null) { takeFrom("deck") })
                        // the place to throw: a tap target centred on the pile; its dashed frame goes round the pile and where the group lands, under the cards
                        val throwA11y = stringResource(R.string.yaniv_throw_a11y)
                        Box(Modifier.size(TableGeo.PILE_W.dp, TableGeo.PILE_H.dp).onGloballyPositioned { anchors.mark("pile", it.boundsInRoot()) }
                            .semantics { contentDescription = throwA11y; role = Role.Button }.clickable(enabled = legal && myTurnThrow, indication = null, interactionSource = null) { tryThrow() })
                    }
                }
                // whose turn: mine, a cream chip over the hand
                if (myTurn && !(hintOn && sel.isNotEmpty()))
                    Text(stringResource(R.string.yaniv_u_turn), Modifier.align(Alignment.BottomCenter).padding(bottom = 6.dp).clip(RoundedCornerShape(14.dp)).background(Y.cream).padding(horizontal = 18.dp, vertical = 7.dp),
                        fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 16.sp, color = Y.ink)
            }
            // my hand: its place; the cards lie in the card layer, left to right in rising order, as on printed cards
            Box(Modifier.fillMaxWidth().padding(top = 4.dp).height(140.dp).onGloballyPositioned { anchors.mark("hand", it.boundsInRoot()) })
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
        // every card, moving between its places
        val handSet = hand.toSet()
        val slapping = g.phase == Phase.SLAP && g.turn == 0 && rv == null
        val deckTop = g.deck.firstOrNull()
        val prevCards = g.prev?.cards?.toSet() ?: emptySet()
        val chosenA11y = stringResource(R.string.yaniv_chosen_a11y)
        val labels = HashMap<String, String>(64).also { m -> for (c in ALL_CARDS) m[c] = cardName(c) }
        val layout = tableSpots(g, hand, n, outs, sel, joinable, takeable, myTurnThrow || myTurnTake || slapping, rv != null || over, anchors, rootAt, px, calm)
        if (layout != null) {
            LaunchedEffect(layout.first, g.round) { stage.go(scope, layout.first, layout.second, layout.third, g.round, calm) }
            CardLayer(stage, ALL_CARDS, fam,
                dress = { c -> when {
                    myTurnThrow && c in handSet -> Dress(glow = c in sel, ring = c in joinable, lifted = c in sel, hot = true, chosen = c in sel)
                    myTurnTake && (c in takeable || c == deckTop) -> Dress(glow = true, hot = true)
                    myTurnTake && c in prevCards -> Dress(dim = true)
                    slapping && c == g.slapCard -> Dress(glow = true, lifted = true, hot = true)
                    else -> Dress()
                } },
                label = { labels[it] ?: it }, chosenLabel = chosenA11y,
                onTap = { c -> when {
                    myTurnThrow && c in handSet -> tap(c)
                    myTurnTake && c in takeable -> takeFrom(c)
                    myTurnTake && c == deckTop -> takeFrom("deck")
                    slapping && c == g.slapCard -> doSlap()
                    else -> {}
                } },
                onLong = { c -> if (myTurnThrow && c in handSet) pickBest(c) },
                marks = {
                    TableMarks(anchors["deck"]?.translate(-rootAt), g.deck.size, rv == null && !over,
                        if (legal && myTurnThrow) throwFrame(g, sel.size, anchors, rootAt, px) else null, calm, fam)
                    // a throw lands: six specks of paper dust rise from under it (MOTION.md; not for the throw already there on opening)
                    val landed = g.cur?.takeIf { it !== firstCur }
                    val at = landed?.cards?.mapNotNull { layout.first[it] }?.takeIf { it.isNotEmpty() }?.let { l -> Offset(l.sumOf { it.x.toDouble() }.toFloat() / l.size, l.sumOf { it.y.toDouble() }.toFloat() / l.size) }
                    Burst(landed, at, listOf(DUST to Offset(0f, 40f)), still, delayMs = 200)
                })
        }
        // my slapdown window: the stamp and its bar
        if (g.phase == Phase.SLAP && g.turn == 0 && rv == null) {
            Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(stringResource(R.string.yaniv_u_slap), Modifier.rotate(-5f).clip(RoundedCornerShape(12.dp)).background(Y.cream).semantics { role = Role.Button }.clickable { doSlap() }.padding(horizontal = 28.dp, vertical = 12.dp), fontFamily = fonts.shout, fontSize = 40.sp, color = Y.ink)
                Box(Modifier.padding(top = 10.dp).width(200.dp).height(5.dp).clip(RoundedCornerShape(3.dp)).background(Y.cream.copy(alpha = .25f))) { Box(Modifier.fillMaxSize(slapLeft / 2500f).background(Y.amber)) }
            }
        }
        // the reveal: an opaque panel above the card layer; it stays while it fades out after the next round deals (G-19)
        val r = rv
        var held by remember { mutableStateOf<Reveal?>(null) }
        LaunchedEffect(r) { if (r != null) held = r }
        held?.let { h -> RevealLayer(h, names, rvShown, rvCards, rvStamp, rvDone, over, changes.toList(), fonts, calm, live = r != null, still = still,
            onTick = { v -> sounds.wheelTick(v); if (v == 6) haptics.thud(.7f) }, onGone = { if (rv == null) held = null }) { if (over) { sheet = "end" } else nextRound() } }
        // test hook (debug builds only, qa.yaniv reveal): on my first turn to throw my hand becomes the lowest cards and I call.
        // Not keyed on callNow: clearing it would restart (cancel) this very effect inside its wait, and the call never came.
        LaunchedEffect(g.turn, g.phase) {
            if (!YanivQa.callNow || g.turn != 0 || g.phase != Phase.THROW) return@LaunchedEffect
            delay(dealMs + 900L)   // after the deal has landed
            if (!YanivQa.callNow || g.turn != 0 || g.phase != Phase.THROW) return@LaunchedEffect
            YanivQa.callNow = false
            val mine = g.players[0].hand
            // swap my highest card for the lowest one in the deck or a bot's hand, until the hand may call
            val low = ALL_CARDS.sortedBy { Yaniv.value(it) }
            while (Yaniv.sum(mine) > g.opts.yanivAt) {
                val i = mine.indices.maxBy { Yaniv.value(mine[it]) }
                val want = low.firstOrNull { it !in mine && Yaniv.value(it) < Yaniv.value(mine[i]) && (it in g.deck || (1 until n).any { p -> it in g.players[p].hand }) } ?: break
                val from = if (want in g.deck) g.deck else (1 until n).map { g.players[it].hand }.first { want in it }
                from[from.indexOf(want)] = mine[i]; mine[i] = want
            }
            bump(); delay(600); call()
        }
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

/** Writes a measured place only when it moved, so a layout pass never re-triggers itself. */
private fun MutableMap<String, Rect>.mark(k: String, r: Rect) { if (this[k] != r) this[k] = r }
