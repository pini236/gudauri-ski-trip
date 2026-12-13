package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Lift
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.lang.reflect.Proxy

/**
 * The stage calls of A1 (L-2, L-3; decision 109; the architect's row "Selection on the mountain and one food map"): the
 * chosen lift's pure parts, the picture's choice between framing, turning and the live model, and the host passing
 * the new calls on and giving a chosen lift to the stage that comes in at a swap.
 */
class StageLiftTest {
    private val flat = { _: Float, y: Float -> -y }   // higher going north (y smaller): the bottom is the larger y
    private val gondola = Lift("Goodaura", "gondola", floatArrayOf(0f, 100f, 10f, 50f, 20f, 0f), "158744075")
    private val noId = Lift("Carpet", "magic_carpet", floatArrayOf(0f, 0f, 0f, 10f), "")

    @Test fun liftsAreKnownByTheirIdOrName() {
        val ls = listOf(gondola, noId)
        assertEquals("158744075", StageLift.idOf(gondola))
        assertEquals("Carpet", StageLift.idOf(noId))
        assertEquals(0, StageLift.index(ls, "158744075"))
        assertEquals(1, StageLift.index(ls, "Carpet"))
        assertEquals(-1, StageLift.index(ls, "nope"))
        assertEquals(-1, StageLift.index(ls, null))
    }

    @Test fun theLineStartsAtTheBottomStation() {
        assertArrayEquals(floatArrayOf(0f, 100f, 10f, 50f, 20f, 0f), StageLift.bottomFirst(gondola, flat), 0f)
        // drawn from the top in the data: turned round
        assertArrayEquals(floatArrayOf(0f, 10f, 0f, 0f), StageLift.bottomFirst(noId, flat), 0f)
        assertNull(StageLift.bottomFirst(Lift("x", "t", floatArrayOf(1f, 2f), "9"), flat))
    }

    @Test fun theBoxHoldsTheWholeLine() {
        assertArrayEquals(floatArrayOf(0f, 0f, 20f, 100f), StageLift.box(gondola.pts), 0f)
        assertNull(StageLift.box(floatArrayOf(1f, 2f)))
    }

    @Test fun thePictureFramesTurnsOrHandsOver() {
        assertEquals(StageLift.Go.FRAME, StageLift.go(needsLive = false, onFace = true))
        assertEquals(StageLift.Go.TURN, StageLift.go(needsLive = false, onFace = false))
        // the live model wins over a turn: no picture of that face (Kobi before its pictures arrive), or less than half seen
        assertEquals(StageLift.Go.LIVE, StageLift.go(needsLive = true, onFace = false))
        assertEquals(StageLift.Go.LIVE, StageLift.go(needsLive = true, onFace = true))
    }

    @Test fun theFaceThatShowsMoreWinsAndTheFrontKeepsATie() {
        assertTrue(StageLift.kobiFace(.9f, .1f))
        assertFalse(StageLift.kobiFace(.1f, .9f))
        assertFalse(StageLift.kobiFace(.51f, .5f))
        assertFalse(StageLift.kobiFace(1f, 1f))
    }

    @Test fun theLookIsTheHandoffs() {
        assertEquals(20f, StageLift.HALO_DP, 0f); assertEquals(9f, StageLift.CASE_DP, 0f); assertEquals(4.5f, StageLift.LINE_DP, 0f)
        assertEquals(7f, StageLift.BOTTOM_R_DP, 0f); assertEquals(8f, StageLift.TOP_R_DP, 0f)
        assertTrue(StageLift.HALO_A in .25f..(.35f))
    }

    private fun fake(log: MutableList<String>): Stage = Proxy.newProxyInstance(Stage::class.java.classLoader, arrayOf(Stage::class.java)) { _, m, a ->
        log += m.name + (a?.joinToString(",", "(", ")") { it?.toString() ?: "null" } ?: "")
        when (m.returnType) { java.lang.Boolean.TYPE -> false; java.lang.Float.TYPE -> 0f; java.lang.Long.TYPE -> 0L; else -> null }
    } as Stage

    @Test fun theHostPassesTheNewCallsOn() {
        val host = StageHost(); val a = mutableListOf<String>(); host.impl = fake(a); a.clear()
        host.chooseLift("158744075"); host.frameLift("158744075", .54f); host.showRun("Kobi", .1f, .6f, 120f)
        assertEquals(listOf("chooseLift(158744075)", "frameLift(158744075,0.54)", "showRun(Kobi,0.1,0.6,120.0)"), a)
    }

    @Test fun aChosenLiftGoesToTheStageThatComesIn() {
        val host = StageHost(); host.chooseLift("158744075")
        val a = mutableListOf<String>(); host.impl = fake(a)
        assertTrue(a.toString(), "chooseLift(158744075)" in a)
        // let go: the next stage is told none
        host.chooseLift(null)
        val b = mutableListOf<String>(); host.impl = fake(b)
        assertTrue(b.toString(), "chooseLift(null)" in b)
    }
}
