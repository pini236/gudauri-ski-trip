package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.runtime.setValue
import androidx.annotation.DrawableRes
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.Density
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.ui.Icons
import kotlin.math.cos
import kotlin.math.sin

/**
 * Enamel, the app's design language (design/enamel/README.md): colour under glass, held by a silver wire. This file is its
 * kit: the colours that never change, the enamel surface, and the pieces every screen is made of. What changes between
 * day and night is [SheetInk].
 */
internal object Enamel {
    val PETROL = Color(0xFF0B3840)
    val WIRE = Color(0xFFD9E5E4)
    val INK = Color(0xFF0A1F26)
    val SAFFRON = Color(0xFFFFC02E)
    val SAFFRON_RIM = Color(0xFFFFF0C4)
    val SAFFRON_FOOT = Color(0xFFC98A00)
    /** Recording, and everything that is about it. */
    val RECORD = Color(0xFFA5163B)
    /** Small words on petrol. */
    val ON_PETROL2 = Color(0xFFC9DEDD)

    val LAPIS = Color(0xFF2440A8)
    val TURQUOISE = Color(0xFF0B7F77)
    val PERSIMMON = Color(0xFFF0702C)
    val POMEGRANATE = RECORD
    val SKY = Color(0xFF8FD0EA)
    val PLUM = Color(0xFF5E2470)
    val DEEP = Color(0xFF0B3F48)
    val FERN = Color(0xFF2F8049)

    /** Words on an enamel: white, or ink on the light ones (persimmon, sky, saffron). */
    fun on(c: Color): Color = if (c.luminance() > .28f) INK else Color.White
    /** The second line on an enamel. */
    fun on2(c: Color): Color = if (c.luminance() > .28f) INK.copy(alpha = .82f) else Color(0xEBFFFFFF)

    /** A run's plate, by its colour on the official map (the lines on the mountain keep their own). */
    fun run(color: String): Color = when (color) {
        "green" -> Color(0xFF178A4A); "blue" -> Color(0xFF1B5FC9); "red" -> Color(0xFFC92A23); else -> INK
    }
    /** The metal between the enamels of a mosaic. */
    val METAL get() = Brush.linearGradient(0f to Color.White, .4f to Color(0xFFB9C8C8), .6f to Color(0xFFF4F8F8), 1f to Color(0xFFA9BABA))

    val STRIP = RoundedCornerShape(18.dp)
    val PLATE = RoundedCornerShape(16.dp)
    val TAG = RoundedCornerShape(11.dp)
}

/** The hand-made pins (design/enamel/out), each with the enamel of its section. */
internal enum class Pin(@param:DrawableRes val art: Int, val c: Color) {
    TRIP(R.drawable.en_trip, Enamel.LAPIS), PASS(R.drawable.en_skipass, Enamel.TURQUOISE), GROUP(R.drawable.en_group, Enamel.PERSIMMON),
    LIFTS(R.drawable.en_lifts, Enamel.POMEGRANATE), WEATHER(R.drawable.en_weather, Enamel.POMEGRANATE), FOOD(R.drawable.en_food, Enamel.SKY),
    GAMES(R.drawable.en_games, Enamel.PLUM), DAYS(R.drawable.en_days, Enamel.DEEP), USEFUL(R.drawable.en_useful, Enamel.FERN),
    CAMS(R.drawable.en_cams, Enamel.SAFFRON), MEET(R.drawable.en_meet, Enamel.PERSIMMON), NEW(R.drawable.en_new, Enamel.PETROL),
    VILLAGE(R.drawable.en_village, Enamel.PETROL),
}

/**
 * The enamel: flat [color], light from the upper left, fine rays cut in the metal under the glass, darker where it pools at
 * the wall, and the wire round it. The colour, the rays and the glass are one picture made once ([EnamelGlass]), so a window
 * frame over the live mountain draws a picture and a line, not paths and gradients. Clips to [shape].
 */
