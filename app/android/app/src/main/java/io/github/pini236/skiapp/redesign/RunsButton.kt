package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.layout.Arrangement
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.ui.Motion
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.math.min
import kotlin.math.roundToInt

/** The "מסלולים" cell of the bottom bar: the word and, in saffron, the count of named runs. */
internal class RunsFace(val count: Int)

/**
 * Where the button is, and where the shelf's panel is, in the window, for the opening's travelling surface; [p] is the
 * opening's progress, 0 shut and 1 open (it eases itself).
 */
internal class RunsFlight {
    var button by mutableStateOf<Rect?>(null)
    var panel by mutableStateOf<Rect?>(null)
    val p = Animatable(0f)
    companion object {
        val OPEN = CubicBezierEasing(.2f, .8f, .2f, 1f)
        val CLOSE = CubicBezierEasing(.3f, 0f, .2f, 1f)
    }
}

internal object RunsCrop {
    /** the hero picture is cropped 264 by 96 points around the peak, centre (128, 172) (end on the left) or (262, 176) (end on the right) */
    private const val W = 264f
    private const val H = 96f

    /** The crop's x, y, width and height in the picture of [fullW] by [fullH] pixels, whose view is [viewW] points wide. */
    fun rect(fullW: Int, fullH: Int, viewW: Float, endOnLeft: Boolean): IntArray {
        val k = fullW / viewW
        val rw = (W * k).roundToInt().coerceIn(1, fullW); val rh = (H * k).roundToInt().coerceIn(1, fullH)
        val cx = (if (endOnLeft) 128f else 262f) * k; val cy = (if (endOnLeft) 172f else 176f) * k
        return intArrayOf((cx - rw / 2f).roundToInt().coerceIn(0, fullW - rw), (cy - rh / 2f).roundToInt().coerceIn(0, fullH - rh), rw, rh)
    }

    /** The part of a picture [imgW] by [imgH] that covers a window of [aspect] (width over height), centred: x, y, width, height. */
    fun cover(imgW: Int, imgH: Int, aspect: Float): IntArray {
        var sw = imgW; var sh = (sw / aspect).roundToInt()
        if (sh > imgH) { sh = imgH; sw = (sh * aspect).roundToInt() }
        return intArrayOf((imgW - sw) / 2, (imgH - sh) / 2, sw, sh)
    }

    /**
     * Decodes [file] of the packaged pictures at half size and cuts the window's crop out of it. A thumbnail asset per light
     * (about 6 KB each, cut by the build) is for the architect to approve; until then the crop is cut from the hero picture
     * already in the package, off the main thread, and only the crop stays.
     */
    fun load(context: Context, file: String, viewW: Float, endOnLeft: Boolean): ImageBitmap? {
        val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
        val full = runCatching { context.assets.open("redesign/$file").use { BitmapFactory.decodeStream(it, null, opts) } }.getOrNull() ?: return null
        val r = rect(full.width, full.height, viewW, endOnLeft)
        val crop = Bitmap.createBitmap(full, r[0], r[1], r[2], r[3])
        if (crop !== full) full.recycle()
        return crop.asImageBitmap()
    }
}

/** The cell. [hidden]: the opening's travelling surface is drawn in its place. */
@Composable
internal fun RunsButton(face: RunsFace, hidden: Boolean, flight: RunsFlight, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val word = stringResource(R.string.app_runs_button)
    val a11y = word + ", " + face.count
    Row(modifier.fillMaxHeight().hintTarget("find").onGloballyPositioned { if (flight.p.value <= 0.001f) flight.button = it.boundsInWindow() }
        .graphicsLayer { alpha = if (hidden) 0f else 1f }
        .semantics(mergeDescendants = true) { contentDescription = a11y; role = Role.Button }
        .clickable(enabled = !hidden, onClick = onClick).padding(horizontal = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally)) {
        FitText(word, 19f, 13f, Color.White, Modifier.weight(1f, fill = false))
        Text(face.count.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = Enamel.SAFFRON, maxLines = 1, style = TextStyle(fontFeatureSettings = "tnum"))
    }
}

/**
 * The opening's travelling surface: the cell's petrol moves and grows into the shelf's strip (420 ms to open, 280 to close),
 * its word fading; the last quarter hands over to the strip itself. Drawn over the screen from the cell's rectangle, so it is
 * the only copy of the cell while it flies ([RunsFlight.p] between 0 and 1).
 */
@Composable
internal fun BoxScope.RunsGhost(flight: RunsFlight) {
    val density = LocalDensity.current
    // the window's origin on the screen: the ghost sits in a full-size box at the window's origin
    var org by remember { mutableStateOf(Offset.Zero) }
    val p = flight.p.value
    val from = flight.button ?: return
    val to = flight.panel ?: return
    if (p <= 0.001f) return
    val gone = ((p - .75f) / .25f).coerceIn(0f, 1f)
    if (gone >= 1f) return
    val l = from.left + (to.left - from.left) * p; val t = from.top + (to.top - from.top) * p
    val w = from.width + (to.width - from.width) * p; val h = from.height + (to.height - from.height) * p
    Box(Modifier.fillMaxSize().onGloballyPositioned { org = it.boundsInWindow().topLeft }) {
        Box(Modifier.atScreen { IntOffset((l - org.x).roundToInt(), (t - org.y).roundToInt()) }
            .size(with(density) { w.toDp() }, with(density) { h.toDp() })
            .graphicsLayer { alpha = 1f - gone }.clip(Enamel.STRIP).background(Enamel.PETROL).border(2.dp, Enamel.WIRE, Enamel.STRIP), contentAlignment = Alignment.Center) {
            Text(stringResource(R.string.app_runs_button), Modifier.graphicsLayer { alpha = (1f - p / .6f).coerceIn(0f, 1f) }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = Color.White, maxLines = 1, overflow = TextOverflow.Clip)
        }
    }
}
