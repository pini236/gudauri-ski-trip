package io.github.pini236.skiapp.whatsnew

import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin

/**
 * The pure rules of the map and the cards of "new this season" (WN3 to WN9, WN18), shared with the iPhone port through
 * the same data files: the shelf lenses' contents and order, the cards' numbers (MTA only, never from a line), and the
 * "new" mark's anchor, slide and merge rule. No Android types, so the unit tests run on the JVM.
 */
object WnRules {
    /** shelf keys of the WN cards: "wn:<item id>"; every other shelf key is a piste key */
    const val PREFIX = "wn:"
    const val MTA_MAP_URL = "https://mta.ski/en/resorts/gudauri-kobi/maps"
    /** the Kobi run the Kobi-face items move to (showRun turns there, or hands over to the live model) */
    const val KOBI_RUN = "Kobi"
    /** the tour's mountain order (round 5, WN25; Kobi 2, New Goodaura 3 and before-you-go are gone) */
    val NEW_ORDER = WnTourRules.ORDER
    /** "new this season" is the shelf's first chip until this day (the season start); after it, after the snow chip */
    const val FIRST_UNTIL = "2027-02-01"

    /**
     * A tap near an approximate line (decision 110): the approximate line wins only when it is strictly nearer the finger
     * than the real run the stage would choose there and the lift station a tap would open; a tie goes to the real one.
     * Distances in px; null where nothing is within the tap radius.
     */
    fun approxWins(approx: Float?, run: Float?, station: Float?): Boolean =
        approx != null && (run == null || approx < run) && (station == null || approx < station)

    fun isWn(key: String?) = key != null && key.startsWith(PREFIX)
    fun itemId(key: String) = key.removePrefix(PREFIX)
    fun key(itemId: String) = PREFIX + itemId

    /** the new chip leads the chips on [today] (ISO date, yyyy-MM-dd) */
    fun newFirst(today: String) = today < FIRST_UNTIL

    /**
     * The shelf keys of a lens, in order. [pistes] the keys of the named pistes (a ref that is not one is skipped).
     * NEW: the tour (round 5): the cover card, then the announced items in mountain order. NIGHT: the items of the lit
     * approximate routes and the night items whose lit lines resolve, then the lit pistes; SNOW: the snow pistes, then the
     * items of the snow approximate routes.
     */
    fun lensKeys(d: WhatsNew.Data, lens: WnLens, pistes: Set<String>): List<String> = when (lens) {
        WnLens.NEW -> WnTourRules.keys(d)
        // WN5: the new lit route leads, then the lit pistes
        // a night item whose lit lines resolve (architect 15.12.2026) shows its own card, never a lit piste or a run
        WnLens.NIGHT -> (d.nightRoutes().mapNotNull { r -> d.itemForRoute(r.id)?.let { key(it.id) } } + d.nightLitItems().map { key(it.id) }).distinct() +
            d.nightRefs().filter { it in pistes }.distinct()
        WnLens.SNOW -> d.snowRefs().filter { it in pistes }.distinct() + d.snowRoutes().mapNotNull { r -> d.itemForRoute(r.id)?.let { key(it.id) } }.distinct()
    }

    /** What a card shows as its number. [text] null means "at opening" (app.wn_at_opening); never a number from the line. */
    class Num(val text: String?, val km: Boolean)

    /** a run: MTA's km only ("3.0"), or none */
    fun runNum(d: WhatsNew.Data, item: WhatsNew.Item): Num =
        Num(WhatsNew.mtaKm(item.mtaLenM ?: item.routes.firstNotNullOfOrNull { d.route(it)?.mtaLenM }), true)

    /** a lift: MTA's metres of each of its lifts, as published ("600 · 800"), or none */
    fun liftNum(d: WhatsNew.Data, item: WhatsNew.Item): Num {
        val m = item.routes.mapNotNull { d.route(it)?.mtaLenM }.ifEmpty { listOfNotNull(item.mtaLenM) }
        return Num(m.takeIf { it.isNotEmpty() }?.joinToString(" · ") { it.toString() }, false)
    }

