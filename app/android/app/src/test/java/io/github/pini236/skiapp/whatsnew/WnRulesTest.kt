package io.github.pini236.skiapp.whatsnew

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Over the real site files (the iPhone port runs the same cases on the same files). */
class WnRulesTest {
    private fun site(name: String): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "site/data/$name").exists()) d = d.parentFile
        return File(d!!, "site/data/$name").readText()
    }

    private val data = WhatsNew.parse(site("whats-new.json"), site("new-routes.json"))!!
    private val pistes = setOf("Pirveli", "Soliko 1", "Soliko 2", "Kikilo 1", "Kikilo 2", "Tatra 1")

    @Test fun newLensOrder() = assertEquals(
        listOf("tatra-3", "kobi-3", "tbars", "carpet", "night", "snow", "kobi-2", "new-goodaura-3").map { "wn:$it" },
        WnRules.lensKeys(data, WnLens.NEW, pistes))

    @Test fun newLensSkipsTheInfoCard() = assertFalse(WnRules.lensKeys(data, WnLens.NEW, pistes).contains("wn:before-you-go"))

    @Test fun nightLensIsNewGoodaura3ThenPirveli() =
        assertEquals(listOf("wn:new-goodaura-3", "Pirveli"), WnRules.lensKeys(data, WnLens.NIGHT, pistes))

    @Test fun snowLensRefsThenRoutes() {
        val k = WnRules.lensKeys(data, WnLens.SNOW, pistes)
        assertEquals("wn:new-goodaura-3", k.last())
        assertTrue(k.containsAll(listOf("Soliko 1", "Kikilo 2")))
    }

    @Test fun unknownRefIsSkipped() = assertEquals(listOf("wn:new-goodaura-3"), WnRules.lensKeys(data, WnLens.NIGHT, emptySet()))

    @Test fun runCardNumberIsMtaOnly() {
        assertEquals("3.0", WnRules.runNum(data, data.item("tatra-3")!!).text)
        assertEquals("3.0", WnRules.runNum(data, data.item("kobi-3")!!).text)
        assertEquals("2.3", WnRules.runNum(data, data.item("kobi-2")!!).text)
        assertNull(WnRules.runNum(data, data.item("new-goodaura-3")!!).text) // "at opening"
    }

    @Test fun liftCardNumbersAreMtaMetres() {
        assertEquals("600 · 800", WnRules.liftNum(data, data.item("tbars")!!).text)
        assertEquals("200", WnRules.liftNum(data, data.item("carpet")!!).text)
    }

    @Test fun snowParkTbarIsATagNotALine() {
        val tb = data.item("tbars")!!
        assertEquals(listOf("tbar-tatra"), WnRules.drawnRoutes(data, tb).map { it.id })
        assertEquals(listOf("tbar-snowpark"), WnRules.tags(data, tb).map { it.id })
        assertFalse(data.drawableRoutes().any { it.id == "tbar-snowpark" })
    }

    @Test fun kobiSide() {
        assertTrue(WnRules.onKobi(data, "kobi-3")); assertTrue(WnRules.onKobi(data, "kobi-2")); assertFalse(WnRules.onKobi(data, "tatra-3"))
    }

    @Test fun newChipFirstAtTheSeasonStart() {
        assertTrue(WnRules.newFirst("2026-12-14")); assertFalse(WnRules.newFirst("2027-03-01"))
    }

    @Test fun alongHalf() {
        val o = FloatArray(2); WnRules.along(floatArrayOf(0f, 0f, 10f, 0f, 10f, 10f), .5f, o)
        assertEquals(10f, o[0], 1e-4f); assertEquals(0f, o[1], 1e-4f)
    }

    private fun c(vararg p: Float?) = p.toList().chunked(2).map { (x, y) -> if (x == null || y == null) null else floatArrayOf(x, y) }

    private fun place(c: List<List<FloatArray?>>, st: FloatArray = FloatArray(0), sel: Int = -1) =
        WnRules.place(c, st, WhatsNewStyle.MARK_STATION, WhatsNewStyle.MARK_DISC + WhatsNewStyle.MARK_MARGIN, WhatsNewStyle.MARK_MERGE, sel)

    @Test fun markAtHalfWhenFree() {
        val m = place(listOf(c(100f, 100f, 110f, 100f)))
        assertEquals(1, m.size); assertEquals(100f, m[0].x); assertFalse(m[0].capsule)
    }

    @Test fun markSlidesAwayFromAStation() {
        val m = place(listOf(c(100f, 100f, 150f, 100f)), floatArrayOf(105f, 100f))
        assertEquals(150f, m.single().x)
    }

    @Test fun stationBlocksOnlyWithin14() = assertEquals(100f, place(listOf(c(100f, 100f)), floatArrayOf(116f, 100f)).single().x)

    @Test fun markHiddenEverywhereIsNotDrawn() =
        assertTrue(place(listOf(c(null, null, 100f, 100f)), floatArrayOf(100f, 110f)).isEmpty())

    @Test fun closeMarksMergeFirstStays() = assertEquals(listOf(0), place(listOf(c(100f, 100f), c(140f, 100f))).map { it.route })

    @Test fun secondMarkSlidesBeforeMerging() {
        val m = place(listOf(c(100f, 100f), c(110f, 100f, 200f, 100f)))
        assertEquals(listOf(0, 1), m.map { it.route }); assertEquals(200f, m[1].x)
    }

    /** At rest (WN1, WN20): Tatra 3, the Tatra T-bar, the carpet with the Snow Park T-bar merged in, New Goodaura 3. */
    @Test fun atRestFourMarks() {
        // the mark lines: drawn routes in shelf order, then the tag lines (Snow Park T-bar on the old chair); dp = px here
        val tatra3 = c(120f, 300f); val tbarTatra = c(220f, 360f)
        val carpet = c(300f, 520f); val snowpark = c(330f, 500f)   // 36 apart: one mark
        val ng3 = c(80f, 600f)
        val m = place(listOf(tatra3, tbarTatra, carpet, snowpark, ng3))
        assertEquals(listOf(0, 1, 2, 4), m.map { it.route })
    }

    @Test fun selectedIsTheOnlyMarkAndACapsule() {
        val m = place(listOf(c(100f, 100f), c(300f, 100f)), sel = 1)
        assertEquals(1, m.single().route); assertTrue(m.single().capsule)
    }

    // ---- blocker boxes (peak names, the Kobi pill, the lift name flag, pins, tags): a 6 dp margin round each box

    private fun placeB(c: List<List<FloatArray?>>, boxes: FloatArray, sel: Int = -1) =
        WnRules.place(c, FloatArray(0), WhatsNewStyle.MARK_STATION, WhatsNewStyle.MARK_DISC + WhatsNewStyle.MARK_MARGIN, WhatsNewStyle.MARK_MERGE, sel,
            boxes, WhatsNewStyle.MARK_MARGIN, WhatsNewStyle.MARK_DISC / 2, 26f, WhatsNewStyle.MARK_CAPSULE_H / 2)

    @Test fun markSlidesOffAPeakNameBox() {
        // a name box round the half point; the 55% point (x 110) is clear of it with the margin
        val m = placeB(listOf(c(100f, 100f, 110f, 100f)), floatArrayOf(80f, 90f, 95f, 110f))
        assertEquals(110f, m.single().x)
    }

    @Test fun boxMarginIsSixDp() {
        // disc half 8: a box whose left edge is 14 from the centre touches (8 + 6), 14.5 does not
        assertTrue(placeB(listOf(c(100f, 100f)), floatArrayOf(113.9f, 0f, 200f, 200f)).isEmpty())
        assertEquals(1, placeB(listOf(c(100f, 100f)), floatArrayOf(114.5f, 0f, 200f, 200f)).size)
    }

    @Test fun boxedEverywhereIsNotDrawn() =
        assertTrue(placeB(listOf(c(100f, 100f, 120f, 100f)), floatArrayOf(0f, 0f, 300f, 300f)).isEmpty())

    @Test fun capsuleIsWiderThanTheDisc() {
        // 20 right of the point: clear for the disc (8 + 6 = 14 < 20), touching for the capsule (26 + 6 = 32)
        val box = floatArrayOf(120f, 95f, 140f, 105f)
        assertEquals(1, placeB(listOf(c(100f, 100f)), box).size)
        assertTrue(placeB(listOf(c(100f, 100f)), box, sel = 0).isEmpty())
    }

    @Test fun selectedCapsuleSlidesOutOfItsTag() {
        val m = placeB(listOf(c(100f, 100f, 100f, 160f)), floatArrayOf(60f, 80f, 160f, 120f), sel = 0)
        assertEquals(160f, m.single().y); assertTrue(m.single().capsule)
    }

    @Test fun clearOfMarginEdges() {
        assertFalse(WnRules.clearOf(0f, 0f, 8f, 8f, floatArrayOf(13f, -1f, 20f, 1f), 6f))
        assertTrue(WnRules.clearOf(0f, 0f, 8f, 8f, floatArrayOf(14.1f, -1f, 20f, 1f), 6f))
    }

    // ---- the near view (round 4): every mark a capsule, kept a capsule's width apart

    private fun placeN(c: List<List<FloatArray?>>, boxes: FloatArray = FloatArray(0)) =
        WnRules.place(c, FloatArray(0), WhatsNewStyle.MARK_STATION, WhatsNewStyle.MARK_DISC + WhatsNewStyle.MARK_MARGIN, WhatsNewStyle.MARK_MERGE, -1,
            boxes, WhatsNewStyle.MARK_MARGIN, WhatsNewStyle.MARK_DISC / 2, 26f, WhatsNewStyle.MARK_CAPSULE_H / 2, near = true)

    @Test fun nearViewMarksAreCapsules() {
        val m = placeN(listOf(c(100f, 100f), c(300f, 100f)))
        assertEquals(listOf(0, 1), m.map { it.route }); assertTrue(m.all { it.capsule })
    }

    @Test fun nearViewMergesWithinACapsuleWidth() {
        // 50 apart: two discs (merge 44), one capsule (26 * 2 + 6 = 58)
        assertEquals(2, place(listOf(c(100f, 100f), c(150f, 100f))).size)
        assertEquals(1, placeN(listOf(c(100f, 100f), c(150f, 100f))).size)
    }

    @Test fun nearViewKeepsTheCapsuleClearOfBoxes() {
        val box = floatArrayOf(120f, 95f, 140f, 105f)
        assertEquals(1, placeB(listOf(c(100f, 100f)), box).size)
        assertTrue(placeN(listOf(c(100f, 100f)), box).isEmpty())
    }

    // WN18: one lift per card
    @Test fun aLiftCardShowsTheTappedLift() =
        assertEquals("tbar-snowpark", WnRules.cardLift(data, data.item("tbars")!!, "tbar-snowpark")?.id)
    @Test fun aLiftCardFromTheShelfShowsTheFirstDrawnLift() =
        assertEquals("tbar-tatra", WnRules.cardLift(data, data.item("tbars")!!, null)?.id)
    @Test fun aLiftCardIgnoresAnotherItemsRoute() =
        assertEquals("carpet-covered", WnRules.cardLift(data, data.item("carpet")!!, "tbar-tatra")?.id)
    @Test fun aLiftsNameIsTheBracketedPart() {
        assertEquals("Tatra", WnRules.liftName(data.route("tbar-tatra")!!))
        assertNull(WnRules.liftName(data.route("carpet-covered")!!))
    }
}
