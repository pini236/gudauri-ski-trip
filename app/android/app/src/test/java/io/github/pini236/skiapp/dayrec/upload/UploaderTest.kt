package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.server.Offline
import io.github.pini236.skiapp.server.ServerError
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
        var beginError: Exception? = null
        var on: Boolean? = true
        /** The PUT of this key fails once. */
        var breakPut: String? = null
        var onPut: (() -> Unit)? = null
        val ids = ArrayList<String>()

        override fun enabled(): Boolean = on ?: throw Offline(IOException("no answer"))
        override fun begin(recId: String, startedAt: Long, kb: Int): Map<String, String> {
            calls += "begin"; ids += recId
            beginError?.let { throw it }
            return mapOf("samples" to "https://x/samples", "analysis" to "https://x/analysis", "moments" to "https://x/moments")
        }
        override fun put(url: String, file: File, contentType: String): Int {
            val key = url.substringAfterLast('/')
            calls += "put $key"
            onPut?.invoke()
            if (breakPut == key) { breakPut = null; throw Offline(IOException("cut")) }
            return 200
        }
        override fun done(recId: String) { calls += "done" }
        override fun delete(recId: String) { calls += "delete $recId" }
        override fun deleteAll() { calls += "delete all" }
    }

    private inner class FakePhone : Uploader.Env {
        var recording = false
        var session = true
        /** Whether an anonymous identity may still be made. */
        var mayMake = true
        var made = 0
        override var deleteAllPending = false
        var since = 0L
        var network = UploadRules.Network.WIFI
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
        override fun network() = network
        override fun now() = now
        override fun tmpDir() = File(folder.root, "tmp")
        override fun event(props: Map<String, Any>) { events += props }
        fun results() = events.map { it["result"] }
    }

    /** A day as the recorder leaves it: closed (unless [cut]) and analysed (unless [analysed] is false). */
    private fun day(startedAt: Long = 1000L, cut: Boolean = false, analysed: Boolean = !cut): File {
        val f = store.newFile(startedAt)
        val log = DayLog.create(f, "Asia/Tbilisi", "gudauri", "test", startedAt)
        log.add(DayLog.Point(startedAt + 1000, 42.47, 44.48))
        if (cut) log.release() else log.stop(startedAt + 2000, "user")
        if (analysed) DayStore.resultOf(f).writeText("{}")
        return f
    }

    @Test fun aFinishedDayGoesOnceAndTheFilesStayAsTheyWere() {
        val f = day()
        DayStore.momentsOf(f).writeText("[]")
        val before = f.readText()
        run(); run()
        assertEquals(listOf("begin", "put samples", "put analysis", "put moments", "done"), server.calls)
        assertEquals(before, f.readText())
        assertTrue(UploadMark.read(UploadMark.of(f))!!.sent)
        assertEquals(listOf("ok"), phone.results())
        assertEquals(1, store.days().size)
        assertTrue(phone.tmpDir().list().isNullOrEmpty())
    }

    @Test fun recordedOfflineAndInAirplaneMode() {
        day()
        phone.network = UploadRules.Network.NONE
        run(); run()
        assertTrue(server.calls.isEmpty())
        assertEquals(listOf("no_conn"), phone.results()) // once a day
        phone.network = UploadRules.Network.MOBILE
        run()
        assertEquals("done", server.calls.last())
    }

    @Test fun anUploadThatFailsHalfWayIsSentAgainWithTheSameId() {
        val f = day()
        server.breakPut = "analysis"
        run()
        assertFalse(server.calls.contains("done"))
        assertEquals("network", phone.events.last()["reason"])
        assertTrue(f.exists())
        run() // inside the back-off: nothing
        assertEquals(1, server.ids.size)
        phone.now += 61_000
        run()
        assertEquals("done", server.calls.last())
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
        assertEquals(1, server.calls.count { it == "begin" }) // only the finished one
    }

    @Test fun aRecordingThatStartsDuringAnUploadStopsIt() {
        day(1000L); day(2000L)
        server.onPut = { phone.recording = true }
        run()
        assertEquals(listOf("begin", "put samples"), server.calls)
    }

    @Test fun aCutRecordingGoesOnceFinished() {
        val f = day(cut = true)
        run()
        assertTrue(server.calls.isEmpty())
        DayLog.reopen(f).stop(9000L, "crash_recovery") // what finishCut does
        DayStore.resultOf(f).writeText("{}")
        run()
        assertEquals("done", server.calls.last())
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
        assertEquals("done", server.calls.last())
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
        assertEquals("delete all", server.calls.first())
        assertFalse(phone.deleteAllPending)
        assertFalse(UploadMark.of(f).exists())
        assertEquals(1, server.calls.count { it == "begin" })
    }

    @Test fun eventsCarryNoRecordingId() {
        day()
        run()
        assertEquals(setOf("result", "attempts", "kb", "ms"), phone.events.single().keys)
    }

    @Test fun theSwitchOffIsReportedOnceADayAndSendsNoFile() {
        day(1000L); day(2000L)
        server.beginError = ServerError("off", 409)
        run(); run()
        assertEquals(listOf("begin"), server.calls) // asked again only the next day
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
        assertEquals("done", server.calls.last())
    }

    @Test fun tooBigIsNeverTriedAgain() {
        day()
        server.beginError = ServerError("too_big", 400)
        run(); phone.now += 86_400_000; run()
        assertEquals(1, server.calls.size)
        assertEquals(listOf("too_big"), phone.results())
    }

    @Test fun passesFromSideThreadsSendOnce() {
        day()
        val threads = (1..4).map { Thread { run() } }
        threads.forEach { it.start() }; threads.forEach { it.join() }
        assertEquals(1, server.calls.count { it == "begin" })
    }
}
