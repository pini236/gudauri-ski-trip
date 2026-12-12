package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import io.github.pini236.skiapp.games.yaniv.Phase
import io.github.pini236.skiapp.games.yaniv.Throw
import io.github.pini236.skiapp.games.yaniv.YGame
import io.github.pini236.skiapp.games.yaniv.Yaniv
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.random.Random

/**
 * G-17 and G-18 (Pini, 8.12.2026, build 0.1.1278): the deck, the pile, the throw frame and the thrown spreads are one geometry.
 * The anchors are laid out as YanivTable lays them (a deck card and the throw place side by side, centred in the middle of the table)
 * on a 360 dp phone at 2.75 px per dp, with the stage itself offset in the root.
 */
class TableGeoTest {
    private val px = 2.75f
    private val root = Offset(0f, 24f * px)
    private val widthDp = 360f

    private fun anchors(): Map<String, Rect> {
        val midTop = 260f; val midH = 300f
        val rowW = TableGeo.DECK_W + TableGeo.GAP + TableGeo.PILE_W
        val left = (widthDp - rowW) / 2f; val cy = midTop + midH / 2f + 24f
        fun r(l: Float, t: Float, w: Float, h: Float) = Rect(l * px, t * px, (l + w) * px, (t + h) * px)
        return mapOf(
            "mid" to r(0f, midTop + 24f, widthDp, midH),
            "deck" to r(left, cy - TableGeo.DECK_H / 2f, TableGeo.DECK_W, TableGeo.DECK_H),
            "pile" to r(left + TableGeo.DECK_W + TableGeo.GAP, cy - TableGeo.PILE_H / 2f, TableGeo.PILE_W, TableGeo.PILE_H),
            "hand" to r(0f, midTop + midH + 28f, widthDp, 140f),
            "seat1" to r(40f, 150f, 72f, 40f), "seat2" to r(144f, 150f, 72f, 40f), "seat3" to r(248f, 150f, 72f, 40f),
        )
    }

    private fun game(prev: List<String>, prevKind: String, cur: List<String>?, phase: Phase): YGame {
        val g = YGame(4)
        val fixed = (prev + (cur ?: emptyList())).toSet()
        val rest = Yaniv.fullDeck().filter { it !in fixed }.shuffled(Random(1)).toMutableList()
        for (i in 0 until 4) g.players[i].hand = MutableList(5) { rest.removeAt(0) }
        g.prev = Throw(prevKind, prev.toMutableList(), 3)
        g.cur = cur?.let { Throw("set", it.toMutableList(), 0) }
        g.buried = MutableList(8) { rest.removeAt(0) }
        g.deck = rest; g.phase = phase; g.turn = 0; g.turns = 4
        return g
    }

    private fun spots(g: YGame, takeable: List<String> = emptyList()): Map<String, Spot> {
        val outs = List(4) { false }
        return tableSpots(g, g.players[0].hand, 4, outs, emptyList(), emptyList(), takeable, true, false, anchors(), root, px, calm = true)!!.first
    }

    private fun stage(r: Rect) = r.translate(-root)

    @Test
    fun theDeckCardsLieExactlyOnTheDeckPlace() {
        val g = game(listOf("QS"), "single", null, Phase.THROW)
        val sp = spots(g)
        val deck = stage(anchors().getValue("deck"))
        val top = sp.getValue(g.deck[0])
        assertEquals(deck.center.x, top.x, .01f)
        assertTrue("the top card stands at most 3 dp above the place", deck.center.y - top.y in 0f..3f * px)
        assertEquals("a deck card is the place's width", deck.width, TableGeo.CARD_W * top.s * px, .5f)
        assertEquals("and its height", deck.height, TableGeo.CARD_W * top.s * TableGeo.RATIO * px, .5f)
    }

