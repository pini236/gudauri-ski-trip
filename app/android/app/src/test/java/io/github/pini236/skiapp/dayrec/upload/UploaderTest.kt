package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Disclosure
import io.github.pini236.skiapp.server.Offline
import io.github.pini236.skiapp.server.ServerError
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException

class UploaderTest {
    @get:Rule val folder = TemporaryFolder()

    private val store by lazy { DayStore(folder.root) }
    private val server = FakeServer()
    private val phone = FakePhone()
    private fun run() = Uploader(store, server, phone).run()

    private class FakeServer : Uploader.Api {
        val calls = ArrayList<String>()
        var putError: Exception? = null
        var on: Boolean? = true
        /** The next put gets no answer. */
        var breakPut = false
        var onPut: (() -> Unit)? = null
        val ids = ArrayList<String>()
        val sent = ArrayList<JSONObject>()
        val days = ArrayList<String>()
        val disclosures = ArrayList<Int>()
        var asked = 0

        override fun enabled(): Boolean { asked++; return on ?: throw Offline(IOException("no answer")) }
        override fun put(recId: String, day: String, summary: JSONObject, disclosure: Int) {
            calls += "put"; ids += recId; disclosures += disclosure
            onPut?.invoke()
            if (breakPut) { breakPut = false; throw Offline(IOException("cut")) }
            putError?.let { throw it }
            days += day; sent += summary
        }
        override fun delete(recId: String) { calls += "delete $recId" }
        override fun deleteAll() { calls += "delete all" }
    }

    private inner class FakePhone : Uploader.Env {
        var accepted: Disclosure.Accepted? = Disclosure.Accepted(1, 0L)
        override fun accepted() = accepted
        var recording = false
        var session = true
        /** Whether an anonymous identity may still be made. */
        var mayMake = true
        var made = 0
        override var deleteAllPending = false
        var since = 0L
        var online = true
        var now = 1_800_000_000_000L
        val events = ArrayList<Map<String, Any>>()
        override var offDay = 0L
        override fun recording() = recording
        override fun hasSession() = session
        override fun identity(): Boolean {
            if (session) return true
            if (!mayMake) return false
            made++; mayMake = false; session = true
            return true
        }
        override fun since() = since
        override fun online() = online
        override fun now() = now
        override fun event(props: Map<String, Any>) { events += props }
        fun results() = events.map { it["result"] }
    }

    private val result = """{"v":1,"mode":"day","points":2,"start":1000,"end":2000,"baro":false,"coverage":1.0,
        "gaps":[],"falls":[],"segments":[{"type":"walk","t0":1000,"t1":2000,"dist_m":1.0}],"stats":{}}"""

    /** A day as the recorder leaves it: closed (unless [cut]) and analysed (unless [analysed] is false). */
    private fun day(startedAt: Long = 1000L, cut: Boolean = false, analysed: Boolean = !cut): File {
        val f = store.newFile(startedAt)
        val log = DayLog.create(f, "Asia/Tbilisi", "gudauri", "test", startedAt)
        log.add(DayLog.Point(startedAt + 1000, 42.47, 44.48))
        if (cut) log.release() else log.stop(startedAt + 2000, "user")
        if (analysed) DayStore.resultOf(f).writeText(result)
        f.setLastModified(phone.now - 3_600_000)
        return f
    }

    @Test fun aFinishedDayGoesOnceAndTheFilesStayAsTheyWere() {
        val f = day()
        val before = f.readText()
        run(); run()
        assertEquals(listOf("put"), server.calls)
        assertEquals(before, f.readText())
        assertTrue(UploadMark.read(UploadMark.of(f))!!.sent)
        assertEquals(listOf("ok"), phone.results())
        assertEquals("ok", server.sent.single().getJSONObject("health").getString("analysis"))
        assertEquals("user", server.sent.single().getJSONObject("health").getString("end"))
        assertEquals("1970-01-01", server.days.single())
        assertEquals(1, store.days().size)
    }

    /** The recording card was not accepted: no request, no identity, no mark and no event; the day waits, whatever the state of the phone. */
    @Test fun withoutTheAcceptanceNothingLeavesAndNothingFails() {
        val f = day()
        phone.accepted = null; phone.session = false
        run(); phone.online = false; run()
        assertEquals(0, server.asked)
        assertTrue(server.calls.isEmpty())
        assertEquals(0, phone.made)
        assertTrue(phone.events.isEmpty())
        assertFalse(UploadMark.of(f).exists())
        assertTrue(f.exists())
    }

    /** Accepted later: only the recordings that started from then on go, with the accepted version; the earlier one stays for good. */
    @Test fun onlyRecordingsThatStartedAfterTheAcceptanceAreSent() {
        val before = day(startedAt = 4_999L); val at = day(startedAt = 5_000L); val after = day(startedAt = 90_000L)
        phone.accepted = Disclosure.Accepted(1, 5_000L); phone.session = false
        run(); phone.now += 86_400_000L; run()
        assertEquals(listOf("put", "put"), server.calls)
        assertEquals(listOf(1, 1), server.disclosures)
        assertEquals(1, phone.made)
        assertFalse(UploadMark.of(before).exists())
        assertTrue(before.exists())
        assertTrue(UploadMark.read(UploadMark.of(at))!!.sent && UploadMark.read(UploadMark.of(after))!!.sent)
    }

