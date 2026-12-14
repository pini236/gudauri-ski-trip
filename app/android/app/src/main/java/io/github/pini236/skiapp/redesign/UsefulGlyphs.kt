package io.github.pini236.skiapp.redesign

import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.unit.dp
import io.github.pini236.skiapp.ui.Icons

/**
 * One glyph per kind of useful place, everywhere (pin, row, card, menu tile; canvas page `svc`), and the camera: the line icons'
 * own grid (24 units, stroke 2, square ends, `ui/Icons.kt`), tinted by the caller. Toilets and parking are letters (`WC`, `P`).
 */
internal object UsefulGlyphs {
    private fun line(name: String, vararg d: String) = ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f).apply {
        for (p in d) addPath(PathParser().parsePathString(p).toNodes(), stroke = SolidColor(androidx.compose.ui.graphics.Color.Black),
            strokeLineWidth = 2f, strokeLineCap = StrokeCap.Square, strokeLineJoin = StrokeJoin.Miter)
    }.build()

    private fun circle(cx: Float, cy: Float, r: Float) = "M${cx - r} $cy a$r $r 0 1 0 ${2 * r} 0 a$r $r 0 1 0 ${-2 * r} 0"

    val atm = line("u_atm", "M3 7h18v10H3z", circle(12f, 12f, 2.4f), "M6 10v4M18 10v4")
    val fuel = line("u_fuel", "M5 20V5h9v15", "M3 20h13", "M5 10h9", "M14 8l3 2v7a1.5 1.5 0 0 0 3 0V9l-3-3")
    val rental = line("u_rental", "M8 3v18", "M16 3v18", "M6 13h4M14 13h4")
    val kids = line("u_kids", circle(12f, 5f, 2.2f), "M12 9v6", "M7 11h10", "M9 21l3-6 3 6")
    val view = line("u_view", circle(7f, 15.5f, 3.5f), circle(17f, 15.5f, 3.5f), "M7 12V6h3v6M17 12V6h-3v6", "M10 9h4")
    val rescue = line("u_rescue", "M9.5 4h5v5.5H20v5h-5.5V20h-5v-5.5H4v-5h5.5z")
    val pharmacy = line("u_pharmacy", "M10 4.5a4.9 4.9 0 0 1 7 7l-6 6a4.9 4.9 0 0 1-7-7z", "M8 8l8 8")
    val police = line("u_police", "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z")
    val camera = line("u_camera", "M3 8h4l2-3h6l2 3h4v11H3z", circle(12f, 13f, 3.5f))
    val call = line("u_call", "M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a1 1 0 0 1-1 1A16 16 0 0 1 4 5a1 1 0 0 1 1-1z")

    /** the glyph of [kind], or null where the kind is a letter ([letter]) */
    fun of(kind: String): ImageVector? = when (kind) {
        "atm" -> atm; "fuel" -> fuel; "rental" -> rental; "tickets" -> Icons.ticket; "kids" -> kids; "view" -> view
        "rescue" -> rescue; "pharmacy" -> pharmacy; "police" -> police
        else -> null
    }

    fun letter(kind: String): String? = when (kind) { "wc" -> "WC"; "parking" -> "P"; else -> null }
}