internal fun Modifier.enamel(color: Color, shape: Shape, wire: Dp = 2.dp, wireColor: Color = Enamel.WIRE, rays: Boolean = true, pool: Float = 1f): Modifier =
    this.clip(shape).drawWithCache {
        val outline = shape.createOutline(size, layoutDirection, this)
        val glass = EnamelGlass.of(size.width, size.height, density, color, rays, pool)
        val to = androidx.compose.ui.unit.IntSize(kotlin.math.ceil(size.width).toInt(), kotlin.math.ceil(size.height).toInt())
        val rim = if (wire > 0.dp) Stroke(wire.toPx() * 2) else null
        onDrawBehind {
            if (glass != null) drawImage(glass, dstSize = to) else drawRect(color)
            if (rim != null) drawOutline(outline, wireColor, style = rim)
        }
    }

/**
 * The pictures of the enamels, by size, colour and glass; the ones used last are kept, up to 10 MB. Sizes go in steps of
 * 24 px and the picture is stretched the rest, so a surface that grows does not make a new one every frame; a large one
 * (a sheet's or a page's head) is made at half the size.
 */
private object EnamelGlass {
    private data class Key(val w: Int, val h: Int, val color: Color, val rays: Boolean, val pool: Float)
    private val kept = object : android.util.LruCache<Key, ImageBitmap>(10 * 1024) {
        override fun sizeOf(key: Key, value: ImageBitmap) = (value.width * value.height / 256).coerceAtLeast(1)
    }
    private const val STEP = 24

    /** UI thread only. null: too small to be seen, or the colour is not solid. */
    fun of(width: Float, height: Float, density: Float, color: Color, rays: Boolean, pool: Float): ImageBitmap? {
        if (width < 2f || height < 2f || color.alpha < 1f) return null
        fun step(v: Float) = kotlin.math.ceil(v / STEP).toInt() * STEP
        val key = Key(step(width), step(height), color, rays, pool)
        kept.get(key)?.let { return it }
        val k = if (key.w * key.h > 260_000) .5f else 1f
        val w = key.w * k; val h = key.h * k
        val made = ImageBitmap(w.toInt(), h.toInt())
        CanvasDrawScope().draw(Density(density * k), LayoutDirection.Ltr, Canvas(made), Size(w, h)) { paint(color, rays, pool) }
        kept.put(key, made)
        return made
    }

    private fun DrawScope.paint(color: Color, rays: Boolean, pool: Float) {
        val w = size.width; val h = size.height
        drawRect(color)
        // one path of every second ray, from a point under the bottom edge
        if (rays) drawPath(Path().apply {
            val cx = w / 2; val cy = h * 1.18f; val far = w + h * 2
            var a = 180.0
            while (a < 360.0) {
                val r0 = Math.toRadians(a); val r1 = Math.toRadians(a + 1.6)
                moveTo(cx, cy); lineTo(cx + far * cos(r0).toFloat(), cy + far * sin(r0).toFloat()); lineTo(cx + far * cos(r1).toFloat(), cy + far * sin(r1).toFloat()); close()
                a += 3.2
            }
        }, Color(0x0DFFFFFF))
        drawRect(Brush.radialGradient(0f to Color(0x30FFFFFF), .5f to Color(0x12FFFFFF), 1f to Color(0x00FFFFFF),
            center = Offset(w * .26f, 0f), radius = maxOf(w * .62f, h * .5f).coerceAtLeast(1f)))
        // the glass pools darker toward the wall: four soft edges, no steps
        val deep = minOf(15.dp.toPx(), h * .34f, w * .34f).coerceAtLeast(1f); val dark = Color.Black.copy(alpha = .20f * pool); val none = Color(0x00000000)
        val mid = dark.copy(alpha = dark.alpha * .3f)
        drawRect(Brush.verticalGradient(0f to dark, .4f to mid, 1f to none, startY = 0f, endY = deep))
        drawRect(Brush.verticalGradient(0f to none, .6f to mid, 1f to dark, startY = h - deep, endY = h))
        drawRect(Brush.horizontalGradient(0f to dark, .4f to mid, 1f to none, startX = 0f, endX = deep))
        drawRect(Brush.horizontalGradient(0f to none, .6f to mid, 1f to dark, startX = w - deep, endX = w))
    }
}

/** Presses in by three points, like a button in its cup. */
@Composable
internal fun Modifier.sink(src: MutableInteractionSource, by: Dp = 3.dp): Modifier {
    val down by src.collectIsPressedAsState()
    val y = animateFloatAsState(if (down) 1f else 0f, tween(if (down) 60 else 140), label = "sink")
    return graphicsLayer { translationY = y.value * by.toPx() }
}

