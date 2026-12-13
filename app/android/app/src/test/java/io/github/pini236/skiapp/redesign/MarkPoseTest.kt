package io.github.pini236.skiapp.redesign

import androidx.compose.ui.geometry.Offset
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import kotlin.math.abs
import kotlin.math.max

/**
 * L-6 (Pini, 13.12.2026: the food pins and the lift marks drift against the picture while the map moves). A sequence of pans
 * and pinches through the picture's own gesture step ([PeakGeo.gesture]); at every step the pose is the one the picture is
 * drawn with ([PeakGeo.imageTransform]) and the one every mark is placed with ([Place.on], the stage's `toScreen`): the same
 * picture point lands on the same screen point, to a hundredth of a pixel. The old drawing (a truncated whole-pixel offset and
 * a size rounded up by one) is checked to have been off, so the test would have caught it.
 */
class MarkPoseTest {
    private val d = PeakData.parse(File("src/main/assets/redesign/peak-poc.json").readText())
    private val v = d.hero
    // the marks: the designer's check points (stations, the village, peaks) on the picture
    private val pts = d.check.map { it.hero }
    // a 3x picture of the hero's 390 x 844 points
    private val imgW = (v.w * 3).toInt(); private val imgH = (v.h * 3).toInt()

    private class Step(val centroid: Offset, val pan: Offset, val zoom: Float)

    private fun steps(w: Float, h: Float): List<Step> {
        val c = Offset(w / 2, h / 2); val out = ArrayList<Step>()
        repeat(6) { out += Step(c, Offset(0f, 0f), 1.12f) } // pinch in
        repeat(20) { i -> out += Step(Offset(w * .4f, h * .45f), Offset(13.37f * (if (i < 10) 1 else -1), 7.71f), 1f) } // drag, odd sizes
        repeat(4) { i -> out += Step(Offset(w * (.3f + .1f * i), h * .5f), Offset(-3.3f, 2.9f), 1.07f) } // pinch and drag
        repeat(8) { out += Step(Offset(w * .6f, h * .35f), Offset(9.9f, -11.1f), .97f) } // pinch out while dragging
        return out
    }

    @Test fun everyMarkSitsOnThePictureAtEveryStep() {
        for ((w, h) in listOf(1080f to 2400f, 720f to 1520f)) for (raise in listOf(0f, 330f)) {
            var z = 1f; var c = Offset(v.w / 2, v.h / 2); var oldOff = 0f
            for ((n, s) in steps(w, h).withIndex()) {
                val (nz, nx, ny) = PeakGeo.gesture(w, h, v, raise, z, c, s.centroid, s.pan, s.zoom, PictureStage.MAX_Z)
                z = nz; c = Offset(nx, ny)
                val pl = PeakGeo.raised(PeakGeo.free(w, h, v, z, c), v.h, w, h, raise)
                val t = PeakGeo.imageTransform(pl, v.w, v.h, imgW, imgH)
                for (p in pts) {
                    val mark = pl.on(p)
                    // the bitmap's pixel of that point, through the picture's transform
                    val px = p.x * imgW / v.w; val py = p.y * imgH / v.h
                    assertEquals("$w step $n x", mark.x, t[0] + px * t[2], .01f)
                    assertEquals("$w step $n y", mark.y, t[1] + py * t[3], .01f)
                    // the old drawing: IntOffset(pl.x.toInt(), pl.y.toInt()), IntSize((v.w * k).toInt() + 1, ...)
                    val ox = pl.x.toInt() + px * (((v.w * pl.k).toInt() + 1).toFloat() / imgW)
                    val oy = pl.y.toInt() + py * (((v.h * pl.k).toInt() + 1).toFloat() / imgH)
                    oldOff = max(oldOff, max(abs(ox - mark.x), abs(oy - mark.y)))
                }
            }
            assertTrue("the old drawing was off by $oldOff px at $w raise $raise", oldOff > .5f)
        }
    }

    @Test fun aDragMovesThePictureWithTheFinger() {
        val w = 1080f; val h = 2400f
        // zoomed in, in the middle: a drag of (40, 25) moves every mark by (40, 25)
        val (z0, x0, y0) = PeakGeo.gesture(w, h, v, 0f, 1f, Offset(v.w / 2, v.h / 2), Offset(w / 2, h / 2), Offset.Zero, 2f, PictureStage.MAX_Z)
        val pl0 = PeakGeo.free(w, h, v, z0, Offset(x0, y0))
        val (z1, x1, y1) = PeakGeo.gesture(w, h, v, 0f, z0, Offset(x0, y0), Offset(w / 2, h / 2), Offset(40f, 25f), 1f, PictureStage.MAX_Z)
        val pl1 = PeakGeo.free(w, h, v, z1, Offset(x1, y1))
        for (p in pts) {
            val a = pl0.on(p); val b = pl1.on(p)
            assertEquals(40f, b.x - a.x, .01f); assertEquals(25f, b.y - a.y, .01f)
        }
    }

    @Test fun atTheFitThePictureStays() {
        val (z, x, y) = PeakGeo.gesture(1080f, 2400f, v, 0f, 1f, Offset(v.w / 2, v.h / 2), Offset(500f, 900f), Offset(30f, 60f), 1f, PictureStage.MAX_Z)
        assertEquals(1f, z, 0f)
        val c = PeakGeo.centre(1080f, 2400f, PeakGeo.free(1080f, 2400f, v, 1f, Offset(v.w / 2, v.h / 2)))
        assertEquals(c.x, x, 1e-3f); assertEquals(c.y, y, 1e-3f)
    }
}
