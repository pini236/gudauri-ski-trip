package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.Geo
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.whatsnew.WhatsNew
import io.github.pini236.skiapp.whatsnew.WhatsNewStyle as S
import io.github.pini236.skiapp.whatsnew.WnRules
import kotlin.math.abs
import kotlin.math.roundToInt
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.coroutines.resume

/**
 * One approximate route of "new this season" as the layer keeps it: its line in metres of the site's projection, and
 * the arrays the draw fills with its screen points (allocated once; the draw writes into them, nothing new per frame).
 */
internal class WnLine(val route: WhatsNew.Route, val item: String, val kobi: Boolean, val m: FloatArray) {
    val xy = FloatArray(m.size)
    val seen = BooleanArray(m.size / 2)
    val pick = StagePick.Line(WnRules.key(item), xy, seen)
    val path = Path()
    /** the drawn part while the tour draws the line in (trimmed from [path]; made once, reused) */
    val part = Path()
    val measure = androidx.compose.ui.graphics.PathMeasure()
    val isLift get() = route.kind == "lift"
    val carpet get() = route.id.contains("carpet")
}

/** The routes the layer draws and the taps it answers (filled by the draw, read by a tap on the main thread). */
internal class WnLines(val d: WhatsNew.Data) {
    // the architect's gate (approx-routes-use.json): an approximate line is drawn, tapped, marked and framed, nothing else
    val lines: List<WnLine> = d.drawableRoutes().filter { WhatsNew.allows("draw") }.map { r ->
        val item = d.itemForRoute(r.id)?.id ?: r.id
        WnLine(r, item, WnRules.onKobi(d, r.id), FloatArray(r.g.size * 2) { i -> val p = r.g[i / 2]; if (i % 2 == 0) Geo.x(p[1]) else Geo.y(p[0]) })
    }
    /** the item id whose line is nearest the tap within the stage's tap radius, or null */
    fun hit(x: Float, y: Float, radiusPx: Float): String? = hitAt(x, y, radiusPx)?.item

    /** what a tap hit: the item, the route whose line it is (one lift of several), and the distance from the tap in px */
    class Hit(val item: String, val route: String, val d: Float)

    fun hitAt(x: Float, y: Float, radiusPx: Float): Hit? {
        if (!WhatsNew.allows("tap")) return null
        var best: WnLine? = null; var bd = radiusPx
        for (l in lines) StagePick.nearestHit(listOf(l.pick), x, y, bd)?.let { (_, dd) -> if (dd < bd) { bd = dd; best = l } }
        return best?.let { Hit(it.item, it.route.id, bd) }
    }

    companion object {
        /** metres of one lit line's points, x, y pairs */
        fun litMetres(l: WhatsNew.LitLine) = FloatArray(l.g.size * 2) { i -> val p = l.g[i / 2]; if (i % 2 == 0) Geo.x(p[1]) else Geo.y(p[0]) }

        /** the night item's lit lines in metres, one array each, or null when they do not resolve (the refs case) */
        fun litLines(d: WhatsNew.Data, item: WhatsNew.Item): List<FloatArray>? = d.lit(item)?.map { litMetres(it) }

        /** all the night item's lit points (x, y pairs), for its stop's framing (part of `light`); null when they do not resolve */
        fun litPoints(d: WhatsNew.Data, item: WhatsNew.Item): FloatArray? {
            if (!WhatsNew.litAllows("light")) return null
            val ls = litLines(d, item) ?: return null
            val out = FloatArray(ls.sumOf { it.size }); var o = 0
            for (l in ls) { l.copyInto(out, o); o += l.size }
            return out
        }

        /** metres of an item's drawn routes, x, y pairs (the frame call's points) */
        fun points(d: WhatsNew.Data, itemId: String): FloatArray {
            val item = d.item(itemId) ?: return FloatArray(0)
            val pts = WnRules.drawnRoutes(d, item).flatMap { r -> r.g.flatMap { p -> listOf(Geo.x(p[1]), Geo.y(p[0])) } }
            return pts.toFloatArray()
        }
    }
}

/**
 * The boxes a "new" mark keeps clear of (round 4: peak names, the Kobi side pill, a lift name flag, pins, name tags), as
 * their own composables place them: each writes its box (screen px, left, top, right, bottom) into a fixed slot and
 * clears it when it goes. Preallocated, no allocation per frame; main thread only (composition, layout and draw).
 */
internal object WnBlockers {
    const val KOBI = 0; const val LIFT_FLAG = 1; const val RUN_FLAG = 2; const val WN_TAG = 3; const val SNOWPARK_TAG = 4
    /** the live cameras chip on the top row (design review 14.12.2026: the stars sat on it) */
    const val CAMS = 5
    const val CLOSED = 6; const val CLOSED_N = 8
    const val NAMES = CLOSED + CLOSED_N; const val NAMES_N = 48
    /** the picture stage's own names (PeakScreen.labels), written by the face on the screen */
    const val PIC_NAMES = NAMES + NAMES_N; const val PIC_NAMES_N = 32
    private const val N = PIC_NAMES + PIC_NAMES_N
    private val box = FloatArray(N * 4)
    private val on = BooleanArray(N)
    /** changes whenever a box changes, so the marks are placed again without a camera move */
    var seq = 0
        private set

    fun set(i: Int, l: Float, t: Float, r: Float, b: Float) {
        if (i !in 0 until N) return
        val k = i * 4
        if (on[i] && box[k] == l && box[k + 1] == t && box[k + 2] == r && box[k + 3] == b) return
        box[k] = l; box[k + 1] = t; box[k + 2] = r; box[k + 3] = b; on[i] = true; seq++
    }
    fun clear(i: Int) { if (i in 0 until N && on[i]) { on[i] = false; seq++ } }
    fun clear(from: Int, n: Int) { for (i in from until from + n) clear(i) }
    /** the boxes on now copied into [out] (at least 4 * N long); returns how many floats were written */
    fun copy(out: FloatArray): Int {
        var n = 0
        for (i in 0 until N) if (on[i]) { System.arraycopy(box, i * 4, out, n, 4); n += 4 }
        return n
    }
    val size get() = N * 4
}