/** A pin's picture; decoration only, never read aloud. */
@Composable
internal fun PinArt(pin: Pin, size: Dp, modifier: Modifier = Modifier) = ArtPic(pin.art, modifier.size(size))

@Composable
internal fun ArtPic(@DrawableRes art: Int, modifier: Modifier = Modifier) =
    Image(painterResource(art), null, modifier.clearAndSetSemantics { }, contentScale = ContentScale.Fit)

/** The one main action of a screen: saffron with a light rim and a foot it is pressed down on; a light passes over it once. */
@Composable
internal fun Cta(text: String, modifier: Modifier = Modifier, enabled: Boolean = true, busy: Boolean = false, icon: ImageVector? = null, small: Boolean = false,
                 desc: String? = null, glint: Boolean = true, onClick: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    val down by src.collectIsPressedAsState()
    val y = animateFloatAsState(if (down && enabled) 1f else 0f, tween(if (down) 50 else 130), label = "cta")
    val reduced = still()
    val pass = remember { Animatable(0f) }
    if (glint && enabled && !busy && !reduced) LaunchedEffect(Unit) { kotlinx.coroutines.delay(500); pass.animateTo(1f, tween(900, easing = FastOutSlowInEasing)) }
    val shape = RoundedCornerShape(if (small) 14.dp else 16.dp)
    Box(modifier.heightIn(min = if (small) 47.dp else 55.dp).alpha(if (enabled) 1f else .45f).drawWithCache {
        val foot = 3.dp.toPx(); val r = CornerRadius((if (small) 14.dp else 16.dp).toPx())
        val face = Size(size.width, size.height - foot)
        val top = Brush.radialGradient(listOf(Color(0x99FFFFFF), Color(0x00FFFFFF)), Offset(size.width * .26f, 0f), (size.width * .6f).coerceAtLeast(1f))
        val low = Brush.verticalGradient(.62f to Color(0x00C97900), 1f to Color(0x47C97900), startY = 0f, endY = face.height)
        val rim = 2.5.dp.toPx(); val rimS = Stroke(rim)
        val clip = Path().apply { addRoundRect(androidx.compose.ui.geometry.RoundRect(Rect(Offset.Zero, face), r)) }
        val band = size.width * .22f
        val shine = Brush.horizontalGradient(0f to Color(0x00FFFFFF), .5f to Color(0x8CFFFFFF), 1f to Color(0x00FFFFFF), startX = 0f, endX = band)
        onDrawBehind {
            drawRoundRect(Enamel.SAFFRON_FOOT, Offset(0f, foot), face, r)
            translateY(y.value * foot) {
                drawRoundRect(Enamel.SAFFRON, Offset.Zero, face, r); drawRoundRect(top, Offset.Zero, face, r); drawRoundRect(low, Offset.Zero, face, r)
                val p = pass.value
                if (p > 0f && p < 1f) clipPath(clip) {
                    val x = -band * 1.5f + p * (size.width + band * 3)
                    drawContext.canvas.save(); drawContext.transform.translate(x, 0f); drawContext.transform.rotate(14f, Offset(0f, face.height / 2))
                    drawRect(shine, Offset(0f, -face.height), Size(band, face.height * 3)); drawContext.canvas.restore()
                }
                drawRoundRect(Enamel.SAFFRON_RIM, Offset(rim / 2, rim / 2), Size(face.width - rim, face.height - rim), CornerRadius(r.x - rim / 2), style = rimS)
            }
        }
    }.clip(shape).semantics { role = Role.Button; if (desc != null) contentDescription = desc }
        .clickable(src, null, enabled = enabled && !busy, onClick = onClick)
        .padding(bottom = 3.dp).padding(horizontal = 16.dp, vertical = 8.dp).graphicsLayer { translationY = y.value * 3.dp.toPx() }, contentAlignment = Alignment.Center) {
        if (busy) Borjgali(26.dp, Enamel.INK)
        else Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp)) {
            if (icon != null) Icon(icon, null, Modifier.size(if (small) 19.dp else 22.dp), tint = Enamel.INK)
            Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = if (small) 16.5.sp else 19.sp, lineHeight = 1.1.em, color = Enamel.INK, maxLines = 2, textAlign = TextAlign.Center)
        }
    }
}

