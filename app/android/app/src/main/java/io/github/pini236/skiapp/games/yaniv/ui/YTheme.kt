package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.i18n.Lang

/** "Ink on cloth and paper" (design/games-yaniv/DESIGN-LANGUAGE.md): the games' own language, not the app's. */
object Y {
    val cloth = Color(0xFF1A2A6C)
    val clothDeep = Color(0xFF0F1A49)
    val night = Color(0xFF050818)
    val paper = Color(0xFFFBF5E6)
    val paper2 = Color(0xFFEFE5CC)
    val cream = Color(0xFFF7EFD9)
    val ink = Color(0xFF1A1B25)
    val red = Color(0xFFE2472F)
    val redDeep = Color(0xFFB32C1B)
    val amber = Color(0xFFFFC27A)
    val spade = Color(0xFF1A1B25)
    val heart = Color(0xFFD63A2B)
    val diamond = Color(0xFF2456C9)
    val club = Color(0xFF17824F)
    val joker = Color(0xFFB8770B)
    /** Seat colours: circle, triangle, square, diamond, pentagon, hexagon. A seat is always a colour and a shape. */
    val seat = listOf(Color(0xFFFF9A3D), Color(0xFFFF6B57), Color(0xFF62B5FF), Color(0xFFC9A8FF), Color(0xFF55D694), Color(0xFF35D0C8))

    fun suitColor(code: String): Color = when (code.getOrNull(1)) {
        'S' -> spade; 'H' -> heart; 'D' -> diamond; 'C' -> club; else -> joker
    }
}

/** The faces: Rubik for everything (Hebrew, Latin, Cyrillic), Suez One for the shouts in Hebrew and Latin, Noto Sans Georgian for Georgian. */
class YFonts(val body: FontFamily, val shout: FontFamily)

@OptIn(ExperimentalTextApi::class)
@Composable
fun rememberYFonts(): YFonts {
    val ctx = LocalContext.current
    val tag = Lang.current(ctx.resources).tag
    return remember(tag) {
        fun rubik() = FontFamily(listOf(400, 500, 700, 800, 900).map { w ->
            Font(R.font.rubik, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w)))
        })
        fun georgian() = FontFamily(listOf(400, 700, 800).map { w ->
            Font(R.font.noto_sans_georgian, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w), FontVariation.width(100f)))
        })
        val suez = FontFamily(Font(R.font.suez_one))
        when (tag) {
            "ka" -> georgian().let { YFonts(it, it) }
            "ru" -> rubik().let { YFonts(it, it) }           // Suez One has no Cyrillic: Rubik 900 shouts
            else -> YFonts(rubik(), suez)
        }
    }
}
