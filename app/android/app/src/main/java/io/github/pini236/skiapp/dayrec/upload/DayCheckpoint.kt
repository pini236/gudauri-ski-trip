package io.github.pini236.skiapp.dayrec.upload

import android.content.Context
import android.os.Process
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.DisclosureStore
import io.github.pini236.skiapp.dayrec.ResultJson
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.telemetry.Telemetry
import java.io.File
import java.util.concurrent.TimeUnit

/**
 * When the checkpoints of a recording run on Android ([Checkpointer] has the rules): a job of its own, apart from the
 * recorder, which does not know about it. It is asked for when the app comes to the front or leaves it during a recording
 * (a recording starts only in the open app, so locking the phone is enough), and each tick asks for the next one,
 * [EVERY_MS] later, for as long as the recording goes on. The first tick after the end sends the final summary, if the app
 * was not opened or left since.
 */
object DayCheckpoint {
    /**
     * OFF until the server takes `running` (server/CONTRACT.md: no app sends one before the migration and the function of
     * 24.12.2026 are live). The manager turns it on after that step; until then only the emulator's stand-in gets checkpoints.
     */
    private const val LIVE = false

    /** Never more often (the contract); with a phone asleep the system may make it later. */
    const val EVERY_MS = 15 * 60_000L
    private const val WORK = "dayrec-checkpoint"

    private fun prefs(c: Context) = c.getSharedPreferences("dayrec_checkpoint", Context.MODE_PRIVATE)
    internal fun book(c: Context) = CheckpointBook(File(c.noBackupFilesDir, "dayrec-checkpoints"))

    /** No live server for the emulator and Google Play's robots, whatever [LIVE] says. */
    private fun api(app: Context): Uploader.Api? =
        QaDayServer.api(app) ?: if (LIVE && !Telemetry.qaRun() && !Telemetry.testLab(app)) DayUpload.liveApi(app) else null

    private fun every(app: Context) = QaDayServer.everyMs(app) ?: EVERY_MS

    /** On app open and close: the ticks start if a recording is going on and none is waiting. */
    fun kick(app: Context) {
        if (DayRec.recording && api(app) != null) next(app, ExistingWorkPolicy.KEEP)
    }

    private fun next(app: Context, policy: ExistingWorkPolicy) {
        runCatching {
            val request = OneTimeWorkRequestBuilder<DayCheckpointWorker>().setInitialDelay(every(app), TimeUnit.MILLISECONDS)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()).build()
            WorkManager.getInstance(app).enqueueUniqueWork(WORK, policy, request)
        }
    }

    /** One tick, then the next. [stopped]: the system cut this tick short and will run it again, so it asks for nothing. */
    internal fun tick(app: Context, stopped: () -> Boolean) {
        val api = api(app) ?: return
        if (DayRec.recording) {
            Qa.log("dayrec checkpoint tick")
            runCatching { Checkpointer(book(app), api, PhoneEnv(app)) { analyse(app, it) }.run() }.onFailure { Telemetry.handled(it) }
        }
        if (stopped()) return
        if (DayRec.recording) next(app, ExistingWorkPolicy.APPEND_OR_REPLACE) else DayUpload.finals(app)
    }

    /**
     * The analysis as [DayAnalysis] writes it at the end of the day, but only in memory. Once the live view has a value the
     * recorder has loaded the network, so asking for it here takes no lock; before that the tick is skipped, because loading
     * it here could make the recorder wait.
     */
    private fun analyse(app: Context, day: io.github.pini236.skiapp.dayrec.DayLog.Day) =
        if (DayRec.live == null) null
        else ResultJson.of(DayAnalysis.analyzer(app).final(day.header, day.points, day.events, holes = true), day.resort, DayAnalysis.version(app), day.mode)

    private class PhoneEnv(private val app: Context) : Checkpointer.Env {
        private val p = prefs(app)
        override fun accepted() = DisclosureStore.accepted(app)
        override fun current() = DayRec.current
        override fun identity() = DayUpload.anyIdentity(app)
        override fun since() = DayUpload.since(app)
        override fun online() = DayUpload.online(app)
        override fun now() = System.currentTimeMillis()
        override val everyMs = every(app)
        override var lastTry: Long
            get() = p.getLong("last_try", 0L)
            set(v) = p.edit().putLong("last_try", v).apply()
        override var offDay: Long
            get() = maxOf(p.getLong("off_day", 0L), DayUpload.offDay(app))
            set(v) = p.edit().putLong("off_day", v).apply() // never the final summary's own: it asks for itself
        override var rateDay: Long
            get() = p.getLong("rate_day", 0L)
            set(v) = p.edit().putLong("rate_day", v).apply()
        override fun event(props: Map<String, Any>) = DayUpload.event(app, props)
    }
}

/** One tick, at background priority: the recorder and the screen come first. Never retried: the next tick is the next try. */
class DayCheckpointWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val tid = Process.myTid()
        val was = Process.getThreadPriority(tid)
        try {
            runCatching { Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND) }
            DayCheckpoint.tick(applicationContext) { isStopped }
        } finally {
            runCatching { Process.setThreadPriority(was) }
        }
        return Result.success()
    }
}
