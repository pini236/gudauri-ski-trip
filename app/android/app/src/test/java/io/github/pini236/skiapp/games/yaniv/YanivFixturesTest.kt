package io.github.pini236.skiapp.games.yaniv

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.File

/**
 * The rules engine against the shared fixtures (tools/fixtures/yaniv-rules.json and yaniv-games.json, the iPhone suite reads
 * the same files): hand-written cases, the scripted game, and six recorded whole games replayed with the engine alone.
 */
class YanivFixturesTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val rules by lazy { JSONObject(File(root, "tools/fixtures/yaniv-rules.json").readText()) }
    private val games by lazy { JSONObject(File(root, "tools/fixtures/yaniv-games.json").readText()) }

    private fun strs(a: JSONArray?): List<String> = if (a == null) emptyList() else List(a.length()) { a.getString(it) }
    private fun ints(a: JSONArray): List<Int?> = List(a.length()) { if (a.isNull(it)) null else a.getInt(it) }
    private fun opts(o: JSONObject?): YOpts = YOpts.from(o ?: JSONObject())

    @Test fun defaultsMatch() {
        val d = rules.getJSONObject("defaults"); val o = YOpts()
        assertEquals(d.getInt("handSize"), o.handSize); assertEquals(d.getInt("yanivAt"), o.yanivAt); assertEquals(d.getInt("penalty"), o.penalty)
        assertEquals(d.getBoolean("lowestZero"), o.lowestZero); assertEquals(d.getInt("limit"), o.limit); assertEquals(d.getString("landings"), o.landings)
        assertEquals(d.getBoolean("slapdown"), o.slapdown); assertEquals(d.getBoolean("jokerInSets"), o.jokerInSets); assertEquals(d.getBoolean("openCard"), o.openCard)
    }

    @Test fun classify() {
        val a = rules.getJSONArray("classify")
        for (i in 0 until a.length()) {
            val c = a.getJSONObject(i); val r = Yaniv.classify(strs(c.getJSONArray("cards")), opts(c.optJSONObject("opts")))
            if (c.isNull("kind")) assertNull("classify ${c.getJSONArray("cards")}", r)
            else { assertEquals("classify ${c.getJSONArray("cards")}", c.getString("kind"), r?.kind); assertEquals(strs(c.getJSONArray("order")), r?.cards) }
        }
    }

    @Test fun takeable() {
        val a = rules.getJSONArray("takeable")
        for (i in 0 until a.length()) {
            val c = a.getJSONObject(i)
            assertEquals(strs(c.getJSONArray("take")), Yaniv.takeable(Throw(c.getString("kind"), strs(c.getJSONArray("cards")).toMutableList(), -1)))
        }
    }

    @Test fun landing() {
        val a = rules.getJSONArray("landing")
        for (i in 0 until a.length()) {
            val c = a.getJSONObject(i)
            assertEquals(c.toString(), c.getInt("to"), Yaniv.landing(c.getInt("total"), c.getInt("gain"), opts(c.optJSONObject("opts"))))
        }
    }

    private fun arr(m: Map<Int, Int>, n: Int): List<Int?> = List(n) { m[it] }

    private fun checkScore(r: Reveal, e: JSONObject, n: Int, name: String) {
        assertEquals(name, e.getBoolean("assaf"), r.assaf)
        assertEquals(name, ints(e.getJSONArray("catchers")), r.catchers)
        assertEquals(name, ints(e.getJSONArray("gains")), arr(r.gains, n))
        assertEquals(name, ints(e.getJSONArray("after")), arr(r.after, n))
        assertEquals(name, e.getJSONArray("landings").length(), r.landings.size)
        assertEquals(name, ints(e.getJSONArray("out")), r.out)
        assertEquals(name, e.getInt("roundWinner"), r.roundWinner)
        assertEquals(name, if (e.isNull("nextStarter")) null else e.getInt("nextStarter"), r.nextStarter)
        assertEquals(name, if (e.isNull("winner")) null else e.getInt("winner"), r.winner)
        if (e.has("lowest")) assertEquals(name, ints(e.getJSONArray("lowest")), r.lowest)
    }

    @Test fun score() {
        val a = rules.getJSONArray("score")
        for (i in 0 until a.length()) {
            val c = a.getJSONObject(i); val name = c.getString("name"); val totals = ints(c.getJSONArray("totals")); val n = totals.size
            val outs = c.optJSONArray("out")?.let { ints(it) } ?: emptyList()
            val hands = c.getJSONArray("hands")
            val g = YGame(n, opts(c.optJSONObject("opts")))
            for (p in 0 until n) { g.players[p].total = totals[p]!!; g.players[p].hand = strs(hands.optJSONArray(p)).toMutableList(); g.players[p].out = p in outs }
            g.phase = Phase.THROW; g.turn = c.getInt("caller")
            val r = (Yaniv.apply(g, Action.Call).first() as Ev.Round).r
            checkScore(r, c.getJSONObject("expect"), n, name)
            // the scoreboard's door: the hand totals alone
            val g2 = YGame(n, opts(c.optJSONObject("opts"))); val sums = HashMap<Int, Int>()
            for (p in 0 until n) { g2.players[p].total = totals[p]!!; g2.players[p].out = p in outs; if (p !in outs) sums[p] = Yaniv.sum(strs(hands.optJSONArray(p))) }
            checkScore(Yaniv.scoreFromSums(g2, c.getInt("caller"), sums), c.getJSONObject("expect"), n, "$name (sums)")
        }
    }

    private fun act(code: String): Action = when {
        code == "Y" -> Action.Call
        code == "D" -> Action.Take("deck")
        code == "S" -> Action.Slap
        code == "N" -> Action.NoSlap
        code.startsWith("T:") -> Action.Throw(code.substring(2).split(","))
        code.startsWith("P:") -> Action.Take(code.substring(2))
        else -> error("bad move $code")
    }

    private fun restOfDeck(top: List<String>): List<String> = top + Yaniv.fullDeck().filter { it !in top }

    @Test fun scriptedGame() {
        val s = rules.getJSONObject("script"); val g = YGame(s.getInt("players"), opts(s.optJSONObject("opts")))
        g.starter = s.getInt("starter"); Yaniv.deal(g, restOfDeck(strs(s.getJSONArray("deckTop"))))
        val steps = s.getJSONArray("steps")
        for (i in 0 until steps.length()) {
            val st = steps.getJSONObject(i); assertEquals("step $i turn", st.getInt("p"), g.turn)
            val before = g.snapshot()
            val res = runCatching { Yaniv.apply(g, act(st.getString("a"))) }
            if (st.optBoolean("error", false)) { assertTrue("step $i should be refused: ${st.optString("why")}", res.isFailure); assertEquals("step $i changed the game", before, g.snapshot()); continue }
            if (res.isFailure) fail("step $i: ${res.exceptionOrNull()}")
            val e = st.optJSONObject("expect") ?: continue
            if (e.has("phase")) assertEquals("step $i phase", e.getString("phase"), g.phase.name.lowercase())
            if (e.has("slapCard")) assertEquals(e.getString("slapCard"), g.slapCard)
            if (e.has("prev")) assertEquals("step $i table", strs(e.getJSONArray("prev")), g.prev!!.cards)
            if (e.has("buried")) assertEquals("step $i buried", strs(e.getJSONArray("buried")), g.buried)
            if (e.has("hand0")) assertEquals("step $i hand0", strs(e.getJSONArray("hand0")), g.players[0].hand)
            if (e.has("hand1")) assertEquals("step $i hand1", strs(e.getJSONArray("hand1")), g.players[1].hand)
            if (e.has("reveal")) {
                val rv = e.getJSONObject("reveal"); val r = (res.getOrThrow().first() as Ev.Round).r
                assertEquals(rv.getBoolean("assaf"), r.assaf); assertEquals(ints(rv.getJSONArray("gains")), arr(r.gains, 2))
                assertEquals(ints(rv.getJSONArray("after")), arr(r.after, 2)); assertEquals(rv.getInt("roundWinner"), r.roundWinner)
            }
        }
    }

    @Test fun recordedGamesReplay() {
        val gs = games.getJSONArray("games"); assertTrue(gs.length() >= 6)
        for (gi in 0 until gs.length()) {
            val rec = gs.getJSONObject(gi); val n = rec.getInt("players"); val g = YGame(n, opts(rec.optJSONObject("opts")))
            g.starter = rec.getInt("firstStarter")
            val rounds = rec.getJSONArray("rounds")
            for (ri in 0 until rounds.length()) {
                val R = rounds.getJSONObject(ri); val tag = "game $gi round $ri"
                assertEquals(tag, R.getInt("starter"), g.starter)
                Yaniv.deal(g, strs(R.getJSONArray("deck")))
                val resh = R.getJSONArray("reshuffles"); var rk = 0; var last: Reveal? = null
                val moves = R.getJSONArray("moves")
                for (mi in 0 until moves.length()) {
                    val m = moves.getString(mi); assertEquals("$tag move $mi seat", m[0] - '0', g.turn)
                    val evs = try { Yaniv.apply(g, act(m.substring(1))) { _ -> strs(resh.getJSONArray(rk++)) } }
                        catch (x: Exception) { throw AssertionError("$tag move $mi $m deck=${g.deck.size} buried=${g.buried.size} phase=${g.phase}: $x") }
                    evs.forEach { if (it is Ev.Round) last = it.r }
                }
                assertEquals(tag, resh.length(), rk)
                val res = R.getJSONObject("result"); val r = last!!
                assertEquals(tag, res.getInt("caller"), r.caller); assertEquals(tag, res.getBoolean("assaf"), r.assaf)
                assertEquals(tag, ints(res.getJSONArray("gains")), arr(r.gains, n)); assertEquals(tag, ints(res.getJSONArray("after")), arr(r.after, n))
                assertEquals(tag, ints(res.getJSONArray("out")), r.out); assertEquals(tag, ints(res.getJSONArray("catchers")), r.catchers)
                assertEquals(tag, res.getJSONArray("landings").length(), r.landings.size)
                assertEquals(tag, if (res.isNull("nextStarter")) null else res.getInt("nextStarter"), r.nextStarter)
            }
            assertEquals("game $gi winner", rec.getInt("winner"), g.winner)
        }
    }
}
