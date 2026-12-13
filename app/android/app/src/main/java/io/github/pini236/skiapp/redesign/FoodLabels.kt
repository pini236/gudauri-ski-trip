package io.github.pini236.skiapp.redesign

import kotlin.math.abs
import kotlin.math.hypot

/** The food map's chip (L-1, decision 109): "All" first and by default, then the village and the rest of the mountain. */
internal enum class FoodChip(val key: String) { ALL("all"), VILLAGE("village"), MOUNTAIN("mountain") }

/**
 * The food map's labels (L-1, decision 109; architect condition 3): which places are a counted cluster, a plain pin, a
 * named pin, a quiet dot or off the free area. Pure, on screen px; the same rule as `tools/maplabels/rules.js` `food`,
 * proven on `tools/fixtures/food-clusters.json` (FoodLabelsTest). Run when the camera rests, never per frame.
 */
internal object FoodLabels {
    /** pins strictly closer than this to a seed join it */
    const val CLUSTER_PX = 30f
    const val CLUSTER_MIN = 3
    /** clusters only when far (L-5): the screen px a metre on the ground at the village strictly under this (fixture `far`) */
    const val FAR = 0.12f
    /** a name's box, centred on its pin */
    const val NAME_W = 78f
    const val NAME_H = 30f

    class Pin(val id: String, val x: Float, val y: Float, val area: String)
    class Cluster(val ids: List<String>, val x: Float, val y: Float) { val n get() = ids.size }
    class Out(val clusters: List<Cluster>, val plain: List<String>, val named: List<String>, val quiet: List<String>, val off: List<String>)

    /**
     * [pins] in px with their area ("village" or "mountain"), the [chip], the screen [cx], [cy], the free area [x0]..[x1], [y0]..[y1]
     * and the view's [scale] (px a metre on the ground at the village, [scaleAt]): clusters only when it is under [FAR].
     */
    fun food(pins: List<Pin>, chip: FoodChip, cx: Float, cy: Float, x0: Float, y0: Float, x1: Float, y1: Float, scale: Float): Out {
        val far = scale < FAR
        val focus = ArrayList<Pin>(pins.size); val quiet = ArrayList<String>(); val off = ArrayList<String>()
        for (p in pins) when {
            chip != FoodChip.ALL && p.area != chip.key -> quiet += p.id
            p.x < x0 || p.x > x1 || p.y < y0 || p.y > y1 -> off += p.id
            else -> focus += p
        }
        fun d(ax: Float, ay: Float, bx: Float, by: Float) = hypot((ax - bx).toDouble(), (ay - by).toDouble())
        focus.sortWith(compareBy<Pin> { d(it.x, it.y, cx, cy) }.thenBy { it.id })
        val left = ArrayList(focus); val clusters = ArrayList<Cluster>(); val plain = ArrayList<String>(); val named = ArrayList<String>()
        val boxes = ArrayList<Pin>()
        while (left.isNotEmpty()) {
            val seed = left.removeAt(0)
            val near = left.filter { d(it.x, it.y, seed.x, seed.y) < CLUSTER_PX }
            left.removeAll(near.toSet())
            val g = listOf(seed) + near
            if (far && g.size >= CLUSTER_MIN) {
                clusters += Cluster(g.map { it.id }, (g.sumOf { it.x.toDouble() } / g.size).toFloat(), (g.sumOf { it.y.toDouble() } / g.size).toFloat())
                continue
            }
            for (p in g) {
                plain += p.id
                if (g.size == 1 && boxes.all { b -> abs(b.x - p.x) >= NAME_W || abs(b.y - p.y) >= NAME_H }) { boxes += p; named += p.id }
            }
        }
        return Out(clusters, plain, named, quiet, off)
    }

    /**
     * The view's scale at the model point ([x], [y], metres; x east, y south) through [toScreen], in px a metre: the larger of the
     * screen lengths of 100 m east and 100 m north, divided by 100 and by [density] (the fixture's px are dp). NaN when not on the screen.
     */
    fun scaleAt(x: Float, y: Float, density: Float, toScreen: (Float, Float) -> androidx.compose.ui.geometry.Offset?): Float {
        val a = toScreen(x, y) ?: return Float.NaN
        val e = toScreen(x + 100f, y); val n = toScreen(x, y - 100f)
        val le = e?.let { hypot(it.x - a.x, it.y - a.y) } ?: 0f; val ln = n?.let { hypot(it.x - a.x, it.y - a.y) } ?: 0f
        val l = maxOf(le, ln)
        return if (l <= 0f) Float.NaN else l / 100f / density
    }

    /** Whether [item] is in the [chip]'s focus (and in its list): "All" takes every place; the split is the app's `inVillage`. */
    fun inFocus(inVillage: Boolean, chip: FoodChip) = when (chip) {
        FoodChip.ALL -> true
        FoodChip.VILLAGE -> inVillage
        FoodChip.MOUNTAIN -> !inVillage
    }

    fun area(inVillage: Boolean) = if (inVillage) FoodChip.VILLAGE.key else FoodChip.MOUNTAIN.key

    /** The counts on the three chips: all, village, mountain. */
    fun counts(inVillage: List<Boolean>): IntArray { val v = inVillage.count { it }; return intArrayOf(inVillage.size, v, inVillage.size - v) }

    /** What the screen frames when it opens (design section 3, "Opening"). */
    sealed class Open {
        /** a place asked for (from a station or the ski pass): that place, as before */
        class Focus(val id: String) : Open()
        /** a known location: me and my nearest places */
        object Near : Open()
        /** no location: the village (the chip stays "All") */
        object Village : Open()
    }

    fun opening(focus: String?, located: Boolean): Open = when {
        focus != null -> Open.Focus(focus)
        located -> Open.Near
        else -> Open.Village
    }
}
