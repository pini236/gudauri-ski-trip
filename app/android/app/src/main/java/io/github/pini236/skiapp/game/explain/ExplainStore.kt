package io.github.pini236.skiapp.game.explain

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** The choices on the setup screen. */
data class ExplainSettings(
    val forehead: Boolean = false, val teams: Int = 2, val target: Int = 30, val seconds: Int = 60,
    val rule: ExplainRules.SkipRule = ExplainRules.SkipRule.MINUS, val packs: Set<String> = emptySet(),
) {
    val mode get() = if (forehead) "forehead" else "pass"
}

/**
 * What the game keeps on the phone: the choices, the game in progress and each pack's shuffled order (so no word repeats
 * until a pack is used up, also after a restart). App-private preferences; the backup rules exclude all of them
 * (res/xml/data_extraction_rules.xml, allowBackup is off). Never sent anywhere, never measured.
 */
/**
 * The results אליאס keeps: finished games, and the words guessed right in the last finished round (null until a round is finished;
 * zero is a result). A round or a game the players quit changes nothing: nothing is called for it.
 */
data class ExplainRecord(val played: Int = 0, val lastRoundWords: Int? = null) {
    fun roundFinished(words: Int) = copy(lastRoundWords = words)
    fun gameFinished() = copy(played = played + 1)
}

class ExplainStore(context: Context) {
    private val p = context.getSharedPreferences("explain", Context.MODE_PRIVATE)

    fun settings(): ExplainSettings {
        val packs = p.getStringSet("packs", null)
        return ExplainSettings(
            forehead = p.getBoolean("forehead", false), teams = p.getInt("teams", 2).coerceIn(2, 4), target = p.getInt("target", 30).takeIf { it in listOf(15, 30, 45) } ?: 30,
            seconds = p.getInt("seconds", 60).takeIf { it in listOf(30, 45, 60, 90) } ?: 60,
            rule = ExplainRules.SkipRule.values().firstOrNull { it.key == p.getString("rule", "minus") } ?: ExplainRules.SkipRule.MINUS,
            packs = packs?.toSet() ?: emptySet(),
        )
    }
    fun save(s: ExplainSettings) {
        p.edit().putBoolean("forehead", s.forehead).putInt("teams", s.teams).putInt("target", s.target).putInt("seconds", s.seconds)
            .putString("rule", s.rule.key).putStringSet("packs", s.packs).apply()
    }

    // ---- the game in progress ----
    fun saveGame(g: ExplainRules.Game, s: ExplainSettings) {
        val o = JSONObject().put("n", g.teams.size).put("target", g.target).put("turn", g.turn).put("final", g.final).put("over", g.over)
            .put("winner", g.winner ?: JSONObject.NULL).put("tied", g.tied?.let { JSONArray(it) } ?: JSONObject.NULL).put("queue", JSONArray(g.queue))
            .put("teams", JSONArray(g.teams.map { JSONObject().put("score", it.score).put("st", it.st).put("mime", it.mimeNext) }))
            .put("seconds", s.seconds).put("rule", s.rule.key).put("forehead", s.forehead)
        p.edit().putString("game", o.toString()).apply()
    }
    fun clearGame() { p.edit().remove("game").apply() }

    /** The saved game and the settings it was played with, or null. A game that is over is not offered again. */
    fun loadGame(): Pair<ExplainRules.Game, ExplainSettings>? = runCatching {
        val o = JSONObject(p.getString("game", null) ?: return null)
        if (o.getBoolean("over")) return null
        val g = ExplainRules.Game(o.getInt("n"), o.getInt("target"))
        g.turn = o.getInt("turn"); g.final = o.getBoolean("final")
        val ts = o.getJSONArray("teams")
        for (i in g.teams.indices) { val t = ts.getJSONObject(i); g.teams[i].score = t.getInt("score"); g.teams[i].st = t.getInt("st"); g.teams[i].mimeNext = t.getBoolean("mime") }
        val q = o.getJSONArray("queue"); for (i in 0 until q.length()) g.queue.add(q.getInt(i))
        if (!o.isNull("tied")) { val a = o.getJSONArray("tied"); g.tied = (0 until a.length()).map { a.getInt(it) } }
        val base = settings()
        g to base.copy(teams = g.teams.size, target = g.target, seconds = o.getInt("seconds"), forehead = o.getBoolean("forehead"),
            rule = ExplainRules.SkipRule.values().firstOrNull { it.key == o.getString("rule") } ?: base.rule)
    }.getOrNull()

    // ---- the results (round 2, 8.12.2026): two numbers beside the saved game, on this phone only; never sent, never measured ----
    var record: ExplainRecord
        get() = ExplainRecord(p.getInt("rec_played", 0), if (p.contains("rec_last_words")) p.getInt("rec_last_words", 0) else null)
        set(r) { p.edit().putInt("rec_played", r.played).apply { if (r.lastRoundWords == null) remove("rec_last_words") else putInt("rec_last_words", r.lastRoundWords) }.apply() }
    /** The settings' reset of the games clears the results too. */
    fun clearRecord() { p.edit().remove("rec_played").remove("rec_last_words").apply() }

    // ---- the decks ----
    fun loadDecks(): MutableMap<String, ExplainRules.Deck> = runCatching {
        val o = JSONObject(p.getString("decks", "{}")!!); val m = HashMap<String, ExplainRules.Deck>()
        for (k in o.keys()) { val d = o.getJSONObject(k); val a = d.getJSONArray("o"); m[k] = ExplainRules.Deck(IntArray(a.length()) { a.getInt(it) }, d.getInt("i")) }
        m
    }.getOrElse { HashMap() }
    fun saveDecks(m: Map<String, ExplainRules.Deck>) {
        val o = JSONObject(); for ((k, d) in m) o.put(k, JSONObject().put("o", JSONArray(d.order.toList())).put("i", d.i))
        p.edit().putString("decks", o.toString()).apply()
    }
}

/** The word packs, read from the app's own copy of content/games/explain/packs.he.json (tools/build-games-data.py); never fetched. */
object ExplainPacks {
    class Pack(val id: String, val name: String, val words: List<String>)

    fun load(context: Context): List<Pack> = runCatching {
        val o = JSONObject(context.assets.open("games/explain/packs.he.json").bufferedReader(Charsets.UTF_8).use { it.readText() })
        val a = o.getJSONArray("packs")
        (0 until a.length()).map { i ->
            val p = a.getJSONObject(i)
            fun list(k: String) = p.optJSONArray(k)?.let { x -> (0 until x.length()).map { x.getString(it) } } ?: emptyList()
            Pack(p.getString("id"), p.getString("name"), list("words") + list("maybe"))
        }
    }.getOrElse { emptyList() }

    /** The packs the deck draws from in a normal round: the chosen ones, or every pack but the two special ones. */
    fun playable(all: List<Pack>, chosen: Set<String>): List<String> =
        all.map { it.id }.filter { it in chosen && it != "verbs" && it != "hard" }.ifEmpty { all.map { it.id }.filter { it != "verbs" && it != "hard" } }
}
