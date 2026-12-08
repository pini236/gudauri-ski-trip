package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import io.github.pini236.skiapp.games.yaniv.Phase
import io.github.pini236.skiapp.games.yaniv.YGame
import io.github.pini236.skiapp.games.yaniv.Yaniv
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** The motion curves of `design/games-yaniv/MOTION.md`: out travels, land settles (a spring stands in, as the spec allows). */
internal val EOut = CubicBezierEasing(.2f, .8f, .2f, 1f)

/** Where one card lies: its centre in the stage's pixels, tilt, scale (1 = a 68 dp hand card), face up or down, z order and opacity. */
@Immutable
internal data class Spot(val x: Float, val y: Float, val r: Float = 0f, val s: Float = 1f, val face: Boolean = true, val z: Float = 0f, val a: Float = 1f, val land: Boolean = false)

/** When a card starts moving in this change (deal order) and when it turns over (my five turn up after the deal). */
internal class Cue(val delay: Int = 0, val flipAt: Int = -1, val ms: Int = 260)

/** One card's live place. Animatables are read only while drawing, so a moving card never recomposes the table. */
internal class CardAnim(x0: Float, y0: Float) {
    val x = Animatable(x0); val y = Animatable(y0); val r = Animatable(0f); val s = Animatable(.82f)
    val flip = Animatable(0f)     // 0 back up, 1 face up
    val a = Animatable(0f)
    var z by mutableFloatStateOf(0f)
    var last: Spot? = null
    var job: Job? = null
    val shown = derivedStateOf { a.value > .01f }
    val faceUp = derivedStateOf { flip.value > .5f }
}

/**
 * Every card of the one deck lives here, keyed by its code (codes are unique, so a card is its own instance). The table says where each
 * card should be; a card whose place changed travels there from where it is now, so a throw, a take, a bot's move and the deal all animate
 * from the same rule. A new round first gathers every card at the deck, then deals with the [Cue] delays.
 */
internal class CardStage {
    val cards = HashMap<String, CardAnim>(64)
    private var round = Int.MIN_VALUE

    fun anim(code: String) = cards.getOrPut(code) { CardAnim(0f, 0f) }

    fun go(scope: CoroutineScope, spots: Map<String, Spot>, cues: Map<String, Cue>, deck: Spot, round: Int, calm: Boolean) {
        val fresh = round != this.round
        this.round = round
        for ((code, sp) in spots) {
            val c = anim(code)
            if (!fresh && c.last == sp) continue
            val first = c.last == null
            // a bot takes a card from the table: it reaches the seat face up and a touch larger, holds 240 ms so everyone sees which,
            // then turns down into the fan (MOTION.md; a card face up going to a small face-down seat spot is only ever that)
            val shownTake = !fresh && !first && !calm && c.last?.face == true && !sp.face && sp.s < .5f
            c.last = sp
            val cue = if (fresh) cues[code] else null
            c.job?.cancel()
            c.job = scope.launch {
                if (fresh || first) {
                    c.x.snapTo(deck.x); c.y.snapTo(deck.y); c.r.snapTo(0f); c.s.snapTo(deck.s); c.flip.snapTo(0f)
                    c.a.snapTo(if (sp.a > 0f && (cue == null || cue.delay == 0)) sp.a else 0f); c.z = deck.z
                }
                val wait = cue?.delay ?: 0
                if (wait > 0) { delay(wait.toLong()); c.a.snapTo(sp.a) }
                c.z = sp.z
                val ms = if (calm) 120 else (cue?.ms ?: 260)
                val spec: AnimationSpec<Float> = if (sp.land && !calm) spring(dampingRatio = .62f, stiffness = 380f) else tween(ms, easing = EOut)
                if (shownTake) {
                    launch { c.r.animateTo(sp.r, tween(300, easing = EOut)) }
                    launch { c.a.animateTo(sp.a, tween(200)) }
                    launch { c.x.animateTo(sp.x, tween(300, easing = EOut)) }
                    c.y.animateTo(sp.y, tween(300, easing = EOut))
                    delay(240)
                    launch { c.s.animateTo(sp.s, tween(200, easing = EOut)) }
                    c.flip.animateTo(0f, tween(200, easing = EOut))
                    return@launch
                }
                launch { c.x.animateTo(sp.x, spec) }
                launch { c.y.animateTo(sp.y, spec) }
                launch { c.r.animateTo(sp.r, if (calm) tween(ms) else spring(dampingRatio = .8f, stiffness = Spring.StiffnessMediumLow)) }
                launch { c.s.animateTo(sp.s, spec) }
                launch { c.a.animateTo(sp.a, tween(if (calm) 120 else 200)) }
                launch {
                    val target = if (sp.face) 1f else 0f
                    val at = cue?.flipAt ?: -1
                    if (at > wait) delay((at - wait).toLong())
                    if (c.flip.value != target) c.flip.animateTo(target, tween(if (calm) 1 else 260, easing = EOut))
                }
            }
        }
    }
}

