package io.github.pini236.skiapp.dayrec.upload

/** The pause between tries. A summary is small, so it goes on any connection, and there is no giving up. */
object UploadRules {
    /** How long after the [attempts]th failed try the next one may run: 1 minute, doubling, at most 6 hours. */
    fun backoffMs(attempts: Int): Long =
        if (attempts <= 0) 0L else minOf(60_000L shl minOf(attempts - 1, 20), 6 * 3_600_000L)
}
