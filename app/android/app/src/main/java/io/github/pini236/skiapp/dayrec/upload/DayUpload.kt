package io.github.pini236.skiapp.dayrec.upload

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.github.pini236.skiapp.BuildConfig
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.DisclosureStore
import io.github.pini236.skiapp.server.Request
import io.github.pini236.skiapp.server.Server
import io.github.pini236.skiapp.server.ServerError
import io.github.pini236.skiapp.server.UrlTransport
import io.github.pini236.skiapp.telemetry.Telemetry
import org.json.JSONArray
import org.json.JSONObject

/**
 * Sending the summaries of finished ski days on Android: when it runs (WorkManager: on app open and close, and when a connection
 * comes back; no polling), and the phone's side of [Uploader]. It never touches the recorder.
 */
object DayUpload {
    private const val PREFS = "dayrec_upload"
    private const val WORK = "dayrec-upload"
    private const val SINCE = "since_summary"
    private const val MAX_HELD = 30
    private val IDENTITY = Any()

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** When a version that sends summaries first ran here; set on the first start and never changed. */
    @Synchronized fun since(c: Context): Long {
        val p = prefs(c)
        val kept = p.getLong(SINCE, 0L)
        if (kept > 0L) return kept
        return System.currentTimeMillis().also { p.edit().putLong(SINCE, it).commit() }
    }

    /** On app open and close: sends the events held while nothing could report them, and asks for a pass. */
    fun kick(c: Context) {
        val app = c.applicationContext
        since(app)
        // an install that has ever had an identity never gets a second, anonymous one from the upload
        if (Server.of(app).auth.userId() != null) rememberIdentity(app)
        report(app)
        enqueue(app, ExistingWorkPolicy.KEEP)
        DayCheckpoint.kick(app)
    }

    /** The first tick of the checkpoints after a recording ended: its final summary, without waiting for the app to open. */
    internal fun finals(app: Context) = enqueue(app, ExistingWorkPolicy.KEEP)

    /** After "delete all": the server's copies go too, an anonymous identity's as well. */
    fun deletedAll(c: Context) {
        prefs(c.applicationContext).edit().putBoolean("delete_all", true).apply()
        deleted(c)
    }

    private fun rememberIdentity(app: Context) {
        val p = prefs(app)
        if (!p.getBoolean("had_identity", false)) p.edit().putBoolean("had_identity", true).commit()
    }

    /**
     * The one place the upload gets an identity (architect, "Follow-up 2"; Pini's option A): the session there is, else
     * an anonymous one made by the app's own guest path, only for a finished day or a due checkpoint that is waiting
     * ("Follow-up 13"; never at app start, never by the recorder), once per install. It is the same
     * identity a later group join uses. Throws when the server cannot be asked.
     *
     * A lock of its own: the request can take half a minute during a recording, and the main thread takes this object's
     * ([since], [report]) when the app opens, so sharing it would freeze the app and the recorder with it.
     */
    private fun identity(app: Context): Boolean = synchronized(IDENTITY) { identityLocked(app) }

    private fun identityLocked(app: Context): Boolean {
        val auth = Server.of(app).auth
        if (auth.userId() == null) {
            if (prefs(app).getBoolean("had_identity", false)) return false
            auth.currentOrGuest()
        }
        rememberIdentity(app)
        return true
    }

    /** After the user deleted a day: a pass that asks the server to delete it too. */
    fun deleted(c: Context) = enqueue(c.applicationContext, ExistingWorkPolicy.APPEND_OR_REPLACE)

