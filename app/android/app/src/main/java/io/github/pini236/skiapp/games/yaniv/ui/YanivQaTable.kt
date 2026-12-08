package io.github.pini236.skiapp.games.yaniv.ui

import io.github.pini236.skiapp.games.yaniv.Phase
import io.github.pini236.skiapp.games.yaniv.Throw
import io.github.pini236.skiapp.games.yaniv.YOpts
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.Yaniv
import io.github.pini236.skiapp.games.yaniv.YanivSession
import kotlin.random.Random

/**
 * The emulator's fixed tables for the table centre (debug builds only, `qa.yaniv`; G-17 and G-18), four seats, never saved:
 * - `thrown`: my take after the last player threw a four-card run (4 to 7 of hearts: only its two ends may be taken, the middle is
 *   dimmed) and my three kings landed below it;
 * - `frame`: my throw over a four-card set of queens, holding three nines; the first-hand hint lifts the best group and the
 *   dashed frame stands where it will land.
 */
internal object YanivQaTable {
    fun of(ask: String): Pair<YSetup, YanivSession>? {
        val st = YSetup(YSetup.MODE_BOTS, 4, "lifts", emptyList(), YOpts())
        val s = YanivSession(st, Random(7))
        s.deal()
        when (ask) {
            "thrown" -> lay(s, listOf("4H", "5H", "6H", "7H"), "run", listOf("KS", "KD", "KC"), listOf("AS", "2D"))
            "frame" -> lay(s, listOf("QS", "QH", "QD", "QC"), "set", null, listOf("9S", "9D", "9C", "2H", "3C"))
            else -> return null
        }
        return st to s
    }

    private fun lay(s: YanivSession, prev: List<String>, kind: String, cur: List<String>?, mine: List<String>) {
        val g = s.g
        val fixed = (prev + (cur ?: emptyList()) + mine).toSet()
        val rest = Yaniv.fullDeck().filter { it !in fixed }.shuffled(Random(3)).toMutableList()
        g.players[0].hand = mine.toMutableList()
        for (i in 1 until g.n) g.players[i].hand = MutableList(5) { rest.removeAt(0) }
        g.prev = Throw(kind, prev.toMutableList(), g.n - 1)
        g.cur = cur?.let { Throw("set", it.toMutableList(), 0) }
        g.buried = MutableList(6) { rest.removeAt(0) }
        g.deck = rest
        g.slapCard = null; g.turn = 0; g.turns = 4
        g.phase = if (cur != null) Phase.TAKE else Phase.THROW
    }
}