/** How one card is dressed now: the amber edge of a chosen or takeable card, the cream ring of one that can join, the long shadow;
 *  [dim]: a card of the group on offer that may not be taken (the middle of a run). */
internal class Dress(val glow: Boolean = false, val ring: Boolean = false, val lifted: Boolean = false, val hot: Boolean = false, val chosen: Boolean = false, val dim: Boolean = false)

/**
 * The layer that draws every card, above the table and under the sheets. Taps reach only the cards that are [Dress.hot]. The places
 * are absolute stage pixels, so the layer is laid out left to right in every language (G-17: in Hebrew the offsets were mirrored, which
 * put the deck's cards on the throw place and the pile's cards over the deck count). [marks] draws over the cards in the same pixels.
 */
@Composable
internal fun CardLayer(stage: CardStage, codes: List<String>, family: FontFamily, dress: (String) -> Dress, label: (String) -> String, chosenLabel: String,
                       onTap: (String) -> Unit, onLong: (String) -> Unit, marks: @Composable BoxScope.() -> Unit = {}) {
    val tap by rememberUpdatedState(onTap)
    val long by rememberUpdatedState(onLong)
    val d = LocalDensity.current
    val w = TableGeo.CARD_W.dp
    val wPx = with(d) { w.toPx() }; val hPx = wPx * TableGeo.RATIO
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) { Box(Modifier.fillMaxSize()) {
        for (code in codes) key(code) {
            val c = stage.anim(code)
            if (c.shown.value) {
                val dr = dress(code)
                val name = label(code)
                val faceUp = c.faceUp.value
                Box(Modifier.zIndex(c.z)
                    .absoluteOffset { IntOffset((c.x.value - wPx / 2f).roundToInt(), (c.y.value - hPx / 2f).roundToInt()) }
                    .graphicsLayer {
                        val f = c.flip.value
                        rotationZ = c.r.value; scaleX = c.s.value; scaleY = c.s.value; alpha = c.a.value
                        rotationY = if (f >= .5f) (1f - f) * 180f else -f * 180f
                        cameraDistance = 14f * density
                    }
                    .then(if (dr.hot) Modifier
                        .semantics { contentDescription = name; role = Role.Button; if (dr.chosen) stateDescription = chosenLabel; onClick { tap(code); true } }
                        .pointerInput(code) { detectTapGestures(onTap = { tap(code) }, onLongPress = { long(code) }) }
                    else if (faceUp) Modifier.semantics { contentDescription = name } else Modifier.clearAndSetSemantics { })
                ) {
                    if (faceUp) CardFace(code, w, family, lifted = dr.lifted, glow = dr.glow, ring = dr.ring)
                    else CardBack(w, if (dr.glow) Modifier.border(3.dp, Y.amber, RoundedCornerShape(8.dp)) else Modifier)
                    if (dr.dim && faceUp) Box(Modifier.matchParentSize().clip(RoundedCornerShape(w * TableGeo.RADIUS)).background(Y.night.copy(alpha = .4f)))
                }
            }
        }
        marks()
    } }
}

internal val ALL_CARDS: List<String> = Yaniv.fullDeck()

/** A stable pseudo-random scatter for a buried card, from its code. */
internal fun scatter(code: String, k: Int): Float { val h = (code.hashCode() * 31 + k * 977) and 0xFFFF; return h / 65535f - .5f }

/**
 * Where every card lies now, from the game and the measured places (the deck, the throw place, each opponent's fan, my hand), in the
 * prototype's geometry (`prototype/src/game.js`, layHand, laySeat, layTable). Null until the places are measured. The cues are the deal's.
 */