    @Test
    fun thePileSpreadsAreCentredOnThePileAndClearOfTheDeck() {
        val g = game(listOf("4H", "5H", "6H", "7H"), "run", listOf("KS", "KD", "KC"), Phase.TAKE)
        val sp = spots(g, Yaniv.takeable(g.prev))
        val pile = stage(anchors().getValue("pile")); val deck = stage(anchors().getValue("deck"))
        for (group in listOf(g.prev!!.cards, g.cur!!.cards)) {
            val s = group.map { sp.getValue(it) }
            assertEquals(pile.center.x, (s.first().x + s.last().x) / 2f, .01f)
            val b = spotsBounds(s, px)
            assertTrue("$group overlaps the deck: $b vs $deck", b.left >= deck.right)
        }
        // only the ends of the run rise to be taken
        assertTrue(sp.getValue("4H").y < sp.getValue("5H").y && sp.getValue("7H").y < sp.getValue("6H").y)
    }

    @Test
    fun theThrowFrameIsWhereTheGroupLands() {
        for (m in 1..7) for (onPrev in listOf(true, false)) {
            val g = game(if (onPrev) listOf("QS", "QH", "QD", "QC") else emptyList(), "set", null, Phase.THROW)
            if (!onPrev) g.prev = null
            val frame = throwFrame(g, m, anchors(), root, px)!!
            val pad = TableGeo.FRAME_PAD * px
            // Y-T1: the frame goes round the throw lying on the pile (no dash across its faces), with the pad
            if (onPrev) {
                val lying = spotsBounds(g.prev!!.cards.map { spots(g).getValue(it) }, px)
                assertTrue("m=$m pile inside the frame: $lying vs $frame", frame.deflate(pad - .5f).let { f ->
                    lying.left >= f.left && lying.top >= f.top && lying.right <= f.right && lying.bottom <= f.bottom })
            }
            // throw m cards: they land inside the frame, centred on its width, with the pad round them
            val thrown = g.deck.take(m); g.deck = g.deck.drop(m).toMutableList()
            g.cur = Throw("run", thrown.toMutableList(), 0); g.phase = Phase.TAKE
            val landed = spotsBounds(thrown.map { spots(g).getValue(it) }, px)
            assertEquals("m=$m centre x", landed.center.x, frame.center.x, .5f)
            assertTrue("m=$m landed inside the frame: $landed vs $frame", landed.left - frame.left >= pad - .5f && landed.top - frame.top >= pad - .5f &&
                frame.right - landed.right >= pad - .5f && frame.bottom - landed.bottom >= pad - .5f)
            if (!onPrev) assertEquals("m=$m on an empty pile the frame is the landing spread plus the pad", pad, landed.top - frame.top, .5f)
            assertTrue("m=$m frame inside the phone", frame.left >= 0f && frame.right <= widthDp * px)
            assertTrue("m=$m frame clear of the deck", frame.left >= stage(anchors().getValue("deck")).right)
        }
    }

    @Test
    fun everyCornerIndexStaysInSightInASpread() {
        // the step never drops under the widest corner index plus the corner margin, at any scale and size
        val codes = "A23456789TJQK".flatMap { r -> "SHDC".map { s -> "$r$s" } } + listOf("X1", "X2")
        for (c in codes) {
            val right = CardGeometry.corner(c).maxOf { it.box[2] }
            assertTrue("$c index right $right", right + CardGeometry.MARGIN <= TableGeo.SPREAD + .001f)
        }
        for (m in 1..7) for (s in listOf(TableGeo.PREV_UNDER_S, TableGeo.PREV_S, TableGeo.CUR_S))
            assertTrue("m=$m s=$s", TableGeo.step(m, s) >= TableGeo.CARD_W * s * TableGeo.SPREAD / 100f)
        // and a five-card group reads on a 360 dp phone: its spread is inside the width
        val five = spotsBounds(fanSpots(5, widthDp * px / 2f, 400f, TableGeo.CUR_S, px), px)
        assertTrue(five.left > 0f && five.right < widthDp * px)
    }

    @Test
    fun earlierThrowsLieUnderTheLastGroup() {
        val g = game(listOf("4H", "5H", "6H", "7H"), "run", null, Phase.THROW)
        val sp = spots(g)
        val lowest = g.prev!!.cards.minOf { sp.getValue(it).z }
        for (c in g.buried) assertTrue("$c", sp.getValue(c).z < lowest && sp.getValue(c).a <= .5f)
    }
}
