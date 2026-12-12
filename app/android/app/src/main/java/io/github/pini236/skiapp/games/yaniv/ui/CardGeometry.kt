package io.github.pini236.skiapp.games.yaniv.ui

/**
 * Where the marks of a card front sit, on the 100 x 147 card grid (the same layout as design/games-yaniv/faces/corners.js and
 * art.js; Pini, 8.12.2026: "the corner number or letter is pushed against the frame").
 *
 * The corner rank is a Rubik outline, so its ink box is exact: the ink starts [MARGIN] from the card's left edge and [MARGIN]
 * below its top edge, the suit pip is centred under it, the court and joker panel starts at [PANEL_X], and the pips of 9 and 10
 * stand in from the corner. Every corner mark keeps at least [MIN] from the edges, the panel frame and the nearest pip
 * ([margins], held by CardGeometryTest). No inner rule on the face.
 */
internal object CardGeometry {
    const val MARGIN = 5.5f
    const val MIN = 5f
    const val GAP = 3f
    const val RANK = 21f
    const val TEN = 19.5f
    const val TEN_GAP = .8f
    const val PIP = 10f
    const val JOKER_LETTER = 7.2f
    const val JOKER_GAP = 1.5f
    const val PANEL_X = 26f
    const val PANEL_Y = 8f
    const val PANEL_W = 48f
    const val PANEL_H = 131f
    const val CX = 50f
    const val CY = 73.5f

    /** One corner mark: a glyph ([glyph] key) or a pip ([suit]); drawn by translate(x, y) then scale(k), a pip also
     *  translate(-12, -12) (its 24-unit box) and turned over when [flip]. [box] is its ink box (a pip's control-point box). */
    class Mark(val glyph: String?, val suit: Char, val role: String, val x: Float, val y: Float, val k: Float, val flip: Boolean, val box: FloatArray)

    private val suitBoxes = HashMap<Char, FloatArray>()

    /** The control-point box of a suit in its 24-unit square (a safe outer bound for its ink). */
    fun suitBox(s: Char): FloatArray = suitBoxes.getOrPut(s) {
        val n = Regex("-?\\d*\\.?\\d+").findAll(CardArt.SUITS.getValue(s)).map { it.value.toFloat() }.toList()
        val xs = n.filterIndexed { i, _ -> i % 2 == 0 }; val ys = n.filterIndexed { i, _ -> i % 2 == 1 }
        floatArrayOf(xs.min(), ys.min(), xs.max(), ys.max())
    }

    /** A pip of height [h] centred at [x], [y] (upside down when [flip]). */
    fun pip(s: Char, x: Float, y: Float, h: Float, flip: Boolean = false, role: String = "suit"): Mark {
        val b = suitBox(s); val k = h / 22f
        val box = if (!flip) floatArrayOf(x + (b[0] - 12) * k, y + (b[1] - 12) * k, x + (b[2] - 12) * k, y + (b[3] - 12) * k)
        else floatArrayOf(x - (b[2] - 12) * k, y - (b[3] - 12) * k, x - (b[0] - 12) * k, y - (b[1] - 12) * k)
        return Mark(null, s, role, x, y, k, flip, box)
    }

    /** Glyphs in a row whose ink starts at [x0], cap top at [top] (Rubik's cap height is 700 units). */
    private fun run(keys: List<String>, s: Float, x0: Float, top: Float, gap: Float, role: String): List<Mark> {
        val k = s / 1000f; val base = top + 700f * k
        var x = x0
        return keys.map { key ->
            val g = CardArt.GLYPHS.getValue(key)
            val gx = x - g.x0 * k
            val m = Mark(key, ' ', role, gx, base, k, false, floatArrayOf(gx + g.x0 * k, base + g.y0 * k, gx + g.x1 * k, base + g.y1 * k))
            x = m.box[2] + gap
            m
        }
    }

    private val corners = HashMap<String, List<Mark>>()

    /** The top-left corner of [code]; the bottom-right one is the same turned 180 degrees about the card's centre. */
    fun corner(code: String): List<Mark> = corners.getOrPut(code) {
        if (code[0] == 'X') {
            val zero = run(listOf("0"), RANK, MARGIN, MARGIN, 0f, "gold2")[0]
            val cx = (zero.box[0] + zero.box[2]) / 2f
            val out = mutableListOf(zero)
            var y = zero.box[3] + GAP + .5f
            for (ch in "JOKER") {
                val g = CardArt.GLYPHS.getValue("j$ch")
                val w = (g.x1 - g.x0) * JOKER_LETTER / 1000f
                val l = run(listOf("j$ch"), JOKER_LETTER, cx - w / 2f, y, 0f, "red")[0]
                out.add(l); y = l.box[3] + JOKER_GAP
            }
            return@getOrPut out
        }
        val glyphs = if (code[0] == 'T') run(listOf("1", "0"), TEN, MARGIN, MARGIN, TEN_GAP, "suit") else run(listOf(code[0].toString()), RANK, MARGIN, MARGIN, 0f, "suit")
        val x0 = glyphs.minOf { it.box[0] }; val x1 = glyphs.maxOf { it.box[2] }; val y1 = glyphs.maxOf { it.box[3] }
        val pipTop = y1 + GAP
        val b = suitBox(code[1])
        glyphs + pip(code[1], (x0 + x1) / 2f, pipTop - (b[1] - 12) * PIP / 22f, PIP)
    }