private inline fun androidx.compose.ui.graphics.drawscope.DrawScope.translateY(y: Float, block: androidx.compose.ui.graphics.drawscope.DrawScope.() -> Unit) {
    drawContext.transform.translate(0f, y); block(); drawContext.transform.translate(0f, -y)
}

/** The second button: clear, the same shape, a two-point line. [on]: over an enamel or the mountain (white words). */
@Composable
internal fun Second(text: String, k: SheetInk, modifier: Modifier = Modifier, icon: ImageVector? = null, color: Color = k.ink, edge: Color = k.line, small: Boolean = false,
                    enabled: Boolean = true, onClick: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    val shape = RoundedCornerShape(if (small) 14.dp else 16.dp)
    Box(modifier.sink(src, 2.dp).heightIn(min = if (small) 44.dp else 52.dp).alpha(if (enabled) 1f else .45f).clip(shape).border(2.dp, edge, shape).semantics { role = Role.Button }
        .clickable(src, androidx.compose.material3.ripple(), enabled = enabled, onClick = onClick).padding(horizontal = 14.dp, vertical = 8.dp), contentAlignment = Alignment.Center) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            if (icon != null) Icon(icon, null, Modifier.size(20.dp), tint = color)
            Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, lineHeight = 1.1.em, color = color, maxLines = 2, textAlign = TextAlign.Center)
        }
    }
}

/**
 * Tabs: one frame cut into equal parts, the chosen one petrol enamel. [tag] is put on each tab's node (a test tag, a hint's
 * target); [badge] draws at a tab's end.
 */
