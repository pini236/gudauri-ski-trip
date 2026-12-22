package io.github.pini236.skiapp.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import io.github.pini236.skiapp.i18n.Lang
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

/**
 * The design tokens of the site (site/css/site.css, :root and its dark twin), for the skeleton's screens (stage 13.2).
 * One place, two palettes: day and night. A token here has the same name as on the site, so a change there is easy
 * to carry over. The spike's screens still use [Palette] (day only) until they are rebuilt.
 */
@Immutable
data class SkiColors(
    val snow: Color, val paper: Color, val ink: Color, val muted: Color, val rule: Color, val glacier: Color,
    val grid: Color, val lift: Color, val casing: Color,
    val green: Color, val blue: Color, val red: Color, val black: Color, val onBoard: Color,
    val accent: Color, val onAccent: Color, val dash: Color,
    val sky1: Color, val sky2: Color,
    val water: Color, val road: Color, val contour: Color, val peak: Color,
    // the map drawn flat (the meeting point): the site's --water-edge, --road-main, --vill, --contour-i
    val waterEdge: Color, val roadMain: Color, val village: Color, val contourI: Color,
    val shadow: Color,
    // the dark lift sign of the status board (--ls-dark)
    val lsDark: Color,
    // the snow on the signs and cards (--sn*): moonlit at night, with no outline (home/Snow.kt)
    val sn1: Color, val sn2: Color, val sn3: Color, val snEdge: Color, val snShadow: Color,
    // the boarding pass (--bp-*)
    val bpPaper: Color, val bpPaper2: Color, val bpInk: Color, val bpMuted: Color, val bpStrip: Color, val bpOnStrip: Color, val bpAccent: Color,
    val dark: Boolean,
) {
    /** The colour of a run on the official map (the accuracy rules: colours always as MTA's map). */
    fun run(color: String) = when (color) { "green" -> green; "blue" -> blue; "red" -> red; else -> black }
}

val DayColors = SkiColors(
    snow = Color(0xFFF1F6F5), paper = Color(0xFFFFFFFF), ink = Color(0xFF0A1F26), muted = Color(0xFF3F5A61), rule = Color(0xFFC5D4D2), glacier = Color(0xFF0A7A73),
    grid = Color(0xFFDCE8E6), lift = Color(0xFF2B444B), casing = Color(0xFFFFFFFF),
    green = Color(0xFF148046), blue = Color(0xFF1B5FC9), red = Color(0xFFC92A23), black = Color(0xFF0A1F26), onBoard = Color(0xFFFFFFFF),
    accent = Color(0xFF0A7A73), onAccent = Color(0xFFFFFFFF), dash = Color(0xFF6A8387),
    sky1 = Color(0xFFCFE6EA), sky2 = Color(0xFFF1F6F5),
    water = Color(0xFF7FC4D6), road = Color(0xFFA39C90), contour = Color(0xFF7F9A9C), peak = Color(0xFF2F474E),
    waterEdge = Color(0xFF4C9DB4), roadMain = Color(0xFF877E70), village = Color(0xFFE6DCC8), contourI = Color(0xFF5C7A7E),
    shadow = Color(0x2E13233A),
    lsDark = Color(0xFF0B3840),
    sn1 = Color(0xFFFFFFFF), sn2 = Color(0xFFEEF5F4), sn3 = Color(0xFFCBDCDB), snEdge = Color(0xFFB9CBCB), snShadow = Color(0x290D1522),
    bpPaper = Color(0xFFF1F6F5), bpPaper2 = Color(0xFFFFFFFF), bpInk = Color(0xFF0A1F26), bpMuted = Color(0xFF3F5A61), bpStrip = Color(0xFF2440A8), bpOnStrip = Color(0xFFFFFFFF), bpAccent = Color(0xFF2440A8),
    dark = false,
)