/** Whether the stage on the screen draws this route now: the picture draws a face's routes on that face only; the live model all. */
private fun shows(view: Stage, l: WnLine): Boolean = shows(view, l.kobi)
private fun shows(view: Stage, kobi: Boolean): Boolean {
    val impl = (view as? StageHost)?.impl ?: view
    if (impl !is PictureStage) return true
    return kobi == impl.onKobiSide()
}

/** A line a "new" mark sits on: a drawn route's, or the old lift line a tag route rides (the Snow Park T-bar). */
private class MarkLine(val item: String, val name: String, val kobi: Boolean, val m: FloatArray, val station: Boolean)

/** The mark lines: the drawn routes in shelf order (one per route), then the tag routes on their lift's line. */
private fun markLines(lines: WnLines, scene: MapScene, lang: String): List<MarkLine> {
    val d = lines.d
    val order = WnRules.NEW_ORDER.mapNotNull { d.item(it) } + d.items.filter { it.id !in WnRules.NEW_ORDER }
    val drawn = order.flatMap { item -> item.routes.mapNotNull { rid -> lines.lines.firstOrNull { it.route.id == rid } }.map { MarkLine(it.item, if (it.isLift) item.title(lang) else it.route.name, it.kobi, it.m, it.isLift) } }
    val tags = order.flatMap { item ->
        WnRules.tags(d, item).mapNotNull { t ->
            val lift = scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, t.onLift.toString())) ?: return@mapNotNull null
            StageLift.bottomFirst(lift, scene.terrain::elev)?.let { MarkLine(item.id, item.title(lang), false, it, true) }
        }
    }
    return drawn + tags
}

/**
 * The approximate route layer (decision 110, round 4 spec in [S]) over both stages: each route a hollow line (runs) or a
 * hollow cable (lifts), projected through the stage in the draw (the pose the stage draws with, as [LiftStations]), so the
 * same layer sits on the picture and on the live model. The draw is woken only when the view moved ([sig]); the paths
 * and screen arrays are reused. [selected] the item drawn chosen; [lit] the items at full strength while a shelf lens shows
 * (null: all); the "new" marks and the chosen route's tag ride on top.
 */
