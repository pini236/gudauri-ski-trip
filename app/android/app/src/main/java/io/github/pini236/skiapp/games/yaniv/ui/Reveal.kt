package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectTapGestures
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
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.games.yaniv.Reveal
import io.github.pini236.skiapp.games.yaniv.Yaniv

private val EIn = CubicBezierEasing(.6f, 0f, .9f, .4f)

/**
 * The reveal on a dark scrim (MOTION.md, "The call, the reveal, Assaf"): the cream stamp with the caller's mark and name; the hands one row
 * at a time, the caller first, each card turning up in turn while the row's sum counts with it; a hand higher than the call dims; then
 * the red Assaf stamp falls on the cream one with the catcher's mark and name, the caller's row turns red and the catchers' rows get a
 * cream frame; as the wheels ride, each row shows what it got. [shown] rows are out, [cards] cards of the last one; [changes] per seat.
 */
@Composable
internal fun RevealLayer(r: Reveal, names: List<String>, shown0: Int, cards0: Int, stamp0: Int, done0: Boolean, over: Boolean, changes0: List<String?>,
                         fonts: YFonts, calm: Boolean, live: Boolean = true, still: Boolean = calm, onTick: (Int) -> Unit = {}, onGone: () -> Unit = {},
                         onNext: () -> Unit) {
    // what the rows showed when the player tapped on: kept while the panel fades out, so nothing jumps before it is gone
    val snap = remember { arrayOfNulls<Any>(5) }
    if (live) { snap[0] = shown0; snap[1] = cards0; snap[2] = stamp0; snap[3] = done0; snap[4] = changes0 }
    val shown = snap[0] as? Int ?: shown0; val cards = snap[1] as? Int ?: cards0; val stamp = snap[2] as? Int ?: stamp0
    val done = snap[3] as? Boolean ?: done0
    @Suppress("UNCHECKED_CAST") val changes = snap[4] as? List<String?> ?: changes0
    // the panel: opaque, the table's own cloth darkened (the same colour the old 80 percent scrim gave), so no card of the table, the
    // piles or my dimmed hand shows through; it fades in over the table (320 ms, as the lamp closes) and out when the next round deals
    val fade = remember { Animatable(0f) }
    LaunchedEffect(live) {
        if (live) fade.animateTo(1f, tween(if (calm) 200 else 320, easing = EOut))
        else { fade.animateTo(0f, tween(if (calm) 160 else 260)); onGone() }
    }
    val callerSum = r.sums[r.caller] ?: 0
    val catcher = r.catchers.firstOrNull()
    // the stamps: the call pops in and settles; Assaf falls from above at 2.5 times its size and the screen shakes once
    val callS = remember { Animatable(if (calm) 1f else .5f) }
    val assafS = remember { Animatable(if (calm) 1f else 2.5f) }
    val shake = remember { Animatable(0f) }
    LaunchedEffect(stamp >= 1) { if (stamp >= 1 && !calm) { callS.animateTo(1.16f, tween(300, easing = EOut)); callS.animateTo(1f, spring(dampingRatio = .55f, stiffness = 420f)) } }
    // Assaf's hit: the lamp swings on its cord (1.7 s, 3.4 degrees, decaying), red ink and lines burst from the stamp, and a red +30
    // leaves the stamp for the caller's sum, which then counts up in six ticks (MOTION.md, +240 and +1,060)
    val swing = remember { Animatable(1f) }
    val fly = remember { Animatable(0f) }
    var ticks by remember { mutableIntStateOf(0) }
    var hit by remember { mutableStateOf<Any?>(null) }
    val pen = ((r.gains[r.caller] ?: 0) - callerSum).coerceAtLeast(0)
    LaunchedEffect(stamp >= 2) {
        if (stamp >= 2 && !calm) {
            assafS.animateTo(1f, tween(180, easing = EIn))
            if (!still) { hit = r; launch { swing.snapTo(0f); swing.animateTo(1f, tween(1700, easing = LinearEasing)) } }
            launch { shake.snapTo(1f); shake.animateTo(0f, tween(340)) }
            if (r.assaf && pen > 0) {
                delay(520); fly.animateTo(1f, tween(440, easing = EOut))
                for (v in 1..6) { ticks = v; onTick(v); delay(60) }
            }
        }
    }
    var root by remember { mutableStateOf(Offset.Zero) }
    var stampAt by remember { mutableStateOf<Offset?>(null) }
    var sumAt by remember { mutableStateOf<Offset?>(null) }
    Box(Modifier.fillMaxSize().graphicsLayer { alpha = fade.value }.background(RevealPanel).onGloballyPositioned { root = it.positionInRoot() }
        .drawWithCache {
            // the lamp over the table, a warm pool low in the middle, hanging from a point far above the screen
            val pivot = Offset(size.width / 2f, -260.dp.toPx())
            val lamp = Brush.radialGradient(listOf(Y.amber.copy(alpha = .12f), Y.amber.copy(alpha = .04f), Color.Transparent), Offset(size.width / 2f, size.height * .66f), size.width * .78f)
            onDrawBehind { val deg = lampAngle(swing.value); if (deg == 0f) drawRect(lamp) else rotate(deg, pivot) { drawRect(lamp, Offset(-size.width, 0f), Size(size.width * 3f, size.height)) } }
        }
        .pointerInput(live) { if (live) detectTapGestures { } }
        .graphicsLayer { val k = shake.value; translationX = if (k > 0f) (11f * density * k * kotlin.math.sin(k * 40f)) else 0f }) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(top = 96.dp, start = 14.dp, end = 14.dp, bottom = 16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.height(150.dp).fillMaxWidth().onGloballyPositioned { val b = it.boundsInRoot(); stampAt = b.center }, contentAlignment = Alignment.Center) {
                if (stamp >= 1) Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.graphicsLayer {
                    scaleX = callS.value; scaleY = callS.value; alpha = if (stamp >= 2) .5f else 1f
                    translationX = if (stamp >= 2) -34f * density else 0f
                }) {
                    Text(stringResource(R.string.yaniv_u_yaniv), Modifier.rotate(-4f).clip(RoundedCornerShape(12.dp)).background(Y.cream).padding(horizontal = 26.dp, vertical = 6.dp),
                        fontFamily = fonts.shout, fontSize = 46.sp, color = Y.redDeep)
                    // knocked aside by Assaf, the call keeps its stamp but not its plate (the caller is in the red row; two plates collided)
                    Who(r.caller, names[r.caller], Y.cream, Y.ink, fonts, Modifier.padding(top = 8.dp).graphicsLayer { alpha = if (stamp >= 2) 0f else 1f })
                }
                if (stamp >= 2) Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.graphicsLayer { scaleX = assafS.value; scaleY = assafS.value }) {
                    Text(stringResource(R.string.yaniv_u_assaf), Modifier.rotate(5f).clip(RoundedCornerShape(12.dp)).background(Y.red).padding(horizontal = 26.dp, vertical = 8.dp),
                        fontFamily = fonts.shout, fontSize = 56.sp, color = Y.cream)
                    if (catcher != null) Who(catcher, names[catcher], Y.red, Y.cream, fonts, Modifier.padding(top = 8.dp))
                }
            }
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                for ((idx, seat) in r.order.withIndex()) {
                    if (idx >= shown) break
                    val hand = r.hands?.get(seat) ?: emptyList()
                    val open = if (idx == shown - 1) cards.coerceIn(0, hand.size) else hand.size
                    val sum = hand.take(open).sumOf { Yaniv.value(it) } + (if (isCallerRow(seat, r) && r.assaf) (pen * ticks + 3) / 6 else 0)
                    val isCaller = seat == r.caller
                    val caught = isCaller && r.assaf && stamp >= 2
                    val catches = stamp >= 2 && seat in r.catchers
                    val above = !isCaller && open == hand.size && sum > callerSum
                    val sumCol = when { caught -> Y.red; isCaller || catches -> Y.amber; else -> Y.cream }
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        // a solid row: never see-through; a hand above the call dims its name and sum, never its cards
                        val dim = if (above) .5f else 1f
                        Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp))
                            .background(if (caught) RevealRowCaught else RevealRow)
                            .border(if (caught || catches) 2.dp else 0.dp, if (caught) Y.red else if (catches) Y.cream else Color.Transparent, RoundedCornerShape(12.dp))
                            .padding(horizontal = 8.dp, vertical = 7.dp), verticalAlignment = Alignment.CenterVertically) {
                            Column(Modifier.width(70.dp).graphicsLayer { alpha = dim }) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    SeatShape(seat, 14.dp)
                                    Text(names[seat], Modifier.padding(start = 5.dp), fontFamily = fonts.body, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                }
                                if (isCaller) Tag(stringResource(R.string.yaniv_u_yaniv), Y.cream, Y.ink, fonts)
                                else if (catches) Tag(stringResource(R.string.yaniv_u_assaf), Y.red, Y.cream, fonts)
                            }
                            Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                                hand.take(open).forEach { c -> androidx.compose.runtime.key(c) { TurnUp(c, fonts, calm) } }
                            }
                            Text("$sum", Modifier.padding(horizontal = 6.dp).graphicsLayer { alpha = dim }
                                .then(if (isCaller) Modifier.onGloballyPositioned { sumAt = it.boundsInRoot().center } else Modifier), fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 24.sp, color = sumCol)
                            val ch = changes.getOrNull(seat)
                            Box(Modifier.width(52.dp), contentAlignment = Alignment.CenterEnd) {
                                if (ch != null) Text(ch, Modifier.clip(RoundedCornerShape(8.dp)).background(if (caught) Y.red else if (ch.startsWith("0")) Y.amber else Y.cream)
                                    .padding(horizontal = 6.dp, vertical = 3.dp), fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 13.sp,
                                    color = if (caught) Y.cream else Y.ink, maxLines = 1)
                            }
                        }
                    }
                }
            }
            if (done) BtnC(if (over) stringResource(R.string.yaniv_u_cont) else stringResource(R.string.yaniv_u_next), fonts.body, Modifier.padding(top = 10.dp)) { if (live) onNext() }
        }
        val from = stampAt; val to = sumAt
        if (from != null && to != null && fly.value > 0f && ticks < 6) {
            Text("+$pen", Modifier.graphicsLayer {
                val k = fly.value
                translationX = from.x - root.x + (to.x - from.x) * k - size.width / 2f
                translationY = from.y - root.y + (to.y - from.y) * k - size.height / 2f - 46f * density * kotlin.math.sin(k * 3.1416f)
                val sc = 1.25f - .35f * k; scaleX = sc; scaleY = sc; rotationZ = 6f * (1f - k)
            }.clip(RoundedCornerShape(8.dp)).background(Y.red).padding(horizontal = 8.dp, vertical = 2.dp).clearAndSetSemantics { },
                fontFamily = fonts.shout, fontSize = 22.sp, color = Y.cream, maxLines = 1)
        }
        Burst(hit, stampAt?.let { it - root }, listOf(ASSAF_LINES to Offset(0f, -4f), ASSAF_INK to Offset(0f, 2f)), still)
    }
}

