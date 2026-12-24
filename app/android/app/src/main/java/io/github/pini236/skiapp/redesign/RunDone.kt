package io.github.pini236.skiapp.redesign

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import io.github.pini236.skiapp.MainActivity
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.dayrec.ui.DayModel
import io.github.pini236.skiapp.dayrec.ui.LiveNumbers
import io.github.pini236.skiapp.qa.Qa
import org.json.JSONObject
import java.io.File

/**
 * The completion round, part 1 (P04): "one descent" ended. The card waits until the app is opened (it never vanishes by
 * itself); with the phone in the pocket, one ordinary notification in place of the permanent one (the architect,
 * 21.11.2026): its own id and channel, not ongoing, auto cancel, an immutable intent to the card, and nothing without
 * the notifications permission. Its words come from the final analysis written beside the log: the run's name, the top
 * speed and the time; no place, no fall, no name of a person.
 */
internal object RunDone {
    private const val PREFS = "redesign"
    private const val KEY = "run_done"
    private const val CHANNEL = "dayrec_done"
    const val ID = 7603

    /** A day that ended as one descent and whose card has not been closed: its id, why it stopped, and the lift. */
    class Pending(val id: String, val reason: String?, val lift: String?)

    fun pending(ctx: Context): Pending? = runCatching {
        val o = JSONObject(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null) ?: return null)
        Pending(o.getString("id"), o.optString("reason").ifEmpty { null }, o.optString("lift").ifEmpty { null })
    }.getOrNull()

    fun clear(ctx: Context) { ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY).apply(); cancel(ctx) }
    fun cancel(ctx: Context) { runCatching { ctx.getSystemService(NotificationManager::class.java)?.cancel(ID) } }

    /** Called by the recorder after the result is written, for a recording of one descent. */
    fun ended(ctx: Context, day: File, autostop: String?, lift: String?) {
        val id = day.name.removePrefix("day-").removeSuffix(".jsonl")
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY, JSONObject().put("id", id).put("reason", autostop ?: "").put("lift", lift ?: "").toString()).apply()
        Qa.log("redesign run done $id ${autostop ?: "user"}")
        if (!io.github.pini236.skiapp.meet.Reminders.allowed(ctx)) return
        val res = runCatching { JSONObject(DayStore.resultOf(day).readText()) }.getOrNull() ?: return
        val d = RunDoneRules.descent(res) ?: return
        val text = RunDoneRules.line(d, { runNames(ctx) }) { id, args -> ctx.getString(id, *args) }
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.createNotificationChannel(NotificationChannel(CHANNEL, ctx.getString(R.string.app_run_done_title), NotificationManager.IMPORTANCE_DEFAULT))
        val open = PendingIntent.getActivity(ctx, 3, Intent(ctx, MainActivity::class.java).putExtra(MainActivity.OPEN, "days/$id")
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        nm.notify(ID, Notification.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_notify)
            .setContentTitle(ctx.getString(R.string.app_run_done_title)).setContentText(text)
            .setCategory(Notification.CATEGORY_STATUS).setAutoCancel(true).setContentIntent(open).build())
        Qa.log("redesign run done notified${if (RunDoneRules.gap(d)) " no signal" else ""}")
    }

    /** The runs' names by key, from the site's data the app keeps. */
    private fun runNames(ctx: Context): Map<String, String> = runCatching {
        @Suppress("DEPRECATION")
        val info = ctx.packageManager.getPackageInfo(ctx.packageName, 0)
        val version = if (android.os.Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
        val site = io.github.pini236.skiapp.data.SiteData(File(ctx.filesDir, "site-data"), version, { n: String -> ctx.assets.open("data/$n").bufferedReader().use { it.readText() } })
        val a = JSONObject(site.read("runs-and-lifts.json")).getJSONArray("pistes")
        (0 until a.length()).associate { i -> val p = a.getJSONObject(i); p.getString("key") to (p.optString("name").ifBlank { p.getString("key") }) }
    }.getOrDefault(emptyMap())
}

/** What the end of "one descent" is about, for the card and the notification alike. Pure, so a test runs it over the analysis. */
internal object RunDoneRules {
    /**
     * The longest descent that was recorded. One that only a hole in the recording shows (`gap`) is taken when there is no
     * other (board DD66), the deepest of them: its distance is not known, so it is never the longest.
     */
    fun descent(res: JSONObject): JSONObject? {
        val ds = res.optJSONArray("segments")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }.orEmpty().filter { it.optString("type") == "descent" }
        return ds.filter { !gap(it) }.maxByOrNull { it.optDouble("dist_m", 0.0) } ?: ds.maxByOrNull { it.optDouble("drop_m", 0.0) }
    }

    fun gap(d: JSONObject): Boolean = d.optBoolean("gap")

    /** How long there was no signal, in whole minutes, as the timeline's row says it (DayModel). */
    fun minutes(d: JSONObject): Int = DayModel.wholeMinutes(d.optLong("t1") - d.optLong("t0"))

    /** The keys of the runs skied, in their order. */
    fun runs(d: JSONObject): List<String> {
        val runs = LinkedHashSet<String>()
        d.optJSONArray("legs")?.let { a -> for (i in 0 until a.length()) { val l = a.getJSONObject(i); if (l.optString("kind") == "run") l.optJSONArray("runs")?.let { r -> for (j in 0 until r.length()) runs += r.getString(j) } } }
        return runs.toList()
    }

    /** The notification's line: the run, its top speed and its time; without a signal, the minutes and the metres down (DD66). */
    fun line(d: JSONObject, names: () -> Map<String, String>, str: (Int, Array<Any>) -> String): String {
        if (gap(d)) {
            val m = minutes(d)
            val title = if (m <= 1) str(R.string.app_rec_gap_title, emptyArray()) else str(R.string.app_rec_gap_len, arrayOf(m))
            return title + " · " + metres(d.optDouble("drop_m", 0.0)) + " " + str(R.string.app_rec_m_down, emptyArray())
        }
        val runs = runs(d)
        val run = if (runs.isEmpty()) str(R.string.app_rec_off, emptyArray()) else names().let { n -> runs.joinToString(" › ") { n[it] ?: it } }
        val kmh = if (d.isNull("max_kmh")) "—" else LiveNumbers.maxKmh(d.optDouble("max_kmh"))
        val s = ((d.optLong("t1") - d.optLong("t0")) / 1000).toInt()
        return str(R.string.app_run_done_line, arrayOf(run, kmh, "%d:%02d".format(java.util.Locale.ROOT, s / 60, s % 60)))
    }
}
