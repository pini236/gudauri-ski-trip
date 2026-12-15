package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.ui.Icons
import io.github.pini236.skiapp.map.openLink
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.whatsnew.WhatsNew
import io.github.pini236.skiapp.whatsnew.WhatsNewStyle as S
import io.github.pini236.skiapp.whatsnew.WnRules
import io.github.pini236.skiapp.whatsnew.WnTour
import io.github.pini236.skiapp.whatsnew.WnTourRules

/** The shapes of an item's drawn routes, fitted in [w] by [h] with margin [m] (each line start up) for the 52 panel. */
private fun shapes(d: WhatsNew.Data, item: WhatsNew.Item, w: Float, h: Float, m: Float): List<FloatArray> {
    val rs = WnRules.drawnRoutes(d, item)
    val each = if (rs.size > 1) w / rs.size else w
    return rs.mapIndexed { i, r ->
        val xy = FloatArray(r.g.size * 2) { j -> val p = r.g[j / 2]; if (j % 2 == 0) io.github.pini236.skiapp.data.Geo.x(p[1]) else io.github.pini236.skiapp.data.Geo.y(p[0]) }
        WnRules.shape(xy, each, h, m).also { s -> for (j in s.indices step 2) s[j] += i * each }
    }
}

/** the item's colour: a run's difficulty colour, a lift the cable's ink */
private fun itemColour(d: WhatsNew.Data, item: WhatsNew.Item, night: Boolean): Color {
    val r = item.routes.firstNotNullOfOrNull { d.route(it) }
    return if (item.kind == WhatsNew.Kind.RUN) Color(S.runColour(r?.color ?: "blue", night)) else Color(S.wire(night))
}

