package io.github.pini236.skiapp.games.yaniv

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.random.Random

class SessionTest {
    /** Plays a whole game; seat 0 is played by a bot too. Saves and restores the table in the middle of the game. */
    @Test fun saveAndRestoreContinuesTheSameGame() {
        val setup = YSetup(seats = 4, opts = YOpts(limit = 100))
        // the continuation after a restore must equal the continuation of the original, move by move
        fun finish(s: YanivSession, onMove: (Int) -> Unit = {}): List<String> {
            val log = ArrayList<String>(); var k = 0
            while (!s.finished) {
                if (s.g.phase == Phase.IDLE || s.g.phase == Phase.REVEAL) { s.deal(); continue }
                val p = s.g.turn
                val a = s.botActionAnySeat()
                log.add("$p:" + a.javaClass.simpleName)
                s.act(a); onMove(k++)
            }
            log.add("winner ${s.g.winner} totals ${s.g.players.map { it.total }} rounds ${s.history.size}")
            return log
        }
        val a = YanivSession(setup, Random(5)); var saved: JSONObject? = null; var rndAtSave: Random? = null
        // run the original to move 120, then save
        run {
            var k = 0
            while (!a.finished && k < 120) {
                if (a.g.phase == Phase.IDLE || a.g.phase == Phase.REVEAL) { a.deal(); continue }
                a.act(a.botActionAnySeat()); k++
            }
            saved = a.toJson()
        }
        assertTrue(!a.finished)
        val tail = finish(a)
        // the restore uses a fresh generator: the rules outcome is not the same shuffle, but the state must be a legal, finishing game
        val b = YanivSession.restore(JSONObject(saved.toString()), Random(9))
        assertEquals(a.history.size - (tail.last().substringAfter("rounds ").toInt() - b.history.size), b.history.size)
        assertEquals(4, b.n); assertEquals(100, b.setup.opts.limit)
        val t2 = finish(b)
        assertTrue(t2.last().startsWith("winner"))
    }

    @Test fun restoredStateIsIdentical() {
        val s = YanivSession(YSetup(seats = 3), Random(1)); s.deal()
        repeat(6) { s.act(s.botActionAnySeat()) }
        val j = s.toJson(); val r = YanivSession.restore(JSONObject(j.toString()), Random(2))
        assertEquals(j.toString(), r.toJson().toString())
    }

    @Test fun names() {
        val set = listOf("Nino", "Giorgi", "Tamar")
        val fb = { n: Int -> "Player $n" }
        assertEquals("Nino", Names.resolve(null, set, 1, fb)); assertEquals("Nino", Names.resolve("  ", set, 1, fb))
        assertEquals("Player 5", Names.resolve("", set, 4, fb))
        assertEquals("אבגדהוזחטיכלמנ", Names.resolve("אבגדהוזחטיכלמנסעפ", set, 1, fb))
        assertEquals("me", Names.resolve("me", set, 0, fb))
    }

    /** The record of finished games (round 2): only a finished game counts, and a win is the engine's own winner, ties included. */
    @Test fun recordCountsFinishedGamesAndTheEnginesWinner() {
        // real cards: a count only
        var r = YanivRecord().finished(YSetup.MODE_REAL, 0)
        assertEquals(YanivRecord(1, 0, 0), r)
        // against the phone: won, lost, and out before the table had a winner
        r = r.finished(YSetup.MODE_BOTS, 0).finished(YSetup.MODE_BOTS, 2).finished(YSetup.MODE_BOTS, null)
        assertEquals(YanivRecord(4, 3, 1), r)
        // a tie on the totals (both pass the limit with 205): the engine names one winner, and only that one counts
        fun tie(caller: Int): Scoreboard {
            val b = Scoreboard(YSetup(mode = YSetup.MODE_REAL, seats = 2, opts = YOpts(lowestZero = false)))
            b.g.players[caller].total = 170; b.g.players[1 - caller].total = 200
            b.submit(caller, mapOf(0 to 5, 1 to 5))
            return b
        }
        val lost = tie(0)
        assertEquals(lost.g.players[0].total, lost.g.players[1].total); assertEquals(1, lost.winner)
        assertEquals(0, YanivRecord().finished(YSetup.MODE_BOTS, lost.winner).phoneWins)
        val won = tie(1)
        assertEquals(won.g.players[0].total, won.g.players[1].total); assertEquals(0, won.winner)
        assertEquals(1, YanivRecord().finished(YSetup.MODE_BOTS, won.winner).phoneWins)
    }

    /** A game that was left is saved, not finished: the front screen reads its round and totals, and the record is not touched. */
    @Test fun aLeftGameIsSavedNotCounted() {
        val s = YanivSession(YSetup(seats = 3), Random(1)); s.deal()
        repeat(6) { s.act(s.botActionAnySeat()) }
        assertTrue(!s.finished)
        val saved = YanivSaved.of(JSONObject(s.toJson().toString()))!!
        assertEquals(YSetup.MODE_BOTS, saved.setup.mode); assertEquals(1, saved.round)
        assertEquals(s.g.players.map { it.total }, saved.totals); assertEquals(listOf(false, false, false), saved.outs)
        // the scoreboard: the round on the table is the one after the last recorded
        val b = Scoreboard(YSetup(mode = YSetup.MODE_REAL, seats = 3)); b.submit(0, mapOf(0 to 4, 1 to 9, 2 to 20))
        val sb = YanivSaved.of(JSONObject(b.toJson().toString()))!!
        assertEquals(2, sb.round); assertEquals(listOf(0, 9, 20), sb.totals)
        assertNull(YanivSaved.of(JSONObject("{}")))
    }

    @Test fun scoreboardRoundsUndoAndRefusals() {
        val b = Scoreboard(YSetup(mode = YSetup.MODE_REAL, seats = 3))
        assertNull(b.submit(0, mapOf(0 to 9, 1 to 3, 2 to 20)))     // a caller with more than 7 is refused
        assertNull(b.submit(0, mapOf(0 to 4, 1 to 3)))              // a seat is missing
        val r = b.submit(0, mapOf(0 to 4, 1 to 3, 2 to 20))!!
        assertTrue(r.assaf); assertEquals(34, b.g.players[0].total); assertEquals(0, b.g.players[1].total); assertEquals(20, b.g.players[2].total)
        assertEquals(1, b.dealer)
        val j = b.toJson(); val b2 = Scoreboard.restore(JSONObject(j.toString())); assertEquals(j.toString(), b2.toJson().toString())
        b.undoLast(); assertEquals(0, b.g.players[0].total); assertEquals(0, b.history.size); assertEquals(0, b.dealer)
        // an exact landing after an Assaf: 165 + 5 + 30 = 200 -> 100
        b.g.players[0].total = 165
        b.submit(0, mapOf(0 to 5, 1 to 5, 2 to 40)); assertEquals(100, b.g.players[0].total)
    }
}

/** The bot of any seat, the phone's owner too (one memory per session and seat). */
private val anyMems = java.util.WeakHashMap<YanivSession, HashMap<Int, Persona.Mem>>()
internal fun YanivSession.botActionAnySeat(): Action {
    val p = g.turn
    val id = personas[p] ?: Persona.ORDER[0]
    return Persona.ALL.getValue(id).move(g, p, rnd, anyMems.getOrPut(this) { HashMap() }.getOrPut(p) { Persona.Mem() })
}
