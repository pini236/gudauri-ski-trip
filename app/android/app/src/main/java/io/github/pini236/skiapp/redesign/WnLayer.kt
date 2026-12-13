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
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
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
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * One approximate route of "new this season" as the layer keeps it: its line in metres of the site's projection, and
 * the arrays the draw fills with its screen points (allocated once; the draw writes into them, nothing new per frame).
 */
internal class WnLine(val route: WhatsNew.Route, val item: String, val kobi: Boolean, val m: FloatArray) {
    val xy = FloatArray(m.size)
    val seen = BooleanArray(m.size / 2)
    val pick = StagePick.Line(WnRules.key(item), xy, seen)
    val path = Path()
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
    private val picks = lines.map { it.pick }
    /** the item id whose line is nearest the tap within the stage's tap radius, or null */
    fun hit(x: Float, y: Float, radiusPx: Float): String? = if (!WhatsNew.allows("tap")) null else StagePick.nearest(picks, x, y, radiusPx)?.let { WnRules.itemId(it) }

    companion object {
        /** metres of an item's drawn routes, x, y pairs (the frame call's points) */
        fun points(d: WhatsNew.Data, itemId: String): FloatArray {
            val item = d.item(itemId) ?: return FloatArray(0)
            val pts = WnRules.drawnRoutes(d, item).flatMap { r -> r.g.flatMap { p -> listOf(Geo.x(p[1]), Geo.y(p[0])) } }
            return pts.toFloatArray()
        }
    }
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
private fun markLines(lines: WnLines, scene: MapScene): List<MarkLine> {
    val d = lines.d
    val order = WnRules.NEW_ORDER.mapNotNull { d.item(it) } + d.items.filter { it.id !in WnRules.NEW_ORDER }
    val drawn = order.flatMap { item -> item.routes.mapNotNull { rid -> lines.lines.firstOrNull { it.route.id == rid } }.map { MarkLine(it.item, it.route.name, it.kobi, it.m, it.isLift) } }
    val tags = order.flatMap { item ->
        WnRules.tags(d, item).mapNotNull { t ->
            val lift = scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, t.onLift.toString())) ?: return@mapNotNull null
            StageLift.bottomFirst(lift, scene.terrain::elev)?.let { MarkLine(item.id, t.name, false, it, true) }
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
    val mls = remember(lines, scene) { markLines(lines, scene) }
    LaunchedEffect(lines, selected) {
        var s0 = 0f; var s1 = 0f; var s2 = 0f; var s3 = 0f; var impl0: Any? = null; var k0 = false; var first = true
        val tmp = FloatArray(2)
        while (true) {
            withFrameNanos { }
            val a = view.toScreen(cx, cy); val b = view.toScreen(cx + 500f, cy + 500f)
            val impl = (view as? StageHost)?.impl; val k = view.onKobiSide()
            val a0 = a?.get(0) ?: -1e9f; val a1 = a?.get(1) ?: -1e9f; val b0 = b?.get(0) ?: -1e9f; val b1 = b?.get(1) ?: -1e9f
            val moved = first || a0 != s0 || a1 != s1 || b0 != s2 || b1 != s3 || impl !== impl0 || k != k0
            if (!moved) continue
            first = false; s0 = a0; s1 = a1; s2 = b0; s3 = b1; impl0 = impl; k0 = k
            tick.intValue++
            // the marks (round 4, corrected): candidates at the spec's slides along each mark line, the stations as blockers
            val sel = mls.indexOfFirst { it.item == selected }
            val obst = ArrayList<Float>()
            val cands = mls.map { l ->
                if (!shows(view, l.kobi)) return@map emptyList<FloatArray?>()
                if (l.station) for (e in intArrayOf(0, l.m.size / 2 - 1)) view.toScreen(l.m[e * 2], l.m[e * 2 + 1])?.let { obst += it[0]; obst += it[1] }
                S.MARK_SLIDES.map { f ->
                    WnRules.along(l.m, f, tmp)
                    view.toScreen(tmp[0], tmp[1])?.takeIf { p -> p[1] > guard && p[0] > 0f && p[1] > 0f }
                }
            }
            if (WhatsNew.allows("mark")) marks = with(dens) {
                WnRules.place(cands, obst.toFloatArray(), S.MARK_STATION.dp.toPx(), (S.MARK_DISC + S.MARK_MARGIN).dp.toPx(), S.MARK_MERGE.dp.toPx(), sel)
            }
        }
    }
    Canvas(Modifier.fillMaxSize()) {
        tick.intValue
        val picture = ((view as? StageHost)?.impl ?: view) is PictureStage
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
            if (l.isLift) drawCable(l, picture, night, a) else drawRun(l, picture, chosen, night, a)
        }
    }
    // the "new" marks: a disc with the star far out; the selected one a capsule with the word
    val word = stringResource(R.string.app_wn_mark)
    for (m in marks) {
        val l = mls.getOrNull(m.route) ?: continue
        if (m.capsule) {
            val h = with(dens) { S.MARK_CAPSULE_H.dp.toPx() }
            Row(Modifier.atScreen { IntOffset((m.x - h).toInt(), (m.y - h / 2).toInt()) }.height(S.MARK_CAPSULE_H.dp)
                .border(S.MARK_CAPSULE_RING.dp, Color(S.casing(night)), RoundedCornerShape(S.MARK_CAPSULE_R.dp))
                .background(Color(S.accent(night)), RoundedCornerShape(S.MARK_CAPSULE_R.dp)).padding(horizontal = 7.dp),
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                Canvas(Modifier.size(S.MARK_STAR.dp)) { star(size.width / 2, size.height / 2, size.width / 2, Color(S.onAccent(night))) }
                Text(word, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = S.MARK_CAPSULE_TEXT_SP.sp, color = Color(S.onAccent(night)), maxLines = 1)
            }
        } else {
            val r = with(dens) { (S.MARK_DISC / 2).dp.toPx() }
            Canvas(Modifier.atScreen { IntOffset((m.x - r).toInt(), (m.y - r).toInt()) }.size(S.MARK_DISC.dp)
                .semantics { contentDescription = word + " · " + l.name }) {
                drawCircle(Color(S.casing(night)), size.width / 2)
                star(size.width / 2, size.height / 2, (S.MARK_STAR / 2).dp.toPx(), Color(S.accent(night)))
            }
        }
    }
    // the chosen route's tag (a run-colour plate, the name, "approximate route" under it), and the Snow Park T-bar's tag
    if (shelfTag && selected != null) {
        val item = lines.d.item(selected)
        val first = lines.lines.firstOrNull { it.item == selected }
        if (first != null) WnTag(view, first.m, first.route.name, stringResource(R.string.app_wn_approx),
            if (first.isLift) Color(S.wire(night)) else Color(S.runColour(first.route.color, night)), night)
        if (item != null) for (t in WnRules.tags(lines.d, item)) {
            val lift = scene.runs.lifts.getOrNull(StageLift.index(scene.runs.lifts, t.onLift.toString())) ?: continue
            val pts = StageLift.bottomFirst(lift, scene.terrain::elev) ?: continue
            WnTag(view, pts, stringResource(R.string.app_wn_snowpark_tag), null, Color(S.wire(night)), night)
        }
    }
}

