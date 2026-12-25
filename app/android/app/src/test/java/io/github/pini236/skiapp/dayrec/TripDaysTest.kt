package io.github.pini236.skiapp.dayrec

import io.github.pini236.skiapp.data.Terrain
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.dayrec.ui.StoryData
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId

/**
 * The trip by dates and the end-of-trip summary shown once: tools/fixtures/dayrec-moments-days.json (rules: the head of
 * tools/dayrec/tripdays.py), played through the store's own files, and the synthetic logs of tools/fixtures/dayrec-logs moved
 * to the last ski day, from the log to what the story screens read. All of it is synthetic, none is a real day.
 */
class TripDaysTest {
    @get:Rule val tmp = TemporaryFolder()

    private val site = File(System.getProperty("site.data") ?: "../../../site/data")
    private val root = site.parentFile.parentFile
    private fun fixture(name: String) = JSONObject(File(root, "tools/fixtures/$name.json").readText())
    private val fx = fixture("dayrec-moments-days")
    private val paramsJson = fixture("dayrec-params")
    private val M = paramsJson.getJSONObject("moments")
    private val runs by lazy { Moments.runsOf(JSONObject(File(site, "runs-and-lifts.json").readText()), Terrain.parse(File(site, "terrain.json").readText())) }
    private val finals = fixture("dayrec-cases").getJSONArray("cases").list().associate { it.getString("name") to it.getJSONObject("expected").getJSONObject("final") }
    private val ski = fx.getJSONObject("ski_days").let { LocalDate.parse(it.getString("first"))..LocalDate.parse(it.getString("last")) }

    private fun JSONArray.list() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.ints() = (0 until length()).map { getInt(it) }
    private fun JSONObject.str(k: String) = if (isNull(k)) null else getString(k)

    /** JSON as plain values, numbers by value, so two of them compare. */
    private fun plain(v: Any?): Any? = when (v) {
        null, JSONObject.NULL -> null
        is JSONObject -> v.keys().asSequence().associateWith { plain(v.get(it)) }
        is JSONArray -> (0 until v.length()).map { plain(v.get(it)) }
        is Number -> v.toDouble()
        else -> v
    }

    private fun key(s: StoryData) = s.items.map { it.getString("key") }

    /** A recording's log: its header and one reading in Gudauri. */
    private fun header(r: JSONObject): String {
        val h = JSONObject().put("v", 1).put("start", r.getLong("start")).put("mode", "day")
        r.str("tz")?.let { h.put("tz", it) }
        return "$h\n" + JSONObject().put("t", r.getLong("start")).put("la", 42.48).put("lo", 44.48) + "\n"
    }

    @Test fun theTripKeyIsByTheDateTheRecordingBegan() {
        for (d in fx.getJSONArray("dates").list()) {
            assertEquals("$d", plain(d.opt("trip")), plain(MomentsStore.tripOf(ski, d.getLong("start"), d.str("tz"))))
        }
        assertEquals(null, MomentsStore.tripOf(null, fx.getJSONArray("dates").getJSONObject(0).getLong("start"), null))
    }

    @Test fun everyScenarioCountsDatesAndShowsTheSummaryOnce() {
        for (s in fx.getJSONArray("scenarios").list()) {
            val name = s.getString("name")
            val dir = tmp.newFolder()
            // the recordings behind the older totals are on the phone: the summary counts what is there (tools/dayrec/days.py)
            if (s.has("old_recordings")) for (r in s.getJSONArray("old_recordings").list()) File(dir, "day-${r.getLong("start")}.jsonl").let { f ->
                f.writeText(header(r)); DayStore.resultOf(f).writeText(finals[r.getString("final")]!!.toString())
            }
            if (!s.isNull("old_trip")) File(dir, "moments-history.json").writeText(Moments.emptyHistory().put("trip", s.getJSONObject("old_trip")).toString())
            val recs = s.getJSONArray("recordings").list()
            val files = recs.map { File(dir, "day-${it.getLong("start")}.jsonl") }
            for ((i, r) in recs.withIndex()) {
                files[i].writeText(header(r))
                // the final's own first time names the recording in the applied list, so it must differ between recordings
                val result = DayStore.resultOf(files[i]).also { it.writeText(JSONObject(finals[r.getString("final")]!!.toString()).put("start", r.getLong("start")).toString()) }
                val stored = files.take(i).associateWith { DayStore.momentsOf(it).readText() }
                MomentsStore.apply(files[i], result, { ski }) { runs to M }
                MomentsStore.apply(files[i], result, { ski }) { runs to M } // again: counted once
                assertEquals("$name [$i] totals", plain(r.opt("totals")), plain(MomentsStore.history(dir).opt("trip")))
                val out = JSONObject(DayStore.momentsOf(files[i]).readText())
                assertEquals("$name [$i] summary", plain(r.opt("summary")), plain(out.getJSONArray("items").list().firstOrNull { it.getString("key") == "trip" }?.getJSONObject("p")))
                val shown = (0..i).filter { "trip" in key(StoryData.read(DayStore.momentsOf(files[it]))!!) }
                assertEquals("$name [$i] shown", r.getJSONArray("shown").ints(), shown)
                for ((f, text) in stored) assertEquals("$name: ${f.name} was rewritten", text, DayStore.momentsOf(f).readText())
            }
            for ((i, r) in recs.withIndex()) {
                val v = r.getJSONObject("view"); val got = StoryData.read(DayStore.momentsOf(files[i]))!!
                assertEquals("$name [$i] keys", plain(v.getJSONArray("keys")), key(got))
                assertEquals("$name [$i] story", v.getJSONArray("story").ints(), got.story)
                assertEquals("$name [$i] share", if (v.isNull("share")) null else v.getInt("share"), got.share)
            }
        }
    }

