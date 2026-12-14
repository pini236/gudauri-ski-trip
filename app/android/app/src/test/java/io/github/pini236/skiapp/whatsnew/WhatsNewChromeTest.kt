package io.github.pini236.skiapp.whatsnew

import io.github.pini236.skiapp.skipass.Prices
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate

/** The chrome's pure rules over the real site files: the count, the discovery rule, the day price. */
class WhatsNewChromeTest {
    private fun site(name: String): String {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, "site/data/$name").exists()) d = d.parentFile
        return File(d!!, "site/data/$name").readText()
    }

    private val data = WhatsNew.parse(site("whats-new.json"), site("new-routes.json"))!!
    private val prices = Prices.parse(site("prices.json"))!!

    @Test fun countIsTheAnnouncedOnly() {
        assertEquals(6, WhatsNewChromeRules.count(data))
        assertEquals(0, WhatsNewChromeRules.count(null))
    }

    @Test fun discoveryOncePerRev() {
        val rev = data.rev
        assertTrue(WhatsNewChromeRules.showDiscovery(0, rev, 6, mountainBare = true, firstRunDone = true))
        assertFalse("already shown for this rev", WhatsNewChromeRules.showDiscovery(rev, rev, 6, true, true))
        assertTrue("a newer rev shows again", WhatsNewChromeRules.showDiscovery(rev, rev + 1, 6, true, true))
    }

    @Test fun discoveryNeverOverASheetOrTheFirstRun() {
        assertFalse(WhatsNewChromeRules.showDiscovery(0, 1, 6, mountainBare = false, firstRunDone = true))
        assertFalse(WhatsNewChromeRules.showDiscovery(0, 1, 6, mountainBare = true, firstRunDone = false))
    }

    @Test fun discoveryNeedsSomethingAnnounced() {
        assertFalse(WhatsNewChromeRules.showDiscovery(0, 1, 0, true, true))
        assertFalse("no rev in the file", WhatsNewChromeRules.showDiscovery(0, 0, 6, true, true))
    }

    @Test fun dayPriceIsD1AdultFromThePriceFile() {
        val d1 = prices.passes.first { it.id == "d1" }.adult
        assertEquals(d1, WhatsNewChromeRules.dayPrice(prices, LocalDate.of(2026, 12, 20)))
    }

    @Test fun noDayPriceWhenThePriceListIsPastOrMissing() {
        assertNull(WhatsNewChromeRules.dayPrice(prices, prices.until.plusDays(1)))
        assertNull(WhatsNewChromeRules.dayPrice(null, LocalDate.of(2026, 12, 20)))
    }

    @Test fun beforeYouGoItem() {
        val b = WhatsNewChromeRules.before(data)
        assertNotNull(b)
        assertNotNull(b!!.opening)
    }

    @Test fun theTileLineCountsRunsLiftsNightAndSnow() {
        val m = WhatsNewChromeRules.summary(data)
        assertEquals(2, m.runs); assertEquals(3, m.lifts); assertTrue(m.night); assertTrue(m.snow)
    }
}
