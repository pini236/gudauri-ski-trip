package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import kotlinx.coroutines.delay
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * A puff of particles from one point, the prototype's `FX.burst` (`prototype/src/fx.js`): paper dust when a throw lands, red ink when
 * Assaf hits. Speeds and sizes are in dp (the prototype's 390-point frame), the place in the layer's pixels. Cheap by design: at most
 * 90 plain circles or short lines, their places computed from the time in closed form (drag and gravity), no blur, nothing allocated
 * while drawing; one [Canvas] that redraws only while the puff lives.
 */
internal class BurstSpec(
    val n: Int, val speed: Float, val g: Float = 380f, val drag: Float = 1.6f, val life: Float = .8f, val r: Float = 2.4f, val a: Float = .95f,
    val cols: List<Color>, val dir: Float? = null, val spread: Float = 1f, val w: Float = 0f, val h: Float = 0f, val lines: Boolean = false,
)

private const val F = 8   // per particle: x0, y0, vx, vy, radius, life, colour index, unused

/** Plays [specs] from [at] each time [trigger] changes to a new non-null value, after [delayMs]; nothing when [off]. */
@Composable
internal fun Burst(trigger: Any?, at: Offset?, specs: List<Pair<BurstSpec, Offset>>, off: Boolean, delayMs: Int = 0, modifier: Modifier = Modifier) {
    if (off || at == null) return
    val total = specs.sumOf { min(it.first.n, 90) }.coerceAtMost(90)
    val parts = remember(trigger) { FloatArray(total * F) }
    val cols = remember(trigger) { specs.flatMap { it.first.cols } }
    val maxLife = remember(trigger) { (specs.maxOfOrNull { it.first.life } ?: 0f) * 1.2f }
    val t = remember(trigger) { Animatable(if (trigger == null) maxLife else -1f) }
    LaunchedEffect(trigger) {
        if (trigger == null) return@LaunchedEffect
        val rnd = Random(trigger.hashCode())
        var k = 0; var c0 = 0
        for ((sp, d) in specs) {
            for (i in 0 until sp.n) {
                if (k >= total) break
                val ang = sp.dir?.let { it + (rnd.nextFloat() - .5f) * 6.283f * sp.spread } ?: (rnd.nextFloat() * 6.283f)
                val s = sp.speed * (.35f + rnd.nextFloat() * .65f)
                val o = k * F
                parts[o] = d.x + (rnd.nextFloat() - .5f) * sp.w; parts[o + 1] = d.y + (rnd.nextFloat() - .5f) * sp.h
                parts[o + 2] = cos(ang) * s; parts[o + 3] = sin(ang) * s
                parts[o + 4] = sp.r * (.5f + rnd.nextFloat()); parts[o + 5] = sp.life * (.6f + rnd.nextFloat() * .6f)
                parts[o + 6] = (c0 + i % sp.cols.size).toFloat(); parts[o + 7] = 0f
                k++
            }
            c0 += sp.cols.size
        }
        if (delayMs > 0) delay(delayMs.toLong())
        t.snapTo(0f)
        t.animateTo(maxLife, tween((maxLife * 1000).toInt(), easing = LinearEasing))
    }
    // the spec of each particle, by its index: gravity, drag, alpha and line, looked up without allocating
    val kind = remember(trigger) {
        val a = IntArray(total); var k = 0
        specs.forEachIndexed { si, (sp, _) -> repeat(sp.n) { if (k < total) { a[k] = si; k++ } } }
        a
    }
    Canvas(modifier.fillMaxSize()) {
        val tt = t.value
        if (tt < 0f || tt >= maxLife) return@Canvas
        val px = density
        for (k in 0 until total) {
            val o = k * F
            val life = parts[o + 5]
            if (tt >= life) continue
            val sp = specs[kind[k]].first
            val d = sp.drag; val g = sp.g
            val e = exp(-d * tt)
            val vx = parts[o + 2]; val vy = parts[o + 3]
            // dv/dt = g - d v: v = g/d + (v0 - g/d) e^(-dt); x = v0 (1 - e^(-dt)) / d
            val x = at.x + (parts[o] + vx * (1f - e) / d) * px
            val y = at.y + (parts[o + 1] + g / d * tt + (vy - g / d) * (1f - e) / d) * px
            val kk = 1f - tt / life
            val alpha = (min(1f, kk * 1.6f) * sp.a).coerceIn(0f, 1f)
            val col = cols[parts[o + 6].toInt()].copy(alpha = alpha)
            if (sp.lines) {
                val lx = vx * e * .05f * px; val ly = (g / d + (vy - g / d) * e) * .05f * px
                drawLine(col, Offset(x, y), Offset(x - lx, y - ly), parts[o + 4] * px, StrokeCap.Round)
            } else drawCircle(col, parts[o + 4] * (.5f + kk * .5f) * px, Offset(x, y))
        }
    }
}

// the prototype's puffs (game.js): a throw's paper dust (line 337), Assaf's lines and ink (lines 474 and 475)
internal val DUST = BurstSpec(6, speed = 70f, g = 120f, life = .4f, a = .5f, dir = -1.57f, spread = .5f, w = 70f, cols = listOf(Y.cream))
internal val ASSAF_LINES = BurstSpec(40, speed = 640f, lines = true, g = 0f, drag = 3.2f, life = .42f, r = 2.4f, cols = listOf(Y.cream, Color(0xFFFFB4A6)))
internal val ASSAF_INK = BurstSpec(46, speed = 380f, g = 520f, life = .9f, w = 210f, h = 70f, r = 3.2f, cols = listOf(Y.red, Y.red, Y.redDeep, Y.cream))
