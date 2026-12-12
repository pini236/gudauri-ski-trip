package io.github.pini236.skiapp.game.explain

import io.github.pini236.skiapp.game.explain.ExplainRules.Kind
import io.github.pini236.skiapp.game.explain.ExplainRules.Round
import io.github.pini236.skiapp.game.explain.ExplainRules.SkipRule
import io.github.pini236.skiapp.game.explain.ExplainRules.Word
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The rules against tools/fixtures/explain-rules.json, which the iPhone suite and tools/explain/test.js read too. */
class ExplainRulesTest {
    private val f: JSONObject by lazy {
        val dir = File(System.getProperty("site.data") ?: "../../../site/data")
        JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/explain-rules.json").readText())
    }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.ints() = (0 until length()).map { getInt(it) }
    private fun JSONArray.strs() = (0 until length()).map { getString(it) }
    private val tol get() = f.getDouble("tol")

    private fun words(s: String): List<Word> = s.split(' ').filter { it.isNotEmpty() }.map {
        val p = it.split(':')
        Word(p[0], if (p.size > 1 && p[1] != "n") p[1].toInt() else null)
    }
    private fun rule(s: String) = SkipRule.values().first { it.key == s }
    private fun kind(s: String) = Kind.values().first { it.key == s }

    @Test fun schemaIsOne() = assertEquals(1, f.getInt("schema"))

    @Test fun roundTotals() {
        for (c in f.getJSONArray("roundTotals").objs()) {
            val name = c.getString("name"); val w = words(c.getString("words")); val k = kind(c.getString("kind")); val r = rule(c.getString("rule"))
            val round = Round(k, c.getInt("team"), w)
            val t = ExplainRules.roundTotal(round, r)
            assertEquals(name, c.getInt("total"), t.total)
            assertEquals(name, c.getJSONArray("costs").ints(), ExplainRules.skipCosts(w, r, k))
            val ob = c.opt("otherBonus")
            if (ob is JSONObject) { assertEquals(name, ob.getInt("team"), t.otherTeam); assertEquals(name, ob.getInt("points"), t.otherPoints) } else assertNull(name, t.otherTeam)
            val rv = c.opt("review")
            if (rv is JSONObject) {
                val changed = w.toMutableList().also { it[rv.getInt("row")] = Word(rv.getString("to")) }
                assertEquals("$name (review)", rv.getInt("total"), ExplainRules.roundTotal(Round(k, c.getInt("team"), changed), r).total)
            }
        }
    }

    @Test fun stations() {
        for (c in f.getJSONArray("stations").objs()) assertEquals(c.getJSONArray("stations").ints(), ExplainRules.stations(c.getInt("target")).toList())
    }

    @Test fun scriptedGames() {
        for (c in f.getJSONArray("games").objs()) {
            val g = ExplainRules.Game(c.getInt("teams"), c.getInt("target")); val r = rule(c.getString("rule"))
            c.getJSONArray("steps").objs().forEachIndexed { i, s ->
                val n = c.getString("name") + " step " + i
                val rd = s.getJSONObject("round"); val k = kind(rd.getString("kind"))
                val round = if (k == Kind.OPEN || k == Kind.TIE) Round(k) else Round(k, rd.getInt("team"), words(rd.getString("words")))
                val picked = if (s.has("picked") && !s.isNull("picked")) s.getInt("picked") else null
                val ev = g.apply(round, r, picked)
                assertEquals("$n scores", s.getJSONArray("scores").ints(), g.teams.map { it.score })
                if (s.has("st")) assertEquals("$n st", s.getJSONArray("st").ints(), g.teams.map { it.st })
                if (s.has("events")) assertEquals("$n events", s.getJSONArray("events").strs(), ev)
                if (s.has("turn")) assertEquals("$n turn", s.getInt("turn"), g.turn)
                if (s.has("final")) assertEquals("$n final", s.getBoolean("final"), g.final)
                if (s.has("over")) assertEquals("$n over", s.getBoolean("over"), g.over)
                if (s.has("winner")) assertEquals("$n winner", s.getInt("winner"), g.winner)
                if (s.has("tied")) assertEquals("$n tied", s.getJSONArray("tied").ints(), g.tied)
                if (s.has("next")) {
                    val e = s.getJSONObject("next"); val nx = g.next()!!
                    assertEquals("$n next kind", kind(e.getString("kind")), nx.kind)
                    if (e.has("team")) assertEquals("$n next team", e.getInt("team"), nx.team)
                    if (e.has("teams")) assertEquals("$n next teams", e.getJSONArray("teams").ints(), nx.teams)
                    if (e.has("T")) assertEquals("$n next T", e.getInt("T"), nx.seconds)
                    if (e.has("pack")) assertEquals("$n next pack", e.getString("pack"), nx.pack)
                } else if (s.optBoolean("over")) assertNull("$n no next after the end", g.next())
                if (s.optBoolean("ignoreQueue")) g.queue.clear()
            }
        }
    }

