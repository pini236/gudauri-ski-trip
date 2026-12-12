package io.github.pini236.skiapp.game.explain

import io.github.pini236.skiapp.game.explain.ExplainTilt.Event
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ExplainTiltTest {
    @Test fun readyOnlyAfterLevelForNineHundredMs() {
        val t = ExplainTilt()
        assertNull(t.update(0f, 0)); assertNull(t.update(0.1f, 899)); assertEquals(Event.READY, t.update(0.1f, 900))
    }
    @Test fun aTiltBeforeReadyRestartsTheWait() {
        val t = ExplainTilt()
        t.update(0f, 0); t.update(0.6f, 500)
        assertNull(t.update(0f, 1000)); assertNull(t.update(0f, 1899)); assertEquals(Event.READY, t.update(0f, 1900))
    }
    @Test fun downIsCorrectUpIsSkipAndNeedsToComeBackLevel() {
        val t = ExplainTilt().also { it.update(0f, 0); it.update(0f, 1000) }
        assertEquals(Event.CORRECT, t.update(-0.6f, 2000))
        assertNull(t.update(-0.9f, 2600)) // still down: not armed
        assertNull(t.update(0.3f, 2700)); assertNull(t.update(0.6f, 2800)) // 0.3 is not level enough to arm
        assertNull(t.update(0f, 2900))
        assertEquals(Event.SKIP, t.update(0.6f, 3000))
    }
    @Test fun twoResultsAreAtLeast420MsApart() {
        val t = ExplainTilt().also { it.update(0f, 0); it.update(0f, 1000) }
        assertEquals(Event.CORRECT, t.update(-0.6f, 2000)); t.update(0f, 2100)
        assertNull(t.update(0.6f, 2300)); assertEquals(Event.SKIP, t.update(0.6f, 2420))
    }
}