@Composable
internal fun Segments(labels: List<String>, chosen: Int, k: SheetInk, modifier: Modifier = Modifier, each: (Int) -> Modifier = { Modifier }, size: TextUnit = 16.sp,
                      badge: (@Composable RowScope.(Int) -> Unit)? = null, onPick: (Int) -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    // the line under the chosen one's own wire, not over it
    Row(modifier.fillMaxWidth().clip(shape).drawBehind { drawRoundRect(k.line, cornerRadius = CornerRadius(14.dp.toPx()), style = Stroke(4.dp.toPx())) }) {
        for ((i, t) in labels.withIndex()) {
            val on = i == chosen
            // four and more: a longer word gets a wider place, so it keeps its size
            val part = if (labels.size < 4) 1f else t.length.coerceIn(6, 12) + if (badge != null && i == labels.lastIndex) 3f else 0f
            Row(Modifier.weight(part).heightIn(min = 46.dp).let { if (on) it.enamel(Enamel.PETROL, shape, pool = .7f) else it.clip(shape) }.then(each(i))
                .semantics { role = Role.Tab; this.selected0(on) }.clickable { onPick(i) }.padding(horizontal = 5.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically) {
                // a long word (Russian, large text) gets smaller, never broken in two
                val many = ' ' in t.trim()
                FitText(t, size.value, size.value * .66f, if (on) Color.White else k.ink, Modifier.weight(1f, fill = false), maxLines = if (many) 2 else 1, align = TextAlign.Center)
                badge?.invoke(this, i)
            }
        }
    }
}

private fun androidx.compose.ui.semantics.SemanticsPropertyReceiver.selected0(on: Boolean) { this[androidx.compose.ui.semantics.SemanticsProperties.Selected] = on }

/** Open, closed and the like: filled green with white words, or an outline. */
@Composable
internal fun StatusLabel(text: String, open: Boolean, k: SheetInk, modifier: Modifier = Modifier, color: Color? = null) {
    val shape = RoundedCornerShape(8.dp)
    val fill = color ?: Color(0xFF148046)
    Box(modifier.clip(shape).let { if (open) it.background(fill).border(1.5.dp, Color(0x80FFFFFF), shape) else it.border(1.5.dp, k.line, shape) }
        .padding(horizontal = 10.dp, vertical = 4.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = if (open) Enamel.on(fill) else k.ink2, maxLines = 1, softWrap = false)
    }
}

/** The status bar's icons, light or dark, by what stands under them now: the last page or sheet that says so wins. */
internal object StatusIcons {
    private val said = androidx.compose.runtime.mutableStateListOf<Pair<Any, Boolean>>()
    /** true: light icons, false: dark ones, null: nobody says, the app's own rule */
    val light: Boolean? get() = said.lastOrNull()?.second
    @Composable
    fun Light(light: Boolean) = androidx.compose.runtime.DisposableEffect(light) {
        val me = Any() to light
        said += me; onDispose { said.remove(me) }
    }
}

/** The wire between the cells of a strip. */
@Composable
internal fun WireV(modifier: Modifier = Modifier, color: Color = Enamel.WIRE) = Box(modifier.width(2.dp).fillMaxHeight().background(color))

/** The line between a sheet's rows. */
@Composable
internal fun LineH(k: SheetInk, modifier: Modifier = Modifier) = Box(modifier.fillMaxWidth().height(1.5.dp).background(k.line))

/** What a sheet or a page is about: its pin, a title and one line. [side]: something of its own at the title's side. */
internal class Head(val pin: Pin, val title: String, val sub: String? = null, val color: Color = pin.c, val subDesc: String? = null,
                    /** a touch on the title, and one small action under it (its sign and word) */
                    val onTitle: (() -> Unit)? = null, val act: String? = null, val actIcon: ImageVector? = null, val onAct: (() -> Unit)? = null)

internal const val PIN_OVER = 34

/** Two lines of the same length, never one word alone on the second. */
private val EVEN = androidx.compose.ui.text.TextStyle(lineBreak = androidx.compose.ui.text.style.LineBreak.Heading)

/** The enamel top of a sheet; the pin stands at its far side, over the edge. Title and line keep clear of it. */
@Composable
internal fun SheetHead(h: Head, shape: Shape, modifier: Modifier = Modifier, grab: Boolean = true) {
    val big = bigText()
    Box(modifier.fillMaxWidth().heightIn(min = 104.dp).enamel(h.color, shape, 2.5.dp)) {
        if (grab) Box(Modifier.align(Alignment.TopCenter).padding(top = 9.dp).size(40.dp, 4.dp).clip(CircleShape).background(Enamel.on(h.color).copy(alpha = .72f)))
        Column(Modifier.align(Alignment.CenterStart).fillMaxWidth().padding(start = 22.dp, end = if (big) 22.dp else 150.dp, top = 22.dp, bottom = 14.dp), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(h.title, Modifier.semantics { heading() }.let { m -> h.onTitle?.let { go -> m.clickable(onClick = go) } ?: m }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = if (h.title.length > 15) 24.sp else 30.sp, lineHeight = 1.05.em, color = Enamel.on(h.color),
                maxLines = 2, overflow = TextOverflow.Ellipsis)
            if (h.sub != null) Text(h.sub, if (h.subDesc != null) Modifier.semantics { contentDescription = h.subDesc } else Modifier, fontFamily = Gudi, fontSize = 13.5.sp, lineHeight = 1.25.em, style = EVEN, color = Enamel.on2(h.color), maxLines = 3)
            if (h.act != null) Row(Modifier.padding(top = 5.dp).height(36.dp).alpha(if (h.onAct == null) .5f else 1f).enamel(Enamel.PETROL, Enamel.TAG, 1.5.dp).semantics { role = Role.Button }
                .clickable(enabled = h.onAct != null) { h.onAct?.invoke() }.padding(horizontal = 11.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                if (h.actIcon != null) Icon(h.actIcon, null, Modifier.size(17.dp), tint = Enamel.SAFFRON)
                Text(h.act, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.5.sp, color = Color.White, maxLines = 1)
            }
        }
    }
}

/** The pin of a sheet's head: it settles into place once the sheet is up. */
@Composable
internal fun BoxScope.HeadPin(pin: Pin, size: Dp = 134.dp) {
    if (bigText()) return
    val reduced = still()
    val a = remember { Animatable(if (reduced) 1f else 0f) }
    LaunchedEffect(Unit) { if (!reduced) { kotlinx.coroutines.delay(120); a.animateTo(1f, tween(220, easing = FastOutSlowInEasing)) } }
    PinArt(pin, size, Modifier.align(Alignment.TopEnd).padding(end = 12.dp).graphicsLayer { val s = .8f + .2f * a.value; scaleX = s; scaleY = s; alpha = a.value })
}

/**
 * The top of a full page: enamel up to under the status bar, the way back, a title and the pin hanging over the lower edge.
 * [tail]: what stands at the title's end instead of the pin.
 */
@Composable
internal fun PageHead(h: Head, onBack: () -> Unit, modifier: Modifier = Modifier, back: ImageVector = Icons.back, backDesc: String = stringResource(R.string.app_g_back),
                      tail: (@Composable () -> Unit)? = null) {
    val big = bigText()
    val on = Enamel.on(h.color)
    val shape = RoundedCornerShape(bottomStart = 26.dp, bottomEnd = 26.dp)
    StatusIcons.Light(on == Color.White)
    Box(modifier.fillMaxWidth()) {
        Box(Modifier.fillMaxWidth().enamel(h.color, shape, 2.5.dp).statusBarsPadding()) {
            Row(Modifier.fillMaxWidth().heightIn(min = 84.dp).padding(start = 10.dp, end = if (big || tail != null) 14.dp else 116.dp, top = 6.dp, bottom = 12.dp), verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Box(Modifier.size(48.dp).clip(CircleShape).semantics { contentDescription = backDesc; role = Role.Button }.clickable(onClick = onBack), contentAlignment = Alignment.Center) {
                    Icon(back, null, Modifier.size(26.dp), tint = on)
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(h.title, Modifier.semantics { heading() }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = if (h.title.length > 15) 24.sp else 30.sp, lineHeight = 1.05.em, color = on, maxLines = 2)
                    if (h.sub != null) Text(h.sub, fontFamily = Gudi, fontSize = 13.5.sp, lineHeight = 1.25.em, color = Enamel.on2(h.color), maxLines = 2)
                }
                tail?.invoke()
            }
        }
        if (!big && tail == null) PinArt(h.pin, 108.dp, Modifier.align(Alignment.BottomEnd).padding(end = 10.dp).graphicsLayer { translationY = 14.dp.toPx() })
    }
}

/** A block on the ground: a plate with a two-point line. */
@Composable
internal fun Plate(k: SheetInk, modifier: Modifier = Modifier, pad: Dp = 14.dp, gap: Dp = 8.dp, content: @Composable ColumnScope.() -> Unit) =
    Column(modifier.fillMaxWidth().clip(Enamel.PLATE).background(k.plate).border(2.dp, k.line, Enamel.PLATE).padding(pad), verticalArrangement = Arrangement.spacedBy(gap), content = content)

/** A round control on the mountain: petrol, the wire, a white sign (saffron when it is on). */
@Composable
internal fun RoundPin(icon: ImageVector, desc: String, modifier: Modifier = Modifier, on: Boolean = false, size: Dp = 48.dp, color: Color = Enamel.PETROL, onClick: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    Box(modifier.sink(src, 2.dp).size(size).shadow(6.dp, CircleShape).enamel(color, CircleShape).semantics { contentDescription = desc; role = Role.Button }
        .clickable(src, androidx.compose.material3.ripple(), onClick = onClick), contentAlignment = Alignment.Center) {
        Icon(icon, null, Modifier.size(size * .48f), tint = if (on) Enamel.SAFFRON else Enamel.on(color))
    }
}

/** The borjgali, Georgia's turning sun, while something loads: one turn in seven seconds; still with reduced motion. */
@Composable
internal fun Borjgali(size: Dp, color: Color, modifier: Modifier = Modifier) {
    val reduced = still()
    val turn = if (reduced) null else rememberInfiniteTransition(label = "borjgali").animateFloat(0f, 360f, infiniteRepeatable(tween(7000, easing = LinearEasing)), label = "turn")
    Canvas(modifier.size(size)) {
        val r = this.size.minDimension / 2; val c = center
        rotate(turn?.value ?: 0f) {
            for (i in 0 until 7) rotate(i * 360f / 7) {
                drawArc(color, 150f, 130f, false, Offset(c.x - r * .12f, c.y - r * .96f), Size(r * .74f, r * .74f), style = Stroke(r * .17f, cap = androidx.compose.ui.graphics.StrokeCap.Round))
            }
            drawCircle(color, r * .2f, c)
        }
    }
}

/** The phone asks for no motion: things then only fade or stand still. */
@Composable
internal fun still(): Boolean { val c = androidx.compose.ui.platform.LocalContext.current; return remember { io.github.pini236.skiapp.ui.Motion.reduced(c) } }

/** One line of a name that steps down in size, never cut, until it fits (Russian and Georgian names run long). */
@Composable
internal fun FitText(text: String, from: Float, to: Float, color: Color, modifier: Modifier = Modifier, weight: FontWeight = FontWeight.Bold, maxLines: Int = 1, align: TextAlign? = null) {
    var size by remember(text, from) { androidx.compose.runtime.mutableFloatStateOf(from) }
    Text(text, modifier, fontFamily = Gudi, fontWeight = weight, fontSize = size.sp, lineHeight = 1.08.em, color = color, maxLines = maxLines, softWrap = maxLines > 1, textAlign = align,
        overflow = if (size > to) TextOverflow.Clip else TextOverflow.Ellipsis, onTextLayout = { if (it.hasVisualOverflow && size > to) size = (size - 1f).coerceAtLeast(to) })
}

/** A small sheet over everything (a member's actions, a permission asked): the system's own sheet, with the section's enamel on top. */
@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
internal fun EnamelModal(k: SheetInk, head: Head, onDismiss: () -> Unit, gap: Dp = 12.dp, content: @Composable ColumnScope.() -> Unit) {
    val top = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)
    androidx.compose.material3.ModalBottomSheet(onDismissRequest = onDismiss, containerColor = k.surf.copy(alpha = 1f), shape = top, dragHandle = null, scrimColor = k.veil) {
        Box(Modifier.fillMaxWidth()) {
            SheetHead(head, top)
            if (!bigText()) PinArt(head.pin, 92.dp, Modifier.align(Alignment.CenterEnd).padding(end = 18.dp))
        }
        Column(Modifier.navigationBarsPadding().padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 12.dp), verticalArrangement = Arrangement.spacedBy(gap), content = content)
    }
}

