package io.github.pini236.skiapp.push

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.atomic.AtomicReference

/** The device token's life (M-16 c) with a pretend server, and the three calls from several threads (qa/system-boundaries.md). */
class PushTokensTest {
    private class Fake : PushTokens.Client {
        val calls = java.util.Collections.synchronizedList(mutableListOf<String>())
        @Volatile var down = false
        override fun register(token: String) { if (down) throw java.io.IOException("offline"); calls += "reg:$token" }
        override fun unregister(token: String) { if (down) throw java.io.IOException("offline"); calls += "unreg:$token" }
    }
    private class Mem : PushTokens.Kept { @Volatile override var sent: String? = null }

    @Test fun registersOnEveryStartWhileItShould() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        assertTrue(t.sync(true, "a")); assertTrue(t.sync(true, "a"))
        assertEquals(listOf("reg:a", "reg:a"), f.calls); assertEquals("a", k.sent)
    }

    @Test fun aNewTokenReplacesTheOldOne() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        t.sync(true, "a"); t.newToken("b", want = false)
        assertEquals(listOf("reg:a", "unreg:a", "reg:b"), f.calls); assertEquals("b", k.sent)
    }

    @Test fun aNewTokenWithNothingOnTheServerAndNoReasonStaysOff() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        t.newToken("b", want = false)
        assertTrue(f.calls.isEmpty()); assertNull(k.sent)
    }

    @Test fun turningItOffTakesTheTokenOff() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        t.sync(true, "a"); t.sync(false, null)
        assertEquals(listOf("reg:a", "unreg:a"), f.calls); assertNull(k.sent)
    }

    @Test fun noFirebaseInTheBuildRegistersNothing() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        assertEquals(false, t.sync(true, null)); assertTrue(f.calls.isEmpty())
    }

    @Test fun signOutTakesTheTokenOffAndForgetsIt() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        t.sync(true, "a"); f.down = true; t.signOut()
        assertNull(k.sent) // off the phone even with no signal; the server drops stale tokens after 60 days
        t.signOut(); assertEquals(listOf("reg:a"), f.calls)
    }

    @Test fun noSignalKeepsWhatWasThere() {
        val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
        t.sync(true, "a"); f.down = true
        assertEquals(false, t.sync(true, "a")); assertEquals("a", k.sent)
        t.sync(false, null); assertEquals("a", k.sent) // still to take off next time
    }

    @Test fun theThreeCallsFromSeveralThreadsLeaveOneKeptTokenThatWasRegisteredLast() {
        repeat(50) {
            val f = Fake(); val k = Mem(); val t = PushTokens(f, k)
            val go = CountDownLatch(1); val err = AtomicReference<Throwable?>()
            val threads = (0 until 6).map { i ->
                Thread {
                    runCatching {
                        go.await()
                        when (i % 3) { 0 -> t.sync(true, "s$i"); 1 -> t.newToken("n$i", want = true); else -> t.signOut() }
                    }.exceptionOrNull()?.let { err.set(it) }
                }.apply { start() }
            }
            go.countDown(); threads.forEach { it.join() }
            assertNull(err.get())
            val kept = k.sent
            if (kept != null) assertEquals("reg:$kept", f.calls.last { c -> c.startsWith("reg:") })
        }
    }
}