@Composable
internal fun WnRouteLayer(view: Stage, scene: MapScene, lines: WnLines, selected: String?, lit: Set<String>?, night: Boolean, shelfTag: Boolean) {
    val tick = remember { mutableIntStateOf(0) }
    val dens = LocalDensity.current
    val guard = with(dens) { TOP_GUARD_DP.dp.toPx() }
    var marks by remember { mutableStateOf<List<WnRules.Mark>>(emptyList()) }
    val cx = (scene.terrain.x0 + scene.terrain.x1) / 2; val cy = (scene.terrain.y0 + scene.terrain.y1) / 2
    val wnLang = androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language.let { if (it == "iw") "he" else it }
    val mls = remember(lines, scene, wnLang) { markLines(lines, scene, wnLang) }
    // the capsule's half width for the blocker rule (padding 8 + star 10 + gap 4 + the word + padding 8, halved)
    val word = stringResource(R.string.app_wn_mark)
    val measurer = androidx.compose.ui.text.rememberTextMeasurer()
    val capHalfW = remember(word, dens) {
        val tw = measurer.measure(word, androidx.compose.ui.text.TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = S.MARK_CAPSULE_TEXT_SP.sp)).size.width
        (with(dens) { (8f + S.MARK_STAR + 4f + 8f).dp.toPx() } + tw) / 2f
    }
    LaunchedEffect(lines, selected) {
        var s0 = 0f; var s1 = 0f; var s2 = 0f; var s3 = 0f; var impl0: Any? = null; var k0 = false; var first = true; var seq0 = -1; var near0 = false
        val tmp = FloatArray(2)
        // reused every placement: the candidate points (one 2-float slot each), the lists over them, the stations, the boxes
        val slots = mls.map { Array(S.MARK_SLIDES.size) { FloatArray(2) } }
        val cands = mls.map { ArrayList<FloatArray?>(S.MARK_SLIDES.size) }
        val stations = FloatArray(mls.size * 4); val allBoxes = FloatArray(WnBlockers.size)
        while (true) {
            withFrameNanos { }
            val a = view.toScreen(cx, cy); val b = view.toScreen(cx + 500f, cy + 500f)
            val impl = (view as? StageHost)?.impl; val k = view.onKobiSide()
            // the picture's own names block only while the picture is the stage (its draw writes them, the live model does not)
            if ((impl ?: view) !is PictureStage) WnBlockers.clear(WnBlockers.PIC_NAMES, WnBlockers.PIC_NAMES_N)
            val a0 = a?.get(0) ?: -1e9f; val a1 = a?.get(1) ?: -1e9f; val b0 = b?.get(0) ?: -1e9f; val b1 = b?.get(1) ?: -1e9f
            val nr = wnNear(view)
            val moved = first || a0 != s0 || a1 != s1 || b0 != s2 || b1 != s3 || impl !== impl0 || k != k0 || WnBlockers.seq != seq0 || nr != near0
            if (!moved) continue
            first = false; s0 = a0; s1 = a1; s2 = b0; s3 = b1; impl0 = impl; k0 = k; seq0 = WnBlockers.seq; near0 = nr
            tick.intValue++
            // the marks (round 4, corrected): candidates at the spec's slides along each mark line; the stations and the
            // boxes of the names, the Kobi pill, the flags and the tags ([WnBlockers]) block
            val sel = mls.indexOfFirst { it.item == selected }
            var ns = 0
            for ((li, l) in mls.withIndex()) {
                val out = cands[li]; out.clear()
                if (!shows(view, l.kobi)) continue
                if (l.station) for (e in 0..1) {
                    val j = if (e == 0) 0 else l.m.size / 2 - 1
                    view.toScreen(l.m[j * 2], l.m[j * 2 + 1])?.let { stations[ns++] = it[0]; stations[ns++] = it[1] }
                }
                for ((si, f) in S.MARK_SLIDES.withIndex()) {
                    WnRules.along(l.m, f, tmp)
                    val p = view.toScreen(tmp[0], tmp[1])
                    out += if (p != null && p[1] > guard && p[0] > 0f && p[1] > 0f) slots[li][si].also { it[0] = p[0]; it[1] = p[1] } else null
                }
            }
            val nb = WnBlockers.copy(allBoxes)
            if (WhatsNew.allows("mark")) marks = with(dens) {
                WnRules.place(cands, stations.copyOf(ns), S.MARK_STATION.dp.toPx(), (S.MARK_DISC + S.MARK_MARGIN).dp.toPx(), S.MARK_MERGE.dp.toPx(), sel,
                    allBoxes.copyOf(nb), S.MARK_MARGIN.dp.toPx(), (S.MARK_DISC / 2).dp.toPx(), capHalfW, (S.MARK_CAPSULE_H / 2).dp.toPx(), near = nr)
            }
        }
    }
    val fx = remember { WnFx() }
    Canvas(Modifier.fillMaxSize()) {
        tick.intValue
        // the tour's night stop: a veil over the stage, under the new lines (round 5, the cheap build)
        val veil = io.github.pini236.skiapp.whatsnew.WnTour.veil.floatValue
        if (veil > 0f) drawRect(Color(io.github.pini236.skiapp.whatsnew.WnTourRules.VEIL).copy(alpha = .58f * veil))
        val picture = ((view as? StageHost)?.impl ?: view) is PictureStage
        // the measured lines' factor now (zoom), and close up the chosen route a little wider again (round 4)
        val ls = view.lineScale(); val near = wnNear(view)
        for (l in lines.lines) {
            val on = shows(view, l)
            val n = l.m.size / 2
            for (i in 0 until n) {
                val p = if (on) view.toScreen(l.m[i * 2], l.m[i * 2 + 1]) else null
                l.seen[i] = p != null && p[1] > guard
                l.xy[i * 2] = p?.get(0) ?: 0f; l.xy[i * 2 + 1] = p?.get(1) ?: 0f
            }
            if (!on) continue
            l.path.reset(); var pen = false
            for (i in 0 until n) {
                if (!l.seen[i]) { pen = false; continue }
                if (!pen) l.path.moveTo(l.xy[i * 2], l.xy[i * 2 + 1]) else l.path.lineTo(l.xy[i * 2], l.xy[i * 2 + 1])
                pen = true
            }
            val chosen = l.item == selected
            val a = if (lit == null || l.item in lit || chosen) 1f else S.QUIET_A
            // the tour draws the line in: a run from its start (top), a lift's cable from the bottom station up (the
            // route's order); all strokes of the hollow look are trimmed together; stations and towers after the cable
            val f = io.github.pini236.skiapp.whatsnew.WnTour.draw(l.item)
            if (f <= 0f) continue
            val p = if (f < 1f) { l.measure.setPath(l.path, false); l.part.reset(); l.measure.getSegment(0f, l.measure.length * f, l.part, true); l.part } else l.path
            if (l.isLift) drawCable(l, p, picture, night, a, ls, f >= 1f) else drawRun(l, p, picture, chosen, night, a, if (chosen && near) ls * S.RUN_SEL_NEAR else ls)
        }
        val snowT = io.github.pini236.skiapp.whatsnew.WnTour.snowT.floatValue
        val lampsA = io.github.pini236.skiapp.whatsnew.WnTour.lamps.floatValue
        if (lampsA > 0f) drawLamps(view, scene, io.github.pini236.skiapp.whatsnew.WnTour.fxRefs, io.github.pini236.skiapp.whatsnew.WnTour.fxLit, lampsA, ls, guard, fx)
        if (snowT >= 0f) drawSnowRise(view, scene, io.github.pini236.skiapp.whatsnew.WnTour.fxRefs, snowT, night, guard, fx)
    }
    // the "new" marks: a disc with the star far out; the selected one a capsule with the word (the one look, WhatsNewStyle.kt)
    for (m in marks) {
        val l = mls.getOrNull(m.route) ?: continue
        if (m.capsule) {
            var cw by remember { mutableIntStateOf(0) }
            val h = with(dens) { S.MARK_CAPSULE_H.dp.toPx() }
            io.github.pini236.skiapp.whatsnew.WnMarkCapsule(night, Modifier.atScreen { IntOffset((m.x - (if (cw > 0) cw / 2f else capHalfW)).toInt(), (m.y - h / 2).toInt()) }
                .graphicsLayer { val sc = io.github.pini236.skiapp.whatsnew.WnTour.star(l.item); scaleX = sc; scaleY = sc }
                .onSizeChanged { cw = it.width }.semantics { contentDescription = word + " · " + l.name })
        } else {
            val r = with(dens) { (S.MARK_DISC / 2).dp.toPx() }
            io.github.pini236.skiapp.whatsnew.WnMarkDisc(night, Modifier.atScreen { IntOffset((m.x - r).toInt(), (m.y - r).toInt()) }
                .graphicsLayer { val sc = io.github.pini236.skiapp.whatsnew.WnTour.star(l.item); scaleX = sc; scaleY = sc }
                .semantics { contentDescription = word + " · " + l.name })
        }
    }
    // the chosen route's tag (a run-colour plate, the name, "approximate route" under it), and the Snow Park T-bar's tag
    if (shelfTag && selected != null) {
        val item = lines.d.item(selected)
        val first = lines.lines.firstOrNull { it.item == selected }
        // a lift has no proper name in the data ("Covered carpet"): its tag says the item's title in the app's language
        if (first != null) WnTag(view, first.m, if (first.isLift && item != null) item.title(wnLang) else first.route.name, stringResource(R.string.app_wn_approx),
            if (first.isLift) Color(S.wire(night)) else Color(S.runColour(first.route.color, night)), night, WnBlockers.WN_TAG)
        if (item != null) for (t in WnRules.tags(lines.d, item)) {
            val lift = scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, t.onLift.toString())) ?: continue
            val pts = StageLift.bottomFirst(lift, scene.terrain::elev) ?: continue
            WnTag(view, pts, stringResource(R.string.app_wn_snowpark_tag), null, Color(S.wire(night)), night, WnBlockers.SNOWPARK_TAG)
        }
    }
}

