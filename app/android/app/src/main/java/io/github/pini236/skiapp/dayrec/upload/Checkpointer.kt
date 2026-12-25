package io.github.pini236.skiapp.dayrec.upload

import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.Disclosure
import io.github.pini236.skiapp.server.ServerError
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.SocketTimeoutException
import java.security.MessageDigest

/**
 * One checkpoint of the recording going on (server/CONTRACT.md, "Checkpoints"): the summary of the day so far with
 * `health.end` `running`, so a day lost with the phone still leaves what was skied. The rules are the server's
 * (docs/handoff/2026-12-24-dayrec-checkpoints/APP-RULES.md): a try that fails is dropped until the next tick, and nothing
 * here changes the final summary's mark ([UploadMark]); they share only the recording's id ([CheckpointBook]).
 *
 * It never touches the recorder: the day's file is opened to read, its own notes are in another folder, and the only lock
 * is [Uploader.LOCK], which the recorder never takes (CheckpointerTest holds it to that). The lock is what keeps a
 * checkpoint in the air from landing after the delete of the same recording.
 */
class Checkpointer(
    private val book: CheckpointBook,
    private val api: Uploader.Api,
    private val env: Env,
    /** The analysis result (ResultJson) of the day so far; null: the analysis is not loaded yet, so this tick is skipped. */
    private val analyse: (DayLog.Day) -> JSONObject?,
) {
    interface Env {
        /** The acceptance of the recording card, or null: then nothing is asked, made or sent ([Uploader.Env.accepted]). */
        fun accepted(): Disclosure.Accepted?
        /** The day being recorded now, or null (the recorder's own field, only read). */
        fun current(): File?
        /**
         * The identity it is sent under: the session there is, or an anonymous one made now (once per install). False: none, and
         * none may be made. Asked only when a summary is ready to go, so the first due checkpoint makes it (architect, follow-up 13).
         */
        fun identity(): Boolean
        fun since(): Long
        fun online(): Boolean
        fun now(): Long
        val everyMs: Long
        /** When the last try was (epoch ms), over process deaths: never two within [everyMs]. */
        var lastTry: Long
        /** The epoch day (UTC) the switch was found off, by a checkpoint or by a final summary: not asked again that day. */
        var offDay: Long
        /** The epoch day (UTC) the server said `rate_limited` to a checkpoint. */
        var rateDay: Long
        fun event(props: Map<String, Any>)
    }

    fun run(): Unit = synchronized(Uploader.LOCK) {
        val day = env.current() ?: return
        val now = env.now()
        val today = now / DAY_MS
        if (env.lastTry in (now - env.everyMs + 1)..now) return
        if (env.offDay == today || env.rateDay == today || !env.online()) return
        val startedAt = day.name.removePrefix("day-").removeSuffix(".jsonl").toLongOrNull() ?: return
        if (startedAt < env.since()) return
        val accepted = env.accepted()?.takeIf { Disclosure.sends(it, startedAt) } ?: return
        if (UploadMark.of(day).exists()) return // its final summary is on its way, or sent
        var page = book.read(day) ?: CheckpointBook.Page(UploadMark.fresh().recId)
        if (page.stopped) return
        env.lastTry = now
        try {
            if (!api.enabled()) { env.offDay = today; return }
            val log = snapshot(day)
            if (!log.cut) return // it ended meanwhile: the final summary is next
            val result = if (log.points.isEmpty()) null else analyse(log) ?: return
            val summary = DaySummary.of(result, "running", log.points.size, log.mode)
            val print = print(summary)
            if (print == page.taken) return
            if (gone(day)) return // ended or deleted while the summary was made
            try {
                if (!env.identity()) { failed(day, page, "not_signed_in", now); return }
            } catch (e: ServerError) {
                // the sign-in's own answer, not the summary's: this checkpoint is skipped and the next tick asks again
                failed(day, page, if (e.status == 429) "rate" else "server", now)
                return
            }
            if (gone(day)) return // or while the identity was made
            book.write(day, page) // before the request: whatever happens next, the final summary and a delete have the id
            val t0 = env.now()
            api.put(page.recId, DaySummary.dayOf(startedAt, log.tz), summary, accepted.version)
            val first = !page.told
            book.write(day, page.copy(taken = print, told = true))
            if (first) env.event(mapOf("result" to "ok", "phase" to "running", "ms" to (env.now() - t0)))
        } catch (e: ServerError) {
            when (e.code) {
                "off" -> { env.offDay = today; return }
                "bad_shape", "invalid_input" -> { page = page.copy(stopped = true); failed(day, page, "bad_shape", now) }
                "rate_limited" -> { env.rateDay = today; failed(day, page, "rate", now) }
                "not_yours" -> failed(day, page.copy(recId = UploadMark.fresh().recId, taken = null), "not_yours", now)
                "no_session", "not_signed_in" -> failed(day, page, "not_signed_in", now)
                else -> failed(day, page, if (e.status == 429) "rate" else "server", now)
            }
        } catch (e: IOException) {
            val timeout = generateSequence<Throwable>(e) { it.cause }.any { it is SocketTimeoutException }
            // no answer from the server ([io.github.pini236.skiapp.server.Offline]) or the day's file could not be read
            failed(day, page, if (timeout) "timeout" else if (e is io.github.pini236.skiapp.server.Offline) "network" else "file", now)
        } catch (_: Exception) {
            failed(day, page, "unknown", now)
        }
    }

    private fun gone(day: File) = env.current() != day || !day.isFile

    /** Dropped until the next tick; reported once per recording and reason. */
    private fun failed(day: File, page: CheckpointBook.Page, reason: String, t0: Long) {
        book.write(day, page.copy(reasons = page.reasons + reason))
        if (reason !in page.reasons) env.event(mapOf("result" to "failed", "phase" to "running", "reason" to reason, "ms" to (env.now() - t0)))
    }

    private fun print(summary: JSONObject): String =
        MessageDigest.getInstance("SHA-256").digest(summary.toString().toByteArray()).joinToString("") { "%02x".format(it) }

    companion object {
        private const val DAY_MS = 86_400_000L

        /** The day so far, read line by line from a file that is still being written; a last line without its end is dropped. */
        fun snapshot(day: File): DayLog.Day = day.inputStream().buffered(1 shl 16).use { s ->
            DayLog.parse(sequence {
                val line = ByteArrayOutputStream(512)
                while (true) {
                    val b = s.read()
                    if (b < 0) break
                    if (b == '\n'.code) { yield(line.toString("UTF-8")); line.reset() } else line.write(b)
                }
            })
        }
    }
}