@Composable
private fun ShapePanel(d: WhatsNew.Data, item: WhatsNew.Item, col: Color, night: Boolean, modifier: Modifier) {
    val pic = remember(item.id) { shapes(d, item, 40f, 110f, 4f) }
    Box(modifier.width(52.dp).clip(RoundedCornerShape(16.dp)).background(col.copy(alpha = .12f)), contentAlignment = Alignment.Center) {
        Canvas(Modifier.width(40.dp).height(110.dp)) {
            val s = density
            for (l in pic) {
                if (l.size < 4) continue
                val p = Path().apply { moveTo(l[0] * s, l[1] * s); for (i in 1 until l.size / 2) lineTo(l[i * 2] * s, l[i * 2 + 1] * s) }
                // the approximate look in small: casing, colour, core
                drawPath(p, Color(S.casing(night)), style = Stroke(5.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
                drawPath(p, col, style = Stroke(3.6.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
                drawPath(p, Color(S.casing(night)), style = Stroke(1.4.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
        }
    }
}

/** The "new" chip: the accent capsule with the star and the word (the same family as the map's capsule). */
@Composable
internal fun WnMarkChip(night: Boolean) = io.github.pini236.skiapp.whatsnew.WnMarkCapsule(night, ring = false)

/** Latin inside a right-to-left line: a first-strong isolate, so "Snow Park" never flips the row */
private fun iso(t: String) = "\u2068$t\u2069"

/** One number row of a card: the number (light), its unit, and an optional bold name after it (the T-bars, the snow rows). */
private class NumRow(val num: String, val unit: String, val name: String?)

/**
 * A shelf card of the tour (D4 round 5, "Cards: what each says"; the real card: paper 232 by 172, radius 24, the panel 52
 * at the start, a 136 dp text column). The title is never the caption, units only km and m, no filler, nothing announced
 * is called open, no ellipsis anywhere: the title steps down to 14 sp when 17 does not fit (fit rule 2), and the shelf
 * uses the short titles of fit rule 3 (`app.wn_card_*`). [item] null is the cover (or, with [end], the end card).
 * The number counts up while the tour plays this card ([WnTour.count]).
 */
@Composable
internal fun WnShelfCard(d: WhatsNew.Data, item: WhatsNew.Item?, k: SheetInk, modifier: Modifier, end: Boolean = false, current: Boolean = false, onClick: () -> Unit) {
    val lang = androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language.let { if (it == "iw") "he" else it }
    val acc = Color(S.accent(k.night))
    val km = stringResource(R.string.app_shelf_km_cap); val m = stringResource(R.string.app_shelf_m_cap)
    val building = stringResource(R.string.app_wn_building)
    val summary = remember(d) { io.github.pini236.skiapp.whatsnew.WhatsNewChromeRules.summary(d) }
    val runsW = androidx.compose.ui.res.pluralStringResource(R.plurals.app_wn_sum_runs, summary.runs, summary.runs.toString())
    val liftsW = androidx.compose.ui.res.pluralStringResource(R.plurals.app_wn_sum_lifts, summary.lifts, summary.lifts.toString())
    val title: String; val rows: List<NumRow>; val cap: String?; val capCol: Color; val foot: String?; val bar: Color
    var facts: String? = null
    when {
        item == null -> { title = stringResource(R.string.app_wn_card_cover); rows = listOf(NumRow("26/27", "", null)); cap = "$runsW · $liftsW"; capCol = k.acc
            foot = stringResource(R.string.app_wn_cover_foot); bar = k.acc }
        item.kind == WhatsNew.Kind.RUN -> { title = item.title(lang); rows = listOfNotNull(WnRules.runNum(d, item).text?.let { NumRow(it, km, null) })
            cap = stringResource(R.string.app_wn_new_blue); capCol = k.acc; foot = stringResource(R.string.app_wn_line_approx); bar = itemColour(d, item, k.night) }
        item.kind == WhatsNew.Kind.LIFT -> {
            val rs = item.routes.mapNotNull { d.route(it) }
            title = stringResource(if (item.id == "carpet") R.string.app_wn_card_carpet else R.string.app_wn_card_tbars)
            rows = if (rs.size > 1) rs.mapNotNull { r -> r.mtaLenM?.let { NumRow(it.toString(), m, WnRules.liftName(r)) } }
                else listOfNotNull((rs.firstOrNull()?.mtaLenM ?: item.mtaLenM)?.let { NumRow(it.toString(), m, null) })
            cap = building; capCol = k.acc; foot = stringResource(if (rs.size > 1) R.string.app_wn_lines_approx else R.string.app_wn_line_approx); bar = k.acc }
        item.kind == WhatsNew.Kind.NIGHT -> { title = stringResource(R.string.app_wn_card_night); rows = emptyList(); facts = d.placeName(item)
            cap = building; capCol = Color(0xFFB07A10); foot = null; bar = Color(0xFFB07A10) }
        else -> { // snow: only the 7.5 km are new; the guns are never called new
            title = stringResource(R.string.app_wn_card_snow)
            val kmNew = item.extra["snowNewKm"]?.let { String.format(java.util.Locale.US, "%.1f", it) }
            val guns = item.extra["guns"]?.toInt()
            rows = listOfNotNull(kmNew?.let { NumRow(it, km, stringResource(R.string.app_wn_snow_new_w)) },
                guns?.let { NumRow(it.toString(), androidx.compose.ui.res.pluralStringResource(R.plurals.app_wn_guns_unit, it), null) })
            cap = null; capCol = k.acc
            foot = stringResource(R.string.app_wn_snow_where, iso("Soliko"), iso("Kikilo")); bar = Color(0xFF2A8FD8) }
    }
    val countF = if (current && WnTour.playing) WnTour.count.floatValue else 1f
    val shape = RoundedCornerShape(24.dp)
    val a11y = listOfNotNull(item?.title(lang) ?: stringResource(R.string.app_wn_title), *rows.map { listOfNotNull(it.num, it.unit, it.name).joinToString(" ") }.toTypedArray(), facts, cap, foot).joinToString(", ")
    Box(modifier.width(232.dp).height(172.dp)) {
        Row(Modifier.fillMaxSize().shadow(14.dp, shape, clip = false).clip(shape)
            .background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, shape)
            .semantics(mergeDescendants = true) { contentDescription = a11y; role = Role.Button }.clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            CardPanel(d, item, k, end, Modifier.fillMaxHeight(), if (current && WnTour.playing) WnTour.snowT.floatValue else -1f)
            Column(Modifier.width(136.dp).fillMaxHeight()) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Box(Modifier.height(20.dp).width(6.dp).clip(RoundedCornerShape(3.dp)).background(bar))
                    FitTitle(title, k.ink)
                }
                Spacer(Modifier.height(4.dp))
                if (facts != null) Row(Modifier.heightIn(min = 40.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    MoonIcon(Color(0xFFB07A10), k.surf.copy(alpha = 1f), 16.dp)
                    // the place's proper name (New Goodaura 3, 145 dp at 16) steps down to 14 only when 16 does not fit the column
                    var factsSp by remember(facts) { mutableFloatStateOf(16f) }
                    Text(facts!!, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = factsSp.sp, color = k.ink, maxLines = 1, softWrap = false,
                        style = TextStyle(textDirection = TextDirection.Ltr), onTextLayout = { if (it.didOverflowWidth && factsSp > 14f) factsSp = 14f })
                }
                for (r in rows) {
                    val two = rows.size > 1
                    Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(WnTourRules.count(r.num, countF), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = if (two) 26.sp else 42.sp, color = k.ink,
                            maxLines = 1, softWrap = false, style = TextStyle(fontFeatureSettings = "tnum", textDirection = TextDirection.Ltr))
                        val tail = listOfNotNull(r.unit.ifEmpty { null }, r.name?.let { if (it.any { c -> c in 'A'..'z' }) iso(it) else it }).joinToString(" ")
                        if (tail.isNotEmpty()) Text(tail, Modifier.padding(bottom = if (two) 4.dp else 7.dp), fontFamily = Gudi,
                            fontWeight = if (r.name != null) FontWeight.Bold else FontWeight.Medium, fontSize = 13.sp, color = if (r.name != null) k.ink else k.ink2, maxLines = 1, softWrap = false)
                    }
                }
                if (cap != null) Text(cap, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = capCol, maxLines = 2)
                Spacer(Modifier.weight(1f))
                if (foot != null) Text(foot, fontFamily = Gudi, fontSize = 12.sp, color = k.ink2, maxLines = 2)
            }
        }
        // fit rule 1: the star in the card's top corner over the panel, a 22 paper disc
        Box(Modifier.padding(start = 8.dp, top = 6.dp).size(22.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, CircleShape),
            contentAlignment = Alignment.Center) { io.github.pini236.skiapp.whatsnew.WnStar(acc, 13.dp) }
    }
}

/** fit rule 2: 17 sp when it fits the 124 after the bar with 8 to spare, else 14; never an ellipsis */
@Composable
private fun FitTitle(title: String, ink: Color) {
    val measurer = androidx.compose.ui.text.rememberTextMeasurer()
    val dens = androidx.compose.ui.platform.LocalDensity.current
    val size = remember(title, dens) {
        val w = measurer.measure(title, TextStyle(fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp), softWrap = false).size.width
        if (w <= with(dens) { (124 - 8).dp.toPx() }) 17.sp else 14.sp
    }
    Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = size, color = ink, maxLines = 1, softWrap = false,
        style = TextStyle(textDirection = TextDirection.Content))
}

/** the card's 52 panel: the route shape for runs and lifts, a play or replay disc for the cover, the moon for night, the gun for snow */
@Composable
private fun CardPanel(d: WhatsNew.Data, item: WhatsNew.Item?, k: SheetInk, end: Boolean, modifier: Modifier, snowT: Float = -1f) {
    when {
        item == null -> Column(modifier.width(52.dp).clip(RoundedCornerShape(16.dp)).background(k.acc), verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(34.dp).clip(CircleShape).background(Color.White), contentAlignment = Alignment.Center) {
                Canvas(Modifier.size(14.dp)) {
                    if (end) drawArc(k.acc, 40f, 290f, false, style = Stroke(2.2.dp.toPx(), cap = StrokeCap.Round))
                    else drawPath(Path().apply { moveTo(size.width * .2f, 0f); lineTo(size.width, size.height / 2); lineTo(size.width * .2f, size.height); close() }, k.acc)
                }
            }
            Text(stringResource(if (end) R.string.app_wn_tour_again else R.string.app_wn_tour_play), Modifier.padding(top = 6.dp), fontFamily = Gudi,
                fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.onAcc, maxLines = 1, softWrap = false)
        }
        item.kind == WhatsNew.Kind.RUN || item.kind == WhatsNew.Kind.LIFT -> ShapePanel(d, item, itemColour(d, item, k.night), k.night, modifier)
        item.kind == WhatsNew.Kind.NIGHT -> Box(modifier.width(52.dp).clip(RoundedCornerShape(16.dp)).background(Color(0xFF0F1828)), contentAlignment = Alignment.Center) {
            Canvas(Modifier.width(40.dp).height(110.dp)) {
                val lamp = Color(S.LAMP)
                drawCircle(Color(0xFFF2E6C4), 9.dp.toPx(), Offset(size.width * .55f, 22.dp.toPx()))
                drawCircle(Color(0xFF0F1828), 8.dp.toPx(), Offset(size.width * .55f + 5.dp.toPx(), 19.dp.toPx()))
                for (i in 0 until 5) drawCircle(lamp, 2.dp.toPx(), Offset(size.width * (.3f + .1f * i), 52.dp.toPx() + i * 11.dp.toPx()))
            }
        }
        else -> Box(modifier.width(52.dp).clip(RoundedCornerShape(16.dp)).background(Color(0x332A8FD8)), contentAlignment = Alignment.Center) {
            SnowGun(Color(0xFF2A8FD8), Modifier.width(40.dp).height(60.dp), snowT)
        }
    }
}

/**
 * the drawn fan snow gun (tripod, barrel at 38 degrees, the app's 2.2 stroke). [t]: seconds since the snow stop settled
 * while the tour plays it (C-6, as the iPhone): the gun pops in over 0.5 s, then sprays 16 small dots in a loop (1.4 s);
 * negative: still, a few dots at the mouth.
 */
@Composable
private fun SnowGun(col: Color, modifier: Modifier, t: Float = -1f) {
    Canvas(modifier) {
        val pop = if (t < 0f) 1f else { val x = (t / .5f).coerceIn(0f, 1f) - 1f; 1f + 2.70158f * x * x * x + 1.70158f * x * x }
        scale(pop.coerceAtLeast(0f)) {
            val w = 2.2.dp.toPx(); val st = Stroke(w, cap = StrokeCap.Round, join = StrokeJoin.Round)
            val hub = Offset(size.width * .42f, size.height * .58f)
            drawLine(col, hub, Offset(size.width * .18f, size.height * .95f), w, StrokeCap.Round)
            drawLine(col, hub, Offset(size.width * .66f, size.height * .95f), w, StrokeCap.Round)
            drawLine(col, hub, Offset(size.width * .42f, size.height * .95f), w, StrokeCap.Round)
            val a = Math.toRadians(-38.0); val len = size.width * .5f
            val tip = Offset(hub.x + (kotlin.math.cos(a) * len).toFloat(), hub.y + (kotlin.math.sin(a) * len).toFloat())
            drawLine(col, hub, tip, w * 2.4f, StrokeCap.Round)
            drawCircle(col, size.width * .13f, hub, style = st)
            if (t < 0f) {
                for (i in 0 until 6) drawCircle(col.copy(alpha = .55f), 1.4.dp.toPx(), Offset(tip.x + (2 + i * 2.2f).dp.toPx(), tip.y - (3 + (i % 3) * 3f).dp.toPx() - i * 1.5f.dp.toPx()))
            } else if (t > .5f) {
                // the spray: 16 dots out of the mouth along the barrel, a little spread, falling as they go, fading out
                val up = Math.toRadians(38.0).toFloat(); val r0 = 4.dp.toPx(); val rr = 26.dp.toPx(); val fall = 10.dp.toPx(); val dot = 1.3.dp.toPx()
                for (i in 0 until 16) {
                    val ph = ((t - .5f) / 1.4f + i / 16f) % 1f
                    val ang = up + ((i % 5) - 2) * .09f
                    val r = r0 + ph * rr
                    drawCircle(col.copy(alpha = 1f - ph), dot, Offset(tip.x + r * kotlin.math.cos(ang), tip.y - r * kotlin.math.sin(ang) + ph * ph * fall))
                }
            }
        }
    }
}

/** a crescent moon */
@Composable
private fun MoonIcon(col: Color, bg: Color, sz: androidx.compose.ui.unit.Dp) {
    Canvas(Modifier.size(sz)) {
        drawCircle(col, size.minDimension / 2)
        drawCircle(bg, size.minDimension / 2.4f, Offset(size.width * .68f, size.height * .36f))
    }
}

/** The quiet line "based on MTA's map" that opens [WnMtaSheet]. */
@Composable
private fun MtaLine(k: SheetInk, onOpen: () -> Unit) {
    Text(stringResource(R.string.app_wn_approx) + " · " + stringResource(R.string.app_wn_by_mta_map),
        Modifier.heightIn(min = 44.dp).semantics { role = Role.Button }.clickable(onClick = onOpen).padding(vertical = 12.dp),
        fontFamily = Gudi, fontSize = 13.sp, color = k.ink2)
}

/**
 * The run card of an approximate run (WN8, WN9; the real run card's look): the no-number colour square and the "new"
 * chip, MTA's length only, descent and steepest "at opening", the profile area's "comes with the opening" and the quiet
 * MTA line, the fly-over button dimmed, "no videos yet". Nothing computed from the line.
 */
@OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
@Composable
internal fun WnRunCard(d: WhatsNew.Data, item: WhatsNew.Item, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    var sheet by remember { mutableStateOf(false) }
    androidx.activity.compose.BackHandler { if (sheet) sheet = false else onClose() }
    LaunchedEffect(item.id) { Qa.log("redesign wn run card ${item.id}") }
    val route = item.routes.firstNotNullOfOrNull { d.route(it) }
    val col = Color(S.runColour(route?.color ?: "blue", night))
    val atOpening = stringResource(R.string.app_wn_at_opening)
    val top = RoundedCornerShape(28.dp)
    Column(Modifier.sheetWidth().navigationBarsPadding().padding(horizontal = 18.dp).padding(bottom = 18.dp)
        .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
        .pullSheet(onDown = onClose, onUp = null, closes = true)
        .padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(14.dp).clip(RoundedCornerShape(3.dp)).background(col))
            Column(Modifier.weight(1f)) {
                Text(route?.name ?: item.id, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 23.sp, color = k.ink, style = TextStyle(textDirection = TextDirection.Ltr))
                Row(Modifier.padding(top = 3.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Row(Modifier.height(22.dp).clip(RoundedCornerShape(11.dp)).background(k.line).padding(horizontal = 9.dp),
                        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        Box(Modifier.size(9.dp).clip(CircleShape).background(col))
                        Text(stringResource(R.string.app_wn_new_blue), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink, maxLines = 1)
                    }
                    WnMarkChip(night)
                }
            }
        }
        // the profile area (WN8): the same 104 as the run card, a quiet panel of the sheet's ink with the star and the words
        // instead of a profile, and the "based on MTA's map" line inside it
        Column(Modifier.fillMaxWidth().height(104.dp).clip(RoundedCornerShape(16.dp)).background(k.ink.copy(alpha = .05f)),
            verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                io.github.pini236.skiapp.whatsnew.WnStar(k.acc, 12.dp)
                Text(stringResource(R.string.app_wn_profile_later), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.ink)
            }
            MtaLine(k) { haptics.tick(.25f); sheet = true; Qa.log("redesign wn mta sheet") }
        }
        val n = WnRules.runNum(d, item)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(24.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            for ((v, c) in listOf((n.text ?: atOpening) to stringResource(R.string.app_wn_km_mta),
                atOpening to stringResource(R.string.app_shelf_drop_cap), atOpening to stringResource(R.string.run_stat_steep_label))) Column {
                Text(v, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = if (v == atOpening) 20.sp else 26.sp, color = if (v == atOpening) k.ink2 else k.ink, maxLines = 1)
                Text(c, fontFamily = Gudi, fontSize = 12.sp, color = k.ink2)
            }
        }
        // the fly-over: the real button, dimmed, "· at the opening" (no film over an approximate line)
        Box(Modifier.fillMaxWidth().height(50.dp).clip(RoundedCornerShape(25.dp)).background(k.acc.copy(alpha = .35f))
            .semantics { role = Role.Button }, contentAlignment = Alignment.Center) {
            Text("▶ " + stringResource(R.string.app_run_ride) + " · " + stringResource(R.string.app_wn_at_season_opening),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.onAcc.copy(alpha = .8f))
        }
        Text(stringResource(R.string.app_wn_no_videos), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2)
    }
    if (sheet) WnMtaSheet(night, haptics) { sheet = false }
}