internal fun tableSpots(
    g: YGame, hand: List<String>, n: Int, outs: List<Boolean>, sel: List<String>, joinable: List<String>, takeable: List<String>,
    myTurn: Boolean, veiled: Boolean, anchors: Map<String, Rect>, root: Offset, px: Float, calm: Boolean,
): Triple<Map<String, Spot>, Map<String, Cue>, Spot>? {
    val deckR = anchors["deck"] ?: return null
    val pileR = anchors["pile"] ?: return null
    val handR = anchors["hand"] ?: return null
    val midR = anchors["mid"] ?: return null
    for (i in 1 until n) if (anchors["seat$i"] == null && !outs[i]) return null
    val deck = deckR.center - root; val pile = pileR.center - root
    val vk = TableGeo.squeeze(midR.height / px)                          // a short phone: the two throws stand closer
    val spots = HashMap<String, Spot>(64)
    // the opponents: small backs fanned under each name (a seat that is out holds nothing on the table)
    for (i in 1 until n) {
        if (outs[i]) continue
        val a = anchors["seat$i"]!!.center - root
        val h = g.players[i].hand; val m = h.size
        h.forEachIndexed { j, c -> val t = j - (m - 1) / 2f; spots[c] = Spot(a.x + t * 9f * px, a.y + t * t * 1.2f * px, t * 5f, .34f, false, 20f + j) }
    }
    // the deck: the top three show, the top one highest
    g.deck.forEachIndexed { i, c -> spots[c] = Spot(deck.x, deck.y - maxOf(0, 3 - i) * .9f * px, 0f, TableGeo.DECK_S, false, 60f - minOf(i, 55), if (i < 3) 1f else 0f) }
    // the buried throws: scattered under the pile, dim; only the last six show
    val nb = g.buried.size
    g.buried.forEachIndexed { i, c -> spots[c] = Spot(pile.x + scatter(c, 1) * 34f * px, pile.y + scatter(c, 2) * 16f * px, scatter(c, 3) * 50f, .8f, true, 61f + i, if (i >= nb - 6) .5f else 0f) }
    // the throws: a spread in play order, every corner index in sight (G-18); the previous throw slides up and shrinks when the new one
    // lands, and what may be taken rises 5
    val prev = g.prev?.cards ?: emptyList(); val cur = g.cur?.cards ?: emptyList()
    fun fan(cards: List<String>, cy: Float, s: Float, z: Float, land: Boolean) {
        fanSpots(cards.size, pile.x, cy, s, px).forEachIndexed { i, sp -> val c = cards[i]
            spots[c] = sp.copy(y = sp.y - (if (c in takeable) 5f * px else 0f), z = z + i, land = land) }
    }
    if (prev.isNotEmpty()) { if (cur.isNotEmpty()) fan(prev, pile.y - TableGeo.PREV_UP * px * vk, TableGeo.PREV_UNDER_S, 130f, false) else fan(prev, pile.y, TableGeo.PREV_S, 130f, false) }
    if (cur.isNotEmpty()) fan(cur, landingY(pile, prev.isNotEmpty(), vk, px), TableGeo.CUR_S, 140f, true)
    // my hand: a row at the bottom; a chosen card up 24 and a touch larger, one that can join up 9; off my turn it sinks 8 and dims
    if (!outs[0]) {
        val m = hand.size
        val avail = handR.width - 24f * px
        var sc = if (m <= 5) 1f else if (m == 6) .86f else .74f
        val gap = (if (m <= 5) 6f else 5f) * px
        var cw = TableGeo.CARD_W * px * sc
        val full = m * cw + (m - 1).coerceAtLeast(0) * gap
        if (full > avail && full > 0f) { sc *= avail / full; cw = TableGeo.CARD_W * px * sc }
        val row = m * cw + (m - 1).coerceAtLeast(0) * gap
        val cx = handR.center.x - root.x
        val x0 = cx - row / 2f + cw / 2f
        val baseY = handR.bottom - root.y - 8f * px - 50f * px * sc
        val slap = g.phase == Phase.SLAP && g.turn == 0
        hand.forEachIndexed { i, c ->
            val up = c in sel; val jn = c in joinable
            spots[c] = if (slap && c == g.slapCard) Spot(cx, baseY - 128f * px, -4f, 1.16f, true, 400f, 1f, true)
            else Spot(x0 + i * (cw + gap), baseY - (if (up) 24f else if (jn) 9f else 0f) * px + (if (myTurn || veiled) 0f else 8f * px),
                0f, sc * (if (up) 1.05f else 1f), true, 100f + i + (if (up) 20f else 0f), if (myTurn || veiled) 1f else .72f, true)
        }
    }
    // the deal: around the table from the starter, 48 ms apart; my cards turn up after the last, 55 ms apart; then the open card
    val cues = HashMap<String, Cue>(64)
    if (!calm) {
        val order = ArrayList<Int>(); var p = g.starter
        do { if (!outs[p]) order.add(p); p = (p + 1) % n } while (p != g.starter)
        var k = 0
        for (r in 0 until g.opts.handSize) for (q in order) {
            val c = g.players[q].hand.getOrNull(r) ?: continue
            cues[c] = Cue(delay = k * 48, ms = 250)
            k++
        }
        val after = k * 48 + 250
        hand.forEachIndexed { j, c -> cues[c]?.let { cues[c] = Cue(it.delay, after + j * 55, 250) } }
        prev.forEach { c -> cues[c] = Cue(delay = after, ms = 260) }
    }
    val deckSpot = Spot(deck.x, deck.y, 0f, TableGeo.DECK_S, false, 1f)
    return Triple(spots, cues, deckSpot)
}