/** A sign in a small medallion of enamel, at a row's start. */
@Composable
internal fun Medal(icon: ImageVector, color: Color = Enamel.PETROL, size: Dp = 40.dp) =
    Box(Modifier.size(size).enamel(color, CircleShape, 1.5.dp, rays = false, pool = .5f), contentAlignment = Alignment.Center) { Icon(icon, null, Modifier.size(size * .54f), tint = Enamel.on(color)) }

/** The small words over a group of rows. */
@Composable
internal fun GroupTitle(text: String, k: SheetInk, modifier: Modifier = Modifier) = Text(text, modifier.semantics { heading() }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.5.sp, color = k.ink2)

/** The numbers of a thing side by side, big, a wire between them (the run, a lift, a descent, a day). */
@Composable
internal fun NumberRow(nums: List<Pair<String, String>>, k: SheetInk, modifier: Modifier = Modifier, big: Float = 34f) {
    if (nums.isEmpty()) return
    if (bigText()) { Column(modifier, verticalArrangement = Arrangement.spacedBy(8.dp)) { for (n in nums) NumberCell(n, k, big, Modifier) }; return }
    Row(modifier.fillMaxWidth()) {
        for ((i, n) in nums.withIndex()) NumberCell(n, k, big, Modifier.weight(1f).let { m -> if (i > 0) m.wireStart(k.line).padding(start = 14.dp, end = 4.dp) else m.padding(end = 6.dp) })
    }
}

