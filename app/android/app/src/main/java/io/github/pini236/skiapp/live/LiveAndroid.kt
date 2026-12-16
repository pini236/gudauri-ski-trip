package io.github.pini236.skiapp.live

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Looper
import io.github.pini236.skiapp.server.Sync
import io.github.pini236.skiapp.telemetry.Telemetry
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * The phone's location for the sender: the existing when-in-use permission only, no "always", no foreground service.
 * Balanced: the network provider, and GPS when it is there, every 15 s; registered on the main looper and only while
 * [LiveShare] says the map with the pill is in front (qa/system-boundaries.md).
 */
class AndroidLocationSource(private val context: Context) : LocationSource {
    private val lm = context.getSystemService(LocationManager::class.java)
    @Volatile private var listener: LocationListener? = null

    override val permitted: Boolean get() =
        context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    @android.annotation.SuppressLint("MissingPermission")
    override fun start(onFix: (lat: Double, lon: Double, acc: Double) -> Unit) {
        if (lm == null || !permitted) return
        stop()
        val l = LocationListener { loc: Location -> onFix(loc.latitude, loc.longitude, if (loc.hasAccuracy()) loc.accuracy.toDouble() else 1000.0) }
        listener = l
        val all = runCatching { lm.allProviders }.getOrDefault(emptyList())
        for (p in listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)) if (p in all) {
            runCatching { lm.requestLocationUpdates(p, LiveRules.SEND_MOVED_MS, 0f, l, Looper.getMainLooper()) }
        }
    }

    override fun stop() {
        val l = listener ?: return
        listener = null
        runCatching { lm?.removeUpdates(l) }
    }
}

/** "Not now" and the members already told about, in the app's own preferences (never sent anywhere). */
class PrefsLiveStore(context: Context) : LiveStore {
    private val p = context.applicationContext.getSharedPreferences("live_share", Context.MODE_PRIVATE)
    override fun declinedAt(groupId: String): Long? = p.getLong("no_$groupId", -1L).takeIf { it >= 0 }
    override fun decline(groupId: String, atMs: Long) { p.edit().putLong("no_$groupId", atMs).apply() }
    override fun known(groupId: String): Set<String>? = p.getStringSet("known_$groupId", null)?.toSet()
    override fun setKnown(groupId: String, ids: Set<String>) { p.edit().putStringSet("known_$groupId", ids).apply() }
}

object Live {
    @Volatile private var instance: LiveShare? = null

    /** The emulator's stand-in for the server's answer (qa scenes only): my id, my groups and their members. */
    @Volatile var qaMe: String? = null
    @Volatile var qaGroups: List<io.github.pini236.skiapp.server.Groups.Group>? = null
    @Volatile var qaMembers: Map<String, List<io.github.pini236.skiapp.server.Groups.Member>>? = null

    /** The app's one [LiveShare], on top of the group copy on the phone ([Sync]). */
    fun of(context: Context): LiveShare = instance ?: synchronized(this) {
        instance ?: run {
            val app = context.applicationContext
            val sync = Sync.of(app)
            val worker = Executors.newSingleThreadExecutor { r -> Thread(r, "live").apply { isDaemon = true } }
            val timer = Executors.newSingleThreadScheduledExecutor { r -> Thread(r, "live-timer").apply { isDaemon = true } }
            LiveShare(
                api = ServerLiveApi(sync.server),
                me = { qaMe ?: sync.server.auth.userId() },
                groups = { qaGroups ?: sync.myGroups.value.groups },
                members = { id -> qaMembers?.get(id) ?: sync.group(id).state.value.members },
                store = PrefsLiveStore(app),
                source = AndroidLocationSource(app),
                worker = worker,
                later = { ms, r -> timer.schedule(r, ms, TimeUnit.MILLISECONDS) },
                events = { name, props -> Telemetry.event(name, props) },
                refreshGroup = { id -> sync.group(id).refresh() },
            ).also { instance = it }
        }
    }
}
