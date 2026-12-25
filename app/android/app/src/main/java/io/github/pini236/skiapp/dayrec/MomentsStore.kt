package io.github.pini236.skiapp.dayrec

import android.content.Context
import io.github.pini236.skiapp.data.SiteData
import io.github.pini236.skiapp.data.Terrain
import io.github.pini236.skiapp.dayrec.upload.DaySummary
import io.github.pini236.skiapp.redesign.DaysByDate
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.time.LocalDate

/**
 * The history of the skier and the moments of each day, on the phone only (decision 76, architect 30.10.2026): beside the
 * days, in the folder that is left out of every backup. The history holds counts and times, never a position, grows by one
 * day at a time and is not recomputed when a day is deleted; "delete everything" deletes it. A day is applied once, even when
 * its result is computed again.
 */
object MomentsStore {
    private const val HISTORY = "moments-history.json"
    private const val APPLIED = "moments-applied.json"

    fun history(dir: File): JSONObject = runCatching { JSONObject(File(dir, HISTORY).readText()) }.getOrElse { Moments.emptyHistory() }

    fun clear(dir: File) { File(dir, HISTORY).delete(); File(dir, APPLIED).delete() }

    private fun applied(dir: File): MutableSet<Long> = runCatching {
        val a = JSONArray(File(dir, APPLIED).readText()); (0 until a.length()).map { a.getLong(it) }.toMutableSet()
    }.getOrElse { mutableSetOf() }

    private fun write(f: File, json: String) {
        val tmp = File(f.parentFile, f.name + ".tmp")
        tmp.writeText(json)
        if (!tmp.renameTo(f)) { f.delete(); tmp.renameTo(f) }
    }

    /** The header of a day's file (its first line): when the recording began and in which time zone. */
    private class Began(val start: Long, val tz: String?) { val date: String get() = DaySummary.dayOf(start, tz) }

    private fun began(day: File): Began? {
        val h = runCatching { day.bufferedReader().use { r -> r.readLine()?.let(::JSONObject) } }.getOrNull()
        val start = h?.optLong("start", 0L)?.takeIf { it > 0 } ?: day.name.removePrefix("day-").removeSuffix(".jsonl").toLongOrNull() ?: return null
        return Began(start, h?.optString("tz"))
    }

    /**
     * "Your trip" for the moments: {start, last, day}, where start is the key of the trip (its first ski day), day the date the
     * recording began (in its own time zone, as [DaySummary.dayOf]), and last says this is the trip's last ski day. Null when
     * there is no trip or the date is outside its ski days (the trip moments then do not appear).
     */
    internal fun tripOf(days: ClosedRange<LocalDate>?, start: Long, tz: String?): JSONObject? {
        val date = DaySummary.dayOf(start, tz)
        val day = LocalDate.parse(date)
        if (days == null || day < days.start || day > days.endInclusive) return null
        return JSONObject().put("start", days.start.toString()).put("last", day == days.endInclusive).put("day", date)
    }

    /**
     * The moments of [day] as they are shown. The end of the trip is shown once: it is taken out when a recording that began
     * later on the same date has one of its own (one without, such as a ride up with no descent, does not take it away, or it
     * would be shown nowhere). What is stored is never rewritten. The rule and its cases: tools/dayrec/tripdays.py.
     */
    fun shown(momentsFile: File): JSONObject {
        val o = JSONObject(momentsFile.readText())
        if (!hasTrip(o)) return o
        val name = momentsFile.name.removeSuffix(".moments.json")
        val me = began(File(momentsFile.parentFile, "$name.jsonl")) ?: return o
        val later = momentsFile.parentFile?.listFiles { f -> f.name.startsWith("day-") && f.name.endsWith(".jsonl") && f.name != "$name.jsonl" }.orEmpty().any { f ->
            val b = began(f)
            b != null && b.start > me.start && b.date == me.date && runCatching { hasTrip(JSONObject(DayStore.momentsOf(f).readText())) }.getOrDefault(false)
        }
        return if (later) withoutTrip(o) else o
    }

    private fun keys(o: JSONObject): List<String> = o.getJSONArray("items").let { a -> (0 until a.length()).map { a.getJSONObject(it).getString("key") } }
    private fun hasTrip(o: JSONObject) = "trip" in keys(o)

    /** [o] without its `trip` item, `story` and `share` renumbered: an item left in would come back under "more from today". */
    private fun withoutTrip(o: JSONObject): JSONObject {
        val keep = keys(o).withIndex().filter { it.value != "trip" }.map { it.index }
        val items = o.getJSONArray("items"); val story = o.getJSONArray("story")
        val share = if (o.isNull("share")) -1 else keep.indexOf(o.getInt("share"))
        return JSONObject(o.toString()).put("items", JSONArray(keep.map { items.get(it) }))
            .put("story", JSONArray((0 until story.length()).map { keep.indexOf(story.getInt(it)) }.filter { it >= 0 }))
            .put("share", if (share < 0) JSONObject.NULL else share)
    }

    @Synchronized
    fun apply(ctx: Context, day: File, result: File) {
        val c = ctx.applicationContext
        apply(day, result, { io.github.pini236.skiapp.trip.TripStore(c).load()?.skiDays() }) {
            val read = { name: String -> c.assets.open("data/$name").bufferedReader().use { it.readText() } }
            val params = JSONObject(read("dayrec-params.json")).getJSONObject("moments")
            @Suppress("DEPRECATION")
            val info = c.packageManager.getPackageInfo(c.packageName, 0)
            val version = if (android.os.Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
            val site = SiteData(File(c.filesDir, "site-data"), version, read)
            Moments.runsOf(JSONObject(site.read("runs-and-lifts.json")), Terrain.parse(site.read("terrain.json"))) to params
        }
    }

    /** [apply] without the phone, so a test can run it on files: the trip's ski days, and the runs with the numbers of the moments. */
    @Synchronized
    internal fun apply(day: File, result: File, skiDays: () -> ClosedRange<LocalDate>?, engine: () -> Pair<Map<String, Moments.RunInfo>, JSONObject>) {
        val dir = day.parentFile ?: return
        val res = JSONObject(result.readText())
        val start = res.optLong("start", 0L)
        if (start == 0L) return
        val sample = SampleDay.isSample(day)
        val done: MutableSet<Long> = if (sample) mutableSetOf() else applied(dir)
        if (start in done) return
        val (runs, params) = engine()
        val ski = if (sample) null else skiDays()
        val trip = if (sample) null else (began(day) ?: Began(start, null)).let { tripOf(ski, it.start, it.tz) }
        // the summary says the one count of the list, the menu and "Me", over the recordings on the phone now (tools/dayrec/days.py)
        if (trip?.optBoolean("last") == true) trip.put("days", DaysByDate.trip(DaysByDate.recordings(dir).map { DaysByDate.light(it, it == DayRec.current && it != day) }, ski).days)
        // the example day is read against an empty history, and leaves nothing in the real one
        val out = Moments.moments(res, if (sample) Moments.emptyHistory() else history(dir), runs, params, trip, inside = sample || DaysByDate.anyInside(day))
        write(DayStore.momentsOf(day), JSONObject().put("moments", out.get("moments")).put("items", out.get("items"))
            .put("story", out.get("story")).put("share", out.get("share")).put("theme", out.get("theme")).toString())
        if (sample) return
        write(File(dir, HISTORY), out.getJSONObject("history").toString())
        done += start
        write(File(dir, APPLIED), JSONArray(done.toList()).toString())
    }
}
