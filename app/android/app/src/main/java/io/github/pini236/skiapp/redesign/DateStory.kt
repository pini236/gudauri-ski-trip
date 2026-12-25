package io.github.pini236.skiapp.redesign

import android.content.Context
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.Moments
import io.github.pini236.skiapp.dayrec.ui.StoryData
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * The one story of a date with several recordings (board DD55), put together every time it is shown from the moments that were
 * saved with each recording. It writes nothing, and never runs the moments' counters or reads the history.
 *
 * A saved moment speaks about one recording, and in the story it speaks about the whole day. So a "best of the day" is the best
 * of them all, once; a sum is of the whole date, from the results; and what was only true of one recording and cannot be said of
 * the date from what is saved is left out ([DROPPED]).
 *
 * [of] is a port of tools/dayrec/daymedia.py, where the rules are written, and a pure function: the files are read by [saved] and
 * [rules], outside it. The cases are tools/fixtures/day-media.json.
 */
internal object DateStory {
    /**
     * `flow`: the halves of one recording. `vs_day` and the records of a whole day: one recording against others, where the
     * recording before may be of the same date (the records screen has the biggest dates).
     */
    val DROPPED = setOf("flow", "vs_day")
    private val DAY_RECORDS = setOf("drop_m", "descents", "ski_dist_m")

    /** The moments saved beside [f], as they are. The end of the trip is chosen here, over the date ([MomentsStore.shown] does it for one recording). */
    fun saved(f: File): StoryData? = runCatching { StoryData.of(JSONObject(DayStore.momentsOf(f).readText())) }.getOrNull()

    /** The numbers of the moments, as the engine has them. */
    fun rules(ctx: Context): JSONObject? = runCatching { JSONObject(ctx.assets.open("data/dayrec-params.json").bufferedReader().use { it.readText() }).getJSONObject("moments") }.getOrNull()

    private class Of(val id: String, val key: String, val t: Long, val p: JSONObject)

    private fun list(a: JSONArray?) = (0 until (a?.length() ?: 0)).map { a!!.getJSONObject(it) }
    private fun strings(a: JSONArray?) = (0 until (a?.length() ?: 0)).map { a!!.getString(it) }
    private fun secs(s: JSONObject) = Math.rint((s.getLong("t1") - s.getLong("t0")) / 1000.0).toLong()
    private fun minutes(s: Double) = Math.rint(s / 60.0).toLong()

    /** Whether film, story and share are offered: every recording is analysed or failed, none is being made, and there is a line to show. */
    fun ready(inDay: List<DaysByDate.Rec>, numbers: DayScreen.Numbers?) =
        DayScreen.whole(inDay) && inDay.none { it.state == DaysByDate.State.RUNNING } && numbers != null && !numbers.holeOnly

