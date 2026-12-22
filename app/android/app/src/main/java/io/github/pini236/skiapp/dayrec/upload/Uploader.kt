package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.server.ServerError
import java.io.File
import java.io.IOException
import java.net.SocketTimeoutException
import java.util.zip.GZIPOutputStream

/**
 * One pass over the finished days: uploads what the rules say, and deletes on the server what the user deleted on the
 * phone. It only reads the recorder's files, and does nothing at all while a recording is active: nothing is opened and
 * nothing is sent (it looks again before every file and every request).
 *
 * Everything it needs from the phone comes through [Env] and from the server through [Api], so the whole flow runs in
 * unit tests (UploaderTest).
 *
 * Threads (qa/system-boundaries.md): [run] is called on WorkManager's threads, possibly by two works at once; it is
 * locked on [LOCK], so one pass runs at a time.
 */
class Uploader(private val store: DayStore, private val api: Api, private val env: Env) {

    /** The server, as server/CONTRACT.md has it. [ServerError] is an answer; [IOException] is no readable answer. */
    interface Api {
        /**
         * The public switch (`GET dayrec_config`, no session): asked before anything that would make an identity.
         * Throws when there is no readable answer: nothing is sent then.
         */
        fun enabled(): Boolean
        /** The signed upload URLs by key (`samples`, `analysis`, `moments`). */
        fun begin(recId: String, startedAt: Long, kb: Int): Map<String, String>
        /** The HTTP status of the PUT. */
        fun put(url: String, file: File, contentType: String): Int
        fun done(recId: String)
        fun delete(recId: String)
        fun deleteAll()
    }

    interface Env {
        /** A recording is active (the recorder's own flag, only read). */
        fun recording(): Boolean
        /** There is a session now (stored; no request). Deletes go only with one. */
        fun hasSession(): Boolean
        /**
         * The identity a finished, waiting day is sent under: the session there is, or an anonymous one made now (once
         * per install). False: none, and none may be made. Asked only just before a `begin`.
         */
        fun identity(): Boolean
        /** "Delete all" was tapped and the server has not yet answered. */
        var deleteAllPending: Boolean
        /** When the first version with the upload first ran here: days started before it are never sent. */
        fun since(): Long
        fun network(): UploadRules.Network
        fun now(): Long
        /** Where the gzipped samples are put for the time of the upload. */
        fun tmpDir(): File
        /** The last epoch day the switch was found off (and the `off` event sent): not asked again that day. */
        var offDay: Long
        /** A `dayrec_upload` event; a `failed` one is also an error report by its reason. */
        fun event(props: Map<String, Any>)
    }

    class Outcome(val waitsForWifi: Boolean)

    fun run(): Outcome = synchronized(LOCK) {
        var waitsForWifi = false
        if (env.recording()) return Outcome(false)
        // before any upload: a day recorded after "delete all" must not be caught by it
        if (env.deleteAllPending) {
            if (env.hasSession() && runCatching { api.deleteAll() }.isFailure) return Outcome(false)
            env.deleteAllPending = false
            marks().filter { !UploadMark.dayOf(it).exists() }.forEach { it.delete() }
        }
        if (env.hasSession()) deleteGone()
        if (env.offDay == env.now() / DAY_MS) return Outcome(false)
        for (day in store.days()) {
            if (env.recording()) break
            when (one(day)) {
                Step.NEXT -> {}
                Step.WAIT_WIFI -> waitsForWifi = true
                Step.STOP -> break
            }
        }
        Outcome(waitsForWifi)
    }

    private fun marks() = store.dir.listFiles { f -> f.isFile && f.name.endsWith(UploadMark.SUFFIX) }.orEmpty()

    /** A mark whose day is gone: the user deleted it. Asked until the server answers. */
    private fun deleteGone() {
        for (m in marks()) {
            if (env.recording()) return
            if (UploadMark.dayOf(m).exists()) continue
            val mark = UploadMark.read(m)
            if (mark == null || runCatching { api.delete(mark.recId) }.isSuccess) m.delete()
        }
    }

    private enum class Step { NEXT, WAIT_WIFI, STOP }

