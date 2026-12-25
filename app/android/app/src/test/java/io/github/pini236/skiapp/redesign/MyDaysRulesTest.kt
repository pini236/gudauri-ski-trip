package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** P.24: the framing of a day's window, the strip, the bars and the wedge. Cases: tools/fixtures/my-days.json (the iPhone suite reads the same file). */
class MyDaysRulesTest {
    /** DayStore.deleteAll takes the file being recorded too, so its line is not there while recording (DECISIONS 25, A19). */
    @Test fun deleteEverythingIsNotOfferedWhileRecording() {
        assertEquals(listOf(false, false, true), listOf(null, 0, 3).map { MyDaysRules.deletesAll(it, recording = false) })
        assertEquals(listOf(false, false, false), listOf(null, 0, 3).map { MyDaysRules.deletesAll(it, recording = true) })
        // the line and its touch are both held by it in the list
        val code = java.io.File("src/main/java/io/github/pini236/skiapp/redesign/DayList.kt").readText()
        val line = code.indexOf("if (MyDaysRules.deletesAll(shown, recording)) item {"); val touch = code.indexOf("if (DayRec.recording) sure = null else if (all) { DayRec.store(ctx).deleteAll()")
        assertTrue(line in 1 until touch)
    }

    private val fix = RuleFixture.load("my-days")
    private val tol = fix.getDouble("tol").toFloat()
    private fun near(msg: String, want: Double, got: Float) = assertEquals(msg, want, got.toDouble(), tol * maxOf(1.0, Math.abs(want)))
    private fun nums(a: JSONArray) = (0 until a.length()).map { a.getDouble(it) }

    @Test fun framing() {
        assertEquals(fix.getDouble("big_text_from").toFloat(), BigText.FROM, 0f)
        for (c in fix.getJSONArray("frame").objs()) {
            val a = c.getJSONArray("pts")
            val pts = FloatArray(a.length()) { if (a.isNull(it)) Float.NaN else a.getDouble(it).toFloat() }
            val f = MyDaysRules.frame(if (pts.isEmpty()) emptyList() else listOf(pts), c.getDouble("w").toFloat(), c.getDouble("h").toFloat(), c.getDouble("vw").toFloat(), c.getDouble("vh").toFloat())
            val e = c.getJSONObject("expect"); val n = c.getString("name")
            near("$n k", e.getDouble("k"), f.k); near("$n ox", e.getDouble("ox"), f.ox); near("$n oy", e.getDouble("oy"), f.oy)
        }
    }

    @Test fun stripJoinsTheDescentsInTimeOrder() {
        for (c in fix.getJSONArray("strip").objs()) {
            val lines = c.getJSONArray("lines").objs().map { DayPaint.Line(FloatArray(it.getJSONArray("band").length() * 2), it.getJSONArray("band").ints().toIntArray(), it.getJSONArray("t").longs().toLongArray()) }
            assertArrayEquals("$c", c.getJSONArray("expect").ints().toIntArray(), MyDaysRules.strip(lines))
        }
    }

    @Test fun cellsKeepTheFastestBand() {
        for (c in fix.getJSONArray("cells").objs()) {
            val got = MyDaysRules.cells(c.getJSONArray("bands").ints().toIntArray(), c.getInt("n"))
            assertArrayEquals("$c", c.getJSONArray("expect").ints().toIntArray(), got)
            if (c.has("expect_len")) assertEquals(c.getInt("expect_len"), got.size)
        }
    }

    @Test fun barsAreRelativeToTheBiggestDay() {
        for (c in fix.getJSONArray("bars").objs()) {
            val got = MyDaysRules.bars(nums(c.getJSONArray("drops"))); val e = nums(c.getJSONArray("expect"))
            assertEquals("$c", e.size, got.size)
            e.indices.forEach { near("$c", e[it], got[it]) }
            assertEquals(got, MyDaysRules.descentBars(nums(c.getJSONArray("drops"))))
        }
    }

    @Test fun wedgeFollowsTheAngle() {
        for (c in fix.getJSONArray("wedge").objs()) {
            val w = MyDaysRules.wedge(c.getDouble("deg"), c.getDouble("width").toFloat()); val e = nums(c.getJSONArray("expect"))
            near("$c x", e[0], w[0]); near("$c y", e[1], w[1])
        }
    }

    @Test fun recordBeatsCutInTheTag() {
        for (c in fix.getJSONArray("tag").objs())
            assertEquals("$c", c.getString("expect"), MyDaysRules.tag(c.getBoolean("record"), c.getBoolean("cut")).name.lowercase())
    }

    @Test fun tripSums() {
        val s = fix.getJSONObject("sum"); val days = s.getJSONArray("days")
        val r = MyDaysRules.sum((0 until days.length()).map { val d = days.getJSONArray(it); Triple(d.getInt(0), d.getDouble(1), d.getDouble(2)) })
        val e = s.getJSONObject("expect")
        assertEquals(e.getInt("days"), r.days); assertEquals(e.getInt("descents"), r.descents)
        assertEquals(e.getDouble("drop_m"), r.dropM, 1e-6); assertEquals(e.getDouble("km"), r.km, 1e-6)
    }

    @Test fun sameTolerance() {
        for (c in fix.getJSONArray("same").objs()) assertEquals("$c", c.getBoolean("expect"), MyDaysRules.same(c.getDouble("a"), c.getDouble("b")))
    }

    @Test fun totalsRowsAndShrink() {
        for (c in fix.getJSONArray("stats_per_row").objs()) assertEquals("$c", c.getInt("expect"), MyDaysRules.statsPerRow(c.getDouble("font_scale").toFloat()))
        for (c in fix.getJSONArray("shrink").objs()) near("$c", c.getDouble("expect"), MyDaysRules.shrink(c.getDouble("sp").toFloat()))
    }
}
