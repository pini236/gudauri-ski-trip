package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The shelf's second version. The shared values are tools/fixtures/shelf.json, which the iPhone suite reads too. */
class ShelfV2Test {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val f by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/shelf.json").readText()) }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.strs() = (0 until length()).map { getString(it) }
    private fun JSONObject.strOrNull(k: String): String? = if (isNull(k)) null else getString(k)
    private fun JSONObject.boolOrNull(k: String): Boolean? = if (isNull(k)) null else getBoolean(k)
    private fun run(o: JSONObject) = ShelfRun(o.getString("key"), o.getString("key"), o.getString("color"), "run", o.getInt("len"), 200, o.getInt("steep"),
        o.strOrNull("lift"), o.strOrNull("back"), o.strOrNull("backMin"), 2500)
    private val runs by lazy { f.getJSONArray("runs").objs().map { run(it) } }

    @Test fun openFirstThenClosedThenUnknown() {
        val o = f.getJSONObject("byOpen"); val st = o.getJSONObject("open")
        val g = Shelf.byOpen(runs, { 0f }) { k -> st.boolOrNull(k) }
        assertEquals(o.getJSONArray("expectKeys").strs(), g.flatMap { it.keys })
        assertEquals(o.getJSONArray("expectOpen").let { a -> (0 until a.length()).map { if (a.isNull(it)) null else a.getBoolean(it) } }, g.map { it.open })
    }

    @Test fun snowMostFirst() {
        val s = f.getJSONObject("bySnow"); val cm = s.getJSONObject("cm")
        assertEquals(s.getJSONArray("expect").strs(), Shelf.bySnow(runs) { k -> cm.getDouble(k) }.single().keys)
    }

    @Test fun litAndRanks() {
        val l = f.getJSONObject("lit")
        val flat = Shelf.flat(Shelf.longest(runs))
        val lg = l.getJSONObject("longest")
        assertEquals(lg.getJSONArray("expectLit").strs().toSet(), Shelf.lit(ShelfSort.LONG, null, flat))
        assertEquals(lg.getJSONArray("expectRanks").strs(), Shelf.ranks(ShelfSort.LONG, flat))
        val bl = l.getJSONObject("byLift")
        assertTrue(Shelf.ranks(ShelfSort.LIFT, flat).isEmpty())
        val g = ShelfGroup(bl.getJSONArray("group").strs(), lift = "A")
        assertEquals(bl.getJSONArray("expectLit").strs().toSet(), Shelf.lit(ShelfSort.LIFT, g, flat))
        assertTrue(Shelf.lit(ShelfSort.SUN, g, flat).isEmpty())
    }

    @Test fun tickHeightAndHit() {
        for (c in f.getJSONArray("tickHeight").objs())
            assertEquals("$c", c.getDouble("expect").toFloat(), Shelf.tickHeight(c.getDouble("v").toFloat(), c.getDouble("lo").toFloat(), c.getDouble("hi").toFloat()), 0f)
        for (c in f.getJSONArray("tickAt").objs())
            assertEquals("$c", c.getInt("expect"), Shelf.tickAt(c.getDouble("x").toFloat(), c.getDouble("width").toFloat(), c.getInt("n"), c.getBoolean("rtl")))
    }

    private val units = mapOf("min" to AUnit.MIN, "deg" to AUnit.DEG, "km" to AUnit.KM, "m" to AUnit.M, "pct" to AUnit.PCT, "cm" to AUnit.CM,
        "wordOpen" to AUnit.WORD_OPEN, "wordClosed" to AUnit.WORD_CLOSED, "none" to AUnit.NONE)
    private val caps = mapOf("back" to Cap.BACK, "steep" to Cap.STEEP, "rank" to Cap.RANK, "sun" to Cap.SUN, "open" to Cap.OPEN, "closed" to Cap.CLOSED, "snow" to Cap.SNOW, "none" to Cap.NONE)

    @Test fun answersFollowTheTable() {
        for (c in f.getJSONArray("answers").objs()) {
            val e = c.getJSONObject("expect")
            val want = ShelfAnswer(e.getString("num"), units.getValue(e.getString("unit")), caps.getValue(e.getString("cap")), e.getString("a"), e.getString("b"))
            val got = ShelfAnswers.answer(ShelfSort.of(c.getString("sort")), run(c.getJSONObject("run")), c.getInt("rank"), c.getInt("n"),
                if (c.isNull("sunShare")) null else c.getDouble("sunShare").toFloat(), c.boolOrNull("open"), if (c.isNull("snowCm")) null else c.getDouble("snowCm"))
            assertEquals("$c", want, got)
        }
    }

    @Test fun ticksMarkGroupStartsAndTones() {
        val flat = Shelf.flat(Shelf.byLift(runs) { 0f })
        val by = runs.associateBy { it.key }
        val e = f.getJSONObject("ticks")
        val l = e.getJSONObject("lift")
        val t = ShelfAnswers.ticks(ShelfSort.LIFT, flat, by, { null }, { null }, { null })
        assertEquals(l.getInt("expectCount"), t.size); assertEquals(l.getInt("expectGroupStarts"), t.count { it.groupStart })
        assertTrue(t.all { it.h == l.getDouble("expectAllHeight").toFloat() })
        val o = e.getJSONObject("open"); val st = o.getJSONObject("open"); val tones = o.getJSONObject("expectTones")
        val ot = ShelfAnswers.ticks(ShelfSort.OPEN, flat, by, { null }, { k -> st.boolOrNull(k) }, { null })
        val toneOf = mapOf("open" to Tone.OPEN, "unknown" to Tone.UNKNOWN)
        for (k in tones.keys()) assertEquals(toneOf.getValue(tones.getString(k)), ot.first { it.key == k }.tone)
    }

    @Test fun lengthsInKilometresOrUnderAThousandInMetres() {
        for (c in f.getJSONArray("length").objs()) assertEquals("$c", c.getJSONArray("expect").let { it.getString(0) to it.getBoolean(1) }, Shelf.length(c.getInt("m")))
        for (c in f.getJSONArray("sortOf").objs()) assertEquals(ShelfSort.valueOf(c.getString("expect").uppercase()), ShelfSort.of(c.strOrNull("id")))
    }

    @Test fun pictureRaisedKeepsItsBottom() {
        val b = Place(2f, -10f, 0f) // a picture 400 high at k=2 on a 800 high screen: bottom 800
        val p = PeakGeo.raised(Place(2f, -10f, 0f), 400f, 390f, 800f, 120f)
        assertEquals(800f, p.y + 400f * p.k, .01f)
        assertEquals(b, PeakGeo.raised(b, 400f, 390f, 800f, 0f))
    }
}
