package io.github.pini236.skiapp.games.yaniv.ui

import android.content.Context
import io.github.pini236.skiapp.games.yaniv.YOpts
import io.github.pini236.skiapp.games.yaniv.YanivRecord
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * What Yaniv keeps on the phone: the game in progress (a file in the app's private folder, excluded from any backup: the
 * extraction rules name `yaniv`), and the player's settings and last typed names (shared preferences). Nothing here is ever sent.
 */
class YanivStore(private val context: Context) {
    private val dir get() = File(context.filesDir, "yaniv").apply { mkdirs() }
    private val prefs = context.getSharedPreferences("yaniv", Context.MODE_PRIVATE)

    fun saveGame(kind: String, j: JSONObject) {
        runCatching { File(dir, "$kind.json").writeText(j.toString()) }
    }
    fun loadGame(kind: String): JSONObject? = runCatching { File(dir, "$kind.json").takeIf { it.exists() }?.readText()?.let { JSONObject(it) } }.getOrNull()
    fun clearGame(kind: String) { runCatching { File(dir, "$kind.json").delete() } }

    var mode: String get() = prefs.getString("mode", "bots") ?: "bots"; set(v) { prefs.edit().putString("mode", v).apply() }
    var seats: Int get() = prefs.getInt("seats", 3); set(v) { prefs.edit().putInt("seats", v).apply() }
    var nameSet: String get() = prefs.getString("set", "") ?: ""; set(v) { prefs.edit().putString("set", v).apply() }
    var leftHand: Boolean get() = prefs.getBoolean("left", false); set(v) { prefs.edit().putBoolean("left", v).apply() }
    var calm: Boolean get() = prefs.getBoolean("calm", false); set(v) { prefs.edit().putBoolean("calm", v).apply() }
    var sortBySuit: Boolean get() = prefs.getBoolean("suit", false); set(v) { prefs.edit().putBoolean("suit", v).apply() }
    var shown: Boolean get() = prefs.getBoolean("shown", false); set(v) { prefs.edit().putBoolean("shown", v).apply() } // the first hand taught by light
    var played: Boolean get() = prefs.getBoolean("played", false); set(v) { prefs.edit().putBoolean("played", v).apply() }

    /**
     * The finished games (round 2, 8.12.2026): three counters beside the saved game, on this phone only. Never sent, never in a measurement
     * event; the settings' reset of the games clears them ([clearRecord]).
     */
    var record: YanivRecord
        get() = YanivRecord(prefs.getInt("rec_played", 0), prefs.getInt("rec_phone_played", 0), prefs.getInt("rec_phone_wins", 0))
        set(r) { prefs.edit().putInt("rec_played", r.played).putInt("rec_phone_played", r.phonePlayed).putInt("rec_phone_wins", r.phoneWins).apply() }
    fun clearRecord() { prefs.edit().remove("rec_played").remove("rec_phone_played").remove("rec_phone_wins").apply() }

    /** The names typed last time, per seat (index 0 is me); blank for a seat left to its set. */
    var names: List<String>
        get() = runCatching { JSONArray(prefs.getString("names", "[]")).let { a -> List(a.length()) { a.getString(it) } } }.getOrDefault(emptyList())
        set(v) { prefs.edit().putString("names", JSONArray(v).toString()).apply() }

    var opts: YOpts
        get() = runCatching { YOpts.from(JSONObject(prefs.getString("opts", "{}") ?: "{}")) }.getOrDefault(YOpts())
        set(o) {
            prefs.edit().putString("opts", JSONObject().put("handSize", o.handSize).put("yanivAt", o.yanivAt).put("penalty", o.penalty).put("lowestZero", o.lowestZero)
                .put("limit", o.limit).put("landings", o.landings).put("slapdown", o.slapdown).put("jokerInSets", o.jokerInSets).toString()).apply()
        }
}
