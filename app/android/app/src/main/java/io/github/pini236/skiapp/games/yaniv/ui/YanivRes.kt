package io.github.pini236.skiapp.games.yaniv.ui

import io.github.pini236.skiapp.R

/** The lifts' lines (yaniv.line.*) and the name sets (yaniv.set.*, yaniv.names.*), as explicit references so resource shrinking keeps them. Generated once; edit the keys in i18n/strings.json. */
internal object YanivRes {
    val LINES: Map<String, Int> = mapOf(
        "kudebi.call" to R.string.yaniv_line_kudebi_call,
        "kudebi.caught" to R.string.yaniv_line_kudebi_caught,
        "kudebi.catch" to R.string.yaniv_line_kudebi_catch,
        "kudebi.win" to R.string.yaniv_line_kudebi_win,
        "kudebi.slap" to R.string.yaniv_line_kudebi_slap,
        "kudebi.out" to R.string.yaniv_line_kudebi_out,
        "kudebi.champ" to R.string.yaniv_line_kudebi_champ,
        "kudebi.stuck" to R.string.yaniv_line_kudebi_stuck,
        "soliko.call" to R.string.yaniv_line_soliko_call,
        "soliko.caught" to R.string.yaniv_line_soliko_caught,
        "soliko.catch" to R.string.yaniv_line_soliko_catch,
        "soliko.win" to R.string.yaniv_line_soliko_win,
        "soliko.slap" to R.string.yaniv_line_soliko_slap,
        "soliko.out" to R.string.yaniv_line_soliko_out,
        "soliko.champ" to R.string.yaniv_line_soliko_champ,
        "soliko.stuck" to R.string.yaniv_line_soliko_stuck,
        "sadzele.call" to R.string.yaniv_line_sadzele_call,
        "sadzele.caught" to R.string.yaniv_line_sadzele_caught,
        "sadzele.catch" to R.string.yaniv_line_sadzele_catch,
        "sadzele.win" to R.string.yaniv_line_sadzele_win,
        "sadzele.slap" to R.string.yaniv_line_sadzele_slap,
        "sadzele.out" to R.string.yaniv_line_sadzele_out,
        "sadzele.champ" to R.string.yaniv_line_sadzele_champ,
        "sadzele.stuck" to R.string.yaniv_line_sadzele_stuck,
        "pirveli.call" to R.string.yaniv_line_pirveli_call,
        "pirveli.caught" to R.string.yaniv_line_pirveli_caught,
        "pirveli.catch" to R.string.yaniv_line_pirveli_catch,
        "pirveli.win" to R.string.yaniv_line_pirveli_win,
        "pirveli.slap" to R.string.yaniv_line_pirveli_slap,
        "pirveli.out" to R.string.yaniv_line_pirveli_out,
        "pirveli.champ" to R.string.yaniv_line_pirveli_champ,
        "pirveli.stuck" to R.string.yaniv_line_pirveli_stuck,
        "shino.call" to R.string.yaniv_line_shino_call,
        "shino.caught" to R.string.yaniv_line_shino_caught,
        "shino.catch" to R.string.yaniv_line_shino_catch,
        "shino.win" to R.string.yaniv_line_shino_win,
        "shino.slap" to R.string.yaniv_line_shino_slap,
        "shino.out" to R.string.yaniv_line_shino_out,
        "shino.champ" to R.string.yaniv_line_shino_champ,
        "shino.stuck" to R.string.yaniv_line_shino_stuck,
    )

    /** set id to (display name, the five names separated by |). */
    val SETS: Map<String, Pair<Int, Int>> = linkedMapOf(
        "lifts" to (R.string.yaniv_set_lifts to R.string.yaniv_names_lifts),
        "local" to (R.string.yaniv_set_local to R.string.yaniv_names_local),
        "georgian" to (R.string.yaniv_set_georgian to R.string.yaniv_names_georgian),
        "ski" to (R.string.yaniv_set_ski to R.string.yaniv_names_ski),
        "bible" to (R.string.yaniv_set_bible to R.string.yaniv_names_bible),
        "bots" to (R.string.yaniv_set_bots to R.string.yaniv_names_bots),
    )
}
