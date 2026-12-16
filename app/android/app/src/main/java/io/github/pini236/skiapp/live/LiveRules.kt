package io.github.pini236.skiapp.live

import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.roundToLong

/**
 * Group live location (docs/ARCHITECTURE.md M-15, server/CONTRACT.md "Live location"): the phone's own rules, pure.
 * Proven on tools/fixtures/live-share.json (`points`, `states`, `share_states`) and tools/fixtures/people-marks.json.
 * An app never decides who sees whom: it draws what the server returned.
 */
object LiveRules {
    // the Gudauri box (terrain bounds plus 1 km), degrees times 10,000; the server checks the same
    const val LAT_MIN = 424310; const val LAT_MAX = 425890
    const val LON_MIN = 443878; const val LON_MAX = 445922
    const val ACC_MAX = 200.0
    const val STALE_S = 60L
    const val GONE_S = 600L
    /** Send every 15 s when moved more than 20 m, else every 60 s; read every 15 s while the map with the pill is visible. */
    const val SEND_MOVED_MS = 15_000L
    const val SEND_STILL_MS = 60_000L
    const val MOVED_M = 20.0
    const val POLL_MS = 15_000L

    /** What the phone sends: nothing but the rounded point and the accuracy rounded up to 10 m. */
    data class Point(val latE4: Int, val lonE4: Int, val accM: Int)

    sealed interface Send {
        data class Yes(val p: Point) : Send
        data class No(val reason: String) : Send // "poor_accuracy" or "outside_area"
    }

    fun point(lat: Double, lon: Double, acc: Double): Send {
        if (acc.isNaN() || acc < 0 || acc > ACC_MAX) return Send.No("poor_accuracy")
        val la = roundHalfUp(lat * 1e4); val lo = roundHalfUp(lon * 1e4)
        if (la < LAT_MIN || la > LAT_MAX || lo < LON_MIN || lo > LON_MAX) return Send.No("outside_area")
        return Send.Yes(Point(la, lo, maxOf(10, (ceil(acc / 10.0) * 10).toInt())))
    }

    // as JavaScript's Math.round (half toward +infinity), so both apps and the reference agree on a half
    private fun roundHalfUp(v: Double): Int = floor(v + 0.5).roundToLong().toInt()

    /** How a returned point is drawn by its age in seconds: live up to 60 s, then "last seen" in whole minutes (at least 1). */
    sealed interface Age {
        data object Live : Age
        data class LastSeen(val minutes: Int) : Age
    }

    fun age(ageS: Long): Age = if (ageS <= STALE_S) Age.Live else Age.LastSeen(maxOf(1, (ageS / 60).toInt()))

    fun gone(ageS: Long) = ageS >= GONE_S

    enum class ShareState { ACTIVE, PAUSED, CONSENT_ENDED }

    /** My share in a group as the app shows it; consent ended wins over paused (then the card again). */
    fun shareState(paused: Boolean, consentUntilMs: Long, nowMs: Long): ShareState = when {
        consentUntilMs <= nowMs -> ShareState.CONSENT_ENDED
        paused -> ShareState.PAUSED
        else -> ShareState.ACTIVE
    }

    /** Metres between two rounded points (short distances; a flat earth is enough here). */
    fun metres(a: Point, b: Point): Double {
        val dy = (a.latE4 - b.latE4) / 1e4 * 111_320.0
        val dx = (a.lonE4 - b.lonE4) / 1e4 * 111_320.0 * cos(Math.toRadians(a.latE4 / 1e4))
        return hypot(dx, dy)
    }

    /** Is a new point due: the first one; after 15 s when it moved more than 20 m; else after 60 s. */
    fun due(last: Point?, lastAtMs: Long, p: Point, nowMs: Long): Boolean {
        if (last == null) return true
        val dt = nowMs - lastAtMs
        if (dt >= SEND_STILL_MS) return true
        return dt >= SEND_MOVED_MS && metres(last, p) > MOVED_M
    }
}