private fun isCallerRow(seat: Int, r: Reveal) = seat == r.caller

/** The lamp's swing on its cord (prototype `@keyframes swing`): degrees at [t] of the 1.7 s, 0 at rest. */
private fun lampAngle(t: Float): Float {
    if (t <= 0f || t >= 1f) return 0f
    val ks = LAMP_T; val vs = LAMP_DEG
    var i = 0; while (i < ks.size - 2 && t > ks[i + 1]) i++
    val u = ((t - ks[i]) / (ks[i + 1] - ks[i])).coerceIn(0f, 1f)
    val e = u * u * (3f - 2f * u)
    return vs[i] + (vs[i + 1] - vs[i]) * e
}
private val LAMP_T = floatArrayOf(0f, .12f, .32f, .52f, .72f, .88f, 1f)
private val LAMP_DEG = floatArrayOf(0f, 3.4f, -2.5f, 1.6f, -.8f, .3f, 0f)

// the reveal's colours, opaque: the panel is the cloth under the old 80 percent night scrim, a row is that panel with the old 7 percent
// cream (the caught row: 18 percent red), so the look is the approved one and nothing behind can show through
internal val RevealPanel = Color(0xFF090F29)
internal val RevealRow = Color(0xFF1A1F35)
internal val RevealRowCaught = Color(0xFF30192A)