/**
 * The lift card of one new lift (WN18): the station sheet's look; the lift's shape in the 52 panel (cable and stations),
 * the kind and the lift's name, MTA's metres, where it is; then two rows: ride time and stations at the opening, and the
 * approximate route with the MTA link. [tapped] is the route a map tap hit; from the shelf the item's first drawn lift.
 */
@Composable
internal fun WnLiftCard(d: WhatsNew.Data, item: WhatsNew.Item, tapped: String?, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    var sheet by remember { mutableStateOf(false) }
    androidx.activity.compose.BackHandler { if (sheet) sheet = false else onClose() }
    val r = WnRules.cardLift(d, item, tapped) ?: return
    LaunchedEffect(r.id) { Qa.log("redesign wn lift card ${item.id} ${r.id}") }
    val nf = remember { java.text.NumberFormat.getIntegerInstance() }
    val kind = stringResource(if (r.id.contains("carpet")) R.string.app_wn_carpet else R.string.app_wn_tbar)
    val title = WnRules.liftName(r)?.let { "$kind \u2066$it\u2069" } ?: kind
    val at = when (r.id) {
        "tbar-tatra" -> R.string.app_wn_lift_at_tbar_tatra
        "tbar-snowpark" -> R.string.app_wn_lift_at_tbar_snowpark
        "carpet-covered" -> R.string.app_wn_lift_at_carpet
        else -> null
    }
    val top = RoundedCornerShape(28.dp)
    Column(Modifier.sheetWidth().navigationBarsPadding().padding(horizontal = 18.dp).padding(bottom = 18.dp)
        .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
        .pullSheet(onDown = onClose, onUp = null, closes = true)
        .padding(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 6.dp)) {
        Box(Modifier.align(Alignment.CenterHorizontally).size(38.dp, 5.dp).clip(RoundedCornerShape(3.dp)).background(k.line))
        Row(Modifier.padding(top = 10.dp, bottom = 12.dp), horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
            LiftPanel(r, night, k)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(title, Modifier.weight(1f, fill = false), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 2)
                    WnMarkChip(night)
                }
                Text(r.mtaLenM?.let { stringResource(R.string.app_wn_lift_len, nf.format(it)) } ?: stringResource(R.string.app_wn_at_season_opening),
                    fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2, maxLines = 1)
                if (at != null) Text(stringResource(at), fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2, maxLines = 2)
            }
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
        LiftRow(Icons.lift, stringResource(R.string.app_wn_lift_ride_title), stringResource(R.string.app_wn_lift_ride_sub), k, null)
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
        LiftRow(null, stringResource(R.string.app_wn_approx), stringResource(R.string.app_wn_by_mta_map), k) {
            haptics.tick(.25f); sheet = true; Qa.log("redesign wn mta sheet")
        }
    }
    if (sheet) WnMtaSheet(night, haptics) { sheet = false }
}

