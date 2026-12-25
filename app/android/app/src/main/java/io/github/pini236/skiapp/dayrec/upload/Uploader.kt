package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Disclosure
import io.github.pini236.skiapp.server.ServerError
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.SocketTimeoutException

/**
 * One pass over the finished days: sends one small summary per recording ([DaySummary]) and deletes on the server what
 * the user deleted on the phone. It only reads the recorder's files, and does nothing at all while a recording is
 * active: nothing is opened and nothing is sent (it looks again before every file and every request).
 *
 * Everything it needs from the phone comes through [Env] and from the server through [Api], so the whole flow runs in
 * unit tests (UploaderTest).
 *
 * The checkpoints sent during the recording ([Checkpointer]) leave only the recording's id for it, in [book].
 *
 * Threads (qa/system-boundaries.md): [run] is called on WorkManager's threads, possibly by two works at once; it is
 * locked on [LOCK], so one pass runs at a time.
 */
class Uploader(private val store: DayStore, private val api: Api, private val env: Env, private val book: CheckpointBook? = null) {

    /** The server, as server/CONTRACT.md has it. [ServerError] is an answer; [IOException] is no readable answer. */
    interface Api {
        /**
         * The public switch (`GET dayrec_config`, field `summary`; no session): asked before anything that would make an
         * identity. Throws when there is no readable answer: nothing is sent then.
         */
        fun enabled(): Boolean
        /** `dayrec_day_put`: one row per [recId], replaced when sent again. [disclosure]: the version of the card that was accepted. */
        fun put(recId: String, day: String, summary: JSONObject, disclosure: Int)
        fun delete(recId: String)
        fun deleteAll()
    }

    interface Env {
        /** The acceptance of the recording card, or null: then nothing is sent and no identity is made; the days wait, nothing fails. */
        fun accepted(): Disclosure.Accepted?
        /** A recording is active (the recorder's own flag, only read). */
        fun recording(): Boolean
        /** There is a session now (stored; no request). Deletes go only with one. */
        fun hasSession(): Boolean
        /**
         * The identity a finished, waiting day is sent under: the session there is, or an anonymous one made now (once
         * per install). False: none, and none may be made. Asked only just before a `put`.
         */
        fun identity(): Boolean
        /** "Delete all" was tapped and the server has not yet answered. */
        var deleteAllPending: Boolean
        /** When the first version that sends summaries first ran here: days started before it are never sent. */
        fun since(): Long
        fun online(): Boolean
        fun now(): Long
        /** The last epoch day the switch was found off (and the `off` event sent): not asked again that day. */
        var offDay: Long
        /** A `dayrec_upload` event; a `failed` one is also an error report by its reason. */
        fun event(props: Map<String, Any>)
    }

    fun run(): Unit = synchronized(LOCK) {
        if (env.recording()) return
        // before any upload: a day recorded after "delete all" must not be caught by it
        if (env.deleteAllPending) {
            if (env.hasSession() && runCatching { api.deleteAll() }.isFailure) return
            env.deleteAllPending = false
            marks().filter { !UploadMark.dayOf(it).exists() }.forEach { it.delete() }
            book?.days(store.dir)?.filter { !it.exists() }?.forEach { book.forget(it) }
        }
        if (env.hasSession()) deleteGone()
        if (env.offDay == env.now() / DAY_MS) return
        for (day in store.days()) {
            if (env.recording() || one(day) == Step.STOP) break
        }
    }

    private fun marks() = store.dir.listFiles { f -> f.isFile && f.name.endsWith(UploadMark.SUFFIX) }.orEmpty()

    /** A mark whose day is gone: the user deleted it. Asked until the server answers. */
    private fun deleteGone() {
        // deleted before its final summary was tried: only the checkpoints' page knows the id
        for (day in book?.days(store.dir).orEmpty()) {
            if (env.recording()) return
            if (day.exists()) continue
            val id = if (UploadMark.of(day).exists()) null else book!!.read(day)?.recId
            if (id == null || runCatching { api.delete(id) }.isSuccess) book!!.forget(day)
        }
        for (m in marks()) {
            if (env.recording()) return
            if (UploadMark.dayOf(m).exists()) continue
            val mark = UploadMark.read(m)
            if (mark == null || runCatching { api.delete(mark.recId) }.isSuccess) m.delete()
        }
    }

    private enum class Step { NEXT, STOP }

