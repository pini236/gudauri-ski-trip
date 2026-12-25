package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayEngine
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Disclosure
import io.github.pini236.skiapp.dayrec.ResultJson
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.server.Offline
import io.github.pini236.skiapp.server.ServerError
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/** The checkpoints of a running recording against a fake server, with the final summary that follows them (the real [Uploader]). */
class CheckpointerTest {
    @get:Rule val folder = TemporaryFolder()

    private val store by lazy { DayStore(folder.root) }
    private val book by lazy { CheckpointBook(File(folder.root, "checkpoints")) }
    private val server = FakeServer()
    private val phone = FakePhone()
    private var ready = true
    private val open = ArrayList<DayLog>()

    private fun tick(analyse: (DayLog.Day) -> JSONObject? = { if (ready) result(it) else null }) {
        phone.now += EVERY
        Checkpointer(book, server, phone, analyse).run()
    }
    private fun finals() = Uploader(store, server, Finals(), book).run()

    private class FakeServer : Uploader.Api {
        val calls = ArrayList<String>()
        val ids = ArrayList<String>()
        val sent = ArrayList<JSONObject>()
        var asked = 0
        var on = true
        var error: Exception? = null
        var onPut: (() -> Unit)? = null
        override fun enabled(): Boolean { asked++; return on }
        override fun put(recId: String, day: String, summary: JSONObject, disclosure: Int) {
            val end = summary.getJSONObject("health").getString("end")
            calls += end; ids += recId
            onPut?.invoke()
            error?.let { throw it }
            sent += summary
        }
        override fun delete(recId: String) { calls += "delete $recId" }
        override fun deleteAll() { calls += "delete all" }
        fun last() = sent.last().getJSONObject("health")
    }

    private class FakePhone : Checkpointer.Env {
        var day: File? = null
        var accepted: Disclosure.Accepted? = Disclosure.Accepted(1, 0L)
        override fun accepted() = accepted
        var session = true
        /** Whether an anonymous identity may still be made, how often it was asked for and made, and what the sign-in answers. */
        var mayMake = false
        var asked = 0
        var made = 0
        var signIn: Exception? = null
        var onSignIn: (() -> Unit)? = null
        var online = true
        var since = 0L
        var now = 1_800_000_000_000L
        val events = ArrayList<Map<String, Any>>()
        override fun current() = day
        override fun identity(): Boolean {
            if (session) return true
            if (!mayMake) return false
            asked++; onSignIn?.invoke()
            signIn?.let { throw it }
            made++; mayMake = false; session = true
            return true
        }
        override fun since() = since
        override fun online() = online
        override fun now() = now
        override val everyMs = EVERY
        override var lastTry = 0L
        override var offDay = 0L
        override var rateDay = 0L
        override fun event(props: Map<String, Any>) { events += props }
    }

    /** The same phone, as the final summary's pass sees it. */
    private inner class Finals : Uploader.Env {
        override fun accepted() = phone.accepted
        override fun recording() = phone.day != null
        override fun hasSession() = phone.session
        override fun identity() = phone.session
        override var deleteAllPending = false
        override fun since() = phone.since
        override fun online() = phone.online
        override fun now() = phone.now
        override var offDay = 0L
        override fun event(props: Map<String, Any>) { phone.events += props }
    }

    private fun result(day: DayLog.Day) = JSONObject("""{"v":1,"mode":"day","points":${day.points.size},"start":${day.points.first().t},"end":${day.points.last().t},
        "baro":false,"coverage":1.0,"gaps":[],"falls":[],"segments":[{"type":"walk","t0":${day.points.first().t},"t1":${day.points.last().t},"dist_m":1.0}],"stats":{}}""")

    private fun start(startedAt: Long = 1000L): DayLog {
        val f = store.newFile(startedAt)
        phone.day = f
        return DayLog.create(f, "Asia/Tbilisi", "gudauri", "test", startedAt).also { open += it }
    }
    private fun DayLog.ski(n: Int = 5) = repeat(n) { add(DayLog.Point(2000L + points * 1000L, 42.47, 44.48)) }
    /** What the recorder does at the end: the closing line, then the result beside the log. */
    private fun DayLog.end(reason: String = "user") {
        stop(9_000_000L, reason)
        DayStore.resultOf(file).writeText(result(DayLog.read(file)).toString())
        file.setLastModified(phone.now)
        phone.day = null
    }

