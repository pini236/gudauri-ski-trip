package io.github.pini236.skiapp.whatsnew

import org.json.JSONObject
import org.junit.Assert.assertTrue
import org.junit.Test
import java.awt.Font
import java.awt.font.FontRenderContext
import java.awt.font.TextAttribute
import java.awt.font.TextLayout
import java.io.File

/**
 * C-2 (D4 round 5, "Text fit"): every string of the tour's shelf cards, laid out with the app's fonts at the card's own
 * sizes in he, en, ru and ka, fits its slot of the 136 dp text column; nothing is cut and nothing gets an ellipsis.
 * Measured with the JVM's text layout (not HarfBuzz) at density 1, so a 3% allowance is kept. Hebrew and Latin bold is
 * Fredoka, whose file is the very weight and width that is drawn; Cyrillic bold and all regular text is Rubik, which the JVM
 * measures at its lightest, so bold there is 12% wider (allowance included); Georgian bold is the regular width plus 4%, the
 * budget's edge as before. Georgian captions may take a second line; nothing is ever cut.
 */
class WnCardFitTest {
    private fun up(rel: String): File {
        var d: File? = File("").absoluteFile
        while (d != null && !File(d, rel).exists()) d = d.parentFile
        return File(d!!, rel)
    }

    private val strings = JSONObject(up("i18n/strings.json").readText()).getJSONObject("strings")
    private val fontDir = up("app/android/app/src/main/res/font")
    private val fredoka = Font.createFont(Font.TRUETYPE_FONT, File(fontDir, "fredoka.ttf"))
    private val rubik = Font.createFont(Font.TRUETYPE_FONT, File(fontDir, "rubik.ttf"))
    private val geo = Font.createFont(Font.TRUETYPE_FONT, File(fontDir, "noto_sans_georgian.ttf"))
    private val frc = FontRenderContext(null, true, true)

    private fun font(lang: String, bold: Boolean) = when (lang) { "ka" -> geo; "ru" -> rubik; else -> if (bold) fredoka else rubik }

    /** the width in dp of [text] in [lang] at [sp], bold or not (Latin inside ru and ka is measured in that language's font too) */
    private fun width(text: String, lang: String, sp: Float, bold: Boolean): Float {
        val f = font(lang, bold).deriveFont(mapOf(TextAttribute.SIZE to sp, TextAttribute.WEIGHT to TextAttribute.WEIGHT_REGULAR))
        val clean = text.replace(Regex("[⁦-⁩]"), "")
        return TextLayout(clean, f, frc).advance * (if (!bold) 1.05f else when (lang) { "ru" -> 1.12f; "ka" -> 1.04f; else -> 1.03f })
    }

    private fun s(key: String, lang: String): String = strings.getJSONObject(key).getString(lang)
    private fun plural(key: String, lang: String, n: Int): String {
        val o = strings.getJSONObject(key).getJSONObject(lang)
        val form = when {
            n == 1 -> "one"; lang == "he" && n == 2 -> "two"
            lang == "ru" && n % 10 in 2..4 && n % 100 !in 12..14 -> "few"; lang == "ru" -> "many"; else -> "other"
        }
        return (if (o.has(form)) o.getString(form) else o.getString("other")).replace("{n}", n.toString())
    }

    private val langs = listOf("he", "en", "ru", "ka")
    private val bad = ArrayList<String>()
    private fun fits(what: String, lang: String, text: String, sp: Float, bold: Boolean, budget: Float) {
        val w = width(text, lang, sp, bold)
        if (w > budget) bad += "$lang $what \"$text\" ${"%.1f".format(w)} > $budget"
    }

    @Test fun everyTourCardStringFits() {
        for (l in langs) {
            // titles: 17 sp, else 14 sp, in the 124 after the colour bar (fit rules 2 and 3)
            for (k in listOf("app.wn_card_cover", "app.wn_card_carpet", "app.wn_card_tbars", "app.wn_card_night", "app.wn_card_snow")) {
                val t = s(k, l)
                if (width(t, l, 17f, true) > 124f - 8f) fits("title $k", l, t, 14f, true, 124f)
            }
            // captions, 12.5 bold, one line (the cover's may wrap to two: rule 4)
            for (k in listOf("app.wn_new_blue")) fits("caption $k", l, s(k, l), 12.5f, true, if (l == "ka") 272f else 136f)
            fits("cover caption", l, plural("app.wn_sum_runs", l, 2) + " · " + plural("app.wn_sum_lifts", l, 3), 12.5f, true, 272f)
            // feet, 12 regular, up to two lines
            for (k in listOf("app.wn_cover_foot", "app.wn_line_approx", "app.wn_lines_approx")) fits("foot $k", l, s(k, l), 12f, false, 272f)
            fits("snow foot", l, s("app.wn_snow_where", l).replace("{a}", "Soliko").replace("{b}", "Kikilo"), 12f, false, 272f)
            // two-row numbers: 25 bold number, then unit and name at 13
            val m = s("app.shelf_m_cap", l); val km = s("app.shelf_km_cap", l)
            for ((num, tail) in listOf("800" to "$m Snow Park", "7.5" to "$km ${s("app.wn_snow_new_w", l)}", "75" to plural("app.wn_guns_unit", l, 75))) {
                val w = width(num, "en", 25f, true) + 4f + width(tail, l, 13f, true)
                if (w > 136f) bad += "$l row \"$num $tail\" ${"%.1f".format(w)} > 136"
            }
            // the one-row number: 38 bold, unit 13
            val w1 = width("26/27", "en", 38f, true)
            if (w1 > 136f) bad += "$l number 26/27 $w1"
            // the panel labels, 13 bold, in the 48 of the panel
            for (k in listOf("app.wn_tour_play", "app.wn_tour_again")) fits("panel $k", l, s(k, l), 13f, true, 48f)
            // the night facts row: the 16 moon, a 6 gap, the name 16 bold
            val wf = 22f + width("New Goodaura", "en", 16f, true)
            if (wf > 136f) bad += "$l facts $wf"
            // the lit line's place (architect 15.12.2026): wider than the column at 16 (about 145), so the row steps down to
            // 14 (WnCards, only when 16 overflows); pinned for every language: a Latin name is drawn in Fredoka in all four
            // (GudiFont's chain picks the face by the letter, API 29 and up)
            val wp = 22f + width("New Goodaura 3", "en", 14f, true)
            if (wp > 136f) bad += "$l facts place $wp"
        }
        assertTrue(bad.joinToString("\n"), bad.isEmpty())
    }
}
