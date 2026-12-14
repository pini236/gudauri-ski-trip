package io.github.pini236.skiapp.services

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class ServicesTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val s = Services.parse(File(dir, "services.json").readText())!!

    @Test fun readsTheSiteFile() {
        assertTrue(s.items.size >= 50)
        // only the two cameras with a YouTube live stream are shown; goodaura and vitamin (no url) are hidden
        assertEquals(listOf("soliko", "kudebi"), s.cams.map { it.id })
        assertTrue(s.cams.all { it.lift != null || it.placeId != null })
        assertTrue(s.cams.all { it.videoId != null })
        assertTrue(s.cams.all { Regex("https://www\\.youtube\\.com/watch\\?v=[A-Za-z0-9_-]{11}").matches(it.url!!) && it.source == "Vitamin Cafe" })
        assertTrue(s.camsUrl.startsWith("https://mta.ski/"))
        assertTrue(s.attribution.contains("OpenStreetMap"))
        assertTrue(s.items.any { it.help })
    }

    @Test fun higherSchemaOrBrokenIsNotUsed() {
        assertNull(Services.parse("""{"schema":2,"items":[]}"""))
        assertNull(Services.parse("{"))
        assertNull(Services.parse(null))
    }

    @Test fun unknownKindIsLeftOut() {
        val p = Services.parse("""{"schema":1,"items":[{"id":"a","kind":"wc","ll":[42.47,44.49]},{"id":"b","kind":"spa","ll":[42.47,44.49]}]}""")!!
        assertEquals(listOf("a"), p.items.map { it.id })
        assertNull(p.items[0].name)
        assertTrue(p.cams.isEmpty())
    }

    @Test fun camUrlIsOptionalAndOnlyHttps() {
        val p = Services.parse("""{"schema":1,"items":[],"cams":[{"id":"a","name":"A","lift":"X","end":"top","url":"https://www.youtube.com/watch?v=vBVWcSjPAZM","source":"Vitamin Cafe"},
            {"id":"b","name":"B","lift":"X","end":"top"},{"id":"c","name":"C","lift":"X","end":"top","url":"http://example.com"}]}""")!!
        // b (no url) and c (http) have no video, so they are not shown
        assertEquals(listOf("a"), p.cams.map { it.id })
        assertEquals("https://www.youtube.com/watch?v=vBVWcSjPAZM", p.cams[0].url)
        assertEquals("Vitamin Cafe", p.cams[0].source)
        assertEquals("https://youtu.be/vBVWcSjPAZM", Services.camUrl("https://youtu.be/vBVWcSjPAZM"))
        assertEquals("https://mta.ski/en/x", Services.camUrl("https://mta.ski/en/x"))
        assertNull(Services.camUrl("https://evil.com/?https://www.youtube.com/"))
        assertNull(Services.camUrl("https://www.youtube.com.evil.com/watch"))
        assertNull(Services.camUrl("https://user@evil.com/"))
        assertNull(Services.camUrl("http://www.youtube.com/watch?v=vBVWcSjPAZM"))
        assertNull(Services.camUrl(null))
    }

    @Test fun chipsAndCounts() {
        val chips = UsefulRules.chips(s.items)
        assertEquals(UsefulChip.ALL, chips[0]); assertEquals(UsefulChip.HELP, chips[1])
        assertEquals(s.items.size, UsefulRules.count(s.items, UsefulChip.ALL))
        assertEquals(s.items.count { it.kind == "parking" || it.kind == "fuel" }, UsefulRules.count(s.items, UsefulChip.PARKING))
        assertTrue(UsefulChip.HELP.has("pharmacy") && UsefulChip.HELP.has("police") && UsefulChip.HELP.has("rescue"))
        assertFalse(UsefulChip.HELP.has("wc"))
    }

    @Test fun listByDistanceAndWithout() {
        val me = s.items.first { it.kind == "wc" }
        val l = UsefulRules.list(s.items, UsefulChip.WC, me.x, me.y)
        assertEquals(me.id, l[0].id)
        for (i in 1 until l.size) assertTrue(UsefulRules.dist(l[i - 1], me.x, me.y) <= UsefulRules.dist(l[i], me.x, me.y))
        val all = UsefulRules.list(s.items, UsefulChip.ALL, null, null)
        assertTrue(all.first().help)
        assertEquals(me.id, UsefulRules.nearest(s.items, "wc", me.x, me.y)?.id)
    }

    @Test fun anotherOfTheKind() {
        val a = s.items.first { it.kind == "atm" }
        val b = UsefulRules.another(s.items, a)
        if (b != null) { assertEquals("atm", b.kind); assertTrue(b.id != a.id) }
        val one = s.items.filter { it.kind == "police" }
        if (one.size == 1) assertNull(UsefulRules.another(s.items, one[0]))
    }

    @Test fun camsSitAtTheirAnchorsAndStationPlacesJoin() {
        val runs = io.github.pini236.skiapp.data.Runs.parse(File(dir, "runs-and-lifts.json").readText())
        val places = io.github.pini236.skiapp.places.Places.parse(File(dir, "places.json").readText())
        val cams = UsefulRules.cams(s.cams, runs.lifts, places)
        assertEquals(4, cams.size)
        val soliko = runs.lifts.first { it.name == "Soliko" }.pts
        val c = cams.first { it.id == "soliko" }
        assertEquals(soliko[0], c.x, 0.01f); assertEquals(soliko[1], c.y, 0.01f)
        val k = cams.first { it.id == "kudebi" }; val kp = runs.lifts.first { it.name == "Kudebi" }.pts
        assertEquals(kp[kp.size - 2], k.x, 0.01f)
        assertEquals("Vitamin Cafe", cams.first { it.id == "vitamin" }.place)
        assertEquals("https://www.youtube.com/watch?v=vBVWcSjPAZM", c.url)
        assertNull(cams.first { it.id == "goodaura" }.url)
        assertTrue(UsefulRules.cams(s.cams, emptyList(), null).isEmpty())
        val all = UsefulRules.withStationPlaces(s.items, places)
        assertTrue(all.any { it.kind == "rescue" })
        assertEquals(all.size, all.map { it.id }.toSet().size)
        assertEquals(s.items.size, UsefulRules.withStationPlaces(s.items, null).size)
    }

    @Test fun distanceText() {
        assertEquals("350" to false, UsefulRules.distText(347f))
        assertEquals("10" to false, UsefulRules.distText(6f))
        assertEquals("1.0" to true, UsefulRules.distText(996f))
        assertEquals("2.3" to true, UsefulRules.distText(2340f))
    }

    @Test fun hoursAndCams() {
        assertTrue(UsefulRules.alwaysOpen("24/7")); assertFalse(UsefulRules.alwaysOpen("Mo-Fr 09:00-18:00")); assertFalse(UsefulRules.alwaysOpen(null))
        assertEquals(0, UsefulRules.camsLive(CamsState.NoReading))
        assertEquals(0, UsefulRules.camsLive(CamsState.NoneLive))
        assertEquals(2, UsefulRules.camsLive(CamsState.SomeLive(setOf("soliko", "kudebi"))))
        assertNotNull(s.cams.firstOrNull { it.id == "vitamin" }?.place)
    }

    @Test fun onlyCamerasWithAVideoAreShown() {
        assertEquals("vBVWcSjPAZM", Services.youtubeId("https://www.youtube.com/watch?v=vBVWcSjPAZM"))
        assertEquals("vBVWcSjPAZM", Services.youtubeId("https://www.youtube.com/watch?feature=share&v=vBVWcSjPAZM&t=3"))
        assertEquals("vBVWcSjPAZM", Services.youtubeId("https://youtube.com/watch?v=vBVWcSjPAZM"))
        assertEquals("vBVWcSjPAZM", Services.youtubeId("https://youtu.be/vBVWcSjPAZM?si=x"))
        assertEquals("vBVWcSjPAZM", Services.youtubeId("https://www.youtube.com/live/vBVWcSjPAZM"))
        assertNull(Services.youtubeId(null))
        assertNull(Services.youtubeId("https://mta.ski/en/resorts/gudauri-kobi#webcams"))
        assertNull(Services.youtubeId("https://www.youtube.com/watch?v=short"))
        assertNull(Services.youtubeId("https://www.youtube.com/watch?v=vBVWcSjPAZM<x>"))
        assertNull(Services.youtubeId("https://www.youtube.com/@Cafe_Vitamin_Gudauri/live"))
        assertNull(Services.youtubeId("http://www.youtube.com/watch?v=vBVWcSjPAZM"))
        val p = Services.parse("""{"schema":1,"items":[],"cams":[{"id":"a","name":"A","lift":"X","end":"top"},
            {"id":"b","name":"B","lift":"X","end":"top","url":"https://mta.ski/en/x"},{"id":"c","name":"C","lift":"X","end":"top","url":"https://youtu.be/bad"}]}""")!!
        assertTrue(p.cams.isEmpty())
    }
}
