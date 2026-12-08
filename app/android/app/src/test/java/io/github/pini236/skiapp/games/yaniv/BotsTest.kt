package io.github.pini236.skiapp.games.yaniv

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.random.Random

/** The bots play whole games against each other: every game ends, no card is lost, no hand grows, no illegal move. */
class BotsTest {
    private fun shuffle(cards: List<String>, rnd: Random) = cards.shuffled(rnd)

    private fun play(seed: Int, seats: List<String>, opts: YOpts): YGame {
        val rnd = Random(seed); val g = YGame(seats.size, opts); val mem = seats.map { Persona.Mem() }
        g.starter = rnd.nextInt(seats.size); var guard = 0
        while (g.winner == null) {
            Yaniv.deal(g, shuffle(Yaniv.fullDeck(), rnd)); mem.forEach { it.waited = 0; it.plan = null }
            while (g.phase != Phase.REVEAL && g.phase != Phase.GAMEOVER) {
                assertTrue("a game that does not end, seed $seed", ++guard < 100000)
                val p = g.turn; val a = Persona.ALL.getValue(seats[p]).move(g, p, rnd, mem[p])
                Yaniv.apply(g, a) { shuffle(it, rnd) }
                if (g.phase != Phase.REVEAL && g.phase != Phase.GAMEOVER) {
                    var all = g.deck + g.buried + (g.prev?.cards ?: emptyList()) + (g.cur?.cards ?: emptyList())
                    Yaniv.active(g).forEach { all = all + g.players[it].hand }
                    assertEquals("cards lost, seed $seed", 54, all.size); assertEquals(54, all.toSet().size)
                    assertTrue(g.players[p].hand.size <= g.opts.handSize)
                }
            }
        }
        return g
    }

    @Test fun everyGameEnds() {
        val setups = listOf(
            listOf("kudebi", "soliko") to YOpts(limit = 100),
            listOf("kudebi", "soliko", "sadzele") to YOpts(),
            listOf("kudebi", "soliko", "sadzele", "pirveli", "shino", "kudebi") to YOpts(handSize = 7, limit = 100),
            listOf("shino", "sadzele", "kudebi") to YOpts(jokerInSets = true, landings = "fifties", limit = 100),
            listOf("kudebi", "pirveli", "kudebi") to YOpts(lowestZero = false, penalty = 25, slapdown = false, landings = "off", limit = 100, openCard = false),
        )
        for (s in 1..60) { val (seats, o) = setups[s % setups.size]; assertTrue(play(s, seats, o).winner != null) }
    }
}