@Composable
private fun NumberCell(n: Pair<String, String>, k: SheetInk, big: Float, modifier: Modifier) = Column(modifier) {
    FitText(n.first, big, 18f, k.ink)
    Text(n.second, fontFamily = Gudi, fontSize = 13.sp, lineHeight = 1.15.em, color = k.ink2, maxLines = 2)
}

/**
 * The enamel top of a sheet that lives over the map (food, useful places, cameras, the village): the grabber, a medallion or
 * nothing, the title and one line, and a close at the end. The section's pin stands beside it as [MapSheetPin].
 */
@Composable
internal fun MapSheetHead(title: String, sub: String?, color: Color, medal: (@Composable () -> Unit)? = null, onClose: (() -> Unit)? = null, closeLabel: String? = null, pinRoom: Boolean = medal == null) {
    val top = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp); val on = Enamel.on(color)
    Box(Modifier.fillMaxWidth().heightIn(min = 76.dp).enamel(color, top, 2.5.dp)) {
        Box(Modifier.align(Alignment.TopCenter).padding(top = 8.dp).size(40.dp, 4.dp).clip(CircleShape).background(on.copy(alpha = .72f)))
        Row(Modifier.align(Alignment.CenterStart).fillMaxWidth().padding(start = 18.dp, end = if (onClose != null) 6.dp else if (pinRoom && !bigText()) 124.dp else 18.dp, top = 18.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            medal?.invoke()
            Column(Modifier.weight(1f)) {
                FitText(title, 25f, 18f, on, Modifier.semantics { heading() }, maxLines = 2)
                if (!sub.isNullOrEmpty()) Text(sub, fontFamily = Gudi, fontSize = 13.5.sp, lineHeight = 1.2.em, color = Enamel.on2(color), maxLines = 2, overflow = TextOverflow.Ellipsis)
            }
            if (onClose != null) Box(Modifier.size(48.dp).clip(CircleShape).semantics { role = Role.Button }.clickable(onClick = onClose), contentAlignment = Alignment.Center) {
                Icon(Icons.x, closeLabel, Modifier.size(24.dp), tint = on)
            }
        }
    }
}