    /** The recording card not accepted, or accepted after this recording began: no checkpoint, no identity, no question and no failure. */
    @Test fun aRecordingFromBeforeTheAcceptanceSendsNoCheckpoint() {
        phone.session = false; phone.mayMake = true
        val log = start(5_000L); log.ski()
        for (a in listOf(null, Disclosure.Accepted(1, 5_001L))) { phone.accepted = a; tick() }
        log.end(); finals()
        assertEquals(0, server.asked)
        assertTrue(server.calls.isEmpty())
        assertEquals(0, phone.made)
        assertTrue(phone.events.isEmpty())
        assertTrue(book.isEmpty())
        phone.accepted = Disclosure.Accepted(1, 9_000L)
        val next = start(9_000L); next.ski(); tick()
        assertEquals(listOf("running"), server.calls)
        assertEquals(1, phone.made)
    }

    @Test fun aRunningDayIsSentAndTheFinalSummaryReplacesIt() {
        val log = start(); log.ski()
        tick()
        assertEquals("running", server.last().getString("end"))
        assertEquals("ok", server.last().getString("analysis"))
        assertTrue(server.sent.last().getJSONArray("seq").getJSONObject(0).getBoolean("cut"))
        log.ski(); tick()
        log.end(); finals(); finals()
        assertEquals(listOf("running", "running", "user"), server.calls)
        assertEquals("one row", 1, server.ids.distinct().size)
        assertTrue("the mark has the id now", book.isEmpty())
        // the first checkpoint of a recording and its final summary, never an id or a count of tries for the checkpoint
        assertEquals(listOf(setOf("result", "phase", "ms"), setOf("result", "attempts", "ms")), phone.events.map { it.keys })
    }

    @Test fun anUnchangedSummaryIsNotSent() {
        start().ski()
        tick(); tick()
        assertEquals(1, server.calls.size)
        open[0].ski(1); tick()
        assertEquals(2, server.calls.size)
    }

    @Test fun neverTwoWithinTheQuarterOfAnHour() {
        val log = start(); log.ski()
        tick()
        log.ski()
        phone.now += EVERY - 1
        Checkpointer(book, server, phone) { result(it) }.run()
        assertEquals(1, server.calls.size)
        phone.now += 1
        Checkpointer(book, server, phone) { result(it) }.run()
        assertEquals(2, server.calls.size)
    }

    @Test fun beforeAnyReadingAndBeforeTheAnalysisIsReady() {
        val log = start()
        tick()
        assertEquals("no_points", server.last().getString("analysis"))
        log.ski(); ready = false
        tick()
        assertEquals("a poorer summary never replaces a good one", 1, server.calls.size)
        ready = true; tick()
        assertEquals("ok", server.last().getString("analysis"))
    }

    @Test fun aHalfWrittenLastLineIsDropped() {
        val log = start(); log.ski(3)
        val text = log.file.readText()
        val copy = File(folder.root, "day-1.jsonl")
        copy.writeText(text + """{"t":9000,"la":42.4""")
        assertEquals(3, Checkpointer.snapshot(copy).points.size)
        // even one that would parse: its end is not written yet
        copy.writeText(text + """{"t":9000,"la":42.4,"lo":44.4}""")
        val day = Checkpointer.snapshot(copy)
        assertEquals(3, day.points.size)
        assertEquals(0, day.dropped)
        assertEquals("Asia/Tbilisi", day.tz)
        copy.writeText(text)
        assertEquals(DayLog.read(copy).points.map { it.t }, Checkpointer.snapshot(copy).points.map { it.t })
    }

