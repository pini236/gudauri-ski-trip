package io.github.pini236.skiapp.game

import android.content.Context

/**
 * What the games page remembers on this phone, beside each game's own records: the game played last, and which of the two new
 * games (Yaniv, אליאס) have started once, so the `חדש` stamp ends at the game's first game_start. Never sent, never measured.
 */
object GamesMemory {
    const val PREFS = "games_page"
    const val LAST = "last_played"
    private const val STARTED = "played_new"

    fun last(context: Context): String? = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(LAST, null)
    fun setLast(context: Context, game: String) { context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(LAST, game).apply() }

    fun started(context: Context): Set<String> = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getStringSet(STARTED, emptySet())?.toSet() ?: emptySet()

    /** Called where the game sends its game_start ([game] is the page's id: `yaniv` or `alias`). */
    fun markStarted(context: Context, game: String) {
        val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = p.getStringSet(STARTED, emptySet()) ?: emptySet()
        if (game !in now) p.edit().putStringSet(STARTED, now + game).apply()
    }
}
