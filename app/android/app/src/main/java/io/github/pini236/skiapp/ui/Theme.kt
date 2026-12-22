package io.github.pini236.skiapp.ui

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import io.github.pini236.skiapp.R

/** The spike's day-only colours, now read from the tokens (Tokens.kt). The skeleton's screens use [Ski.colors]. */
object Palette {
    val snow = DayColors.snow
    val paper = DayColors.paper
    val ink = DayColors.ink
    val muted = DayColors.muted
    val rule = DayColors.rule
    val glacier = DayColors.glacier
    val green = DayColors.green
    val blue = DayColors.blue
    val red = DayColors.red
    val black = DayColors.black
    val sky1 = DayColors.sky1
    val sky2 = DayColors.sky2
    val ticketPaper = Color(0xFFFBF8F2)

    fun run(color: String) = DayColors.run(color)
}

/** The title face, Enamel's: Fredoka in one cut (weight 600, width 88). Hebrew and Latin only (i18n/Lang.kt for the others). */
val TitleFace = FontFamily(Font(R.font.fredoka, FontWeight.Bold))
/** The text face: Rubik, for Hebrew, Latin and Cyrillic. */
@OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
val TextFace = FontFamily(
    Font(R.font.rubik, FontWeight.Normal, variationSettings = FontVariation.Settings(FontVariation.weight(400))),
    Font(R.font.rubik, FontWeight.Bold, variationSettings = FontVariation.Settings(FontVariation.weight(600))),
)
