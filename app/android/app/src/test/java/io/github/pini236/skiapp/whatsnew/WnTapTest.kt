package io.github.pini236.skiapp.whatsnew

import io.github.pini236.skiapp.redesign.StagePick
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** A tap between an approximate line and a real run (decision 110): the real run wins unless the approximate line is strictly nearer. */
class WnTapTest {
    private val r = StagePick.RADIUS_DP * 2.75f
    private fun line(key: String, vararg xy: Float) = StagePick.Line(key, xy, null)
    // a real run and an approximate line side by side in one corridor, 30 px apart
    private val real = listOf(line("Tatra 2", 100f, 0f, 100f, 400f))
    private val approx = listOf(line("wn:tatra-3", 130f, 0f, 130f, 400f))

    private fun wins(x: Float, y: Float, station: Float? = null) = WnRules.approxWins(
        StagePick.nearestHit(approx, x, y, r)?.second, StagePick.nearestHit(real, x, y, r)?.second, station)

    @Test fun aTapOnTheRealRunChoosesTheRealRun() = assertFalse(wins(102f, 200f))
    @Test fun aTapNearerTheRealRunChoosesTheRealRun() = assertFalse(wins(112f, 200f))
    @Test fun aTapOnTheApproximateLineAwayFromRealRunsOpensIt() = assertTrue(wins(129f, 200f))
    @Test fun aTapOnTheApproximateLineAloneOpensIt() = assertTrue(WnRules.approxWins(StagePick.nearestHit(approx, 140f, 50f, r)?.second, null, null))
    @Test fun anEqualDistanceGoesToTheRealRun() = assertFalse(wins(115f, 200f))
    @Test fun aStationNearerThanTheLineWins() = assertFalse(wins(129f, 200f, station = .5f))
    @Test fun aStationFartherThanTheLineLoses() = assertTrue(wins(129f, 200f, station = 20f))
    @Test fun aStationAtTheSameDistanceWins() = assertFalse(WnRules.approxWins(10f, null, 10f))
    @Test fun nothingNearIsNoApproximateTap() = assertFalse(WnRules.approxWins(null, 5f, null))
}
