package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * "To go down in a film" (K12): the line, the numbers, the next meeting, the ticks, the speeds and the chain of pieces.
 * The shared values are tools/fixtures/film.json, which the iPhone suite reads too.
 */
class FilmRulesTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val f by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/film.json").readText()) }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.floats() = FloatArray(length()) { getDouble(it).toFloat() }
    private fun path(a: JSONArray) = FloatArray(a.length() * 3) { a.getJSONArray(it / 3).getDouble(it % 3).toFloat() }
    private val line by lazy { FilmLine(path(f.getJSONArray("line"))) }

    @Test fun theLineIsMeasuredAlongTheGround() {
        assertEquals(f.getDouble("length").toFloat(), line.length, .01f)
        for (c in f.getJSONArray("at").objs()) {
            val got = line.at(c.getDouble("d").toFloat()); val want = c.getJSONArray("expect").floats()
            for (j in 0..2) assertEquals("$c", want[j], got[j], .01f)
        }
    }

    @Test fun heightAndSlopeAsTheFlightReadsThem() {
        for (c in f.getJSONArray("altAt").objs()) assertEquals(c.getInt("expect"), line.altAt(c.getDouble("d").toFloat()))
        for (c in f.getJSONArray("slopeAt").objs()) assertEquals(c.getInt("expect"), line.slopeAt(c.getDouble("d").toFloat()))
        for (c in f.getJSONArray("strong").objs()) assertEquals(c.getBoolean("expect"), FilmRules.strong(line, c.getDouble("d").toFloat()))
    }

    @Test fun aClimbIsNoSlope() {
        val up = f.getJSONObject("climb")
        assertEquals(up.getInt("expect"), FilmLine(path(up.getJSONArray("line"))).slopeAt(up.getDouble("d").toFloat()))
    }

    @Test fun theNearestPointOnTheLine() {
        val n = f.getJSONObject("nearest")
        val (at, off) = line.nearest(n.getDouble("x").toFloat(), n.getDouble("y").toFloat())
        assertEquals(n.getDouble("expectAt").toFloat(), at, .01f)
        assertEquals(n.getDouble("expectOff").toFloat(), off, .01f)
    }

    @Test fun aRunMeetsTheLineOnlyWithinSixtyMetres() {
        val j = f.getJSONObject("joins")
        val ends = j.getJSONArray("ends").objs().map { o -> o.getString("name") to o.getJSONArray("pts").let { a -> (0 until a.length()).map { a.getJSONArray(it).floats() } } }
        val want = j.getJSONArray("expect").objs().map { FilmJoin(it.getDouble("at").toFloat(), it.getString("run")) }
        assertEquals(want, FilmRules.joins(line, j.getString("self"), ends))
    }

    @Test fun theNextMeetingIsAheadRoundedToTenMetres() {
        val n = f.getJSONObject("next")
        val j = n.getJSONArray("joins").objs().map { FilmJoin(it.getDouble("at").toFloat(), it.getString("run")) }
        for (c in n.getJSONArray("cases").objs()) {
            val got = FilmRules.next(j, c.getDouble("d").toFloat())
            if (c.isNull("expect")) assertNull("$c", got)
            else assertEquals("$c", c.getJSONArray("expect").let { it.getInt(0) to it.getString(1) }, got)
        }
    }

    @Test fun aTickEachHundredMetresDownNotTooFastAtEight() {
        for (c in f.getJSONArray("tick").objs()) {
            val e = c.getJSONArray("expect")
            assertEquals("$c", e.getInt(0) to e.getBoolean(1), FilmRules.tick(line, c.getDouble("d").toFloat(), c.getInt("lastBand"), c.getLong("sinceMs"), c.getInt("speed")))
        }
    }

    @Test fun theSpeedGoesEightTwoFourAndRound() {
        for (c in f.getJSONArray("speeds").objs()) assertEquals(c.getInt("expect"), FilmRules.nextSpeed(c.getInt("from")))
        assertEquals(f.getDouble("base").toFloat(), FilmRules.BASE)
    }

    @Test fun thePiecesOfARunAreChainedIntoOneLine() {
        for (c in f.getJSONArray("chain").objs()) {
            val pieces = c.getJSONArray("pieces").let { a -> (0 until a.length()).map { path(a.getJSONArray(it)) } }
            val chain = FilmRules.chain(pieces)
            assertNotNull(c.getString("note"), chain)
            assertEquals(c.getString("note"), c.getDouble("expectLength").toFloat(), FilmLine(chain!!).length, c.getDouble("tol").toFloat())
            assertEquals(c.getString("note"), c.getDouble("expectLastHeight").toFloat(), chain[chain.size - 2], .01f)
        }
    }
}