val NightColors = SkiColors(
    snow = Color(0xFF07222A), paper = Color(0xFF0E3039), ink = Color(0xFFEAF5F3), muted = Color(0xFFA3C0C2), rule = Color(0xFF2B535B), glacier = Color(0xFF63E0D2),
    grid = Color(0xFF0F303A), lift = Color(0xFFC6DADB), casing = Color(0xFF07222A),
    green = Color(0xFF4FD893), blue = Color(0xFF6CB4FF), red = Color(0xFFFF776A), black = Color(0xFFEAF5F3), onBoard = Color(0xFF07222A),
    accent = Color(0xFFFFC02E), onAccent = Color(0xFF0A1F26), dash = Color(0xFF6E979C),
    sky1 = Color(0xFF051A21), sky2 = Color(0xFF0E3039),
    water = Color(0xFF1F6478), road = Color(0xFF6C675E), contour = Color(0xFF4C7078), peak = Color(0xFFC6DADB),
    waterEdge = Color(0xFF4796AC), roadMain = Color(0xFF8D8576), village = Color(0xFF37352E), contourI = Color(0xFF7198A0),
    shadow = Color(0x73000000),
    lsDark = Color(0xFF0B3840),
    sn1 = Color(0xFFE6F1F0), sn2 = Color(0xFFC5D8D8), sn3 = Color(0xFF96B2B5), snEdge = Color.Transparent, snShadow = Color(0x73000000),
    bpPaper = Color(0xFF0E3039), bpPaper2 = Color(0xFF123A44), bpInk = Color(0xFFEAF5F3), bpMuted = Color(0xFFA3C0C2), bpStrip = Color(0xFF3A55C4), bpOnStrip = Color(0xFFFFFFFF), bpAccent = Color(0xFF9FB2FF),
    dark = true,
)

/** Type: TitleFace for display (700, the trail-sign voice), IBM Plex Sans Hebrew for text. Sizes as on the site. */
@Immutable
data class SkiType(
    /** per language (i18n/Lang.kt): TitleFace and TextFace have Hebrew and Latin only */
    val display: FontFamily = TitleFace,
    val text: FontFamily = TextFace,
    /** Oswald and the narrow Georgian set bigger than TitleFace at the same size (i18n/Lang.kt) */
    val displayScale: Float = 1f,
    val brand: TextStyle = TextStyle(fontFamily = display, fontWeight = FontWeight.Bold, fontSize = (34 * displayScale).sp, lineHeight = 1.em),
    val sign: TextStyle = TextStyle(fontFamily = display, fontWeight = FontWeight.Bold, fontSize = (26 * displayScale).sp, lineHeight = 1.em),
    val title: TextStyle = TextStyle(fontFamily = display, fontWeight = FontWeight.Bold, fontSize = (44 * displayScale).sp, lineHeight = 1.em),
    val number: TextStyle = TextStyle(fontFamily = display, fontWeight = FontWeight.Bold, fontSize = (22 * displayScale).sp, lineHeight = 1.em),
    val body: TextStyle = TextStyle(fontFamily = text, fontWeight = FontWeight.Normal, fontSize = 15.sp, lineHeight = 1.5.em),
    val bodyBold: TextStyle = TextStyle(fontFamily = text, fontWeight = FontWeight.Bold, fontSize = 15.sp, lineHeight = 1.5.em),
    val small: TextStyle = TextStyle(fontFamily = text, fontWeight = FontWeight.Normal, fontSize = 13.sp, lineHeight = 1.4.em),
    val label: TextStyle = TextStyle(fontFamily = text, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, lineHeight = 1.2.em),
)

/** Sizes the site's rules fix: touch targets of at least 44, square corners, the sign's arrow notch. */
object Dimens {
    val touch = 44.dp
    val chip = 44.dp
    val gutter = 16.dp
    val signNotch = 14.dp
    val ticketTilt = 2f // degrees, the boarding pass on the home page
}

private val LocalColors = staticCompositionLocalOf { DayColors }
private val LocalType = staticCompositionLocalOf { SkiType() }

/** The app's theme: day or night by the system setting (or the user's choice, later), and the language's fonts and direction. */
@Composable
fun SkiTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val lang = Lang.current(LocalContext.current.resources)
    CompositionLocalProvider(
        LocalColors provides if (dark) NightColors else DayColors,
        LocalType provides SkiType(display = Lang.display(lang), text = Lang.body(lang), displayScale = Lang.displayScale(lang)),
        LocalLayoutDirection provides lang.direction,
        content = content,
    )
}

object Ski {
    val colors: SkiColors @Composable @ReadOnlyComposable get() = LocalColors.current
    val type: SkiType @Composable @ReadOnlyComposable get() = LocalType.current
}