    /**
     * The story of the recordings [inDay] ([DayScreen.inDay]), from the analysis [results] and the [saved] moments by recording. Null
     * while the date is not [ready], and when an analysed recording has no saved moments (it was cut and not closed): "of the
     * day" could be false. A failed one has none and holds nothing.
     */
    fun of(inDay: List<DaysByDate.Rec>, results: Map<String, JSONObject>, saved: Map<String, StoryData?>, numbers: DayScreen.Numbers?, M: JSONObject): StoryData? {
        val ids = inDay.filter { it.state == DaysByDate.State.OK }.map { it.id }
        if (numbers == null || !ready(inDay, numbers) || ids.any { saved[it] == null }) return null
        val all = ids.flatMap { id -> saved.getValue(id)!!.items.map { Of(id, it.getString("key"), it.getLong("t"), it.getJSONObject("p")) } }
        val by = all.groupBy { it.key }
        fun of(key: String) = by[key].orEmpty()
        val segs = ids.associateWith { id -> DayScreen.segsOf(results.getValue(id)).groupBy { it.optString("type") } }
        fun descents(id: String) = segs.getValue(id)["descent"].orEmpty()
        fun queues(id: String) = segs.getValue(id)["stop"].orEmpty().filter { it.optString("kind") == "queue" }
        val downs = ids.flatMap(::descents)
        val queueS = ids.flatMap(::queues).map(::secs)
        val end = inDay.maxOf { DayScreen.span(it).last }
        val out = ArrayList<Moments.Item>()
        fun add(x: Of, t: Long = x.t, change: JSONObject.() -> Unit = {}) { out += Moments.Item(x.key, t, JSONObject(x.p.toString()).apply(change)) }

        // kept as they are: each is about its own moment
        for (k in listOf("fall", "offpiste")) of(k).forEach { add(it) }
        of("all_color").distinctBy { it.p.getString("color") }.forEach { add(it) }

        // the best of the day, the first of equal ones, once
        of("fastest").firstOrNull { it.id == numbers.maxId }?.let { x ->
            add(x) {
                if (has("nth")) {
                    val nth = getInt("nth") + ids.takeWhile { it != x.id }.sumOf { descents(it).size }
                    put("nth", nth).put("of", downs.size).put("when", if (2 * nth <= downs.size) "early" else "late")
                }
            }
        }
        of("longest_descent").maxByOrNull { it.p.getDouble("dist_m") }?.let { add(it) }
        of("queue").maxByOrNull { it.p.getLong("s") }?.let { add(it) { put("total_s", queueS.sum()).put("count", queueS.size) } }
        of("steepest").maxByOrNull { it.p.getInt("deg") }?.let { x -> add(x) { put("ever", of("steepest").any { it.p.getInt("deg") == x.p.getInt("deg") && it.p.optBoolean("ever") }) } }

        // the first of the day, whichever recording it is in
        for ((_, xs) in of("first_color").groupBy { it.p.getString("color") }) add(xs.minByOrNull { it.t }!!) {
            put("first_ever", xs.any { it.p.optBoolean("first_ever") }).put("n", xs.sumOf { it.p.optInt("n") }).put("day_n", xs.minOf { it.p.optInt("day_n", 1) })
        }
        of("new_runs").let { xs -> xs.minByOrNull { it.t }?.let { x -> add(x) { put("runs", JSONArray(xs.flatMap { strings(it.p.optJSONArray("runs")) }.distinct())).put("done", xs.maxOf { it.p.optInt("done") }) } } }

        // a record of one descent: the greatest, against what was the best before the date
        for ((what, xs) in of("record").groupBy { it.p.getString("what") }) if (what !in DAY_RECORDS) add(xs.maxByOrNull { it.p.getDouble("value") }!!) { put("before", xs.minOf { it.p.getDouble("before") }) }

        // the sums of the date
        of("drop_compare").firstOrNull()?.let { x ->
            val drop = numbers.dropM; val lo = M.getJSONArray("drop_times").getDouble(0); val hi = M.getJSONArray("drop_times").getDouble(1)
            list(M.getJSONArray("drop_refs")).firstOrNull { drop / it.getDouble("m") in lo..hi }?.let { r -> add(x, end) { put("ref", r.getString("id")).put("times", Math.rint(drop / r.getDouble("m") * 10) / 10).put("drop_m", drop) } }
        }
        of("time_split").firstOrNull()?.let { x ->
            fun stat(k: String) = ids.sumOf { results.getValue(it).optJSONObject("stats")?.optDouble(k, 0.0) ?: 0.0 }
            add(x, end) { put("ski", minutes(stat("ski_s"))).put("lift_min", minutes(stat("lift_s"))).put("queue", minutes(queueS.sum().toDouble())) }
        }
        // the favourite run, counted over the date
        of("favorite").map { x -> x to downs.filter { Moments.mainRuns(it, 1).firstOrNull() == x.p.getString("run") } }.maxByOrNull { it.second.size }?.let { (x, mine) ->
            if (mine.size >= M.getJSONObject("insights").getDouble("favorite_share") * downs.size) add(x, mine.minOf { it.getLong("t0") }) { put("n", mine.size).put("of", downs.size) }
        }

        // when the queues are short is known only when all of them are in one recording
        val oneQueued = ids.count { queues(it).isNotEmpty() } <= 1
        if (oneQueued) of("queue_pattern").firstOrNull()?.let { add(it) }
        // tomorrow: the last one said, if it is still true of the whole date: no recording of it, so no later one, skied the run
        of("tomorrow").lastOrNull()?.let { x ->
            val done = downs.flatMap { s -> list(s.optJSONArray("legs")).flatMap { strings(it.optJSONArray("runs")) } }.toSet()
            val rides = segs.values.flatMap { it["lift"].orEmpty() }.filter { !it.isNull("name") }.groupingBy { it.optString("name") }.eachCount()
            val holds = when (x.p.optString("kind")) {
                "new_run" -> x.p.optString("run") !in done && rides[x.p.optString("lift")] == rides.values.maxOrNull()
                "finish_color" -> strings(x.p.optJSONArray("runs")).none { it in done }
                else -> oneQueued
            }
            if (holds) add(x, end)
        }
        // the end of the trip is said once, by the last recording that has it
        of("trip").lastOrNull()?.let { add(it, end) }

        val c = Moments.choose(out, M)
        // a day record that is not told still says what kind of day it was
        val kind = of("record").filter { it.p.getString("what") in DAY_RECORDS }.map { Moments.Item(it.key, it.t, it.p) }
        return StoryData(c.items.map { it.json() }, c.story, c.share, Moments.theme(c.items + kind, downs.size, M))
    }
}
