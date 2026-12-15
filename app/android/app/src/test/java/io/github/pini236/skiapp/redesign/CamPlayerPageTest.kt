package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** The camera player's packaged page (the player fix of 15.12.2026): the embed, our failure panel, escaping, no bridge. */
class CamPlayerPageTest {
    private val page = playerHtml("vBVWcSjPAZM", "השידור <לא> נפתח \"כאן\"", "פתיחה ביוטיוב & עוד", rtl = true, qa = false)

    @Test fun embedsTheStreamWithTheStateMessages() {
        assertTrue(page.contains("https://www.youtube-nocookie.com/embed/vBVWcSjPAZM?autoplay=1&playsinline=1&rel=0&enablejsapi=1&origin=https%3A%2F%2Fgudauri-ski-trip.vercel.app\""))
        assertTrue(page.contains("dir=\"rtl\""))
        assertEquals(1, Regex("<iframe ").findAll(page).count())
    }

    @Test fun theFailurePanelOpensTheStreamOnYouTube() {
        assertTrue(page.contains("<a href=\"https://www.youtube.com/watch?v=vBVWcSjPAZM\" target=\"_top\">"))
        // error codes and the 8 s timeout both show the panel; playing hides it again
        assertTrue(page.contains("d.event==='onError'"))
        assertTrue(page.contains("setTimeout(check,8000)"))
    }

    @Test fun ourTextIsEscaped() {
        assertTrue(page.contains("השידור &lt;לא&gt; נפתח &quot;כאן&quot;"))
        assertTrue(page.contains("פתיחה ביוטיוב &amp; עוד"))
    }

    @Test fun noLogsOutsideQa() {
        assertTrue(page.contains("qa=false"))
        assertTrue(playerHtml("vBVWcSjPAZM", "a", "b", rtl = false, qa = true).contains("qa=true"))
        assertTrue(playerHtml("vBVWcSjPAZM", "a", "b", rtl = false, qa = false).contains("dir=\"ltr\""))
        assertFalse(page.contains("JavascriptInterface"))
    }
}
