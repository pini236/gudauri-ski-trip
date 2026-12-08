package io.github.pini236.skiapp.redesign

/**
 * The one status line under a game's name on the games page (round 2, 8.12.2026), the same rule on both apps, held by
 * tools/fixtures/games-status.json: a saved game in the middle first (Yaniv and אליאס only), then the game's result, then
 * "not played". The five older games keep their best line. The records behind it stay on the phone: never sent, never measured.
 */
internal object GamesStatus {
    const val MIDGAME = "app.games_midgame"
    const val YANIV_WON = "app.games_yaniv_won"
    const val YANIV_PLAYED = "app.games_yaniv_played"
    const val ALIAS_WORDS = "app.games_alias_words"
    const val FRESH = "app.games_fresh_meta"
    /** The existing best line of an older game (the page writes it from Bests). */
    const val BEST = "best"

    /** What a game keeps: Yaniv [played], [phonePlayed], [phoneWins]; אליאס [played] and [lastRoundWords] (null: no round finished yet). */
    class Record(val played: Int = 0, val phonePlayed: Int = 0, val phoneWins: Int = 0, val lastRoundWords: Int? = null)

    class Line(val key: String, val args: List<Int> = emptyList()) {
        val live get() = key == MIDGAME
    }

    fun line(game: String, inProgress: Boolean, record: Record, hasBest: Boolean): Line {
        val own = game == "yaniv" || game == "alias"
        if (own && inProgress) return Line(MIDGAME)
        return when (game) {
            // the games against the phone decide the line; with real cards only it is a count
            "yaniv" -> when {
                record.phonePlayed > 0 -> Line(YANIV_WON, listOf(record.phoneWins, record.phonePlayed))
                record.played > 0 -> Line(YANIV_PLAYED, listOf(record.played))
                else -> Line(FRESH)
            }
            // zero words is a result
            "alias" -> record.lastRoundWords?.let { Line(ALIAS_WORDS, listOf(it)) } ?: Line(FRESH)
            else -> if (hasBest) Line(BEST) else Line(FRESH)
        }
    }

    /** The `חדש` stamp: on the two new games, until the first game_start of that game. */
    fun stamp(game: String, started: Boolean): Boolean = (game == "yaniv" || game == "alias") && !started
}
