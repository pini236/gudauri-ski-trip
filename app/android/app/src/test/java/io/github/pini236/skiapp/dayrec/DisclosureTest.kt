package io.github.pini236.skiapp.dayrec

import io.github.pini236.skiapp.dayrec.Disclosure.Accepted
import io.github.pini236.skiapp.dayrec.Disclosure.Card
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** When the recording card comes (DD77), and that only its accept buttons accept. Sending: DaySummaryTest, UploaderTest, CheckpointerTest. */
class DisclosureTest {
    private val ok = Accepted(Disclosure.VERSION, 1L)

    @Test fun beforeARecording() {
        assertEquals(Card.START, Disclosure.beforeRecording(null, locationAllowed = false))
        assertEquals("the location permission is not an acceptance", Card.AGAIN, Disclosure.beforeRecording(null, locationAllowed = true))
        assertNull(Disclosure.beforeRecording(ok, locationAllowed = true))
        assertNull(Disclosure.beforeRecording(ok, locationAllowed = false))
        assertEquals("a new version asks again", Card.AGAIN, Disclosure.beforeRecording(Accepted(Disclosure.VERSION - 1, 1L), locationAllowed = true))
    }

    @Test fun whenTheAppOpens() {
        assertTrue("an update, location allowed before", Disclosure.atOpen(null, 0, locationAllowed = true, updated = true))
        assertFalse("a fresh install meets it at the first recording", Disclosure.atOpen(null, 0, locationAllowed = true, updated = false))
        assertFalse(Disclosure.atOpen(null, 0, locationAllowed = false, updated = true))
        assertFalse("once", Disclosure.atOpen(null, Disclosure.VERSION, locationAllowed = true, updated = true))
        assertFalse(Disclosure.atOpen(ok, 0, locationAllowed = true, updated = true))
        assertTrue("a new version", Disclosure.atOpen(Accepted(Disclosure.VERSION - 1, 1L), Disclosure.VERSION - 1, locationAllowed = true, updated = false))
    }

    /** A guard over the sources: the acceptance is written in one place only, the answer of the card (and the emulator's hook). */
    @Test fun onlyTheCardAccepts() {
        val root = File("src/main/java")
        val calls = root.walkTopDown().filter { it.extension == "kt" }.flatMap { f ->
            f.readLines().filter { "DisclosureStore.accept(" in it }.map { f.name + ": " + it.trim() } }.toList()
        assertEquals(listOf("MainActivity.kt: if (accept) DisclosureStore.accept(this)",
            "MainActivity.kt: \"accept\" -> { DisclosureStore.accept(this); Qa.log(\"dayrec card accepted\") }"), calls.sorted().reversed())
    }
}
