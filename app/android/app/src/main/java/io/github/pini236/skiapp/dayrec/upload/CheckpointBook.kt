package io.github.pini236.skiapp.dayrec.upload

import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * What is remembered about the checkpoints of a recording ([Checkpointer]), one small file per day, in a folder of its own
 * ([dir], never the recorder's): the random id its row has on the server, and what was sent. The final summary takes the id
 * from here ([Uploader]), so a recording is one row; a page whose day is gone is a recording the user deleted, and the
 * uploader asks the server to delete its row. Touched only under [Uploader.LOCK].
 */
class CheckpointBook(private val dir: File) {
    data class Page(
        val recId: String,
        /** The fingerprint of the last summary the server took; an unchanged one is not sent again. */
        val taken: String? = null,
        /** The server answered `bad_shape`: no more checkpoints of this recording (its final summary is still sent). */
        val stopped: Boolean = false,
        /** The first `ok` event went out. */
        val told: Boolean = false,
        /** The failure reasons already reported for this recording. */
        val reasons: Set<String> = emptySet(),
    )

    private fun file(day: File) = File(dir, day.name.removeSuffix(".jsonl") + ".json")

    fun read(day: File): Page? = runCatching {
        val o = JSONObject(file(day).readText())
        val reasons = o.optJSONArray("reasons") ?: JSONArray()
        Page(o.getString("rec_id"), o.optString("taken").ifEmpty { null }, o.optBoolean("stopped"), o.optBoolean("told"),
            (0 until reasons.length()).map { reasons.getString(it) }.toSet())
    }.getOrNull()

    fun write(day: File, p: Page) {
        dir.mkdirs()
        val f = file(day)
        val tmp = File(dir, f.name + ".tmp")
        tmp.writeText(JSONObject().put("rec_id", p.recId).put("taken", p.taken ?: "").put("stopped", p.stopped).put("told", p.told)
            .put("reasons", JSONArray(p.reasons.toList())).toString())
        if (!tmp.renameTo(f)) { f.delete(); tmp.renameTo(f) }
    }

    fun forget(day: File) { file(day).delete() }

    /** The days that have a page, as they are named in [days] (the recorder's folder; only names, nothing is opened). */
    fun days(days: File): List<File> = dir.list().orEmpty().filter { it.endsWith(".json") }.sorted().map { File(days, it.removeSuffix(".json") + ".jsonl") }

    fun isEmpty() = days(dir).isEmpty()
}
