package io.github.pini236.skiapp.dayrec.upload

import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneId
import kotlin.math.floor

/**
 * The `summary` of `dayrec_day_put`, from the analysis result and the reason the recording ended. A port of
 * tools/dayrec/summary.py, whose head has the rules; the shared cases are tools/fixtures/dayrec-summary.json
 * (DaySummaryTest). Pure: nothing here reads a file, and nothing with a position or a time of day comes out.
 */
object DaySummary {
    private val ENDS = setOf("user", "idle", "outside", "crash_recovery", "full", "auto", "running")
    private val CLEAN_ENDS = setOf("user", "auto")
    // the server's own patterns (dayrec_allow.mjs): a key it would refuse is left out, so the rest of the day still arrives
    private val LIFT = Regex("[0-9]{1,12}")
    private val PISTE = Regex("[A-Za-z0-9][A-Za-z0-9 .-]{0,39}")
    private const val SECONDS = 86_400L
    private const val COUNT = 10_000L
    private const val METRES = 200_000L
    private const val KMH = 200L
    private const val MAX_ITEMS = 200
    private const val MAX_KEYS = 8
    private const val MAX_BYTES = 12_000

    private class Item(val k: String, val n: List<String>, val t0: Long, val t1: Long)

    /** [endReason] `running`: a checkpoint, the day so far ([Checkpointer]). [points] and [mode] are read only when there is no [result]. */
    fun of(result: JSONObject?, endReason: String?, points: Int = 0, mode: String? = null): JSONObject {
        val end = endReason?.takeIf { it in ENDS } ?: "unknown"
        val health = JSONObject().put("end", end)
        if (result == null) {
            health.put("analysis", if (points == 0) "no_points" else "failed").put("points", whole(points.toDouble(), SECONDS))
            if (mode == "day" || mode == "run") health.put("mode", mode)
            return JSONObject().put("v", 1).put("health", health).put("totals", JSONObject()).put("seq", JSONArray())
        }
        val gaps = result.optJSONArray("gaps").objects()
        val ms = gaps.map { it.getLong("t1") - it.getLong("t0") }
        health.put("rec_s", seconds(result.getLong("start"), result.getLong("end")))
            .put("points", whole(result.getDouble("points"), SECONDS))
            .put("coverage", (floor(result.getDouble("coverage") * 100 + 0.5) / 100).coerceIn(0.0, 1.0))
            .put("gaps", JSONObject().put("n", whole(ms.size.toDouble(), COUNT)).put("total_s", whole(ms.sum() / 1000.0, SECONDS))
                .put("max_s", whole((ms.maxOrNull() ?: 0L) / 1000.0, SECONDS)))
            .put("baro", result.getBoolean("baro")).put("analysis", "ok")
        val m = result.optString("mode")
        if (m == "day" || m == "run") health.put("mode", m)

        val segments = result.optJSONArray("segments").objects()
        val items = items(segments)
        val all = items.mapIndexed { i, it ->
            val o = JSONObject().put("k", it.k).put("n", JSONArray(it.n)).put("s", seconds(it.t0, it.t1))
            val cut = gaps.any { g -> g.getLong("t0") <= it.t1 && g.getLong("t1") >= it.t0 } || (i == items.lastIndex && end !in CLEAN_ENDS)
            if (cut) o.put("cut", true)
            o
        }
        var seq = all.takeLast(MAX_ITEMS)
        var more = all.size > MAX_ITEMS
        val out = JSONObject().put("v", 1).put("health", health).put("totals", totals(result, segments)).put("seq", JSONArray(seq))
        if (more) out.put("seq_more", true)
        while (seq.isNotEmpty() && out.toString().toByteArray(Charsets.UTF_8).size > MAX_BYTES) {
            seq = seq.drop(1)
            more = true
            out.put("seq", JSONArray(seq)).put("seq_more", true)
        }
        return out
    }

    /** The `day` of `dayrec_day_put`: the date the recording began, in the day file's own time zone. */
    fun dayOf(startMs: Long, tz: String?): String {
        val zone = runCatching { ZoneId.of(tz?.ifEmpty { null } ?: "Asia/Tbilisi") }.getOrDefault(ZoneId.of("Asia/Tbilisi"))
        return Instant.ofEpochMilli(startMs).atZone(zone).toLocalDate().toString()
    }

    private fun items(segments: List<JSONObject>): List<Item> {
        val out = ArrayList<Item>()
        for (s in segments) {
            val t0 = s.getLong("t0"); val t1 = s.getLong("t1")
            when (val type = s.getString("type")) {
                "lift" -> out += Item("lift", keys(listOf(s.opt("lift")), LIFT), t0, t1)
                "descent" -> {
                    val legs = s.optJSONArray("legs").objects()
                    if (legs.isEmpty()) out += Item("run", emptyList(), t0, t1)
                    for (l in legs) {
                        val runs = l.optJSONArray("runs")
                        out += Item("run", keys((0 until (runs?.length() ?: 0)).map { runs!!.opt(it) }, PISTE), l.getLong("t0"), l.getLong("t1"))
                    }
                }
                "stop" -> out += Item(s.optString("kind").takeIf { it == "queue" || it == "long" } ?: "rest", emptyList(), t0, t1)
                "walk", "ascent", "drive" -> out += Item(type, emptyList(), t0, t1)
            }
        }
        return out
    }

    private fun totals(result: JSONObject, segments: List<JSONObject>): JSONObject {
        val out = JSONObject()
        val stats = result.optJSONObject("stats") ?: JSONObject()
        for ((name, top) in listOf("descents" to COUNT, "lifts" to COUNT, "ski_dist_m" to METRES, "drop_m" to METRES,
            "ski_s" to SECONDS, "lift_s" to SECONDS, "lift_rise_m" to METRES)) {
            if (stats.has(name) && !stats.isNull(name)) out.put(name, whole(stats.getDouble(name), top))
        }
        if (stats.has("max_kmh")) out.put("max_kmh", if (stats.isNull("max_kmh")) JSONObject.NULL else whole(stats.getDouble("max_kmh"), KMH))
        out.put("falls", whole((result.optJSONArray("falls")?.length() ?: 0).toDouble(), COUNT))
        out.put("stops", JSONObject().also { o ->
            for (k in listOf("rest", "queue", "long"))
                o.put(k, whole(segments.count { it.getString("type") == "stop" && it.optString("kind") == k }.toDouble(), COUNT))
        })
        val off = segments.filter { it.getString("type") == "descent" }.flatMap { it.optJSONArray("offpiste").objects() }
        out.put("offpiste", JSONObject().put("n", whole(off.size.toDouble(), COUNT))
            .put("drop_m", whole(off.sumOf { it.getDouble("drop_m") }, METRES))
            .put("dist_m", whole(off.sumOf { it.getDouble("dist_m") }, METRES)))
        return out
    }

    /** Rounded half up and held inside 0..[top]. */
    private fun whole(x: Double, top: Long) = floor(x + 0.5).toLong().coerceIn(0L, top)
    private fun seconds(t0: Long, t1: Long) = whole((t1 - t0) / 1000.0, SECONDS)
    private fun keys(names: List<Any?>, pattern: Regex) = names.filterIsInstance<String>().filter { pattern.matches(it) }.take(MAX_KEYS)
    private fun JSONArray?.objects() = (0 until (this?.length() ?: 0)).map { this!!.getJSONObject(it) }
}
