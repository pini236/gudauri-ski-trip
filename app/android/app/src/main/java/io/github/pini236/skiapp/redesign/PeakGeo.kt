package io.github.pini236.skiapp.redesign

import androidx.compose.ui.geometry.Offset
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

/** Where a picture (in its points) sits on the screen: screen = point · k + (x, y). */
data class Place(val k: Float, val x: Float, val y: Float) {
    fun on(p: Offset) = Offset(p.x * k + x, p.y * k + y)
    fun back(s: Offset) = Offset((s.x - x) / k, (s.y - y) / k)
    fun lerp(o: Place, t: Float) = Place(k + (o.k - k) * t, x + (o.x - x) * t, y + (o.y - y) * t)
}

/**
 * The geometry of the painted mountain on a screen, pure (unit tested, PeakGeoTest): the fit of the handoff, the free
 * view (pinch and drag), and which run a touch picks in the projection drawn now.
 */
object PeakGeo {
    /** The handoff's fit: k = max(width / 390, height / 844), centred. */
    fun fit(w: Float, h: Float, v: PeakData.View) = max(w / v.w, h / v.h)

    /**
     * The free view at zoom [z] (1 = the fit) around the picture's point [c]: the centre is held so the picture always
     * covers the screen (no edge of it comes in, at any zoom).
     */
    fun free(w: Float, h: Float, v: PeakData.View, z: Float, c: Offset): Place {
        val k = fit(w, h, v) * z
        val hx = w / (2 * k); val hy = h / (2 * k)
        val cx = c.x.coerceIn(min(hx, v.w / 2), max(v.w - hx, v.w / 2)); val cy = c.y.coerceIn(min(hy, v.h / 2), max(v.h - hy, v.h / 2))
        return Place(k, w / 2 - cx * k, h / 2 - cy * k)
    }

    /**
     * [b] raised by [raise] px with the picture still covering the screen's bottom: scaled up about the top centre by
     * s = max(1, (h + raise) / bottom) (bottom = where the picture's bottom edge is in [b]), then moved up by [raise].
     */
    fun raised(b: Place, picH: Float, w: Float, h: Float, raise: Float): Place {
        if (raise <= 0f) return b
        val bottom = b.y + picH * b.k
        val s = max(1f, (h + raise) / bottom.coerceAtLeast(1f))
        return Place(b.k * s, b.x * s + w / 2 * (1 - s), b.y * s - raise)
    }

    /** The picture's point at the middle of the screen in [p] (what a pinch keeps there). */
    fun centre(w: Float, h: Float, p: Place) = p.back(Offset(w / 2, h / 2))

    /**
     * One step of a pinch or drag on the picture (L-6: pure, so the picture and every mark over it are checked on the same
     * pose): the zoom [z] times [zoom] (1 to [maxZ]) and the centre moved so the picture's point under [centroid] follows it
     * by [pan]; back to the fit when the zoom reaches 1; the centre then held where the picture covers the screen.
     * Returns (z, cx, cy).
     */
    fun gesture(w: Float, h: Float, v: PeakData.View, raise: Float, z: Float, c: Offset, centroid: Offset, pan: Offset, zoom: Float, maxZ: Float): Triple<Float, Float, Float> {
        val before = raised(free(w, h, v, z, c), v.h, w, h, raise).back(centroid)
        val nz = (z * zoom).coerceIn(1f, maxZ); val k = fit(w, h, v) * nz
        if (nz <= 1.001f) return Triple(1f, v.w / 2, v.h / 2).let { (zz, x, y) -> centre(w, h, free(w, h, v, zz, Offset(x, y))).let { Triple(zz, it.x, it.y) } }
        val cx = before.x - (centroid.x - w / 2) / k - pan.x / k; val cy = before.y - (centroid.y - h / 2 + raise) / k - pan.y / k
        val held = centre(w, h, free(w, h, v, nz, Offset(cx, cy)))
        return Triple(nz, held.x, held.y)
    }

    /**
     * How the picture's bitmap ([imgW] x [imgH] pixels, [picW] x [picH] picture points) is drawn in [pl]: translate (x, y), then
     * scale (sx, sy). Exact, in floats: the same mapping as [Place.on], so a mark drawn at `pl.on(point)` sits on that point of
     * the picture at every pan and zoom (L-6: the picture was drawn at a whole-pixel offset, truncated, and a size rounded up,
     * so it stepped and stretched by up to a pixel or two against the marks while the map moved).
     */
    fun imageTransform(pl: Place, picW: Float, picH: Float, imgW: Int, imgH: Int): FloatArray =
        floatArrayOf(pl.x, pl.y, picW * pl.k / imgW, picH * pl.k / imgH)

    /**
     * The chosen-run key whose line passes closest to the screen point [s], in the projection [pl] drawn now, within
     * [maxPx] screen pixels; only runs that can be chosen ([runs], with a selection in the view).
     */
    fun hit(v: PeakData.View, runs: Set<String>, pl: Place, s: Offset, maxPx: Float): String? {
        val p = pl.back(s); var best: String? = null; var bd = maxPx
        for (pi in v.pistes) {
            if (!pi.named || pi.key !in runs || pi.key !in v.sel) continue
            for (a in pi.l) { var i = 0; while (i + 1 < a.size) { val d = hypot(a[i] - p.x, a[i + 1] - p.y) * pl.k; if (d < bd) { bd = d; best = pi.key }; i += 2 } }
        }
        return best
    }

    /** A point on the screen where [key] is drawn in [pl] and nothing else is nearer (for the emulator's taps), or null. */
    fun spot(v: PeakData.View, runs: Set<String>, key: String, pl: Place, w: Float, h: Float, maxPx: Float): Offset? {
        val pi = v.pistes.firstOrNull { it.key == key } ?: return null
        var best: Offset? = null; var margin = 0f
        for (a in pi.l) { var i = 0; while (i + 1 < a.size) {
            val s = pl.on(Offset(a[i], a[i + 1]))
            if (s.x > 40 && s.y > 200 && s.x < w - 40 && s.y < h - 200 && hit(v, runs, pl, s, maxPx) == key) {
                // the farthest from any other run
                var other = Float.MAX_VALUE
                for (q in v.pistes) if (q.key != key) for (b in q.l) { var j = 0; while (j + 1 < b.size) { other = min(other, hypot(b[j] - a[i], b[j + 1] - a[i + 1]) * pl.k); j += 2 } }
                if (other > margin) { margin = other; best = s }
            }
            i += 2 } }
        return best
    }
}