/** The pin beside a [MapSheetHead], standing over the sheet's edge; [sheet] is the sheet's height. */
@Composable
internal fun BoxScope.MapSheetPin(pin: Pin, sheet: Dp) {
    if (!bigText()) PinArt(pin, 112.dp, Modifier.align(Alignment.BottomEnd).padding(end = 10.dp).offset(y = -(sheet - 84.dp)))
}

/** The round enamel button over the map (back, on the food map and its kin). */
@Composable
internal fun MapBack(modifier: Modifier, label: String, onClick: () -> Unit) =
    Box(modifier.size(48.dp).shadow(8.dp, RoundedCornerShape(14.dp), clip = false).enamel(Enamel.PETROL, RoundedCornerShape(14.dp), rays = false).semantics { role = Role.Button }.clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Icon(Icons.back, label, Modifier.size(24.dp), tint = Color.White)
    }

/** A filter chip on a sheet: petrol enamel when on, else a plate with a line. */
@Composable
internal fun PlateChip(text: String, on: Boolean, k: SheetInk, modifier: Modifier = Modifier, color: Color = Enamel.PETROL, ink: Color = k.ink, edge: Color = k.line, onClick: () -> Unit) {
    val shape = RoundedCornerShape(12.dp)
    Box(modifier.heightIn(min = 44.dp).let { m -> if (on) m.enamel(color, shape, rays = false) else m.clip(shape).background(k.plate).border(2.dp, edge, shape) }
        .semantics { role = Role.Tab; this.selected0(on) }.clickable(onClick = onClick).padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = if (on) Enamel.on(color) else ink, maxLines = 1)
    }
}

/** The strip at the top of a page over the mountain or a day: back, the words, and what stands at its end. 54 high. */
@Composable
internal fun BackStrip(title: String, modifier: Modifier = Modifier, color: Color = Enamel.PETROL, onBack: () -> Unit, tail: (@Composable RowScope.() -> Unit)? = null) {
    val back = stringResource(R.string.app_g_back)
    Row(modifier.statusBarsPadding().padding(8.dp).fillMaxWidth().heightIn(min = 54.dp).shadow(10.dp, Enamel.STRIP, clip = false).enamel(color, Enamel.STRIP), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(50.dp).clip(CircleShape).clickable(role = Role.Button) { onBack() }.semantics { contentDescription = back }, contentAlignment = Alignment.Center) {
            Icon(Icons.back, null, Modifier.size(24.dp), tint = Enamel.on(color))
        }
        FitText(title, 18f, 13.5f, Enamel.on(color), Modifier.weight(1f).padding(end = 12.dp), maxLines = 2)
        tail?.invoke(this)
    }
}

/** A small word on a strip ("example"). */
@Composable
internal fun StripTag(text: String, modifier: Modifier = Modifier) = Text(text, modifier.clip(RoundedCornerShape(8.dp)).background(Enamel.SAFFRON).padding(horizontal = 9.dp, vertical = 3.dp),
    fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Enamel.INK, maxLines = 1)