    @Test fun aTripWithOneRecordingADayIsTheSameAsBefore() {
        // dayrec-moments.json was made before the count by date: with `day` passed, only by_day in the history is new
        var h: JSONObject? = Moments.emptyHistory()
        for ((i, c) in fixture("dayrec-moments").getJSONArray("trip_chain").list().withIndex()) {
            val trip = JSONObject(c.getJSONObject("trip").toString()).put("day", "2027-01-1${i + 1}")
            val out = Moments.moments(finals[c.getString("final")]!!, h, runs, M, trip)
            h = JSONObject(out.getJSONObject("history").toString())
            assertEquals(i + 1, (out.getJSONObject("history").getJSONObject("trip").remove("by_day") as JSONObject).length())
            assertEquals("trip_chain[$i]", plain(c.getJSONObject("expected")), plain(out))
        }
    }

    /** The store asks the log itself where it was: a day with no reading in Gudauri is counted, and sets no best. */
    @Test fun aLogOutsideGudauriSetsNoBest() {
        val dir = tmp.newFolder(); val start = 1799645400000L
        fun put(name: String, at: Long, la: Double) {
            val f = File(dir, "day-$at.jsonl"); f.writeText("{\"v\":1,\"start\":$at,\"mode\":\"day\",\"tz\":\"Asia/Tbilisi\"}\n{\"t\":$at,\"la\":$la,\"lo\":44.48}\n")
            val result = DayStore.resultOf(f).also { it.writeText(JSONObject(finals[name]!!.toString()).put("start", at).toString()) }
            MomentsStore.apply(f, result, { ski }) { runs to M }
        }
        put("run_single", start, 42.48)
        val best = MomentsStore.history(dir).getJSONObject("best").toString()
        put("full_day", start + 86_400_000L, 43.10)
        assertEquals(plain(JSONObject(best)), plain(MomentsStore.history(dir).getJSONObject("best"))); assertEquals(2, MomentsStore.history(dir).getInt("days"))
        put("full_day", start + 2 * 86_400_000L, 42.48)
        val items = JSONObject(DayStore.momentsOf(File(dir, "day-${start + 2 * 86_400_000L}.jsonl")).readText()).getJSONArray("items").list()
        assertTrue(items.any { it.getString("key") == "record" && it.getJSONObject("p").getString("what") == "longest_m" })
    }

    /** A synthetic log moved to [start] (every time in it), as a recording of the phone. */
    private fun move(dir: File, case: String, start: LocalDateTime): File {
        val lines = File(root, "tools/fixtures/dayrec-logs/$case.jsonl").readLines().filter { it.isNotBlank() }
        val to = start.atZone(ZoneId.of("Asia/Tbilisi")).toInstant().toEpochMilli()
        val by = to - JSONObject(lines[0]).getLong("start")
        val moved = lines.map { raw ->
            val l = runCatching { JSONObject(raw) }.getOrNull() ?: return@map raw // the line the crash cut stays as it is
            for (k in listOf("start", "t", "t0")) if (l.has(k)) l.put(k, l.getLong(k) + by)
            l.toString()
        }
        return File(dir, "day-$to.jsonl").also { f -> f.writeText(moved.joinToString("\n", postfix = "\n")) }
    }

    @Test fun fromTheLogsOnTheLastSkiDayToTheStory() {
        val p = Params(paramsJson)
        val analyzer = Analyzer(Net(JSONObject(File(site, "runs-and-lifts.json").readText()), JSONObject(File(site, "terrain.json").readText()), p), p)
        val dir = tmp.newFolder()
        val last = ski.endInclusive
        val files = listOf(
            move(dir, "run_single", last.minusDays(1).atTime(9, 0)),
            move(dir, "crash_resume", last.atTime(9, 0)), // cut, and gone on with
            move(dir, "shared_tatra", last.atTime(23, 55)), // ends after midnight
        )
        assertTrue("the last one crosses midnight", DayLog.read(files[2]).let { it.endedAt!! > last.plusDays(1).atStartOfDay(ZoneId.of("Asia/Tbilisi")).toInstant().toEpochMilli() })
        assertEquals(1, DayLog.read(files[1]).resumes)
        val shown = files.map { f ->
            MomentsStore.apply(f, DayAnalysis.write(analyzer, p.analysis, f)!!, { ski }) { runs to M }
            files.filter { DayStore.momentsOf(it).isFile && "trip" in key(StoryData.read(DayStore.momentsOf(it))!!) }
        }
        assertEquals(listOf(emptyList(), listOf(files[1]), listOf(files[2])), shown)
        assertEquals(2, MomentsStore.history(dir).getJSONObject("trip").getInt("days"))
        // the later recording is deleted: the summary is back on the one before it, nothing was lost
        DayStore(tmp.root).delete(files[2])
        assertTrue("trip" in key(StoryData.read(DayStore.momentsOf(files[1]))!!))
    }
}
