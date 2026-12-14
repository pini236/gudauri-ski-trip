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

/**
 * A shelf card of a WN item (the real card: paper 232 by 172, radius 24, the shape panel 52 at the start): a run shows
 * MTA's km only (or "at opening"), "New blue run", "per MTA · approximate route"; a lift MTA's metres; night and snow
 * their published count. No number from the line.
 */
@Composable
internal fun WnShelfCard(d: WhatsNew.Data, item: WhatsNew.Item, k: SheetInk, modifier: Modifier, onClick: () -> Unit) {
    val lang = androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language.let { if (it == "iw") "he" else it }
    val col = itemColour(d, item, k.night)
    val atOpening = stringResource(R.string.app_wn_at_opening)
    val (num, unit, cap, foot) = when (item.kind) {
        WhatsNew.Kind.RUN -> { val n = WnRules.runNum(d, item)
            // WN3: the unit alone ("per MTA" is the line at the foot)
            listOf(n.text ?: atOpening, if (n.text != null) stringResource(R.string.app_shelf_km_cap) else "", stringResource(R.string.app_wn_new_blue), stringResource(R.string.app_wn_per_mta_approx)) }
        WhatsNew.Kind.LIFT -> { val n = WnRules.liftNum(d, item)
            listOf(n.text ?: atOpening, if (n.text != null) stringResource(R.string.app_wn_m_mta) else "",
                stringResource(if (item.id == "carpet") R.string.app_wn_carpet else R.string.app_wn_tbars), stringResource(R.string.app_wn_lift_later)) }
        WhatsNew.Kind.NIGHT -> listOf((item.refs.size + item.routes.size).toString(), "", stringResource(R.string.app_wn_lit), item.sub(lang) ?: stringResource(R.string.app_wn_hours_tbd))
        else -> listOf((item.refs.size + item.routes.size).toString(), "", stringResource(R.string.app_wn_snow_new), item.sub(lang) ?: "")
    }
    val title = item.title(lang)
    val shape = RoundedCornerShape(24.dp)
    Row(modifier.width(232.dp).height(172.dp).shadow(14.dp, shape, clip = false).clip(shape)
        .background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, shape)
        .semantics(mergeDescendants = true) { contentDescription = "$title, $num $unit, $cap"; role = Role.Button }.clickable(onClick = onClick)
        .padding(horizontal = 16.dp, vertical = 14.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        if (item.kind == WhatsNew.Kind.RUN || item.kind == WhatsNew.Kind.LIFT) ShapePanel(d, item, col, k.night, Modifier.fillMaxHeight())
        else Box(Modifier.width(52.dp).fillMaxHeight().clip(RoundedCornerShape(16.dp)).background(k.acc.copy(alpha = .12f)))
        Column(Modifier.weight(1f).fillMaxHeight()) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Box(Modifier.height(20.dp).width(6.dp).clip(RoundedCornerShape(3.dp)).background(if (item.kind == WhatsNew.Kind.RUN) col else k.acc))
                Text(title, Modifier.weight(1f, fill = false), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink, maxLines = 1,
                    overflow = TextOverflow.Ellipsis, style = TextStyle(textDirection = TextDirection.Content))
            }
            Spacer(Modifier.height(6.dp))
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(num, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = if (num.length > 6) 26.sp else 42.sp, color = k.ink, maxLines = 1,
                    style = TextStyle(fontFeatureSettings = "tnum"))
                if (unit.isNotEmpty()) Text(unit, Modifier.padding(bottom = 7.dp), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = k.ink2, maxLines = 1)
            }
            Text(cap, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.acc, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Spacer(Modifier.weight(1f))
            Text(foot, fontFamily = Gudi, fontSize = 12.sp, color = k.ink2, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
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