    @Test fun recordedOfflineAndInAirplaneMode() {
        day()
        phone.online = false
        run(); run()
        assertTrue(server.calls.isEmpty())
        assertEquals(listOf("no_conn"), phone.results()) // once a day
        phone.online = true
        run()
        assertEquals(listOf("put"), server.calls)
    }

    @Test fun aSendThatFailsIsSentAgainWithTheSameId() {
        val f = day()
        server.breakPut = true
        run()
        assertEquals("network", phone.events.last()["reason"])
        assertTrue(f.exists())
        run() // inside the back-off: nothing
        assertEquals(1, server.ids.size)
        phone.now += 61_000
        run()
        assertEquals("ok", phone.results().last())
        assertEquals(2, server.ids.size)
        assertEquals(1, server.ids.distinct().size)
        assertEquals(2, phone.events.last()["attempts"])
    }

    @Test fun aSecondRecordingStartsWhileTheFirstWaits() {
        day(1000L)
        phone.recording = true
        day(5000L, cut = true) // the one being written
        run()
        assertTrue(server.calls.isEmpty())
        phone.recording = false
        run()
        assertEquals(listOf("put"), server.calls) // only the finished one
    }

    @Test fun aRecordingThatStartsDuringASendStopsThePass() {
        day(1000L); day(2000L)
        server.onPut = { phone.recording = true }
        run()
        assertEquals(listOf("put"), server.calls)
    }

    @Test fun aCutRecordingGoesOnceFinished() {
        val f = day(cut = true)
        run()
        assertTrue(server.calls.isEmpty())
        DayLog.reopen(f).stop(9000L, "crash_recovery") // what finishCut does
        DayStore.resultOf(f).writeText(result)
        run()
        assertEquals("crash_recovery", server.sent.single().getJSONObject("health").getString("end"))
    }

    @Test fun aDayWithoutAResultIsReportedAndSentAgainWhenThereIsOne() {
        val f = day(analysed = false)
        run(); run()
        assertEquals("failed", server.sent.single().getJSONObject("health").getString("analysis"))
        DayStore.resultOf(f).writeText(result)
        run(); run()
        assertEquals(2, server.sent.size)
        assertEquals("ok", server.sent.last().getJSONObject("health").getString("analysis"))
        assertEquals(1, server.ids.distinct().size) // one row
    }

    @Test fun aDayJustClosedWaitsForItsResult() {
        day(analysed = false).setLastModified(phone.now - 1000)
        run()
        assertTrue(server.calls.isEmpty())
    }

    @Test fun aDeletedDayIsDeletedOnTheServer() {
        val f = day()
        run()
        val id = UploadMark.read(UploadMark.of(f))!!.recId
        store.delete(f)
        server.calls.clear()
        run(); run()
        assertEquals(listOf("delete $id"), server.calls)
        assertFalse(UploadMark.of(f).exists())
    }

    @Test fun daysFromBeforeThisVersionAreNeverSent() {
        day(1000L)
        phone.since = 2000L
        run()
        assertTrue(server.calls.isEmpty())
    }

    @Test fun anIdentityIsMadeOnlyWhenAFinishedDayWaits() {
        phone.session = false
        run()
        day(cut = true)
        run()
        assertEquals(0, phone.made)
        day(5000L)
        run(); run()
        assertEquals(1, phone.made)
        assertEquals(listOf("put"), server.calls)
    }

    @Test fun whereNoIdentityMayBeMadeNothingIsSent() {
        day()
        phone.session = false
        phone.mayMake = false
        run()
        assertTrue(server.calls.isEmpty())
        assertEquals("not_signed_in", phone.events.single()["reason"])
    }

    @Test fun deleteAllGoesToTheServerBeforeAnythingElse() {
        val f = day()
        run()
        store.delete(f)
        day(5000L)
        phone.deleteAllPending = true
        server.calls.clear()
        run()
        assertEquals(listOf("delete all", "put"), server.calls)
        assertFalse(phone.deleteAllPending)
        assertFalse(UploadMark.of(f).exists())
    }

    @Test fun eventsCarryNoRecordingIdAndNoSize() {
        day()
        run()
        assertEquals(setOf("result", "attempts", "ms"), phone.events.single().keys)
    }

    @Test fun theSwitchOffIsReportedOnceADayAndSendsNothing() {
        day(1000L); day(2000L)
        server.putError = ServerError("off", 409)
        run(); run()
        assertEquals(listOf("put"), server.calls) // asked again only the next day
        assertEquals(listOf("off"), phone.results())
        phone.now += 86_400_000
        run()
        assertEquals(2, server.calls.size)
    }

    @Test fun noIdentityIsMadeUnlessTheSwitchSaysYes() {
        day()
        phone.session = false
        server.on = false
        run()
        phone.now += 86_400_000
        server.on = null
        run()
        assertEquals(0, phone.made)
        assertTrue(server.calls.isEmpty())
        phone.now += 86_400_000
        server.on = true
        run()
        assertEquals(1, phone.made)
        assertEquals(listOf("put"), server.calls)
    }

    @Test fun aRefusedShapeIsNeverTriedAgain() {
        day()
        server.putError = ServerError("bad_shape", 400)
        run(); phone.now += 86_400_000; run()
        assertEquals(1, server.calls.size)
        assertEquals("bad_shape", phone.events.single()["reason"])
    }

    @Test fun passesFromSideThreadsSendOnce() {
        day()
        val threads = (1..4).map { Thread { run() } }
        threads.forEach { it.start() }; threads.forEach { it.join() }
        assertEquals(1, server.calls.count { it == "put" })
    }
}