    /**
     * WN18: the one lift a lift card shows: the tapped route when it is one of the item's, else the item's first drawn
     * route, else its first route.
     */
    fun cardLift(d: WhatsNew.Data, item: WhatsNew.Item, tapped: String?): WhatsNew.Route? {
        val rs = item.routes.mapNotNull { d.route(it) }
        return rs.firstOrNull { it.id == tapped } ?: rs.firstOrNull { it.drawable } ?: rs.firstOrNull()
    }

    /** a lift's own name, the part in brackets of its published name ("T-bar (Tatra)" -> "Tatra"), or null */
    fun liftName(r: WhatsNew.Route): String? = Regex("""\(([^)]+)\)""").find(r.name)?.groupValues?.get(1)?.trim()?.ifEmpty { null }

    /** the routes of an item drawn on the map (never the Snow Park T-bar: it is a tag on the old chair line) */
    fun drawnRoutes(d: WhatsNew.Data, item: WhatsNew.Item) = item.routes.mapNotNull { d.route(it) }.filter { it.drawable }

    /** the lift an item tags on an existing line (the Snow Park T-bar on the old chair), with its route */
    fun tags(d: WhatsNew.Data, item: WhatsNew.Item) = item.routes.mapNotNull { d.route(it) }.filter { it.onLift != null && it.replacedBy == null }

    /** the item's side: "kobi" for the Kobi face, else the front */
    fun onKobi(d: WhatsNew.Data, routeId: String) = d.itemForRoute(routeId)?.side == "kobi"

    // ---- geometry helpers (metres of the site's projection; the line itself is never measured for the user)

    /**
     * The point at [f] (0 to 1) along a polyline [xy] (x, y pairs), by the cumulative distance in the same units.
     * Used only to place the mark; no number from it is shown anywhere.
     */
    fun along(xy: FloatArray, f: Float, out: FloatArray) {
        val n = xy.size / 2
        if (n == 0) { out[0] = Float.NaN; out[1] = Float.NaN; return }
        var total = 0f
        for (i in 0 until n - 1) total += hypot(xy[i * 2 + 2] - xy[i * 2], xy[i * 2 + 3] - xy[i * 2 + 1])
        var want = total * f.coerceIn(0f, 1f)
        for (i in 0 until n - 1) {
            val s = hypot(xy[i * 2 + 2] - xy[i * 2], xy[i * 2 + 3] - xy[i * 2 + 1])
            if (want <= s || i == n - 2) {
                val t = if (s < 1e-6f) 0f else (want / s).coerceIn(0f, 1f)
                out[0] = xy[i * 2] + (xy[i * 2 + 2] - xy[i * 2]) * t; out[1] = xy[i * 2 + 1] + (xy[i * 2 + 3] - xy[i * 2 + 1]) * t
                return
            }
            want -= s
        }
        out[0] = xy[0]; out[1] = xy[1]
    }

    /** A line turned so its start is up and its end down, fitted in [w] by [h] with a margin [m] (the cards' shape panel). */
    fun shape(xy: FloatArray, w: Float, h: Float, m: Float): FloatArray {
        val n = xy.size / 2
        if (n < 2) return FloatArray(0)
        val dx = xy[(n - 1) * 2] - xy[0]; val dy = xy[(n - 1) * 2 + 1] - xy[1]
        val ang = (Math.PI / 2 - atan2(dy.toDouble(), dx.toDouble())).toFloat()
        val c = cos(ang); val s = sin(ang)
        val t = FloatArray(n * 2) { i -> val x = xy[i - i % 2]; val y = xy[i - i % 2 + 1]; if (i % 2 == 0) x * c - y * s else x * s + y * c }
        var x0 = Float.MAX_VALUE; var y0 = Float.MAX_VALUE; var x1 = -Float.MAX_VALUE; var y1 = -Float.MAX_VALUE
        for (i in 0 until n) { x0 = minOf(x0, t[i * 2]); x1 = maxOf(x1, t[i * 2]); y0 = minOf(y0, t[i * 2 + 1]); y1 = maxOf(y1, t[i * 2 + 1]) }
        val k = minOf((w - 2 * m) / (x1 - x0).coerceAtLeast(1f), (h - 2 * m) / (y1 - y0).coerceAtLeast(1f))
        val ox = (w - (x1 - x0) * k) / 2f; val oy = (h - (y1 - y0) * k) / 2f
        return FloatArray(n * 2) { i -> if (i % 2 == 0) ox + (t[i] - x0) * k else oy + (t[i] - y0) * k }
    }

