package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Cases: tools/fixtures/story-rules.json (the iPhone suite reads the same file). */
class StoryRulesTest {
    private val fix = RuleFixture.load("story-rules")
    private val tol = fix.getDouble("tol")
    private fun JSONObject.f(k: String) = getDouble(k).toFloat()
    private fun JSONObject.fOrNull(k: String): Float? = if (isNull(k)) null else f(k)
    private fun cases(k: String) = fix.getJSONArray(k).objs()

    @Test fun constants() {
        assertEquals(fix.getJSONArray("hidden").strings().toSet(), StoryRules.HIDDEN)
        assertEquals(fix.getLong("moment_ms"), StoryRules.MOMENT_MS)
        assertEquals(fix.getInt("glide_ms"), StoryRules.GLIDE_MS)
    }

    @Test fun fillHasNoHoles() {
        val keys = fix.getJSONArray("keys").strings()
        for (c in cases("fill")) {
            val wordless = c.getJSONArray("wordless").ints().toSet()
            val (cards, more) = StoryRules.fill(c.optJSONArray("keys")?.strings() ?: keys, c.getJSONArray("story").ints()) { it !in wordless }
            assertEquals("$c", c.getJSONArray("cards").ints(), cards); assertEquals("$c", c.getJSONArray("more").ints(), more)
        }
    }

    @Test fun tapHalvesFollowTheLayoutDirection() {
        for (c in cases("tap_back")) assertEquals("$c", c.getBoolean("expect"), StoryRules.tapBack(c.f("x"), c.f("width"), c.getBoolean("rtl")))
    }

    @Test fun nextAndPrev() {
        for (c in cases("next")) assertEquals("$c", c.intOrNull("expect"), StoryRules.next(c.getInt("i"), c.getInt("count")))
        for (c in cases("prev")) assertEquals("$c", c.getInt("expect"), StoryRules.prev(c.getInt("i")))
    }

    @Test fun segments() {
        for (c in cases("segment_fill")) assertEquals("$c", c.getDouble("expect"), StoryRules.segmentFill(c.getInt("seg"), c.getInt("cur"), c.f("frac")).toDouble(), tol)
    }

    @Test fun buttonStates() {
        for (c in cases("button")) assertEquals("$c", c.getString("expect"), StoryRules.button(c.getString("kind"), c.str("pressed"), c.getBoolean("saved"), c.str("fail")).name.lowercase())
        for (c in cases("button_fill")) assertEquals("$c", c.getDouble("expect"), StoryRules.fill(c.getBoolean("video"), c.fOrNull("progress")).toDouble(), tol)
    }

    @Test fun easeRunsFromZeroToOneAndNeverBackwards() {
        for (c in cases("ease")) assertEquals("$c", c.getDouble("expect"), StoryRules.ease(c.f("f")).toDouble(), tol)
        var last = 0f
        for (i in 1..10) { val v = StoryRules.ease(i / 10f); assertTrue(v >= last); last = v }
        for (c in cases("lerp")) assertEquals("$c", c.getDouble("expect"), StoryRules.lerp(c.f("a"), c.f("b"), c.f("f")).toDouble(), tol)
    }

    @Test fun pinShowsDegreesOrSpeedOnly() {
        for (c in cases("pin")) assertEquals("$c", c.str("expect"), StoryRules.pin(c.getString("key"), c.intOrNull("deg"), c.intOrNull("kmh")))
    }

    @Test fun soloOnlyForOneCard() { for (c in cases("solo")) assertEquals("$c", c.getBoolean("expect"), StoryRules.solo(c.getInt("cards"))) }

    @Test fun clockReads() {
        for (c in cases("clock")) assertEquals("$c", c.getString("expect"), StoryRules.clock(c.getLong("ms")))
        for (c in cases("clock_pair")) assertEquals("$c", c.getString("expect"), StoryRules.clockPair(c.getLong("pos"), c.getLong("total")))
        for (c in cases("video_frac")) assertEquals("$c", c.getDouble("expect"), StoryRules.videoFrac(c.getLong("pos"), c.getLong("total")).toDouble(), tol)
    }

    @Test fun secondButtonQueuesAfterTheRunningOne() {
        for (c in cases("press")) assertEquals("$c", c.getString("expect"), StoryRules.press(c.getString("kind"), c.str("pressed"), c.str("queued")).name.lowercase())
    }

    @Test fun cardToggleAndReplay() {
        for (c in cases("toggle")) assertEquals("$c", c.getString("expect"), StoryRules.toggle(StoryRules.Film.valueOf(c.getString("state").uppercase())).name.lowercase())
    }
}

class ShareCardSizeTest {
    @Test fun sizesFollowTheSharedCases() {
        for (c in RuleFixture.load("story-rules").getJSONArray("card_size").objs()) {
            val (w, h) = StoryRules.cardSize(c.getDouble("max_w").toFloat(), c.getDouble("max_h").toFloat(), c.getBoolean("video"))
            val e = c.getJSONArray("expect")
            assertEquals("$c", e.getDouble(0), w.toDouble(), .01); assertEquals("$c", e.getDouble(1), h.toDouble(), .01)
        }
    }
}