/** The few round strokes the layer draws with, made once per width (main thread; nothing new in the draw after the first). */
private object WnStrokes {
    // widths follow the zoom ([Stage.lineScale]), so they are kept in half-pixel steps: one stroke per step, made the first time
    private val st = arrayOfNulls<Stroke>(160)
    fun of(px: Float): Stroke {
        val i = (px * 2f).roundToInt().coerceIn(1, st.size - 1)
        return st[i] ?: Stroke(i / 2f, cap = StrokeCap.Round, join = StrokeJoin.Round).also { st[i] = it }
    }
}

/** The near view (round 4): picture pinch from [S.MARK_NEAR_ZOOM], the live camera closer than its opening framing. */
internal fun wnNear(view: Stage): Boolean {
    val picture = ((view as? StageHost)?.impl ?: view) is PictureStage
    return view.zoomNow() >= if (picture) S.MARK_NEAR_ZOOM else S.MARK_NEAR_ZOOM_LIVE
}

/** a run: the same path three times, casing, the difficulty colour, a thin core in the casing colour (round 4) */
/** reused paths for the tour's stop effects (no allocation in the draw) */
internal class WnFx {
    val path = Path(); val part = Path(); val measure = androidx.compose.ui.graphics.PathMeasure()
}

/** the iPhone's numbers (GudiDomain WnTour): the ice rises in 1.7 s, each piste 0.15 s after the one before; a glint every 2.8 s */
internal object WnSnowFx {
    const val RISE_S = 1.7f
    const val LAG_S = .15f
    const val GLINT_EVERY_S = 2.8f
    fun rise(i: Int, t: Float): Float { val x = ((t - i * LAG_S) / RISE_S).coerceIn(0f, 1f); val u = 1f - x; return 1f - u * u * u }
    /** the glint's place along every piste, 0 to 1 (negative: not yet) */
    fun glint(runs: Int, t: Float): Float { val g = t - RISE_S - (runs - 1).coerceAtLeast(0) * LAG_S; return if (g <= 0f) -1f else (g % GLINT_EVERY_S) / GLINT_EVERY_S }
}

/**
 * The snow stop (WN6, C-6, as the iPhone): an ice band rises along each snowmaking piste from its bottom to its top, then
 * a white glint runs down it. A soft wider stroke under the band stands for the iPhone's blur.
 */