    private fun one(day: File): Step {
        val startedAt = day.name.removePrefix("day-").removeSuffix(".jsonl").toLongOrNull() ?: return Step.NEXT
        if (startedAt < env.since()) return Step.NEXT // before this version: no mark, nothing
        // not accepted, or recorded before the acceptance (that day stays on the phone for good): no mark, no event, no request
        val accepted = env.accepted()?.takeIf { Disclosure.sends(it, startedAt) } ?: return Step.NEXT
        val markFile = UploadMark.of(day)
        val mark = UploadMark.read(markFile)
        val result = DayStore.resultOf(day)
        if (mark?.sent == true && !(mark.partial && result.isFile)) return Step.NEXT
        // finished: closed on purpose, or by finishCut
        if (store.isCut(day)) return Step.NEXT
        // just closed and not yet analysed (finishCut computes the result after it closes the file): wait
        if (!result.isFile && env.now() - day.lastModified() < SETTLE_MS) return Step.NEXT
        if (mark != null && env.now() < mark.notBefore) return Step.NEXT
        var m = mark ?: book?.read(day)?.let { UploadMark(it.recId) } ?: UploadMark.fresh()
        if (!env.online()) {
            waiting(markFile, m, "no_conn")
            return Step.STOP
        }
        if (env.recording()) return Step.STOP
        val tz: String?
        val summary: JSONObject
        val partial: Boolean
        try {
            tz = day.bufferedReader().use { r -> r.readLine()?.let { runCatching { JSONObject(it).optString("tz") }.getOrNull() } }
            val json = result.takeIf { it.isFile }?.let { runCatching { JSONObject(it.readText()) }.getOrNull() }
            partial = json == null
            summary = if (json != null) DaySummary.of(json, endReason(day)) else DayLog.read(day).let {
                DaySummary.of(null, it.endReason, it.points.size, it.mode)
            }
        } catch (_: Exception) {
            fail(markFile, m.copy(attempts = m.attempts + 1), "file")
            return Step.NEXT
        }
        m = m.copy(attempts = m.attempts + 1, sent = false, partial = partial)
        m.write(markFile) // before the request: whatever happens next, a delete on the phone reaches the server
        return send(markFile, m, DaySummary.dayOf(startedAt, tz), summary, accepted.version)
    }

    /** The reason in the closing line, read from the file's tail only (the day itself can be large). */
    private fun endReason(day: File): String? {
        val tail = String(DayLog.lastBytes(day, 512), Charsets.UTF_8)
        for (line in tail.split('\n').asReversed()) {
            val o = runCatching { JSONObject(line) }.getOrNull() ?: continue
            when (o.optString("ev")) {
                "stop" -> return o.optString("reason").ifEmpty { null }
                "full" -> return "full"
            }
        }
        return null
    }

    private fun send(markFile: File, m: UploadMark, day: String, summary: JSONObject, disclosure: Int): Step {
        val t0 = env.now()
        try {
            // fail closed: no identity and nothing sent unless the switch says yes; the action still has the last word
            if (!api.enabled()) throw ServerError("off", 409)
            if (!env.identity()) throw ServerError("no_session", 401)
            if (env.recording()) return Step.STOP // again, with the same id, at the next pass
            api.put(m.recId, day, summary, disclosure)
            m.copy(sent = true, notBefore = 0L).write(markFile)
            book?.forget(UploadMark.dayOf(markFile)) // the mark has the id now, and no checkpoint follows
            env.event(props("ok", m) + ("ms" to (env.now() - t0)))
            return Step.NEXT
        } catch (e: ServerError) {
            return when (e.code) {
                "off" -> {
                    // the try did not count: nothing was wrong with the recording
                    m.copy(attempts = m.attempts - 1).write(markFile)
                    val today = env.now() / DAY_MS
                    if (env.offDay != today) { env.offDay = today; env.event(props("off", m)) }
                    Step.STOP
                }
                "bad_shape", "invalid_input" -> {
                    val never = m.copy(sent = true, partial = false)
                    never.write(markFile)
                    env.event(props("failed", never) + mapOf("reason" to "bad_shape", "ms" to (env.now() - t0)))
                    Step.NEXT
                }
                "rate_limited" -> { failed(markFile, m, "rate", t0, wait = DAY_MS); Step.STOP }
                "not_yours" -> failed(markFile, m.copy(recId = UploadMark.fresh().recId), "not_yours", t0)
                "no_session", "not_signed_in" -> { failed(markFile, m, "not_signed_in", t0); Step.STOP }
                else -> failed(markFile, m, if (e.status == 429) "rate" else "server", t0)
            }
        } catch (e: IOException) {
            val timeout = generateSequence<Throwable>(e) { it.cause }.any { it is SocketTimeoutException }
            failed(markFile, m, if (timeout) "timeout" else "network", t0)
            return Step.STOP // no answer: the other days would get none either
        } catch (_: Exception) {
            return failed(markFile, m, "unknown", t0)
        }
    }

    private fun failed(markFile: File, m: UploadMark, reason: String, t0: Long, wait: Long = 0L): Step {
        fail(markFile, m, reason, env.now() - t0, wait)
        return Step.NEXT
    }

    private fun fail(markFile: File, m: UploadMark, reason: String, ms: Long = 0L, wait: Long = 0L) {
        m.copy(sent = false, notBefore = env.now() + maxOf(wait, UploadRules.backoffMs(m.attempts))).write(markFile)
        env.event(props("failed", m) + mapOf("reason" to reason, "ms" to ms))
    }

    /** `no_conn`: at most once a day per recording. */
    private fun waiting(markFile: File, m: UploadMark, result: String) {
        val today = env.now() / DAY_MS
        if (m.waitDay != today) env.event(props(result, m))
        m.copy(waitDay = today).write(markFile)
    }

    /** No `rec_id`: an event must not be linkable to a person through the server's row (architect, follow-up 4). */
    private fun props(result: String, m: UploadMark): Map<String, Any> = mapOf("result" to result, "attempts" to m.attempts)

    internal companion object {
        /** One pass or one checkpoint at a time. The recorder never takes it. */
        val LOCK = Any()
        private const val DAY_MS = 86_400_000L
        private const val SETTLE_MS = 600_000L
    }
}