    @Test fun boxes() {
        for (c in f.getJSONArray("boxes").objs()) {
            val e = c.getJSONObject("expect"); val b = ExplainRules.boxes(c.getInt("target"), c.getInt("width"))
            assertEquals(e.getInt("perRow"), b.perRow); assertEquals(e.getInt("rows"), b.rows); assertEquals(e.getInt("size"), b.size)
            assertEquals(e.getJSONArray("stationBoxes").ints(), b.stationBoxes.toList()); assertEquals(e.getInt("summit"), b.summit)
        }
    }

    @Test fun snowballClock() {
        val cases = f.getJSONObject("clock").getJSONArray("cases").objs()
        assertTrue(cases.isNotEmpty())
        for (c in cases) {
            val b = ExplainRules.snowball(c.getInt("T"), c.getInt("CH"), c.getDouble("p"))
            val n = "T=${c.getInt("T")} p=${c.getDouble("p")}"
            assertEquals(n, c.getInt("segment"), b.segment)
            for ((k, v) in listOf("x" to b.x, "y" to b.y, "cx" to b.cx, "cy" to b.cy, "r" to b.r, "rot" to b.rot)) assertEquals("$n $k", c.getDouble(k), v, tol)
        }
    }

    @Test fun deckWithTheSeededGenerator() {
        val d = f.getJSONObject("deck"); val po = d.getJSONObject("packs")
        val packs = po.keys().asSequence().associateWith { po.getJSONArray(it).strs() }
        for (c in d.getJSONArray("cases").objs()) {
            val rnd = ExplainRules.mulberry32(c.getInt("seed")); val decks = HashMap<String, ExplainRules.Deck>()
            val got = (0 until c.getInt("draws")).map { ExplainRules.draw(c.getJSONArray("ids").strs(), packs, decks, rnd).word }
            assertEquals("seed ${c.getInt("seed")}", c.getJSONArray("words").strs(), got)
        }
    }

    @Test fun textFitSearch() {
        val t = f.getJSONObject("textFit")
        for (c in t.getJSONArray("cases").objs()) {
            val text = c.getString("text"); val w = c.getDouble("W"); val h = c.getDouble("H")
            assertEquals(text, c.getInt("size"), ExplainRules.fitSize(c.getInt("lo"), c.getInt("hi")) { ExplainRules.fitsMetric(text, it, w, h) })
        }
    }

    /** The words of the games page's status line: the correct ones and a last word a team took; zero is a result; one word for everyone is none. */
    @Test fun guessedWordsOfARound() {
        assertEquals(3, ExplainRules.guessed(Round(Kind.NORMAL, 0, listOf(Word("ok"), Word("skip"), Word("ok"), Word("last", 1)))))
        assertEquals(1, ExplainRules.guessed(Round(Kind.MIME, 1, listOf(Word("ok"), Word("last", null)))))
        assertEquals(0, ExplainRules.guessed(Round(Kind.NORMAL, 0, listOf(Word("skip"), Word("last")))))
        assertNull(ExplainRules.guessed(Round(Kind.OPEN)))
        assertNull(ExplainRules.guessed(Round(Kind.TIE)))
    }
}