private fun DrawScope.star(cx: Float, cy: Float, r: Float, c: Color) {
    val i = r * .38f
    val p = Path().apply {
        moveTo(cx, cy - r); lineTo(cx + i, cy - i); lineTo(cx + r, cy); lineTo(cx + i, cy + i)
        lineTo(cx, cy + r); lineTo(cx - i, cy + i); lineTo(cx - r, cy); lineTo(cx - i, cy - i); close()
    }
    drawPath(p, c)
}

/** a run: the same path three times, casing, the difficulty colour, a thin core in the casing colour (round 4) */
private fun DrawScope.drawRun(l: WnLine, picture: Boolean, chosen: Boolean, night: Boolean, a: Float) {
    val (cw, kw, core) = when {
        chosen -> Triple(S.RUN_SEL_CASING, S.RUN_SEL_COLOUR, S.RUN_SEL_CORE)
        picture -> Triple(S.RUN_PIC_CASING, S.RUN_PIC_COLOUR, S.RUN_PIC_CORE)
        else -> Triple(S.RUN_LIVE_CASING, S.RUN_LIVE_COLOUR, S.RUN_LIVE_CORE)
    }
    val cs = Color(S.casing(night))
    drawPath(l.path, cs.copy(alpha = S.casingA(picture, night) * a), style = Stroke(cw.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawPath(l.path, Color(S.runColour(l.route.color, night)).copy(alpha = a), style = Stroke(kw.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawPath(l.path, cs.copy(alpha = a), style = Stroke(core.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
}

/** a lift: the hollow cable (wire, core), tower ticks on the picture (none on the carpet), the two stations */
private fun DrawScope.drawCable(l: WnLine, picture: Boolean, night: Boolean, a0: Float) {
    val a = a0 * (if (picture) 1f else S.LIFT_LIVE_A)
    val wire = Color(S.wire(night)).copy(alpha = a); val core = Color(S.core(night)).copy(alpha = a)
    drawPath(l.path, wire, style = Stroke((if (picture) S.LIFT_PIC_WIRE else S.LIFT_LIVE_WIRE).dp.toPx(), cap = StrokeCap.Round))
    drawPath(l.path, core, style = Stroke((if (picture) S.LIFT_PIC_CORE else S.LIFT_LIVE_CORE).dp.toPx(), cap = StrokeCap.Round))
    val n = l.m.size / 2
    if (n < 2 || !l.seen[0] || !l.seen[n - 1]) return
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
    for ((x, y) in listOf(x0 to y0, x1 to y1)) {
        drawRoundRect(wire, Offset(x - sw / 2, y - sh / 2), Size(sw, sh), r)
    }
}

/** the chosen route's map tag: a plate of the run's colour with a white edge, the name, and [sub] under it */
@Composable
private fun WnTag(view: Stage, m: FloatArray, name: String, sub: String?, plate: Color, night: Boolean) {
    val dens = LocalDensity.current
    var at by remember(m) { mutableStateOf<Offset?>(null) }
    LaunchedEffect(m) {
        val tmp = FloatArray(2)
        while (true) { withFrameNanos { }; WnRules.along(m, .5f, tmp); at = view.toScreen(tmp[0], tmp[1])?.let { Offset(it[0], it[1]) } }
    }
    val p = at ?: return
    if (p.y < with(dens) { (TOP_GUARD_DP + 11).dp.toPx() }) return
    val dx = with(dens) { 26.dp.toPx() }
    val shape = RoundedCornerShape(S.TAG_R.dp)
    Column(Modifier.atScreen { IntOffset((p.x + dx).toInt(), (p.y - 18.dp.toPx()).toInt()) }
        .border(1.5.dp, Color.White, shape).background(plate, shape).padding(horizontal = 8.dp, vertical = 3.dp)) {
        Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = S.TAG_NAME_SP.sp, color = Color.White, maxLines = 1,
            style = androidx.compose.ui.text.TextStyle(textDirection = TextDirection.Content))
        if (sub != null) Text(sub, fontFamily = Gudi, fontSize = S.TAG_SUB_SP.sp, color = Color.White.copy(alpha = .9f), maxLines = 1)
    }
}

/**
 * Bring an item to the screen between [top] and [bottom] (fractions), with the existing Stage calls only: a Kobi-face
 * item moves the way the Kobi run does ([Stage.showRun] turns to the Kobi side or hands over to the live model); night and
 * snow light their pistes ([Stage.showKeys]); any other item frames its route's points ([Stage.framePoints]), back to the
 * front face first when the picture is on the other one.
 */
internal object WnFrame {
    fun show(view: Stage, d: WhatsNew.Data, itemId: String, top: Float, bottom: Float, shift: Float, scope: CoroutineScope) {
        val item = d.item(itemId) ?: return
        Qa.log("redesign wn frame $itemId")
        if (item.side == "kobi") { view.showRun(WnRules.KOBI_RUN, top, bottom, shift); return }
        if (item.kind == WhatsNew.Kind.NIGHT || item.kind == WhatsNew.Kind.SNOW) {
            if (item.refs.isNotEmpty()) view.showKeys(item.refs.toSet(), top, bottom, shift, "redesign wn framed $itemId"); return
        }
        val pts = WnLines.points(d, itemId)
        if (pts.size < 2 || !WhatsNew.allows("frame")) return
        if (!view.framePoints(pts, top, bottom, 400f)) scope.launch {
            view.backToFront(); delay(650)
            if (!view.framePoints(pts, top, bottom, 400f)) Qa.log("redesign wn frame failed $itemId")
        }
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
    wnLens: io.github.pini236.skiapp.whatsnew.WnLens?, card: String?, night: Boolean, haptics: io.github.pini236.skiapp.fx.Haptics,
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
    val pistes = remember(scene) { scene.runs.pistes.map { it.key }.toSet() }
    val lit: Set<String>? = when {
        !shelfOpen -> null
        wnLens == null -> emptySet()
        else -> remember(wnLens, d) { WnRules.lensKeys(d, wnLens, pistes).filter { WnRules.isWn(it) }.map { WnRules.itemId(it) }.toSet() }
    }
    val sel = card ?: shelfMid?.takeIf { shelfOpen && WnRules.isWn(it) }?.let { WnRules.itemId(it) }
    if (show) WnRouteLayer(view, scene, lines, sel, lit, night, shelfTag = shelfOpen || card != null)
    if (card != null) WnCard(d, card, night, haptics) { closeCard(); Qa.log("redesign wn card closed") }
}