    /** The field pips of a number card (2 to 10). */
    fun pipRows(n: Int): List<Pair<Float, Float>> {
        val t = 30f; val bt = 117f; val m = CY; val q = (bt - t) / 3f
        val l = if (n >= 9) 38f else 35.5f; val c = 50f; val r = if (n >= 9) 62f else 64.5f
        return when (n) {
            2 -> listOf(c to t, c to bt)
            3 -> listOf(c to t, c to m, c to bt)
            4 -> listOf(l to t, r to t, l to bt, r to bt)
            5 -> listOf(l to t, r to t, c to m, l to bt, r to bt)
            6 -> listOf(l to t, r to t, l to m, r to m, l to bt, r to bt)
            7 -> listOf(l to t, r to t, c to (t + m) / 2, l to m, r to m, l to bt, r to bt)
            8 -> listOf(l to t, r to t, c to (t + m) / 2, l to m, r to m, c to (m + bt) / 2, l to bt, r to bt)
            9 -> listOf(l to t, r to t, l to t + q, r to t + q, c to m, l to bt - q, r to bt - q, l to bt, r to bt)
            10 -> listOf(l to t, r to t, c to t + q / 2, l to t + q, r to t + q, l to bt - q, r to bt - q, c to bt - q / 2, l to bt, r to bt)
            else -> emptyList()
        }
    }

    fun pipSize(n: Int): Float = if (n >= 9) 14f else if (n >= 7) 16.5f else 18f

    /** The field pips of [code] (number cards and the ace's big one), each turned over below the middle. */
    fun field(code: String): List<Mark> = when (code[0]) {
        'A' -> listOf(pip(code[1], CX, CY, 34f))
        'J', 'Q', 'K', 'X' -> emptyList()
        else -> { val n = if (code[0] == 'T') 10 else code[0].digitToInt(); pipRows(n).map { (x, y) -> pip(code[1], x, y, pipSize(n), y > 73.6f) } }
    }

    /** The smallest gaps from any corner mark to the card's left edge, its top edge, and the panel frame or the nearest pip. */
    data class Margins(val left: Float, val top: Float, val inner: Float) { val min get() = minOf(left, top, inner) }

    fun margins(code: String): Margins {
        val others = if (code[0] in "JQKX") listOf(floatArrayOf(PANEL_X, PANEL_Y, PANEL_X + PANEL_W, PANEL_Y + PANEL_H)) else field(code).map { it.box }
        var left = Float.MAX_VALUE; var top = Float.MAX_VALUE; var inner = Float.MAX_VALUE
        for (g in corner(code)) {
            left = minOf(left, g.box[0]); top = minOf(top, g.box[1])
            for (o in others) {
                val dx = maxOf(o[0] - g.box[2], g.box[0] - o[2], 0f); val dy = maxOf(o[1] - g.box[3], g.box[1] - o[3], 0f)
                inner = minOf(inner, kotlin.math.hypot(dx, dy))
            }
        }
        return Margins(left, top, inner)
    }
}

/**
 * The table centre's one geometry (G-17 and G-18, Pini 8.12.2026: the dashed throw frame and the deck count (since removed) were not tied to the
 * piles, and a thrown group hid its own cards). The anchors in YanivTable are sized from these numbers and the card layer
 * ([tableSpots], [throwFrame]) places the cards from the same numbers, in dp. Held by TableGeoTest.
 */
internal object TableGeo {
    /** A hand card (scale 1): width, height ratio and corner radius (a share of the width, as Cards.kt draws it). */
    const val CARD_W = 68f
    const val RATIO = 1.47f
    const val RADIUS = .11f

    /** The deck's place is exactly one deck card. */
    const val DECK_S = .82f
    const val DECK_W = CARD_W * DECK_S
    const val DECK_H = DECK_W * RATIO

    /** The throw place (the prototype's #place, 150 x 104 centred on the pile) and the room between it and the deck. */
    const val PILE_W = 150f
    const val PILE_H = 104f
    const val GAP = 26f

    /** The pile: the last throw alone lies at the centre; when a new one lands, the previous slides up and the new one lies below. */
    const val PREV_S = .82f
    const val PREV_UNDER_S = .78f
    const val CUR_S = .86f
    const val PREV_UP = 56f
    const val CUR_DOWN = 28f

    /** A spread: the prototype's 25 dp step for up to four cards, never under [SPREAD]; four degrees of turn per card. */
    const val WIDE_STEP = 25f
    const val TILT = 4f

    /** Room between a landing group's cards and the dashed frame around them. */
    const val FRAME_PAD = 5f

    private val codes: List<String> = "A23456789TJQK".flatMap { r -> "SHDC".map { s -> "$r$s" } } + listOf("X1", "X2")

    /** Card units (of 100) from a card's left edge past its widest corner index plus the corner margin: the least step of a spread,
     *  so every card's rank and suit stay in sight under its right neighbour. */
    val SPREAD: Float by lazy { codes.maxOf { c -> CardGeometry.corner(c).maxOf { it.box[2] } } + CardGeometry.MARGIN }

    /** The step between neighbours of an [m]-card spread at scale [s], in dp. */
    fun step(m: Int, s: Float): Float = maxOf(if (m <= 4) WIDE_STEP else 0f, CARD_W * s * SPREAD / 100f)

    /** How much a short phone pulls the two throws together (the middle of the table is under 210 dp). */
    fun squeeze(midHeightDp: Float): Float = (midHeightDp / 210f).coerceIn(.62f, 1f)
}
