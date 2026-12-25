package io.github.pini236.skiapp.dayrec

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager

/**
 * The line of the recording card ("your ski data ... is saved with us", boards DD70 to DD89) and its one acceptance per
 * install (docs/ARCHITECTURE.md, follow-ups 26 to 28). Only the accept buttons write it, never the location permission;
 * recording works without it, and then nothing of the day leaves the phone. The rules here are pure (DisclosureTest, and
 * the shared `disclosure` cases of tools/fixtures/dayrec-summary.json); the phone's side is [DisclosureStore].
 */
object Disclosure {
    /** Raised when the line, or what is sent, changes: the card then comes once more, and nothing is sent until it is accepted. */
    const val VERSION = 1

    /** What was accepted: the card's version, and when (epoch ms). */
    data class Accepted(val version: Int, val at: Long)

    enum class Card {
        /** Location not allowed yet: the start card (DD71 to DD76), before the system's question. */
        START,
        /** After an update, for whoever had allowed location: once, when the app opens; it starts nothing (DD80 to DD83). */
        OPEN,
        /** Location allowed and the line not accepted: before every recording (DD87 to DD89). */
        AGAIN,
    }

    fun current(a: Accepted?, version: Int = VERSION) = a != null && a.version >= version

    /** Whether a recording may be sent (its summary and its checkpoints alike): only one that started at or after the acceptance. */
    fun sends(a: Accepted?, startedAt: Long, version: Int = VERSION) = a != null && current(a, version) && startedAt >= a.at

    /** The card before a recording starts; null: none, the tap records at once. */
    fun beforeRecording(a: Accepted?, locationAllowed: Boolean): Card? =
        if (current(a)) null else if (locationAllowed) Card.AGAIN else Card.START

    /**
     * Whether the card is due when the app opens. [settled]: the version this was already settled for on this phone (answered,
     * or found not due). [updated]: the app was updated since it was installed; a fresh install meets the card at its first recording.
     */
    fun atOpen(a: Accepted?, settled: Int, locationAllowed: Boolean, updated: Boolean) =
        !current(a) && settled < VERSION && locationAllowed && (updated || a != null)
}

/** The acceptance on this phone, in preferences of its own: no preferences travel in a backup (res/xml/data_extraction_rules.xml). */
object DisclosureStore {
    private fun prefs(c: Context) = c.applicationContext.getSharedPreferences("dayrec_disclosure", Context.MODE_PRIVATE)

    fun accepted(c: Context): Disclosure.Accepted? {
        val p = prefs(c)
        val v = p.getInt("version", 0)
        return if (v > 0) Disclosure.Accepted(v, p.getLong("at", Long.MAX_VALUE)) else null
    }

    /** The accept button. A second one of the same version changes nothing: the first time stands. */
    fun accept(c: Context) {
        if (Disclosure.current(accepted(c))) return
        prefs(c).edit().putInt("version", Disclosure.VERSION).putLong("at", System.currentTimeMillis()).commit()
    }

    /** A card was answered, in any way: the one at the app's opening does not come for this version any more. */
    fun answered(c: Context) { prefs(c).edit().putInt("settled", Disclosure.VERSION).apply() }

    /** Asked when the app opens; when the card is not due, that settles this version. */
    fun dueAtOpen(c: Context): Boolean {
        val info = c.packageManager.getPackageInfo(c.packageName, 0)
        val allowed = c.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val due = Disclosure.atOpen(accepted(c), prefs(c).getInt("settled", 0), allowed, updated = info.firstInstallTime != info.lastUpdateTime)
        if (!due) answered(c)
        return due
    }

    /** The emulator's run only (qa.dayrec): as if the card was never answered. */
    internal fun forget(c: Context) { prefs(c).edit().clear().commit() }
}