    @Test fun aFailedCheckpointWaitsForTheNextTickAndIsReportedOnce() {
        val log = start(); log.ski()
        server.error = Offline(IOException("no answer"))
        tick(); tick()
        assertEquals(2, server.calls.size)
        server.error = ServerError("boom", 500)
        tick()
        assertEquals(listOf("network", "server"), phone.events.map { it["reason"] })
        assertTrue(phone.events.all { it["phase"] == "running" && "attempts" !in it })
        assertFalse(UploadMark.of(log.file).exists())
        server.error = null
        log.end(); finals()
        assertEquals("the final summary starts with a clean count", 1, phone.events.last()["attempts"])
        assertEquals("ok", phone.events.last()["result"])
        assertEquals(1, server.ids.distinct().size)
    }

    @Test fun badShapeStopsThisRecordingsCheckpointsAndTheFinalStillGoes() {
        val log = start(); log.ski()
        server.error = ServerError("bad_shape", 400)
        tick(); log.ski(); tick()
        assertEquals(listOf("running"), server.calls)
        server.error = null
        log.end(); finals()
        assertEquals(listOf("running", "user"), server.calls)
        assertTrue(UploadMark.read(UploadMark.of(log.file))!!.sent)
        start(5000L).ski(); tick()
        assertEquals("only of that recording", "running", server.calls.last())
        assertEquals(3, server.calls.size)
    }

    @Test fun rateLimitedStopsUntilTomorrowAndTheFinalStillGoes() {
        val log = start(); log.ski()
        server.error = ServerError("rate_limited", 400)
        tick(); log.ski(); tick()
        assertEquals(listOf("running"), server.calls)
        assertEquals("rate", phone.events.single()["reason"])
        server.error = null
        log.end(); finals()
        assertEquals(listOf("running", "user"), server.calls)
        val next = start(5000L); next.ski(); tick()
        assertEquals(2, server.calls.size)
        phone.now += DAY; tick()
        assertEquals(3, server.calls.size)
    }

    @Test fun theSwitchOffIsAskedOnceADayAndSaysNothing() {
        val log = start(); log.ski()
        server.on = false
        tick(); tick()
        assertEquals(1, server.asked)
        phone.now += DAY
        server.on = true; server.error = ServerError("off", 409)
        tick(); tick()
        assertEquals(1, server.calls.size)
        assertTrue(phone.events.isEmpty())
        assertTrue(book.read(log.file)!!.taken == null)
        // the final summary asks for itself
        server.error = null
        log.end(); finals()
        assertEquals("user", server.calls.last())
    }

    @Test fun nothingOfflineOrFromBeforeThisVersion() {
        start().ski()
        phone.online = false; tick(); phone.online = true
        phone.since = 5000L; tick()
        assertEquals(0, server.asked)
        assertTrue(phone.events.isEmpty())
    }

    // --- the first recording of someone with no identity (architect, follow-up 13) ---

    @Test fun theFirstDueCheckpointMakesTheIdentityOnce() {
        phone.session = false; phone.mayMake = true
        val log = start(); log.ski()
        ready = false; tick()
        assertEquals("nothing to send yet, so no identity", 0, phone.asked)
        ready = true; tick(); log.ski(); tick()
        assertEquals(1, phone.made)
        assertEquals(1, phone.asked)
        log.end(); finals()
        assertEquals(listOf("running", "running", "user"), server.calls)
        assertEquals(1, phone.made)
    }

    @Test fun noIdentityWhileTheSwitchIsOffOfflineOrForAShortRecording() {
        phone.session = false; phone.mayMake = true
        val log = start(); log.ski()
        server.on = false; tick(); server.on = true; phone.now += DAY
        phone.online = false; tick(); phone.online = true
        log.end(); tick()
        assertEquals(0, phone.asked)
    }

    @Test fun aSignInThatFailsSkipsThisCheckpointOnly() {
        phone.session = false; phone.mayMake = true
        val log = start(); log.ski()
        phone.signIn = ServerError("rate_limited", 429); tick()
        assertEquals("one try, no loop", 1, phone.asked)
        phone.signIn = Offline(IOException("no answer")); tick()
        assertEquals(2, phone.asked)
        assertTrue(server.calls.isEmpty())
        assertEquals(listOf("rate", "network"), phone.events.map { it["reason"] })
        phone.signIn = null; tick() // the limit is the sign-in's, not the day's: the next tick is not held back
        assertEquals(1, phone.made)
        assertEquals(listOf("running"), server.calls)
    }

