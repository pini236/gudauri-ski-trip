package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Lift
import io.github.pini236.skiapp.places.Place
import io.github.pini236.skiapp.places.Places

/** Where a place is, as the food screen says it (UX pass part 4). */
internal sealed class FoodWhere {
    class FromLift(val metres: Int, val lift: String) : FoodWhere()
    /** [lift] is blank when the station's only lifts have no name (the carpets): the screen then says "near the top station" with no name */
    class NearTop(val lift: String) : FoodWhere()
    class NearBottom(val lift: String) : FoodWhere()
    class OnRun(val lift: String) : FoodWhere()
    object None : FoodWhere()
}

internal class FoodItem(val place: Place, val inVillage: Boolean, val where: FoodWhere, val height: Float)

/** The food screen's list, pure: kinds food and cafe, one row per name, the village by distance and the mountain from the top down. */
internal object FoodRules {
    fun items(places: Places, lifts: List<Lift>, inPicture: (Place) -> Boolean, height: (Place) -> Float): List<FoodItem> {
        val seen = HashSet<String>()
        val cand = places.places.filter { it.kind == "food" || it.kind == "cafe" }.filter { !it.name.isNullOrBlank() && seen.add(it.name!!.trim().lowercase()) }
        // an unnamed lift (the magic carpets have no name in the data) is no name: the line said "ליד התחנה התחתונה של " with nothing after it
        fun liftName(id: String) = lifts.firstOrNull { it.id == id }?.name?.takeIf { it.isNotBlank() }
        // the nearest station that lists the place: its distance and the lift at it
        class At(val d: Int, val lift: String, val bottom: Boolean)
        val at = HashMap<String, At>()
        for (s in places.stations) for (n in places.near(s)) {
            val e = s.ends.firstNotNullOfOrNull { en -> liftName(en.liftId)?.let { it to en.bottom } }
                ?: s.ends.firstOrNull()?.let { "" to it.bottom } ?: continue
            if ((at[n.place.id]?.d ?: Int.MAX_VALUE) > n.d) at[n.place.id] = At(n.d, e.first, e.second)
        }
        val out = cand.map { p ->
            val vil = inPicture(p); val a = at[p.id]
            val w = when {
                p.slope && liftName(p.liftId) != null -> FoodWhere.OnRun(liftName(p.liftId)!!)
                a == null -> FoodWhere.None
                vil -> if (a.lift.isBlank()) FoodWhere.None else FoodWhere.FromLift(((a.d + 5) / 10) * 10, a.lift)
                a.bottom -> FoodWhere.NearBottom(a.lift)
                else -> FoodWhere.NearTop(a.lift)
            }
            FoodItem(p, vil, w, height(p))
        }
        val (v, r) = out.partition { it.inVillage }
        return v.sortedBy { (it.where as? FoodWhere.FromLift)?.metres ?: Int.MAX_VALUE } + r.sortedByDescending { it.height }
    }
}

/**
 * The food screen with a movable mountain (P.27, 30.11.2026): the sheet's detents and the pins' rules, pure.
 * Heights are dp; the mountain above the sheet takes the gestures, the sheet keeps its own.
 */
internal object FoodMap {
    const val PEEK_DP = 214f
    const val HALF_DP = 452f
    /** the place card (and the ticket office's): the sheet's height once a place is chosen */
    const val CARD_DP = 176f
    /** the free space for the camera starts this far from the screen's top (the back and compass buttons sit above) */
    const val TOP_DP = 60f
    /** a pin is hidden when this close to the sheet's top edge or nearer */
    const val PIN_GAP_DP = 14f
    /** a place's box on the mountain: the smallest side the camera fits, in metres (one place: slightly zoomed in) */
    const val ONE_PLACE_M = 300f
    const val MANY_PLACES_M = 500f

    /** The sheet's height after a drag ended at [h], with [vUp] dp/s upward (negative: down): the nearest stop, a fling jumps one. */
    fun settle(h: Float, vUp: Float, stops: List<Float> = listOf(PEEK_DP, HALF_DP)): Float {
        val s = stops.sorted()
        if (vUp > 900f) return s.firstOrNull { it > h + 1f } ?: s.last()
        if (vUp < -900f) return s.lastOrNull { it < h - 1f } ?: s.first()
        return s.minByOrNull { kotlin.math.abs(it - h) } ?: s.first()
    }

    /** Whether a pin at ([x], [y]) px is drawn: its whole circle ([radiusPx]) on the screen, below the top limit, above the sheet's top edge, and seen by the stage. */
    fun pinShown(x: Float, y: Float, widthPx: Float, topLimitPx: Float, sheetTopPx: Float, gapPx: Float, radiusPx: Float = 0f): Boolean =
        !x.isNaN() && !y.isNaN() && x - radiusPx >= 0f && x + radiusPx <= widthPx && y - radiusPx >= topLimitPx && y + radiusPx <= sheetTopPx - gapPx

    /** The places' points for [Stage.framePoints]: x, y metres of the site's projection, in [items]' order. */
    fun points(items: List<FoodItem>): FloatArray {
        val out = FloatArray(items.size * 2)
        for ((i, f) in items.withIndex()) { out[i * 2] = io.github.pini236.skiapp.data.Geo.x(f.place.lon); out[i * 2 + 1] = io.github.pini236.skiapp.data.Geo.y(f.place.lat) }
        return out
    }

    /** [items] by distance from ([x], [y]) metres, nearest first ("איפה אני" sorts the list). */
    fun byDistance(items: List<FoodItem>, x: Float, y: Float): List<FoodItem> = items.sortedBy { f ->
        val dx = io.github.pini236.skiapp.data.Geo.x(f.place.lon) - x; val dy = io.github.pini236.skiapp.data.Geo.y(f.place.lat) - y
        dx * dx + dy * dy
    }

    /** P.28: the "+ מפגש" pill on the group tile: only with a group of mine (a meetup belongs to a group) and a meetup flow to open. */
    fun meetPillShown(groups: Int, canMeet: Boolean) = groups > 0 && canMeet

    /** The painted village's split (FD): a place is in the village when the picture draws it inside its frame. */
    fun inPicture(view: PeakData.View?, p: Place): Boolean {
        val pr = view?.proj ?: return false
        val o = pr.project(p.lat, p.lon, pr.zref) ?: return false
        return o.x in 0f..view.w && o.y in 0f..view.h
    }
}