private fun DrawScope.drawSnowRise(view: Stage, scene: MapScene, refs: List<String>, t: Float, night: Boolean, guard: Float, fx: WnFx) {
    val ice = Color(if (night) 0xFF9FD8FF.toInt() else 0xFFD8F1FF.toInt())
    val wBand = 15.dp.toPx(); val wSoft = 22.dp.toPx(); val wGlint = 9.dp.toPx(); val wGlintSoft = 14.dp.toPx()
    val gl = WnSnowFx.glint(refs.size, t)
    for ((i, key) in refs.withIndex()) {
        val rise = WnSnowFx.rise(i, t)
        for (line in scene.draped[key].orEmpty()) {
            fx.path.reset(); var n = 0
            for (k in 0 until line.size / 3) {
                val p = view.toScreen(line[k * 3], line[k * 3 + 2]) ?: continue
                if (p[1] <= guard) continue
                if (n == 0) fx.path.moveTo(p[0], p[1]) else fx.path.lineTo(p[0], p[1]); n++
            }
            if (n < 2) continue
            fx.measure.setPath(fx.path, false)
            val len = fx.measure.length
            if (rise > .001f) {
                fx.part.reset(); fx.measure.getSegment(len * (1f - rise), len, fx.part, true)
                drawPath(fx.part, ice.copy(alpha = .35f), style = Stroke(wSoft, cap = StrokeCap.Round, join = StrokeJoin.Round))
                drawPath(fx.part, ice.copy(alpha = .9f), style = Stroke(wBand, cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
            if (gl >= 0f) for (off in 0..1) {
                val c = (gl + off * .5f) % 1f
                fx.part.reset(); fx.measure.getSegment(len * (c - .06f).coerceAtLeast(0f), len * c, fx.part, true)
                drawPath(fx.part, Color.White.copy(alpha = .35f), style = Stroke(wGlintSoft, cap = StrokeCap.Round))
                drawPath(fx.part, Color.White.copy(alpha = .9f), style = Stroke(wGlint, cap = StrokeCap.Round))
            }
        }
    }
}

/**
 * The night stop (WN5, as the iPhone): the newly lit pistes' lamp halo, warm core and lamp dots (18 dp apart), fading in.
 * [lit] (the night item's lit lines, metres x, y pairs; architect 15.12.2026) is lit the same way; it is never drawn as a run.
 */
private fun DrawScope.drawLamps(view: Stage, scene: MapScene, refs: List<String>, lit: List<FloatArray>, a: Float, k: Float, guard: Float, fx: WnFx) {
    for (key in refs) for (line in scene.draped[key].orEmpty()) {
        fx.path.reset(); var n = 0
        for (i in 0 until line.size / 3) {
            val p = view.toScreen(line[i * 3], line[i * 3 + 2]) ?: continue
            if (p[1] <= guard) continue
            if (n == 0) fx.path.moveTo(p[0], p[1]) else fx.path.lineTo(p[0], p[1]); n++
        }
        if (n >= 2) drawLampPath(a, k, fx)
    }
    if (!io.github.pini236.skiapp.whatsnew.WhatsNew.litAllows("light")) return
    for (m in lit) {
        fx.path.reset(); var n = 0
        for (i in 0 until m.size / 2) {
            val p = view.toScreen(m[i * 2], m[i * 2 + 1]) ?: continue
            if (p[1] <= guard) continue
            if (n == 0) fx.path.moveTo(p[0], p[1]) else fx.path.lineTo(p[0], p[1]); n++
        }
        if (n >= 2) drawLampPath(a, k, fx)
    }
}

/** one lamp line on [fx]'s path: halo, warm core, dots a lamp apart on the screen */
private fun DrawScope.drawLampPath(a: Float, k: Float, fx: WnFx) {
    val halo = Color(0xFFFFC96B.toInt()); val core = Color(0xFFFFD98A.toInt()); val dot = Color(0xFFFFF4D6.toInt())
    val wHalo = 14.dp.toPx() * k; val wCore = 3.2f.dp.toPx() * k; val r = 2.2f.dp.toPx()
    drawPath(fx.path, halo.copy(alpha = .22f * a), style = Stroke(wHalo * 1.6f, cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawPath(fx.path, halo.copy(alpha = .55f * a), style = Stroke(wHalo, cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawPath(fx.path, core.copy(alpha = a), style = Stroke(wCore, cap = StrokeCap.Round, join = StrokeJoin.Round))
    // the dots a lamp apart on the screen (the model's points are 4 m apart: every third would crowd far out)
    fx.measure.setPath(fx.path, false)
    val len = fx.measure.length; val step = 18.dp.toPx()
    var d = step / 2
    while (d < len) { drawCircle(dot.copy(alpha = a), r, fx.measure.getPosition(d)); d += step }
}

private fun DrawScope.drawRun(l: WnLine, path: Path, picture: Boolean, chosen: Boolean, night: Boolean, a: Float, scale: Float) {
    val cw = if (chosen) S.RUN_SEL_CASING else if (picture) S.RUN_PIC_CASING else S.RUN_LIVE_CASING
    val kw = if (chosen) S.RUN_SEL_COLOUR else if (picture) S.RUN_PIC_COLOUR else S.RUN_LIVE_COLOUR
    val core = if (chosen) S.RUN_SEL_CORE else if (picture) S.RUN_PIC_CORE else S.RUN_LIVE_CORE
    val cs = Color(S.casing(night))
    drawPath(path, cs.copy(alpha = S.casingA(picture, night) * a), style = WnStrokes.of(cw.dp.toPx() * scale))
    drawPath(path, Color(S.runColour(l.route.color, night)).copy(alpha = a), style = WnStrokes.of(kw.dp.toPx() * scale))
    drawPath(path, cs.copy(alpha = a), style = WnStrokes.of(core.dp.toPx() * scale))
}

/** a lift: the hollow cable (wire, core), tower ticks on the picture (none on the carpet), the two stations */
private fun DrawScope.drawCable(l: WnLine, path: Path, picture: Boolean, night: Boolean, a0: Float, scale: Float, whole: Boolean) {
    val a = a0 * (if (picture) 1f else S.LIFT_LIVE_A)
    val wire = Color(S.wire(night)).copy(alpha = a); val core = Color(S.core(night)).copy(alpha = a)
    drawPath(path, wire, style = WnStrokes.of((if (picture) S.LIFT_PIC_WIRE else S.LIFT_LIVE_WIRE).dp.toPx() * scale))
    drawPath(path, core, style = WnStrokes.of((if (picture) S.LIFT_PIC_CORE else S.LIFT_LIVE_CORE).dp.toPx() * scale))
    val n = l.m.size / 2
    if (!whole || n < 2 || !l.seen[0] || !l.seen[n - 1]) return
    val x0 = l.xy[0]; val y0 = l.xy[1]; val x1 = l.xy[(n - 1) * 2]; val y1 = l.xy[(n - 1) * 2 + 1]
    if (picture && !l.carpet) {
        val h = S.TICK_H.dp.toPx(); val b = S.TICK_BAR.dp.toPx() / 2; val tw = S.TICK_W.dp.toPx()
        var f = S.TICK_EVERY
        while (f < 1f - 1e-3f) {
            val tx = x0 + (x1 - x0) * f; val ty = y0 + (y1 - y0) * f
            drawLine(wire, Offset(tx, ty), Offset(tx, ty + h), tw)
            drawLine(wire, Offset(tx - b, ty), Offset(tx + b, ty), tw)
            f += S.TICK_EVERY
        }
    }
    val sw = S.STATION_W.dp.toPx(); val sh = S.STATION_H.dp.toPx(); val r = CornerRadius(S.STATION_R.dp.toPx())
    drawRoundRect(wire, Offset(x0 - sw / 2, y0 - sh / 2), Size(sw, sh), r)
    drawRoundRect(wire, Offset(x1 - sw / 2, y1 - sh / 2), Size(sw, sh), r)
}

/** the chosen route's map tag: a plate of the run's colour with a white edge, the name, and [sub] under it */
@Composable
private fun WnTag(view: Stage, m: FloatArray, name: String, sub: String?, plate: Color, night: Boolean, slot: Int) {
    val dens = LocalDensity.current
    var tsz by remember { mutableStateOf(androidx.compose.ui.unit.IntSize.Zero) }
    androidx.compose.runtime.DisposableEffect(slot) { onDispose { WnBlockers.clear(slot) } }
    var at by remember(m) { mutableStateOf<Offset?>(null) }
    LaunchedEffect(m) {
        val tmp = FloatArray(2)
        while (true) { withFrameNanos { }; WnRules.along(m, .5f, tmp); at = view.toScreen(tmp[0], tmp[1])?.let { Offset(it[0], it[1]) } }
    }
    val p = at
    if (p == null || p.y < with(dens) { (TOP_GUARD_DP + 11).dp.toPx() }) { androidx.compose.runtime.SideEffect { WnBlockers.clear(slot) }; return }
    val dx = with(dens) { 26.dp.toPx() }
    // the tag's box for the marks' rule (the selected capsule slides out of it)
    androidx.compose.runtime.SideEffect {
        if (tsz.width > 0) { val l = p.x + dx; val t = p.y - with(dens) { 18.dp.toPx() }; WnBlockers.set(slot, l, t, l + tsz.width, t + tsz.height) }
    }
    val shape = RoundedCornerShape(S.TAG_R.dp)
    Column(Modifier.atScreen { IntOffset((p.x + dx).toInt(), (p.y - 18.dp.toPx()).toInt()) }.onSizeChanged { tsz = it }
        .border(1.5.dp, Color.White, shape).background(plate, shape).padding(horizontal = 8.dp, vertical = 3.dp)) {
        Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = S.TAG_NAME_SP.sp, color = Color.White, maxLines = 1,
            style = androidx.compose.ui.text.TextStyle(textDirection = TextDirection.Content))
        if (sub != null) Text(sub, fontFamily = Gudi, fontSize = S.TAG_SUB_SP.sp, color = Color.White.copy(alpha = .9f), maxLines = 1)
    }
}

/**
 * Bring an item to the screen between [top] and [bottom] (fractions), with the existing Stage calls only: a Kobi-face
 * item moves the way the Kobi run does ([Stage.showRun] turns to the Kobi side or hands over to the live model); night and
 * snow light their pistes ([Stage.showKeys]); any other item frames its route's points ([Stage.framePoints]).
 *
 * C-1 (Pini, 14.12.2026: the camera stayed on the Kobi side for the new lifts and the carpet): a front item asked for
 * while the picture is on the Kobi side, or still turning there, waits for the turn instead of a fixed delay: it asks
 * for the turn back every frame until the face is the front (a turn under way ignores a second one), then frames. Each
 * call drops the one before ([job]), so a stale retry never pulls the camera back after the shelf moved on. When the
 * front picture cannot hold the points, the live model takes the move ([PictureStage.onNeedLiveDo]), as a far run does.
 */
internal object WnFrame {
    /** frames of the wait for the turn back (the turn is 450 ms after its picture is decoded; 2.5 s at 60 fps is the cap) */
    const val TURN_WAIT_FRAMES = 150
    /** a route longer than this (metres, its box's side) is framed with its top edge [LONG_TOP] of the screen lower */
    const val LONG_M = 1500f
    const val LONG_TOP = .09f
    private var job: kotlinx.coroutines.Job? = null

    /** a shelf card that is not a WN item came to the middle: a pending WN move (and its settle) must not land after it */
    fun cancel(view: Stage? = null) { job?.cancel(); job = null; view?.whenSettled(null) }

    /** [settled] is called once the camera has settled on the item ([Stage.whenSettled]; the tour's stop starts from it); main thread only */
    fun show(view: Stage, d: WhatsNew.Data, itemId: String, top: Float, bottom: Float, shift: Float, scope: CoroutineScope, shiftFrac: Float = 0f, settled: (() -> Unit)? = null) {
        cancel(view)
        // C-1 (A-W7): [Stage.framePoints] takes no raise, so the band is lowered by the raise here ([shiftFrac] of the
        // screen, the same [shift] the runs get); without it every route stop sat the raise above the band's middle
        val pTop = (top + shiftFrac).coerceAtMost(.9f); val pBottom = (bottom + shiftFrac).coerceAtMost(1f)
        val onDone: (() -> Unit)? = settled?.let { cb -> { view.whenSettled(cb) } }
        val item = d.item(itemId) ?: return
        Qa.log("redesign wn frame $itemId")
        if (item.side == "kobi") {
            // the turn (or the hand-over to the live model) by the Kobi run, then, settled there, the item's own route
            // framed (C-1, A-W7: framed by the whole Kobi run, Kobi 3 filled 0.12 of the width); the picture's Kobi
            // face cannot frame points (false) and keeps the Kobi run's framing
            view.showRun(WnRules.KOBI_RUN, top, bottom, shift)
            val kp = WnLines.points(d, itemId)
            if (kp.size < 4) { onDone?.invoke(); return }
            job = scope.launch {
                awaitCalm(view)
                if (view.framePoints(kp, pTop, pBottom, 400f)) Qa.log("redesign wn framed kobi $itemId")
                onDone?.invoke()
            }
            return
        }
        // the night item's lit lines (architect 15.12.2026): its stop frames their points, and no piste is lit
        val litPts = WnLines.litPoints(d, item)
        if (litPts != null) {
            job = scope.launch {
                if (!awaitFront(view)) return@launch
                // the live model's worker posts the move: without the wait the stop "arrived" on the frame before it (P-20)
                if (view.framePoints(litPts, pTop, pBottom, 400f)) { awaitCalm(view); Qa.log("redesign wn framed lit $itemId"); onDone?.invoke(); return@launch }
                // the front picture cannot hold these points: the live model frames them (as a route's stop)
                val pic = (view as? StageHost)?.impl as? PictureStage ?: view as? PictureStage
                if (pic?.onNeedLiveDo != null) { Qa.log("redesign wn frame live $itemId"); pic.onNeedLiveDo?.invoke(false) { it.framePoints(litPts, pTop, pBottom, 400f) }; awaitCalm(view) }
                else Qa.log("redesign wn frame failed $itemId")
                onDone?.invoke()
            }
            return
        }
        if (item.kind == WhatsNew.Kind.NIGHT || item.kind == WhatsNew.Kind.SNOW) {
            if (item.refs.isNotEmpty()) job = scope.launch {
                if (!awaitFront(view)) return@launch
                view.showKeys(item.refs.toSet(), top, bottom, shift, "redesign wn framed $itemId")
                // P-20: the move is posted; the stop arrives (and is measured) on the framed view, not the one before it
                awaitCalm(view); onDone?.invoke()
            }
            return
        }
        val pts = WnLines.points(d, itemId)
        if (pts.size < 2 || !WhatsNew.allows("frame")) return
        // a long route (Tatra 3, 2.7 km) climbs away from the camera and its far end ran under the top row: a lower top edge
        var ex0 = Float.MAX_VALUE; var ex1 = -Float.MAX_VALUE; var ey0 = Float.MAX_VALUE; var ey1 = -Float.MAX_VALUE
        for (i in 0 until pts.size / 2) { ex0 = minOf(ex0, pts[i * 2]); ex1 = maxOf(ex1, pts[i * 2]); ey0 = minOf(ey0, pts[i * 2 + 1]); ey1 = maxOf(ey1, pts[i * 2 + 1]) }
        val fTop = if (maxOf(ex1 - ex0, ey1 - ey0) > LONG_M) pTop + LONG_TOP else pTop
        if (!view.onKobiSide() && view.framePoints(pts, fTop, pBottom, 400f)) { onDone?.invoke(); return }
        job = scope.launch {
            val front = awaitFront(view)
            if (front && view.framePoints(pts, fTop, pBottom, 400f)) { Qa.log("redesign wn framed after turn $itemId"); onDone?.invoke(); return@launch }
            // the front picture cannot hold these points (or the turn never came): the live model frames them
            val pic = (view as? StageHost)?.impl as? PictureStage ?: view as? PictureStage
            if (pic?.onNeedLiveDo != null) { Qa.log("redesign wn frame live $itemId"); pic.onNeedLiveDo?.invoke(false) { it.framePoints(pts, fTop, pBottom, 400f) }; onDone?.invoke() }
            else Qa.log("redesign wn frame failed $itemId")
        }
    }

    /** the cover and the end (WN3, WN22): the whole front with every new line, the only turn back from the Kobi side */
    fun showCover(view: Stage, d: WhatsNew.Data, top: Float, bottom: Float, scope: CoroutineScope, shiftFrac: Float = 0f) {
        cancel(view)
        val pts = io.github.pini236.skiapp.whatsnew.WnTourRules.COVER_LINES.map { WnLines.points(d, it) }.fold(FloatArray(0)) { a, b -> a + b }
        if (pts.size < 2) return
        job = scope.launch {
            if (awaitFront(view) && view.framePoints(pts, (top + shiftFrac).coerceAtMost(.9f), (bottom + shiftFrac).coerceAtMost(1f), 400f)) Qa.log("redesign wn frame cover")
        }
    }

    /** until the stage shows the front face: the turn back asked every frame (ignored while a turn runs); false at the cap */
    /**
     * A posted move has started and ended: settled twice in a row, 250 ms apart, on the same stage, or 4 s (the live
     * model's worker posts a move, a face turn waits for its picture, a hand-over swaps the stage; a settle read at
     * once is the frame before the move).
     */
    private suspend fun awaitCalm(view: Stage) {
        val t0 = System.currentTimeMillis(); var calm = 0; var impl0: Any? = null
        while (calm < 2 && System.currentTimeMillis() - t0 < 4000) {
            delay(250)
            kotlinx.coroutines.suspendCancellableCoroutine<Unit> { c -> view.whenSettled { if (c.isActive) c.resume(Unit) }; c.invokeOnCancellation { view.whenSettled(null) } }
            val impl = (view as? StageHost)?.impl ?: view
            calm = if (impl === impl0) calm + 1 else 1; impl0 = impl
        }
    }

    private suspend fun awaitFront(view: Stage): Boolean {
        var n = 0
        while (view.onKobiSide()) {
            if (n % 6 == 0) view.backToFront()
            if (++n > TURN_WAIT_FRAMES) return false
            withFrameNanos { }
        }
        return true
    }
}

/**
 * Everything "new this season" puts on the mountain screen, in one call from [LiveMountain] (small hunks there): the route
 * layer ([show] when no film, food or village is over it), the card of an approximate run or a new lift, and the chrome's
 * hand-off ([io.github.pini236.skiapp.whatsnew.WhatsNewState]: a lens or an item to open, cleared once taken).
 */
@Composable
internal fun androidx.compose.foundation.layout.BoxScope.WnMountain(
    view: Stage, scene: MapScene, d: WhatsNew.Data?, lines: WnLines?, shelfOpen: Boolean, shelfMid: String?,
    wnLens: io.github.pini236.skiapp.whatsnew.WnLens?, card: String?, cardRoute: String?, night: Boolean, haptics: io.github.pini236.skiapp.fx.Haptics,
    show: Boolean, scrHdp: Float, scope: CoroutineScope, open: (String) -> Unit,
    lens: (io.github.pini236.skiapp.whatsnew.WnLens) -> Unit, closeCard: () -> Unit,
) {
    val st = io.github.pini236.skiapp.whatsnew.WhatsNewState
    // the chrome's hand-off (menu tile, pre-season tile, discovery moment, before-you-go card)
    LaunchedEffect(st.requestedLens, st.requestedItem, d) {
        if (d == null) return@LaunchedEffect
        st.requestedLens?.let { l -> st.requestedLens = null; Qa.log("redesign wn lens ${l.name.lowercase()}"); lens(l) }
        st.requestedItem?.let { id -> st.requestedItem = null; open(id) }
    }
    // the emulator's switches: qa.redesign wn:lens:<new|night|snow>, wn:item:<id>
    LaunchedEffect(RedesignQa.seq) {
        val c = RedesignQa.cmd
        if (c.startsWith("wn:lens:")) io.github.pini236.skiapp.whatsnew.WnLens.values().firstOrNull { it.name.equals(c.removePrefix("wn:lens:"), true) }?.let { st.requestedLens = it }
        if (c.startsWith("wn:item:")) st.requestedItem = c.removePrefix("wn:item:")
    }
    if (d == null || lines == null) return
    // an open card frames its route above the card
    LaunchedEffect(card) { card?.let { WnFrame.show(view, d, it, 100f / scrHdp, .5f, 0f, scope) } }
    if (card != null) WnCard(d, card, cardRoute, night, haptics) { closeCard(); Qa.log("redesign wn card closed") }
}

/**
 * The approximate route layer of [WnMountain], placed by the mountain screen right over the stage: under my dot, the
 * names, the top row, the sheets and the cards. [realChosen] a real run is chosen: every approximate line is quiet.
 */
@Composable
internal fun WnMountainLayer(
    view: Stage, scene: MapScene, d: WhatsNew.Data?, lines: WnLines?, shelfOpen: Boolean, shelfMid: String?,
    wnLens: io.github.pini236.skiapp.whatsnew.WnLens?, card: String?, realChosen: Boolean, night: Boolean, show: Boolean,
) {
    if (d == null || lines == null || !show) return
    val pistes = remember(scene) { scene.runs.pistes.map { it.key }.toSet() }
    val lensLit = remember(wnLens, d, pistes) { wnLens?.let { l -> WnRules.lensKeys(d, l, pistes).filter { WnRules.isWn(it) }.map { WnRules.itemId(it) }.toSet() } }
    val lit: Set<String>? = when {
        realChosen && card == null -> emptySet()
        !shelfOpen -> null
        else -> lensLit ?: emptySet()
    }
    val sel = card ?: shelfMid?.takeIf { shelfOpen && WnRules.isWn(it) }?.let { WnRules.itemId(it) }
    WnRouteLayer(view, scene, lines, sel, lit, night, shelfTag = shelfOpen || card != null)
}

/**
 * QA only (debug builds, [Qa.enabled]): where the tour's stop [itemId] sits on the frame the stage shows now (the live
 * model's [Stage.toScreen] reads the pose of the frame on the screen, fix 2). Its points are the item's drawn routes, or
 * the lines of its refs (pistes, or a lift by name) for night and snow. Sampled every 200 ms until the item fills at
 * least [WN_POSE_SPAN] of the screen's width or 6 s pass, or the stop changes; then one line for the emulator:
 * `redesign wn pose <card> <id> span <w share> cx <x share> cy <y share> on <points on screen share> zoom <z> kobi <face> after <ms>`.
 * Allocates (it runs once a stop, only in a debug build).
 */
internal const val WN_POSE_SPAN = .12f
internal suspend fun qaWnPose(view: Stage, scene: MapScene, d: WhatsNew.Data, itemId: String, stop: Int, wPx: Float, hPx: Float, still: () -> Boolean) {
    if (!Qa.enabled || wPx <= 0f || hPx <= 0f) return
    val item = d.item(itemId) ?: return
    var pts = WnLines.points(d, itemId)
    if (pts.size < 2) WnLines.litPoints(d, item)?.let { pts = it }
    if (pts.size < 2) {
        val l = ArrayList<Float>()
        for (r in item.refs) {
            for (line in scene.draped[r].orEmpty()) for (i in 0 until line.size / 3) { l += line[i * 3]; l += line[i * 3 + 2] }
            val li = scene.runs.lifts.indexOfFirst { it.name == r }
            if (li >= 0) scene.liftLines.getOrNull(li)?.let { c -> for (i in 0 until c.size / 3) { l += c[i * 3]; l += c[i * 3 + 2] } }
        }
        pts = l.toFloatArray()
    }
    val n = pts.size / 2
    if (n == 0) { Qa.log("redesign wn pose $stop $itemId none"); return }
    val t0 = System.currentTimeMillis()
    var line = ""
    var pcx = Float.NaN; var pcy = Float.NaN
    while (true) {
        var on = 0; var sx = 0f; var sy = 0f; var x0 = Float.MAX_VALUE; var x1 = -Float.MAX_VALUE; var y0 = Float.MAX_VALUE; var y1 = -Float.MAX_VALUE
        for (i in 0 until n) {
            val p = view.toScreen(pts[i * 2], pts[i * 2 + 1]) ?: continue
            if (p[0] < 0f || p[0] > wPx || p[1] < 0f || p[1] > hPx) continue
            on++; sx += p[0]; sy += p[1]; x0 = minOf(x0, p[0]); x1 = maxOf(x1, p[0]); y0 = minOf(y0, p[1]); y1 = maxOf(y1, p[1])
        }
        val span = if (on == 0) 0f else maxOf(x1 - x0, y1 - y0) / wPx
        val topY = if (on == 0) -1f else y0 / hPx
        val ms = System.currentTimeMillis() - t0
        line = "redesign wn pose $stop $itemId span ${"%.2f".format(span)} cx ${"%.2f".format(if (on == 0) -1f else sx / on / wPx)} " +
            "cy ${"%.2f".format(if (on == 0) -1f else sy / on / hPx)} on ${"%.2f".format(on.toFloat() / n)} zoom ${"%.2f".format(view.zoomNow())} kobi ${view.onKobiSide()} top ${"%.2f".format(topY)} after $ms"
        // P-20: the frame on the slow emulator's screen can trail the camera; the measure holds only when two samples 200 ms
        // apart agree (the stop on the night line read 0.68/0.47 on a trailing frame while its shot showed 0.47/0.38)
        val cxN = if (on == 0) -1f else sx / on / wPx; val cyN = if (on == 0) -1f else sy / on / hPx
        val steady = view.caughtUp() && abs(cxN - pcx) < .02f && abs(cyN - pcy) < .02f
        pcx = cxN; pcy = cyN
        if ((span >= WN_POSE_SPAN && on * 2 >= n && steady) || ms >= 6000 || !still()) break
        delay(200)
    }
    Qa.log(line)
}
