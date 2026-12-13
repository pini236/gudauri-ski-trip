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
import androidx.compose.ui.geometry.Offset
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
internal fun WnMarkChip(night: Boolean) {
    Row(Modifier.height(22.dp).clip(RoundedCornerShape(11.dp)).background(Color(S.accent(night))).padding(horizontal = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        Canvas(Modifier.size(S.MARK_STAR.dp)) {
            val r = size.width / 2; val i = r * .38f; val c = Offset(r, r)
            drawPath(Path().apply { moveTo(c.x, 0f); lineTo(c.x + i, c.y - i); lineTo(2 * r, c.y); lineTo(c.x + i, c.y + i); lineTo(c.x, 2 * r); lineTo(c.x - i, c.y + i); lineTo(0f, c.y); lineTo(c.x - i, c.y - i); close() }, Color(S.onAccent(night)))
        }
        Text(stringResource(R.string.app_wn_mark), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.5.sp, color = Color(S.onAccent(night)), maxLines = 1)
    }
}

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
            listOf(n.text ?: atOpening, if (n.text != null) stringResource(R.string.app_wn_km_mta) else "", stringResource(R.string.app_wn_new_blue), stringResource(R.string.app_wn_per_mta_approx)) }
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
        // the profile area: the same 104 as the run card, with the words instead of a profile
        Column(Modifier.fillMaxWidth().height(104.dp).clip(RoundedCornerShape(16.dp)).background(k.line.copy(alpha = .5f)),
            verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
            Text(stringResource(R.string.app_wn_profile_later), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 14.sp, color = k.ink2)
        }
        MtaLine(k) { haptics.tick(.25f); sheet = true; Qa.log("redesign wn mta sheet") }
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
 * The lift card of a new lift (WN18): the station sheet's look, the lift's approximate shape in the 52 panel, the kind,
 * MTA's metres, "ride time and stations come with the opening", and the approximate-route row with the MTA link.
 */
@Composable
internal fun WnLiftCard(d: WhatsNew.Data, item: WhatsNew.Item, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    var sheet by remember { mutableStateOf(false) }
    androidx.activity.compose.BackHandler { if (sheet) sheet = false else onClose() }
    LaunchedEffect(item.id) { Qa.log("redesign wn lift card ${item.id}") }
    val lang = androidx.compose.ui.platform.LocalConfiguration.current.locales[0].language.let { if (it == "iw") "he" else it }
    val n = WnRules.liftNum(d, item)
    val top = RoundedCornerShape(28.dp)
    Column(Modifier.sheetWidth().navigationBarsPadding().padding(horizontal = 18.dp).padding(bottom = 18.dp)
        .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
        .pullSheet(onDown = onClose, onUp = null, closes = true)
        .padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 10.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            ShapePanel(d, item, Color(S.wire(night)), night, Modifier.height(124.dp))
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(stringResource(if (item.id == "carpet") R.string.app_wn_carpet else if (item.routes.size > 1) R.string.app_wn_tbars else R.string.app_wn_tbar),
                        fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.ink2)
                    WnMarkChip(night)
                }
                Text(item.title(lang), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 23.sp, color = k.ink, maxLines = 2)
                Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(n.text ?: stringResource(R.string.app_wn_at_opening), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 26.sp, color = k.ink, maxLines = 1)
                    if (n.text != null) Text(stringResource(R.string.app_wn_m_mta), Modifier.padding(bottom = 4.dp), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2)
                }
                Text(stringResource(R.string.app_wn_lift_later), fontFamily = Gudi, fontSize = 13.sp, color = k.ink2)
            }
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
        MtaLine(k) { haptics.tick(.25f); sheet = true; Qa.log("redesign wn mta sheet") }
    }
    if (sheet) WnMtaSheet(night, haptics) { sheet = false }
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
internal fun BoxScope.WnCard(d: WhatsNew.Data, itemId: String, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val item = d.item(itemId) ?: return
    Box(Modifier.align(Alignment.BottomCenter)) {
        when (item.kind) {
            WhatsNew.Kind.RUN -> WnRunCard(d, item, night, haptics, onClose)
            WhatsNew.Kind.LIFT -> WnLiftCard(d, item, night, haptics, onClose)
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
            if (star) Canvas(Modifier.size(14.dp)) {
                val r = size.width / 2; val i = r * .38f
                drawPath(Path().apply { moveTo(r, 0f); lineTo(r + i, r - i); lineTo(2 * r, r); lineTo(r + i, r + i); lineTo(r, 2 * r); lineTo(r - i, r + i); lineTo(0f, r); lineTo(r - i, r - i); close() },
                    if (on) text else Color(S.accent(k.night)))
            }
            Text(label, fontFamily = Gudi, fontWeight = if (on) FontWeight.Bold else FontWeight.Medium, fontSize = 13.5.sp, color = text, maxLines = 1)
        }
    }
}
