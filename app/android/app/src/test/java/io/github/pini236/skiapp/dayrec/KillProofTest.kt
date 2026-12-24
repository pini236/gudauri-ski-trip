package io.github.pini236.skiapp.dayrec

import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import org.json.JSONObject
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

/**
 * A recording survives the app being killed at any moment (Pini, 24.12.2026; docs/handoff/2026-12-24-dayrec-kill-proof).
 * What a kill leaves is the day's file up to some byte, so the logs of the reference tool are cut at many bytes and each
 * piece has to be read up to its last whole line, without throwing, and stay in the list of days. The kill of the real
 * process is the emulator's (dayrec_kill in qa/run.sh).
 */
class KillProofTest {
    @get:Rule val folder = TemporaryFolder()
    private val data = File(System.getProperty("site.data") ?: "../../../site/data")
    private val repo = data.parentFile.parentFile
    private val logs = File(repo, "tools/fixtures/dayrec-logs").listFiles { f -> f.name.endsWith(".jsonl") }.orEmpty().sortedBy { it.name }
    private lateinit var store: DayStore
    private lateinit var day: File

    @Before fun setUp() { store = DayStore(folder.root); day = store.newFile(1_799_645_400_000) }

    /** The lines of a whole log, read apart from [DayLog]: where each ends (without its newline) and what it is. */
    private class Whole(val bytes: ByteArray) {
        class Line(val start: Int, val end: Int, val json: JSONObject?)
        val lines = ArrayList<Line>()
        init {
            var from = 0
            for (i in 0..bytes.size) if (i == bytes.size || bytes[i] == '\n'.code.toByte()) {
                if (i > from) lines += Line(from, i, runCatching { JSONObject(String(bytes, from, i - from, Charsets.UTF_8)) }.getOrNull())
                from = i + 1
            }
        }
        val closing = lines.first { it.json?.optString("ev") == "stop" }
    }

    /** The file as a kill after [cut] bytes leaves it, against the lines that are whole in it. */
    private fun check(w: Whole, cut: Int, name: String) {
        day.writeBytes(w.bytes.copyOf(cut))
        val at = "$name cut at $cut of ${w.bytes.size}"
        val whole = w.lines.filter { it.end <= cut }
        val torn = w.lines.any { it.start < cut && it.end > cut }
        val d = try { DayLog.read(day) } catch (e: Throwable) { throw AssertionError("$at: the reader threw", e) }
        assertEquals("$at: the points", whole.mapNotNull { l -> l.json?.takeIf { it.has("la") }?.getLong("t") }.distinct().sorted(), d.points.map { it.t })
        assertEquals("$at: the events", whole.count { it.json?.has("ev") == true }, d.events.size)
        assertEquals("$at: dropped lines", whole.count { it.json == null } + (if (torn) 1 else 0), d.dropped)
        assertEquals("$at: the header", whole.any { it.json?.has("v") == true }, d.header.has("v"))
        assertEquals("$at: cut", w.closing.end > cut, d.cut)
        assertEquals("$at: in the list", listOf(day), store.days())
        // offered at the next opening: every cut up to the closing line (a closing line torn in the middle: see the test below)
        if (cut <= w.closing.start) assertEquals("$at: offered", day, store.unfinished())
        if (cut >= w.closing.end) assertNull("$at: a closed day is not offered", store.unfinished())
        assertEquals("$at: reading changed the file", cut.toLong(), day.length())
    }

    @Test fun theLogsAreThere() = assertTrue("${logs.size} logs", logs.size >= 20)

    @Test fun everyLogCutAnywhereIsReadToItsLastWholeLine() {
        for (f in logs) {
            val w = Whole(f.readBytes())
            val n = w.bytes.size
            val steps = if (n > 1_000_000) 12 else 40
            // spread over the file with a step that falls at a different place in the line each time, and the edges of a few lines
            val cuts = sortedSetOf(0, 1, n - 1, n)
            for (k in 1 until steps) cuts += (n.toLong() * k / steps).toInt() + k * 7 % 130
            for (k in 1..3) w.lines[w.lines.size * k / 4].let { cuts += listOf(it.start, it.start + 1, it.end - 1, it.end, it.end + 1) }
            for (c in cuts) check(w, c.coerceIn(0, n), f.name)
        }
    }

    @Test fun everySingleByteOfTheFirstAndTheLastLines() {
        for (name in listOf("run_single.jsonl", "crash_resume.jsonl")) {
            val b = File(repo, "tools/fixtures/dayrec-logs/$name").readBytes()
            val w = Whole(b)
            for (c in 0..w.lines[6].end + 1) check(w, c, name)
            for (c in w.lines[w.lines.size - 6].start..b.size) check(w, c, name)
        }
    }

    @Test fun everySingleByteOfABlowsWindow() {
        val w = Whole(File(repo, "tools/fixtures/dayrec-logs/falls.jsonl").readBytes())
        val blow = w.lines.first { it.json?.optString("ev") == "impact" }
        for (c in blow.start..blow.end + 1 step 11) check(w, c, "falls.jsonl")
        for (c in blow.end - 30..blow.end + 1) check(w, c, "falls.jsonl")
    }