/** WN18's panel: the lift drawn in small, start to end, as the map draws a new lift (the cable and its two stations). */
@Composable
private fun LiftPanel(r: WhatsNew.Route, night: Boolean, k: SheetInk) {
    val pts = remember(r.id) {
        if (r.g.size < 2) null else {
            val xy = FloatArray(r.g.size * 2) { j -> val p = r.g[j / 2]; if (j % 2 == 0) io.github.pini236.skiapp.data.Geo.x(p[1]) else io.github.pini236.skiapp.data.Geo.y(p[0]) }
            WnRules.shape(xy, 40f, 92f, 8f)
        }
    }
    val wire = Color(S.wire(night))
    Box(Modifier.size(width = 52.dp, height = 104.dp).clip(RoundedCornerShape(16.dp)).background(k.ink.copy(alpha = .06f)), contentAlignment = Alignment.Center) {
        if (pts != null && pts.size >= 4) Canvas(Modifier.size(width = 40.dp, height = 92.dp)) {
            val s = density
            val x0 = pts[0] * s; val y0 = pts[1] * s; val x1 = pts[pts.size - 2] * s; val y1 = pts[pts.size - 1] * s
            drawLine(Color(S.casing(night)), Offset(x0, y0), Offset(x1, y1), 4.dp.toPx(), StrokeCap.Round)
            drawLine(wire, Offset(x0, y0), Offset(x1, y1), 1.6.dp.toPx(), StrokeCap.Round)
            val st = Size(7.dp.toPx(), 5.dp.toPx()); val cr = CornerRadius(1.5.dp.toPx())
            for ((x, y) in listOf(x0 to y0, x1 to y1)) {
                drawRoundRect(Color(S.casing(night)), Offset(x - st.width / 2, y - st.height / 2), st, cr)
                drawRoundRect(wire, Offset(x - st.width / 2, y - st.height / 2), st, cr, style = Stroke(1.2.dp.toPx()))
            }
        }
    }
}