    private fun enqueue(app: Context, policy: ExistingWorkPolicy) {
        // nothing ever recorded here (no file in the folder) and nothing to delete: nothing to schedule
        if (DayRec.store(app).dir.list().isNullOrEmpty() && !prefs(app).getBoolean("delete_all", false) && DayCheckpoint.book(app).isEmpty()) return
        runCatching {
            val request = OneTimeWorkRequestBuilder<DayUploadWorker>()
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()).build()
            WorkManager.getInstance(app).enqueueUniqueWork(WORK, policy, request)
        }
    }

    internal fun pass(app: Context) {
        // the emulator and Google Play's robots send nothing to the live server
        val api = QaDayServer.api(app) ?: if (Telemetry.qaRun() || Telemetry.testLab(app)) return else liveApi(app)
        Uploader(DayRec.store(app), api, PhoneEnv(app), DayCheckpoint.book(app)).run()
    }

    // --- shared with the checkpoints ([DayCheckpoint]) ---

    internal fun liveApi(app: Context): Uploader.Api = ServerApi(Server.of(app))
    /** The emulator's stand-in asks for no session. */
    internal fun hasSession(app: Context) = QaDayServer.api(app) != null || Server.of(app).auth.userId() != null
    internal fun anyIdentity(app: Context) = QaDayServer.api(app) != null || identity(app)
    internal fun offDay(app: Context) = prefs(app).getLong("off_day", 0L)
    internal fun event(app: Context, props: Map<String, Any>) { if (Telemetry.started) send(props) else hold(app, props) }
    internal fun online(app: Context): Boolean {
        val cm = app.getSystemService(ConnectivityManager::class.java) ?: return false
        return cm.getNetworkCapabilities(cm.activeNetwork)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
    }

    // --- Events: a pass can run with no screen, when telemetry is not started; they wait for the next app open ---------

    @Synchronized private fun hold(c: Context, props: Map<String, Any>) {
        val p = prefs(c)
        val held = runCatching { JSONArray(p.getString("held", "[]")) }.getOrDefault(JSONArray())
        held.put(JSONObject(props))
        while (held.length() > MAX_HELD) held.remove(0)
        p.edit().putString("held", held.toString()).apply()
    }

    @Synchronized private fun report(c: Context) {
        if (!Telemetry.started) return
        val p = prefs(c)
        val held = runCatching { JSONArray(p.getString("held", "[]")) }.getOrDefault(JSONArray())
        if (held.length() == 0) return
        p.edit().remove("held").apply()
        for (i in 0 until held.length()) {
            val o = held.getJSONObject(i)
            send(o.keys().asSequence().associateWith { o.get(it) })
        }
    }

    private fun send(props: Map<String, Any>) {
        Telemetry.event("dayrec_upload", props)
        if (props["result"] == "failed") Telemetry.problem("dayrec_upload", props["reason"].toString())
    }

    private class PhoneEnv(private val app: Context) : Uploader.Env {
        override fun accepted() = DisclosureStore.accepted(app)
        override fun recording() = DayRec.recording
        override fun hasSession() = this@DayUpload.hasSession(app)
        override fun identity() = anyIdentity(app)
        override var deleteAllPending: Boolean
            get() = prefs(app).getBoolean("delete_all", false)
            set(v) = prefs(app).edit().putBoolean("delete_all", v).apply()
        override fun since() = since(app)
        override fun now() = System.currentTimeMillis()
        override var offDay: Long
            get() = offDay(app)
            set(v) = prefs(app).edit().putLong("off_day", v).apply()
        override fun event(props: Map<String, Any>) = this@DayUpload.event(app, props)
        override fun online() = this@DayUpload.online(app)
    }

    private class ServerApi(private val server: Server) : Uploader.Api {
        override fun enabled(): Boolean {
            val r = UrlTransport.send(Request("GET", "${server.url}/functions/v1/api/dayrec_config",
                mapOf("apikey" to server.key, "Accept" to "application/json", "x-region" to Server.REGION)))
            if (!r.ok) throw ServerError("config", r.status)
            // `upload` stays false for good (the builds of 22.12 read it); this one reads `summary`, and anything else is off
            return JSONObject(r.body).opt("summary") == true
        }

        override fun put(recId: String, day: String, summary: JSONObject, disclosure: Int) {
            server.call("dayrec_day_put", JSONObject().put("rec_id", recId).put("day", day).put("platform", "android")
                .put("app_version", BuildConfig.VERSION_NAME.take(32)).put("disclosure", disclosure).put("summary", summary))
        }

        override fun delete(recId: String) { server.call("dayrec_day_delete", JSONObject().put("rec_id", recId)) }
        override fun deleteAll() { server.call("dayrec_delete_all") }
    }
}

/** One pass. Never retried by WorkManager: the next app open or connection is the next try (the marks keep the back-off). */
class DayUploadWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        runCatching { DayUpload.pass(applicationContext) }.onFailure { Telemetry.handled(it) }
        return Result.success()
    }
}
