package io.github.pini236.skiapp.whatsnew

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Over the real site files (the iPhone port runs the same cases on the same files). */
class WhatsNewTest {
    private fun site(name: String): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "site/data/$name").exists()) d = d.parentFile
        return File(d!!, "site/data/$name").readText()
    }

    private val data = WhatsNew.parse(site("whats-new.json"), site("new-routes.json"))!!

    @Test fun announcedCountIsSix() = assertEquals(6, data.announcedCount)

    @Test fun everyRouteIsApproximateAndKnown() {
        for (it in data.items) for (r in it.routes) assertNotNull("${it.id} -> $r", data.route(r))
    }

    @Test fun onlyMtaLengths() {
        assertEquals("3.0", WhatsNew.mtaKm(data.route("tatra-3")!!.mtaLenM))
        assertEquals("0.2", WhatsNew.mtaKm(data.route("carpet-covered")!!.mtaLenM))
        assertNull(data.route("kobi-2")); assertNull(data.route("new-goodaura-3"))
    }

    @Test fun snowParkTbarIsATagNotALine() {
        val sp = data.route("tbar-snowpark")!!
        assertFalse(sp.drawable)
        assertNotNull(sp.onLift)
        assertFalse(data.drawableRoutes().any { it.id == "tbar-snowpark" })
    }

    @Test fun nightAndSnowLenses() {
        // Pirveli's lighting is not new; with the lit line resolved no piste is lit (LitLinesTest)
        val night = data.items.single { it.kind == WhatsNew.Kind.NIGHT }
        assertEquals(if (data.lit(night) != null) emptyList() else listOf("New Goodaura"), data.nightRefs())
        assertTrue(data.nightRoutes().isEmpty())
        assertTrue(data.snowRefs().containsAll(listOf("Soliko 1", "Kikilo 2")))
    }

    @Test fun replacedRouteIsNotDrawn() {
        val routes = site("new-routes.json").replace("\"replacedBy\": null", "\"replacedBy\": \"Tatra 1\"")
        val d = WhatsNew.parse(site("whats-new.json"), routes)!!
        assertTrue(d.drawableRoutes().isEmpty())
    }

    @Test fun higherSchemaIsSkipped() {
        assertNull(WhatsNew.parse(site("whats-new.json").replaceFirst("\"schema\": 1", "\"schema\": 2"), null))
        assertNull(WhatsNew.parseRoutes(site("new-routes.json").replaceFirst("\"schema\": 1", "\"schema\": 2")))
    }

    @Test fun unmarkedLineIsRejected() {
        assertNull(WhatsNew.parseRoutes(site("new-routes.json").replaceFirst("\"approximate\": true", "\"approximate\": false")))
    }

    @Test fun approximateUsesFollowTheSharedFixture() {
        val cases = org.json.JSONObject(fixture()).getJSONArray("cases")
        assertTrue(cases.length() >= 10)
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            assertEquals(c.getString("use"), c.getBoolean("allowed"), WhatsNew.allows(c.getString("use")))
        }
    }

    private fun fixture(): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "tools/fixtures/approx-routes-use.json").exists()) d = d.parentFile
        return File(d!!, "tools/fixtures/approx-routes-use.json").readText()
    }

    @Test fun runRoutesAreKeyedByTheirMissingName() {
        assertEquals("Tatra 3", data.route("tatra-3")!!.key)
        assertNull(data.route("carpet-covered")!!.key)
    }

    @Test fun kobiItemsSitOnTheKobiFace() {
        assertEquals("kobi", data.item("kobi-3")!!.side)
        assertEquals("tatra-3", data.itemForRoute("tatra-3")!!.id)
    }
}
