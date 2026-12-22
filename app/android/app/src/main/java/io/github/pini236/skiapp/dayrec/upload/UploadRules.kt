package io.github.pini236.skiapp.dayrec.upload

/**
 * The decision for one day file (server/CONTRACT.md "Ski-day recordings upload"; the shared cases are
 * tools/fixtures/dayrec-upload.json, run by UploadRulesTest). Pure: nothing here reads a file or the network.
 * The first rule that applies wins.
 */
object UploadRules {
    const val MOBILE_MAX_KB = 1536

    enum class Network { WIFI, MOBILE, NONE }
    enum class Flag { ON, OFF, UNREADABLE }
    enum class Decision { DONE, SKIP_ACTIVE, SKIP_OLD, SKIP_OFF, WAIT_CONN, WAIT_WIFI, UPLOAD }

    /** [attempts] never changes the decision (there is no giving up); it only spaces the tries ([backoffMs]). */
    @Suppress("UNUSED_PARAMETER")
    fun decide(sent: Boolean, finished: Boolean, beforeVersion: Boolean, flag: Flag, kb: Int, network: Network, attempts: Int): Decision = when {
        sent -> Decision.DONE
        !finished -> Decision.SKIP_ACTIVE
        beforeVersion -> Decision.SKIP_OLD
        flag != Flag.ON -> Decision.SKIP_OFF
        network == Network.NONE -> Decision.WAIT_CONN
        network != Network.WIFI && kb > MOBILE_MAX_KB -> Decision.WAIT_WIFI
        else -> Decision.UPLOAD
    }

    /** How long after the [attempts]th failed try the next one may run: 1 minute, doubling, at most 6 hours. */
    fun backoffMs(attempts: Int): Long =
        if (attempts <= 0) 0L else minOf(60_000L shl minOf(attempts - 1, 20), 6 * 3_600_000L)
}
