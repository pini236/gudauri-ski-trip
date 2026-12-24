package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.analysis.Analyzer
import io.github.pini236.skiapp.dayrec.analysis.Net
import io.github.pini236.skiapp.dayrec.analysis.Params
import io.github.pini236.skiapp.dayrec.ui.LiveNumbers
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

/**
 * "15 minutes shown as 4" (Pini's drive test, F1, 24.12.2026): what each clock shows, with made-up readings. Pini decided
 * (24.12.2026, 22:25Z) that the live clocks count from the tap on start, like the recording screen: [mountainClock] is the one
 * function the live mountain's top pill and the record button use. The saved day's length (first to last reading) was NOT
 * part of his answer and is unchanged; the second line of each test records it.
 */
class LateFixClockTest {
    @get:Rule val folder = TemporaryFolder()
    private val data = File(System.getProperty("site.data") ?: "../../../site/data")
    private val tap = 1_799_645_400_000L
    private val min = 60_000L
    private val now = tap + 15 * min

    private fun points(from: Long, to: Long) = (from..to step 1_000L).map { t -> DayLog.Point(t, 42.0 + (t - tap) / 1e9, 44.8, alt = 500.0, speed = 12.0, hAcc = 5.0) }

    /** The saved day's length as the end of the day shows it (the result's start to its end). */
    private fun saved(file: File): String {
        val params = Params(JSONObject(File(data.parentFile.parentFile, "tools/fixtures/dayrec-params.json").readText()))
        val a = Analyzer(Net(JSONObject(File(data, "runs-and-lifts.json").readText()), JSONObject(File(data, "terrain.json").readText()), params), params)
        val r = JSONObject(DayAnalysis.write(a, params.analysis, file)!!.readText())
        return LiveNumbers.elapsed(r.getLong("end") - r.getLong("start"))
    }

    /** LiveShelf.kt (record button) and LiveDay.kt (top pill): the tap the app saw, and the time the recorder wrote (the service sets both to the tap). */
    private fun mountainClock(tapAt: Long, startedAt: Long) = LiveNumbers.elapsed(LiveNumbers.counter(now, tapAt, startedAt))
    private fun recordingScreenClock(startedAt: Long) = LiveNumbers.elapsed(LiveNumbers.sinceTap(now, startedAt)) // RecordUi.kt

    @Test fun aFirstReadingElevenMinutesLateShowsFourMinutesOfFifteen() {
        val f = DayStore(folder.root).newFile(tap)
        val p = points(tap + 11 * min, now)
        DayLog.create(f, "Asia/Tbilisi", "gudauri", "test phone", tap) { 0L }.apply { p.forEach(::add); stop(now, "user") }
        assertEquals("15:00", mountainClock(tapAt = tap, startedAt = tap)) // was 4:00 (counted from the first reading)
        assertEquals("15:00", recordingScreenClock(startedAt = tap))
        assertEquals("4:00", saved(f)) // unchanged: the saved day starts at its first reading (Pini was not asked)
    }

    /** Before any reading the clock already runs from the tap, and a start time left over from the last day is never used. */
    @Test fun theClockRunsFromTheTapBeforeAnyReadingAndIgnoresAStaleStart() {
        assertEquals("0:30", LiveNumbers.elapsed(LiveNumbers.counter(tap + 30_000L, tap, 0L)))
        assertEquals("0:30", LiveNumbers.elapsed(LiveNumbers.counter(tap + 30_000L, tap, tap - 24 * 60 * min)))
        assertEquals("0:00", LiveNumbers.elapsed(LiveNumbers.counter(tap + 30_000L, 0L, 0L)))
    }

    /** The same four minutes with a good signal: the app was killed after 11 minutes and the day was gone on with. */
    @Test fun aDayGoneOnWithAfterAKillShowsOnlyTheTimeSinceThen() {
        val f = DayStore(folder.root).newFile(tap)
        DayLog.create(f, "Asia/Tbilisi", "gudauri", "test phone", tap) { 0L }.apply { points(tap, tap + 11 * min - 1_000).forEach(::add); release() }
        val again = tap + 11 * min
        DayLog.reopen(f) { 0L }.apply { resumed(again); points(again, now).forEach(::add); stop(now, "user") }
        assertEquals("4:00", mountainClock(tapAt = again, startedAt = again)) // every clock counts from the tap that resumed it
        assertEquals("4:00", recordingScreenClock(startedAt = again)) // the service's startedAt is the new tap too
        assertEquals("15:00", saved(f))
    }
}