    /**
     * The one place where the list and the reader differ: a closing line torn in the middle. Every reading is kept and the
     * day is in the list, but [DayStore.isCut] sees the words of the closing line and does not offer the day. The recorder
     * writes that line in one short write, so a kill does not tear it in practice; a phone that loses its power might.
     */
    @Test fun aTornClosingLineLosesNoReading() {
        val w = Whole(File(repo, "tools/fixtures/dayrec-logs/run_single.jsonl").readBytes())
        val points = w.lines.count { it.end < w.closing.start && it.json?.has("la") == true }
        for (c in w.closing.start + 1 until w.closing.end) {
            day.writeBytes(w.bytes.copyOf(c))
            val d = DayLog.read(day)
            assertEquals("cut at $c", points, d.points.size); assertTrue(d.cut); assertEquals(1, d.dropped)
            assertEquals(listOf(day), store.days())
        }
    }

    @Test fun anEmptyFileAndAFileWithOnlyAHeaderStayInTheList() {
        day.writeBytes(ByteArray(0))
        assertTrue(DayLog.read(day).let { it.points.isEmpty() && it.cut && it.dropped == 0 })
        assertEquals(listOf(day), store.days()); assertEquals(day, store.unfinished())
        DayLog.create(day, "Asia/Tbilisi", "gudauri", "test phone", 1_000) { 0L }.release()
        val header = day.readLines().first()
        for (text in listOf(header, header + "\n")) {
            day.writeText(text)
            val d = DayLog.read(day)
            assertEquals("Asia/Tbilisi", d.tz); assertTrue(d.points.isEmpty()); assertTrue(d.cut)
            assertEquals(listOf(day), store.days()); assertEquals(day, store.unfinished())
        }
    }

    /** What the next opening does with a cut day: closes it (`crash_recovery`) or goes on with it. No reading may go. */
    @Test fun closingOrGoingOnWithACutDayKeepsEveryReading() {
        val w = Whole(File(repo, "tools/fixtures/dayrec-logs/run_single.jsonl").readBytes())
        val cuts = listOf(0, 40, w.lines[0].end, w.lines[1].end + 1, w.lines[2].start + 20, w.lines[2].end) +
            (1..12).map { w.closing.start / 13 * it + it * 11 }
        for (c in cuts) {
            day.writeBytes(w.bytes.copyOf(c))
            val before = DayLog.read(day).points.map { it.t }
            DayLog.reopen(day) { 0L }.stop(before.lastOrNull() ?: 5_000, DayRec.REASON_CRASH)
            DayLog.read(day).let { d ->
                assertEquals("closed after a cut at $c", before, d.points.map { it.t })
                assertEquals(DayRec.REASON_CRASH, d.endReason); assertEquals(0, d.dropped)
            }
            assertNull(store.unfinished()); assertEquals(listOf(day), store.days())

            day.writeBytes(w.bytes.copyOf(c))
            val t = (before.lastOrNull() ?: 5_000) + 60_000
            DayLog.reopen(day) { 0L }.apply { resumed(t); add(DayLog.Point(t + 1_000, 42.47, 44.49)); release() }
            DayLog.read(day).let { d ->
                assertEquals("gone on after a cut at $c", before + (t + 1_000), d.points.map { it.t })
                assertEquals(1, d.resumes); assertTrue(d.cut)
            }
            assertEquals("a second kill, after going on", day, store.unfinished())
        }
    }

    /** A kill while the file is being rewritten ([DayLog.compact]) leaves half a copy beside the whole log. */
    @Test fun aHalfWrittenCopyIsNotADayAndDoesNotHurtTheLog() {
        val bytes = File(repo, "tools/fixtures/dayrec-logs/run_single.jsonl").readBytes().copyOf(50_000)
        day.writeBytes(bytes)
        val tmp = File(day.parentFile, day.name + ".tmp").also { it.writeBytes(bytes.copyOf(9_000)) }
        assertEquals(listOf(day), store.days()); assertEquals(day, store.unfinished())
        assertArrayEquals(bytes, day.readBytes())
        val before = DayLog.read(day).points.size
        DayLog.reopen(day) { 0L }.release()
        assertEquals(before, DayLog.read(day).points.size); assertFalse(tmp.exists())
    }

    /** The analysis of a day cut anywhere does not throw, and it never writes to the log. */
    @Test fun theAnalysisOfACutDayDoesNotTouchTheLog() {
        val params = Params(JSONObject(File(repo, "tools/fixtures/dayrec-params.json").readText()))
        val a = Analyzer(Net(JSONObject(File(data, "runs-and-lifts.json").readText()), JSONObject(File(data, "terrain.json").readText()), params), params)
        val w = Whole(File(repo, "tools/fixtures/dayrec-logs/run_single.jsonl").readBytes())
        val cuts = listOf(0, w.lines[0].end, w.lines[1].end, w.lines[2].end, w.lines[3].end, w.lines[5].start + 9) + (1..5).map { w.closing.start / 6 * it }
        for (c in cuts) {
            DayStore.resultOf(day).delete()
            day.writeBytes(w.bytes.copyOf(c))
            val out = try { DayAnalysis.write(a, params.analysis, day) } catch (e: Throwable) { throw AssertionError("the analysis threw for a cut at $c", e) }
            if (DayLog.read(day).points.isEmpty()) assertNull(out) else assertNotNull("no result for a cut at $c", out)
            assertArrayEquals("the log changed (cut at $c)", w.bytes.copyOf(c), day.readBytes())
            assertEquals(listOf(day), store.days())
        }
    }
}
