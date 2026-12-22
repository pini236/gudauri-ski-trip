package io.github.pini236.skiapp.redesign

import android.content.Context
import android.content.res.Resources
import android.graphics.fonts.Font as PFont
import android.graphics.fonts.FontFamily as PFamily
import android.os.Build
import androidx.annotation.RequiresApi
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.AndroidFont
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontLoadingStrategy
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.i18n.Lang

/**
 * The fonts of Enamel (design/enamel/README.md, "Type"): two chains, chosen by the weight that was asked for, each
 * going on by the letter and not by the language.
 *
 * - Titles, names, numbers, buttons and tabs (300, 600, 700 and 900): Fredoka, one packed cut (weight 600, width 88), then Rubik
 *   700 for Cyrillic, then Noto Sans Georgian 700, then the system's.
 * - Text (400 and 500): Rubik, then Noto Sans Georgian, then the system's.
 * - From API 29 each is one Typeface with custom fallbacks. Under API 29 (minSdk 26) there is no custom fallback: the
 *   font by the language (Rubik for titles in Russian, Georgian first in Georgian). Marked in docs/PARITY.md.
 *
 * The two chains cannot be one family of the system's: it takes a family's letters from its regular font, and would
 * then look for bold Cyrillic in Fredoka, which has none.
 */
object GudiFont {
    /** The weights the screens ask for. */
    val WEIGHTS = intArrayOf(300, 400, 500, 600, 700, 900)
    /** Of these, the ones drawn in the text face; the rest are the title face. */
    fun isText(weight: Int) = weight == 400 || weight == 500

    @Volatile private var made: Pair<String, FontFamily>? = null
    @Volatile private var app: Context? = null

    /** Kept from the redesign's entry, so the family can be read where there is no Context (a drawing, a style). */
    fun init(context: Context) { app = context.applicationContext; family(context) }

    /** The family now (by language until [init] has run). */
    val current: FontFamily get() = app?.let { family(it) } ?: made?.second ?: byLanguage("he")

    /** The new design's family for the language on screen now; made once per language. */
    fun family(context: Context): FontFamily {
        val tag = Lang.current(context.resources).tag
        made?.let { (t, f) -> if (t == tag) return f }
        val f = if (Build.VERSION.SDK_INT >= 29) runCatching { FontFamily(WEIGHTS.map { Chained(it) }) }.getOrNull() ?: byLanguage(tag) else byLanguage(tag)
        made = tag to f
        return f
    }

    @OptIn(ExperimentalTextApi::class)
    internal fun byLanguage(tag: String): FontFamily = FontFamily(WEIGHTS.map { w ->
        val real = if (isText(w)) w else 700
        when {
            tag == "ka" -> Font(R.font.noto_sans_georgian, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(real), FontVariation.width(if (isText(w)) 100f else 88f)))
            isText(w) || tag == "ru" -> Font(R.font.rubik, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(real)))
            else -> Font(R.font.fredoka, FontWeight(w))
        }
    })

    /** The same faces for text drawn outside Compose (a map's names, a picture to share). */
    fun typeface(context: Context, title: Boolean): android.graphics.Typeface? =
        if (Build.VERSION.SDK_INT >= 29) runCatching { if (title) titles(context, 700) else text(context, 400) }.getOrNull() else null

    @RequiresApi(29) private fun file(res: Resources, id: Int, w: Int, vars: String?): PFamily =
        PFamily.Builder(PFont.Builder(res, id).setWeight(w).also { b -> if (vars != null) b.setFontVariationSettings(vars) }.build()).build()

    @RequiresApi(29) private fun close(first: PFamily, w: Int, vararg then: PFamily): android.graphics.Typeface {
        val b = android.graphics.Typeface.CustomFallbackBuilder(first)
        for (t in then) b.addCustomFallback(t)
        return b.setStyle(android.graphics.fonts.FontStyle(w, android.graphics.fonts.FontStyle.FONT_SLANT_UPRIGHT)).setSystemFallback("sans-serif").build()
    }

    @RequiresApi(29) private fun titles(c: Context, w: Int) = close(file(c.resources, R.font.fredoka, w, null), w,
        file(c.resources, R.font.rubik, w, "'wght' 700"), file(c.resources, R.font.noto_sans_georgian, w, "'wght' 700, 'wdth' 88"))

    @RequiresApi(29) private fun text(c: Context, w: Int) = close(file(c.resources, R.font.rubik, w, "'wght' $w"), w,
        file(c.resources, R.font.noto_sans_georgian, w, "'wght' $w, 'wdth' 100"))

    /** One weight of the family: its chain, made when it is first drawn. */
    private class Chained(private val w: Int) : AndroidFont(FontLoadingStrategy.Blocking, Loader, FontVariation.Settings()) {
        override val weight = FontWeight(w)
        override val style = FontStyle.Normal
        fun make(c: Context) = if (Build.VERSION.SDK_INT >= 29) (if (isText(w)) text(c, w) else titles(c, w)) else null
        override fun equals(other: Any?) = other is Chained && other.w == w
        override fun hashCode() = w
    }

    private object Loader : AndroidFont.TypefaceLoader {
        override fun loadBlocking(context: Context, font: AndroidFont) = (font as? Chained)?.make(context)
        override suspend fun awaitLoad(context: Context, font: AndroidFont) = loadBlocking(context, font)
    }
}

/** The new design's text font: the chain above. */
internal val Gudi: FontFamily get() = GudiFont.current

/** Makes [GudiFont] at the app's start (a provider runs before any screen); it holds no data and answers nothing. */
class GudiFontInit : android.content.ContentProvider() {
    override fun onCreate(): Boolean { context?.let { runCatching { GudiFont.init(it) } }; return true }
    override fun query(u: android.net.Uri, p: Array<out String>?, s: String?, a: Array<out String>?, o: String?): android.database.Cursor? = null
    override fun getType(u: android.net.Uri): String? = null
    override fun insert(u: android.net.Uri, v: android.content.ContentValues?): android.net.Uri? = null
    override fun delete(u: android.net.Uri, s: String?, a: Array<out String>?) = 0
    override fun update(u: android.net.Uri, v: android.content.ContentValues?, s: String?, a: Array<out String>?) = 0
}