    private fun one(day: File): Step {
        val startedAt = day.name.removePrefix("day-").removeSuffix(".jsonl").toLongOrNull() ?: return Step.NEXT
        if (startedAt < env.since()) return Step.NEXT // before_version: no mark, nothing
        val markFile = UploadMark.of(day)
        var mark = UploadMark.read(markFile)
        if (mark?.sent == true) return Step.NEXT
        val result = DayStore.resultOf(day)
        // finished: closed on purpose (or by finishCut) and analysed
        if (!result.isFile || store.isCut(day)) return Step.NEXT
        if (mark != null && env.now() < mark.notBefore) return Step.NEXT

        val moments = DayStore.momentsOf(day).takeIf { it.isFile }
        val gz = File(env.tmpDir().also { it.mkdirs() }, day.name + ".gz")
        try {
            val kb = try {
                GZIPOutputStream(gz.outputStream()).use { out -> day.inputStream().use { it.copyTo(out) } }
                ((gz.length() + result.length() + (moments?.length() ?: 0L) + 1023) / 1024).toInt()
            } catch (_: IOException) {
                val m = mark ?: UploadMark.fresh()
                fail(markFile, m.copy(attempts = m.attempts + 1), 0, "file")
                return Step.NEXT
            }
            var m = mark ?: UploadMark.fresh()
            val network = env.network()
            when (UploadRules.decide(false, true, false, UploadRules.Flag.ON, kb, network, m.attempts)) {
                UploadRules.Decision.WAIT_WIFI -> { waiting(markFile, m, "wait_wifi", kb); return Step.WAIT_WIFI }
                UploadRules.Decision.WAIT_CONN -> { waiting(markFile, m, "no_conn", kb); return Step.STOP }
                UploadRules.Decision.UPLOAD -> {}
                else -> return Step.NEXT
            }
            if (env.recording()) return Step.STOP
            m = m.copy(attempts = m.attempts + 1)
            m.write(markFile) // before the first request: whatever happens next, a delete on the phone reaches the server
            return send(markFile, m, startedAt, kb, gz, result, moments)
        } finally {
            gz.delete()
        }
    }

    private fun send(markFile: File, m: UploadMark, startedAt: Long, kb: Int, gz: File, result: File, moments: File?): Step {
        val t0 = env.now()
        try {
            // fail closed: no identity and no upload unless the switch says yes; `begin` still has the last word
            if (!api.enabled()) throw ServerError("off", 409)
            if (!env.identity()) throw ServerError("no_session", 401)
            val urls = api.begin(m.recId, startedAt, kb)
            val files = listOfNotNull(
                Triple("samples", gz, "application/gzip"),
                Triple("analysis", result, "application/json"),
                moments?.let { Triple("moments", it, "application/json") },
            )
            for ((key, file, type) in files) {
                if (env.recording()) return Step.STOP // begin again, with the same id, at the next pass
                val url = urls[key] ?: return failed(markFile, m, kb, "server", t0)
                if (api.put(url, file, type) !in 200..299) return failed(markFile, m, kb, "put", t0)
            }
            if (env.recording()) return Step.STOP
            api.done(m.recId)
            m.copy(sent = true, notBefore = 0L).write(markFile)
            env.event(props("ok", m, kb) + ("ms" to (env.now() - t0)))
            return Step.NEXT
        } catch (e: ServerError) {
            return when (e.code) {
                "off" -> {
                    // the try did not count: nothing was wrong with the recording
                    m.copy(attempts = m.attempts - 1).write(markFile)
                    val today = env.now() / DAY_MS
                    if (env.offDay != today) { env.offDay = today; env.event(props("off", m, kb)) }
                    Step.STOP
                }
                "too_big" -> {
                    m.copy(sent = true).write(markFile)
                    env.event(props("too_big", m, kb))
                    Step.NEXT
                }
                "rate_limited" -> { failed(markFile, m, kb, "rate", t0, wait = DAY_MS); Step.STOP }
                "not_yours" -> { failed(markFile, m.copy(recId = UploadMark.fresh().recId), kb, "not_yours", t0); Step.NEXT }
                "incomplete", "not_found" -> failed(markFile, m, kb, "incomplete", t0)
                "no_session" -> { failed(markFile, m, kb, "not_signed_in", t0); Step.STOP }
                else -> failed(markFile, m, kb, if (e.status == 429) "rate" else "server", t0)
            }
        } catch (e: IOException) {
            val timeout = generateSequence<Throwable>(e) { it.cause }.any { it is SocketTimeoutException }
            failed(markFile, m, kb, if (timeout) "timeout" else "network", t0)
            return Step.STOP // no answer: the other days would get none either
        } catch (_: Exception) {
            return failed(markFile, m, kb, "unknown", t0)
        }
    }

    private fun failed(markFile: File, m: UploadMark, kb: Int, reason: String, t0: Long, wait: Long = 0L): Step {
        fail(markFile, m, kb, reason, env.now() - t0, wait)
        return Step.NEXT
    }

    private fun fail(markFile: File, m: UploadMark, kb: Int, reason: String, ms: Long = 0L, wait: Long = 0L) {
        m.copy(notBefore = env.now() + maxOf(wait, UploadRules.backoffMs(m.attempts))).write(markFile)
        env.event(props("failed", m, kb) + mapOf("reason" to reason, "ms" to ms))
    }

    /** `wait_wifi` and `no_conn`: at most once a day per recording. */
    private fun waiting(markFile: File, m: UploadMark, result: String, kb: Int) {
        val today = env.now() / DAY_MS
        if (m.waitDay != today) env.event(props(result, m, kb))
        m.copy(waitDay = today).write(markFile)
    }

    /** No `rec_id`: an event must not be linkable to a person through the server's row (architect, follow-up 4). */
    private fun props(result: String, m: UploadMark, kb: Int): Map<String, Any> =
        mapOf("result" to result, "attempts" to m.attempts, "kb" to (kb + 50) / 100 * 100)

    private companion object {
        val LOCK = Any()
        const val DAY_MS = 86_400_000L
    }
}
