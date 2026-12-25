package io.github.pini236.skiapp.dayrec.upload

import android.content.Context
import io.github.pini236.skiapp.qa.Qa
import org.json.JSONObject

/**
 * The emulator run's stand-in for the day summaries' server (qa/run.sh, `dayrec_checkpoint`): takes everything, writes one log
 * line per request, and nothing leaves the phone. Off unless the run asks for it; the choice outlives a killed app. [everyMs]
 * shortens the quarter of an hour between checkpoints, which a run cannot wait for.
 */
object QaDayServer {
    private fun prefs(c: Context) = c.getSharedPreferences("qa_day_server", Context.MODE_PRIVATE)

    fun use(c: Context, seconds: Int) { prefs(c).edit().putInt("seconds", seconds).commit(); Qa.log("dayrec stand-in ${if (seconds > 0) "on, every ${seconds}s" else "off"}") }

    fun everyMs(c: Context): Long? = prefs(c).getInt("seconds", 0).takeIf { it > 0 }?.let { it * 1000L }

    fun api(c: Context): Uploader.Api? = if (everyMs(c) == null) null else object : Uploader.Api {
        override fun enabled() = true
        override fun put(recId: String, day: String, summary: JSONObject, disclosure: Int) {
            val h = summary.getJSONObject("health")
            Qa.log("dayrec stand-in put end=${h.getString("end")} analysis=${h.getString("analysis")} points=${h.optInt("points")} items=${summary.getJSONArray("seq").length()} disclosure=$disclosure id=${recId.take(8)}")
        }
        override fun delete(recId: String) = Qa.log("dayrec stand-in delete id=${recId.take(8)}")
        override fun deleteAll() = Qa.log("dayrec stand-in delete all")
    }
}
