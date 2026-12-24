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
 * "15 minutes shown as 4" (Pini's drive test, F1, 24.12.2026): what each clock shows today, with made-up readings. It records
 * the behaviour, it does not approve it: what should be shown is Pini's decision, and this test changes with it.
 * `DayRec.since` is set by the service to the first reading of this process ([since] below stands for it: DayRecService.onLocation).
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

    private fun mountainClock(since: Long) = LiveNumbers.elapsed(SearchRules.sinceFix(now, since)) // LiveShelf.kt, LiveDay.kt
    private fun oldScreenClock(startedAt: Long) = LiveNumbers.elapsed(LiveNumbers.sinceTap(now, startedAt)) // RecordUi.kt

    @Test fun aFirstReadingElevenMinutesLateShowsFourMinutesOfFifteen() {
        val f = DayStore(folder.root).newFile(tap)
        val p = points(tap + 11 * min, now)
        DayLog.create(f, "Asia/Tbilisi", "gudauri", "test phone", tap) { 0L }.apply { p.forEach(::add); stop(now, "user") }
        assertEquals("4:00", mountainClock(since = p.first().t))
        assertEquals("15:00", oldScreenClock(startedAt = tap))
        assertEquals("4:00", saved(f))
    }

    /** The same four minutes with a good signal: the app was killed after 11 minutes and the day was gone on with. */
    @Test fun aDayGoneOnWithAfterAKillShowsOnlyTheTimeSinceThen() {
        val f = DayStore(folder.root).newFile(tap)
        DayLog.create(f, "Asia/Tbilisi", "gudauri", "test phone", tap) { 0L }.apply { points(tap, tap + 11 * min - 1_000).forEach(::add); release() }
        val again = tap + 11 * min
        DayLog.reopen(f) { 0L }.apply { resumed(again); points(again, now).forEach(::add); stop(now, "user") }
        assertEquals("4:00", mountainClock(since = again))
        assertEquals("4:00", oldScreenClock(startedAt = again)) // the service's startedAt is the new tap too
        assertEquals("15:00", saved(f))
    }
}
