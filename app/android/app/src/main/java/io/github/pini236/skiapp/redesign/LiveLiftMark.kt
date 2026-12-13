package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import io.github.pini236.skiapp.map.MapScene

/**
 * The chosen lift's two stations (L-3, the handoff's section 1): the bottom a ring (r 7), the top filled (r 8), both with
 * a 2 dp casing ring; projected through the stage on every frame, as [RankDiscs] are, so the same marks sit on the
 * picture and on the live model (each stage draws the line itself). Nothing over the top pill. The name flag is A2's.
 */
@Composable
internal fun LiftStations(view: Stage, scene: MapScene, id: String, night: Boolean) {
    val ends = remember(id) {
        scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, id))?.let { StageLift.bottomFirst(it, scene.terrain::elev) }
            ?.let { p -> val n = p.size / 2; floatArrayOf(p[0], p[1], p[(n - 1) * 2], p[(n - 1) * 2 + 1]) }
    } ?: return
    // L-6: the stations are projected in the draw, with the pose the stage draws with in that frame (a value kept from the
    // frame loop is a frame late); the loop only wakes the draw on the live model, whose pose is not snapshot state
    val tick = remember(id) { androidx.compose.runtime.mutableIntStateOf(0) }
    LaunchedEffect(id) { while (true) { withFrameNanos { }; tick.intValue++ } }
    val guard = with(LocalDensity.current) { TOP_GUARD_DP.dp.toPx() }
    val ink = Color(if (night) StageLift.INK_NIGHT else StageLift.INK_DAY)
    val cs = Color(if (night) StageLift.CASE_NIGHT else StageLift.CASE_DAY)
    Canvas(Modifier.fillMaxSize()) {
        tick.intValue
        val at = view.toScreen(ends[0], ends[1])?.let { Offset(it[0], it[1]) } to view.toScreen(ends[2], ends[3])?.let { Offset(it[0], it[1]) }
        val ring = StageLift.RING_DP.dp.toPx()
        at.first?.takeIf { it.y > guard }?.let { p ->
            val r = StageLift.BOTTOM_R_DP.dp.toPx()
            drawCircle(cs, r, p); drawCircle(ink, r - ring / 2, p, style = Stroke(ring))
        }
        at.second?.takeIf { it.y > guard }?.let { p ->
            val r = StageLift.TOP_R_DP.dp.toPx()
            drawCircle(cs, r, p); drawCircle(ink, r - ring, p)
        }
    }
}
