package io.github.pini236.skiapp.redesign

/** The day screen's top-bar title. The date is never cut: when the line is too wide the time range goes first, then the title word. */
object DayTitleRules {
    const val LAST_TIER = 2

    /** tier 0: title · date · range, 1: title · date, 2: date only. Without a date the title stays as is. */
    fun text(title: String, date: String?, range: String?, tier: Int): String {
        if (date == null) return title
        val t = tier.coerceIn(0, LAST_TIER)
        val tail = if (t == 0 && range != null) "$date · $range" else date
        val body = "⁦$tail⁩"
        return if (t >= 2) body else "$title · $body"
    }

    /** One step down when the line overflows, until the last tier. */
    fun next(tier: Int, overflow: Boolean): Int = if (overflow && tier < LAST_TIER) tier + 1 else tier
}
