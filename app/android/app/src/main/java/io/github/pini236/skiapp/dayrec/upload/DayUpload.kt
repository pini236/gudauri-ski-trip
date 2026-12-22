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
import io.github.pini236.skiapp.server.Offline
import io.github.pini236.skiapp.server.Server
import io.github.pini236.skiapp.server.ServerError
import io.github.pini236.skiapp.telemetry.Telemetry
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant

/**
 * The upload of finished ski days on Android: when it runs (WorkManager: on app open and close, and when a connection
 * comes back; no polling), and the phone's side of [Uploader]. It never touches the recorder.
 */
object DayUpload {
    private const val PREFS = "dayrec_upload"
    private const val WORK = "dayrec-upload"
    private const val WORK_WIFI = "dayrec-upload-wifi"
    private const val MAX_HELD = 30

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** When this version first ran here; set on the first start and never changed. */
    @Synchronized fun since(c: Context): Long {
        val p = prefs(c)
        val kept = p.getLong("since", 0L)
        if (kept > 0L) return kept
        return System.currentTimeMillis().also { p.edit().putLong("since", it).commit() }
    }

    /** On app open and close: sends the events held while nothing could report them, and asks for a pass. */
    fun kick(c: Context) {
        val app = c.applicationContext
        since(app)
        report(app)
        enqueue(app, WORK, NetworkType.CONNECTED, ExistingWorkPolicy.KEEP)
    }

    /** After the user deleted a day, or all of them: a pass that asks the server to delete them too. */
    fun deleted(c: Context) = enqueue(c.applicationContext, WORK, NetworkType.CONNECTED, ExistingWorkPolicy.APPEND_OR_REPLACE)

    private fun enqueue(app: Context, name: String, network: NetworkType, policy: ExistingWorkPolicy) {
        // nothing ever recorded here (no file in the folder): nothing to schedule
        if (DayRec.store(app).dir.list().isNullOrEmpty()) return
        runCatching {
            val request = OneTimeWorkRequestBuilder<DayUploadWorker>()
                .setConstraints(Constraints.Builder().setRequiredNetworkType(network).build()).build()
            WorkManager.getInstance(app).enqueueUniqueWork(name, policy, request)
        }
    }

    internal fun pass(app: Context) {
        // the emulator and Google Play's robots send nothing to the live server
        if (Telemetry.qaRun() || Telemetry.testLab(app)) return
        val outcome = Uploader(DayRec.store(app), ServerApi(Server.of(app)), PhoneEnv(app)).run()
        if (outcome.waitsForWifi) enqueue(app, WORK_WIFI, NetworkType.UNMETERED, ExistingWorkPolicy.KEEP)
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
        override fun recording() = DayRec.recording
        override fun signedIn() = Server.of(app).auth.userId() != null
        override fun since() = since(app)
        override fun now() = System.currentTimeMillis()
        override fun tmpDir() = File(app.cacheDir, "dayrec-upload")
        override var offDay: Long
            get() = prefs(app).getLong("off_day", 0L)
            set(v) = prefs(app).edit().putLong("off_day", v).apply()
        override fun event(props: Map<String, Any>) { if (Telemetry.started) send(props) else hold(app, props) }
        override fun network(): UploadRules.Network {
            val cm = app.getSystemService(ConnectivityManager::class.java) ?: return UploadRules.Network.NONE
            val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return UploadRules.Network.NONE
            if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) return UploadRules.Network.NONE
            // "Wi-Fi" is a connection that is not metered: a phone's hotspot costs like mobile data
            return if (caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)) UploadRules.Network.WIFI else UploadRules.Network.MOBILE
        }
    }

    private class ServerApi(private val server: Server) : Uploader.Api {
        override fun begin(recId: String, startedAt: Long, kb: Int): Map<String, String> {
            val urls = server.call("dayrec_upload_begin", JSONObject().put("rec_id", recId).put("platform", "android")
                .put("app_version", BuildConfig.VERSION_NAME.take(32)).put("started_at", Instant.ofEpochMilli(startedAt).toString())
                .put("kb", kb)).optJSONObject("urls") ?: throw ServerError("empty_answer", 200)
            return urls.keys().asSequence().filter { !urls.isNull(it) }.associateWith { urls.getString(it) }
        }

        override fun put(url: String, file: File, contentType: String): Int {
            if (!url.startsWith("https://")) throw IOException("not https")
            val c = try { URL(url).openConnection() as HttpURLConnection } catch (e: IOException) { throw Offline(e) }
            try {
                c.requestMethod = "PUT"
                c.connectTimeout = 10_000
                c.readTimeout = 60_000
                c.useCaches = false
                c.doOutput = true
                c.setFixedLengthStreamingMode(file.length())
                c.setRequestProperty("Content-Type", contentType)
                c.setRequestProperty("x-upsert", "true")
                c.outputStream.use { out -> file.inputStream().use { it.copyTo(out) } }
                return c.responseCode
            } catch (e: IOException) {
                throw Offline(e)
            } finally {
                c.disconnect()
            }
        }

        override fun done(recId: String) { server.call("dayrec_upload_done", JSONObject().put("rec_id", recId)) }
        override fun delete(recId: String) { server.call("dayrec_delete", JSONObject().put("rec_id", recId)) }
    }
}

/** One pass. Never retried by WorkManager: the next app open or connection is the next try (the marks keep the back-off). */
class DayUploadWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        runCatching { DayUpload.pass(applicationContext) }.onFailure { Telemetry.handled(it) }
        return Result.success()
    }
}