/** An [m]-card spread centred at [cx], [cy] at scale [s]: in play order left to right, each card a [TableGeo.step] right of the last,
 *  turned [TableGeo.TILT] a card (the two ends never more than twice that, so a long run stays clear of the deck). */
internal fun fanSpots(m: Int, cx: Float, cy: Float, s: Float, px: Float): List<Spot> {
    val step = TableGeo.step(m, s) * px
    val tilt = TableGeo.TILT * minOf(1f, 4f / maxOf(1, m - 1))
    return List(m) { i -> val t = i - (m - 1) / 2f; Spot(cx + t * step, cy, t * tilt, s, true) }
}

/** The height at which a new throw lands: the pile's centre, or below the throw already lying there. */
internal fun landingY(pile: Offset, onPrev: Boolean, vk: Float, px: Float): Float = pile.y + if (onPrev) TableGeo.CUR_DOWN * px * vk else 0f

/** The box around the turned cards of [spots] (68 dp cards at their scales), in stage pixels. */
internal fun spotsBounds(spots: List<Spot>, px: Float): Rect {
    var l = Float.MAX_VALUE; var t = Float.MAX_VALUE; var r = -Float.MAX_VALUE; var b = -Float.MAX_VALUE
    for (sp in spots) {
        val hw = TableGeo.CARD_W * sp.s * px / 2f; val hh = hw * TableGeo.RATIO
        val a = Math.toRadians(sp.r.toDouble()); val cs = kotlin.math.cos(a).toFloat(); val sn = kotlin.math.sin(a).toFloat()
        for ((dx, dy) in listOf(-hw to -hh, hw to -hh, hw to hh, -hw to hh)) {
            val x = sp.x + dx * cs - dy * sn; val y = sp.y + dx * sn + dy * cs
            l = minOf(l, x); t = minOf(t, y); r = maxOf(r, x); b = maxOf(b, y)
        }
    }
    return Rect(l, t, r, b)
}

/**
 * The throw frame (G-17, Y-T1): one dashed outline around the throws already on the pile and where the [m] lifted cards will land
 * (their spread at the landing height), plus [TableGeo.FRAME_PAD]; in stage pixels, from the same anchors as [tableSpots].
 * It goes round the pile, never across it, and [TableMarks] draws it under the card layer, so no dash crosses a card face
 * (design review 2: the frame sat half a card below the pile and its top edge ran over the faces). Null when nothing is lifted.
 */