    @Test fun whereNoIdentityMayBeMadeNothingIsSent() {
        phone.session = false
        start().ski(); tick(); tick()
        assertTrue(server.calls.isEmpty())
        assertEquals("not_signed_in", phone.events.single()["reason"])
    }

    @Test fun aRecordingDeletedDuringTheSignInIsNotSent() {
        phone.session = false; phone.mayMake = true
        val log = start(); log.ski()
        phone.onSignIn = { store.delete(log.file) }
        tick()
        assertTrue(server.calls.isEmpty())
    }

    /** A guard over the sources: only the upload's own files ask for the anonymous identity, never the recorder's. */
    @Test fun theRecorderNeverAsksForAnIdentity() {
        val dayrec = File("src/main/java/io/github/pini236/skiapp/dayrec")
        val word = Regex("currentOrGuest|signInAnonymously|anyIdentity|\\bDayUpload\\b|\\bDayCheckpoint\\b|skiapp\\.server")
        val found = dayrec.walkTopDown().filter { it.extension == "kt" }.filter { word.containsMatchIn(it.readText()) }
            .map { it.relativeTo(dayrec).invariantSeparatorsPath }.filterNot { it.startsWith("upload/") }.toSet()
        assertEquals("only the old days screen's delete reaches the upload", setOf("ui/DaysScreen.kt"), found)
        assertEquals("the one create call", 1, File(dayrec, "upload").listFiles()!!.sumOf { Regex("currentOrGuest\\(\\)").findAll(it.readText()).count() })
    }

    @Test fun nothingAfterTheFinalSummaryOrAfterTheEnd() {
        val log = start(); log.ski()
        tick()
        log.end()
        phone.day = log.file // as if the tick still saw it
        tick()
        phone.day = null
        finals()
        phone.day = log.file
        tick()
        assertEquals(listOf("running", "user"), server.calls)
    }

    @Test fun nothingAfterADeleteAndTheRowIsDeleted() {
        val log = start(); log.ski()
        tick()
        val id = server.ids.single()
        store.delete(log.file) // the recorder may still hold it open
        tick()
        phone.day = null
        finals(); finals()
        assertEquals(listOf("running", "delete $id"), server.calls)
        assertTrue(book.isEmpty())
    }

    @Test fun aDayDeletedWhileTheSummaryIsMadeIsNotSent() {
        val log = start(); log.ski()
        tick { store.delete(log.file); result(it) }
        assertTrue(server.calls.isEmpty())
    }

    @Test fun aRecordingEndedByAKillKeepsItsRow() {
        val log = start(); log.ski()
        tick()
        log.release(); phone.day = null // the app was killed: the day is cut
        finals()
        assertEquals(listOf("running"), server.calls)
        val again = DayLog.reopen(log.file) // gone on with
        phone.day = log.file
        again.resumed(8000L); again.add(DayLog.Point(9000L, 42.47, 44.48))
        tick()
        again.end("crash_recovery"); finals()
        assertEquals(listOf("running", "running", "crash_recovery"), server.calls)
        assertEquals(1, server.ids.distinct().size)
    }

    @Test fun someoneElsesIdIsLeft() {
        val log = start(); log.ski()
        server.error = ServerError("not_yours", 403); tick()
        server.error = null; tick()
        assertNotEquals(server.ids[0], server.ids[1])
        log.end(); finals()
        assertEquals(server.ids[1], server.ids[2])
    }

    // --- the recorder is untouched ----------------------------------------------------------------------------------

    /** Everything in a folder: name, bytes and time of the last write. */
    private fun all(dir: File) = dir.walkTopDown().filter { it.isFile }.associate { it.name to (it.readText() to it.lastModified()) }

