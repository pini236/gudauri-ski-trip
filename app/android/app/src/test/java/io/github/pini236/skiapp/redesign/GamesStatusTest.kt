package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.game.explain.ExplainRecord
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.YanivRecord
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The tile status rule against the shared fixture (tools/fixtures/games-status.json), every case and every stamp. */
class GamesStatusTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val fx by lazy { JSONObject(File(root, "tools/fixtures/games-status.json").readText()) }
    private fun ints(a: JSONArray) = List(a.length()) { a.getInt(it) }

    @Test fun everyCase() {
        val cases = fx.getJSONArray("cases")
        assertTrue(cases.length() >= 11)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i); val r = c.getJSONObject("record"); val e = c.getJSONObject("expect")
            val rec = GamesStatus.Record(r.optInt("played", 0), r.optInt("phonePlayed", 0), r.optInt("phoneWins", 0), if (r.isNull("lastRoundWords")) null else r.getInt("lastRoundWords"))
            val l = GamesStatus.line(c.getString("game"), c.getBoolean("inProgress"), rec, c.getBoolean("hasBest"))
            assertEquals("case $i key", e.getString("key"), l.key)
            assertEquals("case $i args", ints(e.getJSONArray("args")), l.args)
        }
    }

    @Test fun everyStamp() {
        val stamps = fx.getJSONArray("stamp")
        for (i in 0 until stamps.length()) {
            val s = stamps.getJSONObject(i)
            assertEquals("stamp $i", s.getBoolean("stamp"), GamesStatus.stamp(s.getString("game"), s.getBoolean("started")))
        }
    }

    /** How a record changes (the fixture's `counting`): the engine's winner decides a win, a left or quit game changes nothing. */
    @Test fun everyCount() {
        val cases = fx.getJSONObject("counting").getJSONArray("cases")
        assertTrue(cases.length() >= 8)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i); val b = c.getJSONObject("before"); val a = c.getJSONObject("after"); val event = c.getString("event")
            if (c.getString("game") == "yaniv") {
                val before = YanivRecord(b.getInt("played"), b.getInt("phonePlayed"), b.getInt("phoneWins"))
                val vsPhone = c.getBoolean("vsPhone")
                // the engine's winner is a seat: the human sits at 0
                val winner = when (c.optString("engineWinner")) { "human" -> 0; "bot" -> 1; else -> null }
                val after = when (event) {
                    "finish" -> before.finished(if (vsPhone) YSetup.MODE_BOTS else YSetup.MODE_REAL, winner)
                    "left" -> before // nothing is called for a game that was left
                    else -> error("case $i: $event")
                }
                assertEquals("count $i", YanivRecord(a.getInt("played"), a.getInt("phonePlayed"), a.getInt("phoneWins")), after)
            } else {
                fun words(o: JSONObject) = if (o.isNull("lastRoundWords")) null else o.getInt("lastRoundWords")
                val before = ExplainRecord(b.getInt("played"), words(b))
                val after = when (event) {
                    "roundFinished" -> before.roundFinished(c.getInt("words"))
                    "gameFinished" -> before.gameFinished()
                    "quit" -> before
                    else -> error("case $i: $event")
                }
                assertEquals("count $i", ExplainRecord(a.getInt("played"), words(a)), after)
            }
        }
    }

    /** Every key the fixture names is a key the rule can give (the page maps each to a string). */
    @Test fun keysAreTheFixtures() {
        val keys = fx.getJSONObject("keys").keys().asSequence().toSet()
        for (k in listOf(GamesStatus.MIDGAME, GamesStatus.YANIV_WON, GamesStatus.YANIV_PLAYED, GamesStatus.ALIAS_WORDS, GamesStatus.FRESH)) assertTrue(k, k in keys)
    }
}