internal fun throwFrame(g: YGame, m: Int, anchors: Map<String, Rect>, root: Offset, px: Float): Rect? {
    if (m <= 0) return null
    val pileR = anchors["pile"] ?: return null
    val midR = anchors["mid"] ?: return null
    val pile = pileR.center - root
    val vk = TableGeo.squeeze(midR.height / px)
    val prev = g.prev?.cards ?: emptyList(); val cur = g.cur?.cards ?: emptyList()
    val y = landingY(pile, prev.isNotEmpty(), vk, px)
    var box = spotsBounds(fanSpots(m, pile.x, y, TableGeo.CUR_S, px), px)
    // the throws lying there now, as tableSpots lays them (a card that may be taken stands 5 dp higher)
    val lying = when {
        cur.isNotEmpty() && prev.isNotEmpty() -> listOf(fanSpots(prev.size, pile.x, pile.y - TableGeo.PREV_UP * px * vk, TableGeo.PREV_UNDER_S, px),
            fanSpots(cur.size, pile.x, landingY(pile, true, vk, px), TableGeo.CUR_S, px))
        cur.isNotEmpty() -> listOf(fanSpots(cur.size, pile.x, pile.y, TableGeo.CUR_S, px))
        prev.isNotEmpty() -> listOf(fanSpots(prev.size, pile.x, pile.y, TableGeo.PREV_S, px))
        else -> emptyList()
    }
    for (s in lying) { val b = spotsBounds(s, px); box = Rect(minOf(box.left, b.left), minOf(box.top, b.top - 5f * px), maxOf(box.right, b.right), maxOf(box.bottom, b.bottom)) }
    return box.inflate(TableGeo.FRAME_PAD * px)
}

/**
 * What the card layer draws with the cards (G-17): the throw frame, one dashed card-cornered outline round the pile and where the
 * lifted group will land, under the cards, breathing gently while it may be thrown; and the deck's count, a small cream badge on a dark chip on the deck's top
 * corner. [deck] and [frame] are in stage pixels.
 */
@Composable
internal fun BoxScope.TableMarks(deck: Rect?, count: Int, showCount: Boolean, frame: Rect?, calm: Boolean, family: FontFamily) {
    val d = LocalDensity.current
    val held = remember { arrayOfNulls<Rect>(1) }                // the last frame stays while it fades out
    if (frame != null) held[0] = frame
    val on by animateFloatAsState(if (frame != null) 1f else 0f, tween(if (calm) 1 else 180), label = "frame")
    val f = held[0]
    if (f != null && on > .01f) {
        val breath = rememberInfiniteTransition(label = "place")
        val pulse by breath.animateFloat(0f, 1f, infiniteRepeatable(tween(600), RepeatMode.Reverse), label = "pulse")
        // under the card layer (the deck is 5 to 60, the buried throws from 61, the pile from 130): the frame goes round the pile, never over a face
        Canvas(Modifier.zIndex(60.5f).absoluteOffset { IntOffset(f.left.roundToInt(), f.top.roundToInt()) }
            .size(with(d) { f.width.toDp() }, with(d) { f.height.toDp() }).clearAndSetSemantics { }) {
            val k = if (calm) .5f else pulse
            val rad = CornerRadius((TableGeo.CARD_W * TableGeo.CUR_S * TableGeo.RADIUS + TableGeo.FRAME_PAD).dp.toPx())
            drawRoundRect(Y.cream.copy(alpha = (.05f + .07f * k) * on), cornerRadius = rad)
            // cream dashes on a thin ink edge, so the frame reads on the cloth
            val sw = 2.dp.toPx(); val edge = 4f.dp.toPx()
            val dash = PathEffect.dashPathEffect(floatArrayOf(7.dp.toPx(), 5.dp.toPx()))
            val tl = Offset(edge / 2f, edge / 2f); val sz = Size(size.width - edge, size.height - edge)
            drawRoundRect(Y.ink.copy(alpha = .5f * on), topLeft = tl, size = sz, cornerRadius = rad, style = Stroke(edge, pathEffect = dash))
            drawRoundRect(Y.cream.copy(alpha = .95f * on), topLeft = tl, size = sz, cornerRadius = rad, style = Stroke(sw, pathEffect = dash))
        }
    }
    if (deck != null) {
        val a by animateFloatAsState(if (showCount && count > 0) 1f else 0f, tween(if (calm) 1 else 200), label = "count")
        if (a > .01f) Box(Modifier.zIndex(61f)
            .absoluteOffset { IntOffset((deck.left - 6.dp.toPx()).roundToInt(), (deck.top - 8.dp.toPx()).roundToInt()) }
            .graphicsLayer { alpha = a }.height(22.dp).widthIn(min = 22.dp).clip(RoundedCornerShape(11.dp)).background(Y.ink.copy(alpha = .88f))
            .border(1.dp, Y.cream.copy(alpha = .3f), RoundedCornerShape(11.dp)).padding(horizontal = 5.dp).clearAndSetSemantics { },
            contentAlignment = Alignment.Center) {
            Text("$count", fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = Y.cream, maxLines = 1)
        }
    }
}