    @Test fun theRecordersFolderIsNeverWritten() {
        start().ski()
        store.dir.setLastModified(1_000_000L)
        val before = all(store.dir)
        tick()
        for (e in listOf(Offline(IOException("cut")), ServerError("boom", 500), ServerError("not_yours", 403), ServerError("rate_limited", 400), ServerError("bad_shape", 400))) {
            open[0].let { server.error = e; phone.rateDay = 0L }
            Checkpointer(book, server, phone.also { it.now += EVERY }) { d -> result(d).put("points", server.calls.size) }.run()
        }
        assertEquals(6, server.calls.size)
        assertEquals(before, all(store.dir))
        assertEquals("not even a file that came and went", 1_000_000L, store.dir.lastModified())
    }

    @Test fun theRecordingIsTheSameWithAndWithoutCheckpoints() {
        fun record(at: Long, checkpoints: Boolean): String {
            val log = start(at)
            repeat(200) {
                log.add(DayLog.Point(10_000L + it * 1000L, 42.47 + it * 0.0001, 44.48))
                if (checkpoints && it % 20 == 0) tick()
            }
            log.stop(300_000L, "user"); phone.day = null
            return log.file.readText().replace("\"start\":$at", "").replace("\"t\":$at,", "").replace("\"t\":$at}", "}")
        }
        val without = record(1000L, false)
        assertEquals(without, record(2000L, true))
        assertEquals(10, server.calls.size)
    }

    /**
     * While a checkpoint is in its analysis, and again while its request hangs, the recorder does all it ever does: writes
     * readings, analyses, closes the day and writes its result. Any lock held here that it needs would stop it.
     */
    @Test fun theRecorderNeverWaitsForACheckpoint() {
        val data = File(System.getProperty("site.data")!!)
        val params = Params(JSONObject(File(data.parentFile.parentFile, "tools/fixtures/dayrec-params.json").readText()))
        val analyzer = Analyzer(Net(JSONObject(File(data, "runs-and-lifts.json").readText()), JSONObject(File(data, "terrain.json").readText()), params), params)
        for (hangInAnalysis in listOf(true, false)) {
            val log = start(if (hangInAnalysis) 1000L else 2000L); log.ski(30)
            val engine = DayEngine(analyzer, Checkpointer.snapshot(log.file).header)
            val here = CountDownLatch(1); val go = CountDownLatch(1)
            val held = AtomicReference<String?>(null)
            val hang = {
                for (o in listOf(log, DayAnalysis, analyzer, engine)) if (Thread.holdsLock(o)) held.set(o.javaClass.simpleName)
                here.countDown(); go.await(60, TimeUnit.SECONDS); Unit
            }
            server.onPut = if (hangInAnalysis) null else hang
            val job = Thread { tick { d ->
                if (hangInAnalysis) hang()
                ResultJson.of(analyzer.final(d.header, d.points, d.events, holes = true), d.resort, params.analysis, d.mode)
            } }.also { it.start() }
            assertTrue(here.await(60, TimeUnit.SECONDS))
            val recorder = Thread {
                repeat(30) { log.ski(1); engine.add(DayLog.Point(2000L + it * 1000L, 42.47, 44.48)) }
                engine.live(); engine.final()
                log.stop(9_000_000L, "user")
                DayAnalysis.write(analyzer, params.analysis, log.file)
            }.also { it.start() }
            recorder.join(30_000)
            assertFalse("the recorder waited for the checkpoint", recorder.isAlive)
            assertTrue(DayStore.resultOf(log.file).isFile)
            go.countDown(); job.join(30_000)
            assertFalse(job.isAlive)
            assertNull(held.get())
            assertEquals(60, DayLog.read(log.file).points.size)
        }
    }

    /** WorkManager may run two works at once, and a final pass beside them. */
    @Test fun ticksFromSideThreadsSendOnce() {
        start().ski()
        phone.now += EVERY
        val threads = (1..4).map { Thread { Checkpointer(book, server, phone) { result(it) }.run(); finals() } }
        threads.forEach { it.start() }; threads.forEach { it.join() }
        assertEquals(listOf("running"), server.calls)
    }

    private companion object {
        const val EVERY = DayCheckpoint.EVERY_MS
        const val DAY = 86_400_000L
    }
}