/** A row of the lift card: the icon in its circle (the star when [icon] is null), the bold line, the quiet line, an out arrow when it opens. */
@Composable
private fun LiftRow(icon: androidx.compose.ui.graphics.vector.ImageVector?, title: String, sub: String, k: SheetInk, onTap: (() -> Unit)?) {
    Row(Modifier.fillMaxWidth().heightIn(min = 60.dp)
        .let { if (onTap != null) it.semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onTap) else it.semantics(mergeDescendants = true) { } }
        .padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(36.dp).clip(CircleShape).background(k.acc.copy(alpha = if (k.night) .18f else .12f)), contentAlignment = Alignment.Center) {
            if (icon != null) androidx.compose.material3.Icon(icon, null, Modifier.size(18.dp), tint = k.acc)
            else io.github.pini236.skiapp.whatsnew.WnStar(k.acc, 14.dp)
        }
        Column(Modifier.weight(1f)) {
            Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.5.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(sub, fontFamily = Gudi, fontSize = 13.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        if (onTap != null) androidx.compose.material3.Icon(Icons.out, null, Modifier.size(16.dp), tint = k.ink2)
    }
}

/** The quiet sheet of "based on MTA's map": one paragraph and the link to MTA's map in the browser. */
@Composable
internal fun WnMtaSheet(night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    val ctx = LocalContext.current
    Box(Modifier.fillMaxSize().background(k.veil).clickable(onClick = onClose)) {
        val top = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
            .clickable(enabled = false) {}.navigationBarsPadding().padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Text(stringResource(R.string.app_wn_by_mta_map), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
            Text(stringResource(R.string.app_wn_sheet_body), fontFamily = Gudi, fontSize = 14.sp, color = k.ink2)
            Box(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(24.dp)).border(1.5.dp, k.acc, RoundedCornerShape(24.dp))
                .semantics { role = Role.Button }.clickable { haptics.tick(.3f); Qa.log("redesign wn mta link"); openLink(ctx, WnRules.MTA_MAP_URL) },
                contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.app_wn_open_mta_map), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.acc)
            }
        }
    }
}

