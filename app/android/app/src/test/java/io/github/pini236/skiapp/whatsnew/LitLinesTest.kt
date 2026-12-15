package io.github.pini236.skiapp.whatsnew

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The night item's lit lines (new-routes.json `litLines[]`, architect 15.12.2026, conditions 1 to 6): parsed apart from the
 * routes, used only for the glow, the lamps and the night stop's framing, never as a drawn line, star, tap, new-lens entry
 * or run; when they do not resolve the item falls back to its refs exactly as before. Over the real site files, with the
 * lit line added or removed here, so the cases hold before and after the data change lands.
 */
class LitLinesTest {
    private fun site(name: String): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "site/data/$name").exists()) d = d.parentFile
        return File(d!!, "site/data/$name").readText()
    }

    private val g = JSONArray(listOf(listOf(42.481689, 44.498077), listOf(42.4793, 44.496338), listOf(42.471394, 44.49246)).map { JSONArray(it) })
    private fun lit(id: String = "new-goodaura-3") = JSONObject().put("id", id).put("name", "New Goodaura 3").put("approximate", true)
        .put("confidence", "medium").put("g", g)

    /** new-routes.json with [lines] as its `litLines[]` (none: the key removed, the shape every old reader knows) */
    private fun routes(vararg lines: JSONObject): String {
        val o = JSONObject(site("new-routes.json"))
        o.remove("litLines")
        if (lines.isNotEmpty()) o.put("litLines", JSONArray(lines.toList()))
        return o.toString()
    }

    /** whats-new.json with the night item naming [ids] in its own field and its [place] (null: both removed) */
    private fun whatsNew(ids: List<String>?, place: String? = "New Goodaura 3"): String {
        val o = JSONObject(site("whats-new.json"))
        val a = o.getJSONArray("items")
        for (i in 0 until a.length()) {
            val it = a.getJSONObject(i)
            if (it.getString("kind") != "night") continue
            it.remove("litLines"); it.remove("place")
            it.put("refs", JSONArray(listOf("New Goodaura"))) // the fallback stays (condition 2)
            if (ids != null) it.put("litLines", JSONArray(ids))
            if (place != null && ids != null) it.put("place", place)
        }
        return o.toString()
    }

    private val pistes = setOf("New Goodaura", "Soliko 1", "Kikilo 1", "Kikilo 2", "Pirveli")
    private val on = WhatsNew.parse(whatsNew(listOf("new-goodaura-3")), routes(lit()))!!
    private val off = WhatsNew.parse(whatsNew(null), routes())!!
    private fun night(d: WhatsNew.Data) = d.items.single { it.kind == WhatsNew.Kind.NIGHT }

    @Test fun litLinesParseApartFromRoutes() {
        val ls = WhatsNew.parseLitLines(routes(lit()))
        assertEquals(listOf("new-goodaura-3"), ls.keys.toList())
        assertEquals(3, ls.getValue("new-goodaura-3").g.size)
        assertEquals("New Goodaura 3", ls.getValue("new-goodaura-3").name)
        // the routes read exactly as without it (an old reader reads only routes[])
        assertEquals(WhatsNew.parseRoutes(routes())!!.keys, WhatsNew.parseRoutes(routes(lit()))!!.keys)
    }

    @Test fun oldShapeHasNoLitLines() {
        assertTrue(WhatsNew.parseLitLines(routes()).isEmpty())
        assertTrue(WhatsNew.parseLitLines(site("whats-new.json")).isEmpty())
        assertTrue(WhatsNew.parseLitLines("not json").isEmpty())
        assertTrue(WhatsNew.parseLitLines(routes(lit()).replaceFirst("\"schema\":1", "\"schema\":2")).isEmpty())
    }

    @Test fun resolvedLitLineReplacesTheLitPiste() {
        val n = night(on)
        assertEquals(listOf("new-goodaura-3"), on.lit(n)!!.map { it.id })
        assertTrue(on.fxRefs(n).isEmpty())
        assertTrue(on.nightRefs().isEmpty())
        assertEquals("New Goodaura 3", on.placeName(n))
        assertEquals(listOf("New Goodaura"), n.refs) // kept for the fallback
    }

    @Test fun nightLensShowsTheNightCardWhenLit() =
        assertEquals(listOf(WnRules.key("night")), WnRules.lensKeys(on, WnLens.NIGHT, pistes))

    @Test fun fallbackToRefsWithoutLitLines() {
        val n = night(off)
        assertNull(off.lit(n))
        assertEquals(listOf("New Goodaura"), off.fxRefs(n))
        assertEquals("New Goodaura", off.placeName(n))
        assertEquals(listOf("New Goodaura"), WnRules.lensKeys(off, WnLens.NIGHT, pistes))
    }

    @Test fun fallbackWhenAnIdDoesNotResolve() {
        val d = WhatsNew.parse(whatsNew(listOf("new-goodaura-3", "nowhere")), routes(lit()))!!
        assertNull(d.lit(night(d)))
        assertEquals(listOf("New Goodaura"), d.fxRefs(night(d)))
        assertEquals("New Goodaura", d.placeName(night(d)))
    }

    @Test fun fallbackWhenTheFileHasNoLitLines() {
        val d = WhatsNew.parse(whatsNew(listOf("new-goodaura-3")), routes())!!
        assertNull(d.lit(night(d)))
        assertEquals(listOf("New Goodaura"), d.nightRefs())
    }

    @Test fun anUnmarkedOrLinelessLitLineIsSkipped() {
        assertTrue(WhatsNew.parseLitLines(routes(lit().put("approximate", false))).isEmpty())
        assertTrue(WhatsNew.parseLitLines(routes(lit().put("g", JSONArray(listOf(JSONArray(listOf(42.0, 44.0))))))).isEmpty())
        assertTrue(WhatsNew.parseLitLines(routes(lit().put("g", "x")))).isEmpty())
    }

    @Test fun placeFallsBackToTheLineName() {
        val d = WhatsNew.parse(whatsNew(listOf("new-goodaura-3"), place = null), routes(lit()))!!
        assertEquals("New Goodaura 3", d.placeName(night(d)))
    }

    /** condition 4 and 6: a lit line is never a route, so nothing that draws, marks, taps, frames or ranks routes sees it */
    @Test fun aLitLineIsNeverARoute() {
        assertNull(on.route("new-goodaura-3"))
        assertFalse(on.drawableRoutes().any { it.id == "new-goodaura-3" })
        assertFalse(on.nightRoutes().any { it.id == "new-goodaura-3" })
        assertFalse(on.snowRoutes().any { it.id == "new-goodaura-3" })
        assertNull(on.itemForRoute("new-goodaura-3"))
        assertTrue(WnRules.drawnRoutes(on, night(on)).isEmpty())
        assertTrue(WnRules.tags(on, night(on)).isEmpty())
        assertFalse(WnRules.lensKeys(on, WnLens.NEW, pistes).any { it.contains("new-goodaura-3") })
        assertFalse(WnRules.lensKeys(on, WnLens.SNOW, pistes).any { it.contains("new-goodaura-3") || it == WnRules.key("night") })
        assertEquals(on.announcedCount, off.announcedCount)
        assertEquals(off.drawableRoutes().map { it.id }, on.drawableRoutes().map { it.id })
        assertEquals(WnRules.lensKeys(off, WnLens.NEW, pistes), WnRules.lensKeys(on, WnLens.NEW, pistes))
        // the night item never claims a route (old readers count routes)
        assertTrue(night(on).routes.isEmpty())
    }

    @Test fun litUsesAreOnlyLight() {
        assertTrue(WhatsNew.litAllows("light"))
        for (u in listOf("draw", "frame", "tap", "mark", "mta_length", "new_lens", "run_facts", "share_line", "before_you_go", "dayrec", "film", "profile", "length", "drop", "navigation"))
            assertFalse(u, WhatsNew.litAllows(u))
        // a route's gate does not gain light (the route cases are unchanged)
        assertFalse(WhatsNew.allows("light"))
    }

    /** the shared lit cases (tools/fixtures/approx-routes-use.json `litCases`): the iPhone runs the same list */
    @Test fun litUsesFollowTheSharedFixture() {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "tools/fixtures/approx-routes-use.json").exists()) d = d.parentFile
        val o = JSONObject(File(d!!, "tools/fixtures/approx-routes-use.json").readText())
        val cases = o.optJSONArray("litCases") ?: return // before the data change lands
        assertTrue(cases.length() >= 5)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            assertEquals(c.getString("use"), c.getBoolean("allowed"), WhatsNew.litAllows(c.getString("use")))
        }
    }

    @Test fun anEntryWhoseUsesLackLightIsSkipped() {
        assertTrue(WhatsNew.parseLitLines(routes(lit().put("use", JSONArray(listOf("draw"))))).isEmpty())
        assertEquals(1, WhatsNew.parseLitLines(routes(lit().put("use", JSONArray(listOf("light"))))).size)
    }

    @Test fun theRealDataResolvesWhenItNamesLitLines() {
        // after the data change: the night item's lit lines resolve against the real new-routes.json
        val d = WhatsNew.parse(site("whats-new.json"), site("new-routes.json"))!!
        val n = night(d)
        if (n.litLines.isEmpty()) return // the data change has not landed on this branch yet
        assertNotNull(d.lit(n))
        assertEquals(listOf(WnRules.key("night")), WnRules.lensKeys(d, WnLens.NIGHT, pistes))
        assertTrue(d.lit(n)!!.all { d.route(it.id) == null })
        assertEquals(n.place, d.placeName(n))
    }
}