/** A seat's mark and name on a small plate under a stamp: who called, who caught. */
@Composable
private fun Who(seat: Int, name: String, bg: Color, fg: Color, fonts: YFonts, modifier: Modifier = Modifier) {
    Row(modifier.clip(RoundedCornerShape(10.dp)).background(bg).padding(horizontal = 10.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        SeatShape(seat, 15.dp)
        Text(name, fontFamily = fonts.body, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp, color = fg, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
private fun Tag(text: String, bg: Color, fg: Color, fonts: YFonts) {
    Text(text, Modifier.padding(top = 3.dp).clip(RoundedCornerShape(6.dp)).background(bg).padding(horizontal = 6.dp, vertical = 1.dp).clearAndSetSemantics { },
        fontFamily = fonts.shout, fontSize = 12.sp, color = fg, maxLines = 1)
}

/** One revealed card: it drops into the row and turns up (a quarter turn and a short fall); calm: it fades in. */
@Composable
private fun TurnUp(code: String, fonts: YFonts, calm: Boolean) {
    val t = remember { Animatable(if (calm) 1f else 0f) }
    LaunchedEffect(Unit) { if (!calm) t.animateTo(1f, tween(220, easing = EOut)) }
    CardFace(code, 34.dp, fonts.body, Modifier.graphicsLayer {
        val k = t.value
        rotationY = (1f - k) * 90f; translationY = (1f - k) * -14f * density; alpha = if (calm) 1f else (.3f + .7f * k)
        cameraDistance = 12f * density
    })
}
