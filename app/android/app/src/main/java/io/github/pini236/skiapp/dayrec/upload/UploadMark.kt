package io.github.pini236.skiapp.dayrec.upload

import org.json.JSONObject
import java.io.File
import java.util.UUID

/**
 * The sender's own note beside a day, `day-<startedAt>.upload.json`: the recording's random id, whether its summary is
 * sent, the tries. The day, analysis and moments files are never written. It does not end in `.jsonl`, so it is not a day.
 *
 * It is also the delete queue: the app's delete removes the day's files and not this one, so a mark without its day is a
 * recording the user deleted, and the uploader asks the server to delete it ([Uploader]) until it answers.
 */
data class UploadMark(
    val recId: String,
    /** Sent, or the server answered `bad_shape`: not tried again. */
    val sent: Boolean = false,
    val attempts: Int = 0,
    /** Not before this time (epoch ms): the back-off after a failed try. */
    val notBefore: Long = 0L,
    /** The last day (epoch day) a waiting event was sent for this recording. */
    val waitDay: Long = 0L,
    /** What was sent had no analysis result: sent again (the same id, the same row) if a result appears. */
    val partial: Boolean = false,
) {
    fun write(file: File) {
        val tmp = File(file.parentFile, file.name + ".tmp")
        tmp.writeText(JSONObject().put("rec_id", recId).put("sent", sent).put("attempts", attempts)
            .put("not_before", notBefore).put("wait_day", waitDay).put("partial", partial).toString())
        if (!tmp.renameTo(file)) { file.delete(); tmp.renameTo(file) }
    }

    companion object {
        const val SUFFIX = ".upload.json"

        fun of(day: File) = File(day.parentFile, day.name.removeSuffix(".jsonl") + SUFFIX)
        fun dayOf(mark: File) = File(mark.parentFile, mark.name.removeSuffix(SUFFIX) + ".jsonl")
        fun fresh() = UploadMark(UUID.randomUUID().toString())

        fun read(file: File): UploadMark? = runCatching {
            val o = JSONObject(file.readText())
            UploadMark(o.getString("rec_id"), o.optBoolean("sent"), o.optInt("attempts"), o.optLong("not_before"), o.optLong("wait_day"), o.optBoolean("partial"))
        }.getOrNull()
    }
}
