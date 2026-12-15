package io.github.pini236.skiapp.whatsnew

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class WnTourTest {
    private fun site(name: String): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "site/data/$name").exists()) d = d.parentFile
        return File(d!!, "site/data/$name").readText()
    }

    private val data = WhatsNew.parse(site("whats-new.json"), site("new-routes.json"))!!

    @Test fun sixStopsKobiLast() {
        assertEquals(listOf("carpet", "tbars", "tatra-3", "night", "snow", "kobi-3"), WnTourRules.stops(data))
        // the only turn to the Kobi face is the last stop (C-1 cannot happen in the played tour)
        assertTrue(WnTourRules.stops(data).dropLast(1).none { data.item(it)!!.side == "kobi" })
    }

    @Test fun noAutoplayWithReducedMotionOrAScreenReader() {
        assertTrue(WnTourRules.autoplay(false, false))
        assertFalse(WnTourRules.autoplay(true, false)); assertFalse(WnTourRules.autoplay(false, true))
    }

    @Test fun storyBar() {
        assertEquals(WnTourRules.Seg.COMING, WnTourRules.seg(0, 0, false))
        assertEquals(WnTourRules.Seg.SEEN, WnTourRules.seg(1, 3, false))
        assertEquals(WnTourRules.Seg.CURRENT, WnTourRules.seg(2, 3, false))
        assertEquals(WnTourRules.Seg.COMING, WnTourRules.seg(3, 3, false))
        assertEquals(WnTourRules.Seg.SEEN, WnTourRules.seg(5, 0, true))
    }

    @Test fun countUp() {
        assertEquals("0.0", WnTourRules.count("3.0", 0f))
        assertEquals("1.5", WnTourRules.count("3.0", .5f))
        assertEquals("3.0", WnTourRules.count("3.0", 1f))
        assertEquals("3.7", WnTourRules.count("7.5", .5f))
        assertEquals("100", WnTourRules.count("200", .5f))
        assertEquals("590", WnTourRules.count("600", .99f))
        assertEquals("26/27", WnTourRules.count("26/27", .2f))
    }

    /** Pini, 14.12.2026: the stops moved too fast; a stop is now the 1.2 s line, the 0.22 s star and a 5 s hold (about 6.5 s, the tour about 45 s) */
    @Test fun stopPace() {
        assertEquals(1200, WnTourRules.LINE_MS)
        assertEquals(5000, WnTourRules.HOLD_MS)
        val stopMs = WnTourRules.LINE_MS + WnTourRules.STAR_MS + WnTourRules.HOLD_MS
        assertTrue(stopMs in 6000..7000)
    }

    @Test fun coverShowsOnlyTheFrontLines() {
        val stops = WnTourRules.ORDER
        // the cover (stop 0): only Tatra 3, the T-bars and the carpet; Kobi 3, night and snow hidden (canvas "Cover (stop 0)")
        assertEquals(listOf("night", "snow", "kobi-3"), stops.filter { WnTourRules.hidden(stops, it, 0, false) })
        // at stop 5 (snow) Kobi 3 is still unseen; at stop 6 it is the current stop
        assertTrue(WnTourRules.hidden(stops, "kobi-3", 5, false))
        assertFalse(WnTourRules.hidden(stops, "kobi-3", 6, false))
        assertFalse(WnTourRules.hidden(stops, "snow", 5, false))
        // the end, no tour (Reduce Motion) and items outside the tour hide nothing
        assertFalse(WnTourRules.hidden(stops, "kobi-3", 0, true))
        assertFalse(WnTourRules.hidden(emptyList(), "kobi-3", 0, false))
        assertFalse(WnTourRules.hidden(stops, "other", 0, false))
    }
}
