package io.github.pini236.skiapp.redesign

/**
 * The games page rule with seven games (P-A, 8.12.2026), one pure function held by tools/fixtures/games-page-tiles.json
 * (the iPhone suite reads the same file). The card is the game played last, or merge with no history; the grid is the rest in the
 * default order. Yaniv and alias (the app's id for אליאס) come after merge; alias is Hebrew only. Above font scale 1.3 the page is
 * one column of rows; an odd grid in two columns ends with a full-width row.
 */
internal object GamesTiles {
    val DEFAULT_ORDER = listOf("merge", "yaniv", "alias", "descent", "school", "snowball", "fresh")

    class Layout(val count: Int, val card: String, val grid: List<String>, val columns: Int, val wideTail: String?, val newStamp: List<String>)

    fun available(lang: String): List<String> = DEFAULT_ORDER.filter { it != "alias" || lang == "he" }

    fun layout(lang: String, last: String?, played: Set<String>, fontScale: Float): Layout {
        val all = available(lang)
        val card = last?.takeIf { it in all } ?: "merge"
        val grid = all.filter { it != card }
        val columns = if (fontScale <= 1.3f) 2 else 1
        val wide = if (columns == 2 && grid.size % 2 == 1) grid.last() else null
        return Layout(all.size, card, grid, columns, wide, listOf("yaniv", "alias").filter { it in all && it !in played })
    }
}