/** The card a WN item opens over the mountain: a run's or a lift's (night and snow are shelf lenses, not cards). */
@Composable
internal fun BoxScope.WnCard(d: WhatsNew.Data, itemId: String, tapped: String?, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val item = d.item(itemId) ?: return
    Box(Modifier.align(Alignment.BottomCenter)) {
        when (item.kind) {
            WhatsNew.Kind.RUN -> WnRunCard(d, item, night, haptics, onClose)
            WhatsNew.Kind.LIFT -> WnLiftCard(d, item, tapped, night, haptics, onClose)
            else -> {}
        }
    }
}

/** A WN lens chip on the shelf: the shelf chip's look (38 high, radius 19), lit in ink; the star icon for the new lens. */
@Composable
internal fun WnShelfChip(label: String, on: Boolean, star: Boolean, k: SheetInk, a11y: String, onClick: () -> Unit) {
    val shape = RoundedCornerShape(19.dp)
    val fill = if (on) k.ink else k.surf.copy(alpha = 1f)
    val text = if (!on) k.ink else if (k.night) Color(0xFF0F1828) else Color.White
    Box(Modifier.height(44.dp).semantics { role = Role.Tab; contentDescription = a11y }.clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Row(Modifier.height(38.dp).clip(shape).background(fill).let { if (on) it else it.border(1.dp, k.line, shape) }.padding(start = 12.dp, end = 14.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            if (star) io.github.pini236.skiapp.whatsnew.WnStar(if (on) text else Color(S.accent(k.night)), 14.dp)
            Text(label, fontFamily = Gudi, fontWeight = if (on) FontWeight.Bold else FontWeight.Medium, fontSize = 13.5.sp, color = text, maxLines = 1)
        }
    }
}

/** the tour's easings (D4 round 5, "One stop: motion") */
internal object WnEase {
    val LINE = androidx.compose.animation.core.CubicBezierEasing(.22f, .61f, .36f, 1f)
    val STAR = androidx.compose.animation.core.CubicBezierEasing(.34f, 1.56f, .64f, 1f)
}

/**
 * The tour's head (C-8, WN21): a full-width story bar, one segment per stop (seen in its stop's colour, the current a 28%
 * tint filling from the start edge over the hold, coming a 14% ink track), and one row under it: the title, the quiet
 * "Kobi side" chip on that face, the counter "3 / 6" (isolated left to right) and a 36 ink button for play, pause or replay.
 */
@Composable
internal fun WnTourHead(stops: List<String>, k: SheetInk, kobi: Boolean, haptics: Haptics, onButton: () -> Unit) {
    val ph = WnTour.phase; val stop = WnTour.stop
    val ended = ph == WnTour.Phase.END
    val segCol = { id: String -> when (id) {
        "tatra-3", "kobi-3" -> Color(S.runColour("blue", k.night)); "night" -> Color(S.LAMP); "snow" -> Color(S.SNOW_BLUE); else -> k.ink } }
    val rtl = androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
    Column(Modifier.fillMaxWidth().heightIn(min = 42.dp)) {
        Canvas(Modifier.fillMaxWidth().height(4.dp)) {
            val n = stops.size.coerceAtLeast(1); val gap = 3.dp.toPx(); val w = (size.width - gap * (n - 1)) / n; val r = CornerRadius(2.dp.toPx())
            for ((i, id) in stops.withIndex()) {
                val x = if (rtl) size.width - (i + 1) * w - i * gap else i * (w + gap)
                val c = segCol(id)
                when (WnTourRules.seg(i, if (ph == WnTour.Phase.COVER) 0 else stop, ended)) {
                    WnTourRules.Seg.SEEN -> drawRoundRect(c, Offset(x, 0f), Size(w, size.height), r)
                    WnTourRules.Seg.CURRENT -> {
                        drawRoundRect(c.copy(alpha = .28f), Offset(x, 0f), Size(w, size.height), r)
                        val f = WnTour.hold.floatValue * w
                        drawRoundRect(c, Offset(if (rtl) x + w - f else x, 0f), Size(f, size.height), r)
                    }
                    WnTourRules.Seg.COMING -> drawRoundRect(k.ink.copy(alpha = .14f), Offset(x, 0f), Size(w, size.height), r)
                }
            }
        }
        Row(Modifier.fillMaxWidth().padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            // the title takes the free room (C-8, Pini on 0.1.1406): a title weighted with fill = false beside a weighted
            // spacer kept half the room empty at the end edge, and the counter and button floated mid-panel
            Text(stringResource(R.string.app_wn_title), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink, maxLines = 1, softWrap = false)
            if (kobi) Box(Modifier.height(24.dp).clip(RoundedCornerShape(12.dp)).background(k.ink.copy(alpha = .07f)).padding(horizontal = 9.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.app_wn_tour_side, "\u2068Kobi\u2069"), fontFamily = Gudi, fontSize = 12.sp, color = k.ink, maxLines = 1, softWrap = false)
            }
            if (stop in 1..stops.size && !ended && ph != WnTour.Phase.COVER) Text("\u2066" + stringResource(R.string.app_wn_tour_pos, stop.toString(), stops.size.toString()) + "\u2069",
                fontFamily = Gudi, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, color = k.ink2, maxLines = 1, style = TextStyle(fontFeatureSettings = "tnum"))
            val label = stringResource(when (ph) { WnTour.Phase.PLAYING -> R.string.app_wn_tour_pause; WnTour.Phase.END -> R.string.app_wn_tour_again; else -> R.string.app_wn_tour_play })
            Box(Modifier.size(44.dp).semantics { role = Role.Button; contentDescription = label }.clickable { haptics.tick(.3f); onButton() }, contentAlignment = Alignment.CenterEnd) {
                // the 36 disc flush with the panel's inner padding at the end edge; the touch target stays 44
                Box(Modifier.size(36.dp).clip(CircleShape).background(k.ink), contentAlignment = Alignment.Center) {
                    val on = if (k.night) Color(0xFF0F1828) else Color.White
                    Canvas(Modifier.size(13.dp)) {
                        when (ph) {
                            WnTour.Phase.PLAYING -> { val bw = size.width * .32f
                                drawRect(on, Offset(0f, 0f), Size(bw, size.height)); drawRect(on, Offset(size.width - bw, 0f), Size(bw, size.height)) }
                            WnTour.Phase.END -> drawArc(on, 40f, 290f, false, style = Stroke(2.dp.toPx(), cap = StrokeCap.Round))
                            else -> drawPath(Path().apply { moveTo(size.width * .15f, 0f); lineTo(size.width, size.height / 2); lineTo(size.width * .15f, size.height); close() }, on)
                        }
                    }
                }
            }
        }
    }
}