    // ---- the "new" mark (round 4 spec)

    /** One mark on the screen: the route's index in the input, where, and whether it is the selected capsule. */
    class Mark(val route: Int, val x: Float, val y: Float, val capsule: Boolean)

    /**
     * Where the marks go (round 4, corrected): [cands] per mark line (in shelf order): the screen points at
     * [WhatsNewStyle.MARK_SLIDES] along the line (half its length first, then 5% steps alternating up to 25%), null where
     * hidden or off the screen. A candidate within [station] px of a [stations] point (x, y pairs) is skipped, and so is
     * one whose mark box (half sizes [half], or [capHalfW] by [capHalfH] for the selected capsule) comes within [margin]
     * px of a [boxes] box (left, top, right, bottom quads: peak names, the Kobi pill, the lift name flag, pins, name tags).
     * With [selected] (an index) only that mark shows, as the capsule. Otherwise a mark closer than [merge] px to one
     * already placed joins it (the first in shelf order stays). No free candidate: not drawn. ([markGap] is kept for the
     * callers; the merge distance is what separates marks.)
     */
    fun place(
        cands: List<List<FloatArray?>>, stations: FloatArray, station: Float, markGap: Float, merge: Float, selected: Int = -1,
        boxes: FloatArray = FloatArray(0), margin: Float = 0f, half: Float = 0f, capHalfW: Float = half, capHalfH: Float = half,
        near: Boolean = false,
    ): List<Mark> {
        fun freeOf(p: FloatArray, pts: FloatArray, r: Float): Boolean {
            for (i in 0 until pts.size / 2) if (hypot(p[0] - pts[i * 2], p[1] - pts[i * 2 + 1]) < r) return false
            return true
        }
        fun clearOfBoxes(p: FloatArray, hw: Float, hh: Float): Boolean = clearOf(p[0], p[1], hw, hh, boxes, margin)
        if (selected >= 0) {
            val p = cands.getOrNull(selected)?.firstOrNull { it != null && freeOf(it, stations, station) && clearOfBoxes(it, capHalfW, capHalfH) } ?: return emptyList()
            return listOf(Mark(selected, p[0], p[1], true))
        }
        // the near view: every mark is the capsule, kept clear by its own size and at least a capsule's width from the next
        val hw = if (near) capHalfW else half; val hh = if (near) capHalfH else half
        val gap = if (near) maxOf(merge, 2f * capHalfW + margin) else merge
        val out = ArrayList<Mark>()
        for ((i, list) in cands.withIndex()) {
            val ok = list.filterNotNull().filter { freeOf(it, stations, station) && clearOfBoxes(it, hw, hh) }
            if (ok.isEmpty()) continue
            val placed = FloatArray(out.size * 2) { j -> if (j % 2 == 0) out[j / 2].x else out[j / 2].y }
            if (ok.none { freeOf(it, placed, gap) }) continue // merged into an earlier mark
            val p = ok.firstOrNull { freeOf(it, placed, gap) } ?: continue
            out += Mark(i, p[0], p[1], near)
        }
        return out
    }

    /** Whether a mark centred at ([x], [y]) with half sizes [hw] by [hh] stays [margin] clear of every box (l, t, r, b quads). */
    fun clearOf(x: Float, y: Float, hw: Float, hh: Float, boxes: FloatArray, margin: Float): Boolean {
        for (i in 0 until boxes.size / 4) {
            val l = boxes[i * 4]; val t = boxes[i * 4 + 1]; val r = boxes[i * 4 + 2]; val b = boxes[i * 4 + 3]
            if (x + hw > l - margin && x - hw < r + margin && y + hh > t - margin && y - hh < b + margin) return false
        }
        return true
    }
}
