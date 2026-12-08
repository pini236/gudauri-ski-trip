package io.github.pini236.skiapp.games

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.layer.GraphicsLayer
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.toSize
import io.github.pini236.skiapp.ui.Motion
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

/**
 * What the games page hands to the game it opens, once: where the tapped tile was (window pixels), the page as it looked, and which
 * game. Only Yaniv and אליאס rise (board `PL1`); the page writes it just before it navigates, the game's [ClothRiseHost] takes it.
 */
object ClothRiseHandoff {
    /** Every tile's place on the page, kept by the tiles as they are laid out (window pixels). */
    val bounds = HashMap<String, Rect>()
    internal var tile: Rect? = null
    internal var page: ImageBitmap? = null
    internal var game: String? = null

    /** Called by the page on a tap: the page's picture from its recorded layer, then the open. */
    suspend fun take(game: String, layer: GraphicsLayer?) {
        tile = bounds[game]
        page = runCatching { layer?.toImageBitmap() }.getOrNull()
        this.game = game
    }
}

private val UP_EASE = CubicBezierEasing(.2f, 0f, 0f, 1f)      // out: fast from the tile, settling on the screen
private val DOWN_EASE = CubicBezierEasing(.4f, 0f, 1f, 1f)    // in: the reverse

/**
 * The game's cloth rising from its tile over the games page (board `PL1`, ROUND2-BRIEF section 3): the game is drawn clipped to a
 * rectangle that grows from the tile to the screen in [ClothRise.UP_MS] (the top edge leads), the tile's picture fades from the cloth
 * in the first 45 percent, a soft shadow lifts it off the page; back runs it down in [ClothRise.DOWN_MS], then [onBack]. Reduce motion
 * (the system's animator scale 0): a cross-fade. Opened without a tile (a link, the emulator): no rise. The game's own back handlers
 * come first; this one only catches back where the game has none (its front screen). [content] gets the back to use for its own back
 * controls, so they leave the same way.
 */
@Composable
fun ClothRiseHost(game: String, onBack: () -> Unit, art: @Composable (Modifier) -> Unit = {}, content: @Composable (back: () -> Unit) -> Unit) {
    val ctx = LocalContext.current
    val reduced = remember { Motion.reduced(ctx) }
    val from = remember { ClothRiseHandoff.tile.takeIf { ClothRiseHandoff.game == game } }
    val page = remember { ClothRiseHandoff.page.takeIf { from != null } }
    DisposableEffect(Unit) { ClothRiseHandoff.tile = null; ClothRiseHandoff.page = null; ClothRiseHandoff.game = null; onDispose { } }
    val t = remember { Animatable(if (from == null) 1f else 0f) }
    var leaving by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    LaunchedEffect(Unit) { if (from != null) t.animateTo(1f, tween(if (reduced) 200 else ClothRise.UP_MS, easing = if (reduced) LinearEasing else UP_EASE)) }
    val back: () -> Unit = {
        if (!leaving) {
            leaving = true
            scope.launch { if (from != null) t.animateTo(0f, tween(if (reduced) 160 else ClothRise.DOWN_MS, easing = if (reduced) LinearEasing else DOWN_EASE)); onBack() }
        }
    }
    BackHandler(enabled = !leaving) { back() }
    // only the edges of the rise recompose (the frames in between are drawn from t in the draw and layer phases)
    val rising by remember { derivedStateOf { from != null && t.value < 1f } }
    var origin by remember { mutableStateOf(Offset.Zero) }
    var hostSize by remember { mutableStateOf(Size.Zero) }
    val density = LocalDensity.current

    fun boxAt(size: Size): ClothRise.Box {
        val f = from ?: return ClothRise.Box(0f, 0f, size.width, size.height)
        val a = ClothRise.Box(f.left - origin.x, f.top - origin.y, f.width, f.height)
        return ClothRise.box(a, ClothRise.Box(0f, 0f, size.width, size.height), t.value)
    }

    Box(Modifier.fillMaxSize().onGloballyPositioned { origin = it.positionInWindow(); hostSize = it.size.toSize() }) {
        if (rising) Spacer(Modifier.fillMaxSize().drawBehind {
            // the page as it was, then the cloth's shadow on it
            page?.let { drawImage(it, dstSize = IntSize(size.width.roundToInt(), size.height.roundToInt())) }
            if (!reduced) {
                val b = boxAt(size); val s = ClothRise.shadow(t.value)
                if (s > 0f) for (k in 1..3) {
                    val d = (4 * k).dp.toPx() * s
                    drawRoundRect(Color.Black.copy(alpha = .10f * s), Offset(b.x - d / 2, b.y + d), Size(b.w + d, b.h), CornerRadius(ClothRise.radius(t.value).dp.toPx() + d))
                }
            }
        })
        Box(Modifier.fillMaxSize().graphicsLayer {
            if (from == null) return@graphicsLayer
            if (reduced) { alpha = t.value; return@graphicsLayer }
            if (t.value >= 1f) { clip = false; return@graphicsLayer }
            val b = boxAt(size); val r = ClothRise.radius(t.value).dp.toPx()
            shape = RectAt(b, r); clip = true
        }) {
            content(back)
            // the tile's picture on the cloth, fading out in the first 45 percent of the way
            if (rising && from != null && !reduced) {
                val tileW = with(density) { from.width.toDp() }; val tileH = with(density) { from.height.toDp() }
                Box(Modifier.offset { IntOffset((from.left - origin.x).roundToInt(), (from.top - origin.y).roundToInt()) }.size(tileW, tileH).graphicsLayer {
                    // the picture rides on the cloth: moved and stretched with the rectangle
                    val b = boxAt(hostSize)
                    transformOrigin = TransformOrigin(0f, 0f)
                    translationX = b.x - (from.left - origin.x); translationY = b.y - (from.top - origin.y)
                    scaleX = b.w / from.width.coerceAtLeast(1f); scaleY = b.h / from.height.coerceAtLeast(1f)
                    alpha = ClothRise.picture(t.value)
                }) { art(Modifier.fillMaxSize()) }
            }
        }
    }
}

/** The rounded rectangle the cloth is cut to on its way up. */
private class RectAt(val b: ClothRise.Box, val r: Float) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline =
        Outline.Rounded(RoundRect(b.x, b.y, b.x + b.w, b.y + b.h, CornerRadius(r)))
}
