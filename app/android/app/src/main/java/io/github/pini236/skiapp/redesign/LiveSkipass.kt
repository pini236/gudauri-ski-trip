package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.border
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.foundation.layout.height
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.home.Around
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.season.shortDate
import io.github.pini236.skiapp.skipass.Prices

/**
 * UX pass part 3 (design/handoff/2026-11-26-redesign-ux-pass/part-3-skipass.md, boards SP1, SP2): the ski pass is an
 * object on a lanyard over the veiled mountain, not a number in the sky; three short rows replace the paragraphs; the
 * day tiles are the control (no stepper). Prices and the rule are unchanged (skipass/Prices: the cheapest of up to two
 * tickets, up to 14 days, no information past `until`, GEL only, nothing bought here).
 */
@Composable
internal fun BoxScope.LiveSkipass(around: Around, night: Boolean, haptics: Haptics) {
    val k = remember(night) { SheetInk(night) }
    val prices = around.prices
    val trip = around.trip
    val tripDays = trip?.skiDayCount()?.takeIf { it in 1..Prices.MAX_DAYS }
    var child by remember { mutableStateOf(false) }
    var days by remember { mutableIntStateOf(tripDays ?: 1) }
    var fromTrip by remember { mutableStateOf(tripDays != null) }
    val valid = prices != null && prices.valid(around.today)
    val gel = @Composable { n: Int -> stringResource(R.string.app_skipass_price, n.toString()) }
    LaunchedEffectQa { c ->
        when {
            c == "skipass:child" -> { child = true; Qa.log("redesign skipass child") }
            c == "skipass:adult" -> child = false
            c.startsWith("skipass:days:") -> c.removePrefix("skipass:days:").toIntOrNull()?.let { days = it.coerceIn(1, MAX_TILES); fromTrip = false; Qa.log("redesign skipass days $days") }
        }
    }
    LaunchedEffect(Unit) { Qa.log("redesign skipass open ${if (valid) "valid" else "no-info"} $days") }
    val who = if (child) stringResource(R.string.app_skipass_child, (prices?.childFrom ?: 6).toString(), (prices?.childTo ?: 12).toString())
        else stringResource(R.string.app_skipass_adult)
    val q = if (valid) prices!!.price(days, child) else null

    // the pass swings once when the days change: 3 to 5 to 3 degrees, 300 ms (none with reduced motion)
    val still = io.github.pini236.skiapp.status.reducedMotion()
    val swing = remember { Animatable(3f) }
    var first by remember { mutableStateOf(true) }
    LaunchedEffect(days) {
        if (first) { first = false; return@LaunchedEffect }
        if (!still) { swing.animateTo(5f, tween(150)); swing.animateTo(3f, tween(150)) }
    }
    val paper = if (night) Color(0xFF0E3039) else Color.White
    val lanyard = Enamel.PERSIMMON

    // fit: the pass (452 dp from the top with the lanyard) shrinks, top-anchored, to the room the sheet leaves
    val density = androidx.compose.ui.platform.LocalDensity.current
    val screenH = androidx.compose.ui.platform.LocalConfiguration.current.screenHeightDp
    var sheetPx by remember { mutableIntStateOf(0) }
    val room = screenH - with(density) { sheetPx.toDp().value } - 8f
    val fit = if (sheetPx == 0) 1f else (room / 452f).coerceIn(.45f, 1f)
    Box(Modifier.fillMaxSize().graphicsLayer { scaleX = fit; scaleY = fit; transformOrigin = TransformOrigin(.5f, 0f) }) {
    // the lanyard: two bands from above the screen to the slot
    Canvas(Modifier.fillMaxWidth().height(150.dp).align(Alignment.TopCenter)) {
        val w = size.width
        val slotX = w / 2f; val slotY = 142.dp.toPx()
        val stroke = 11.dp.toPx()
        drawLine(lanyard, Offset(w * 150f / 390f, -60f), Offset(slotX - 14.dp.toPx(), slotY), stroke)
        drawLine(lanyard.copy(alpha = .82f), Offset(w * 262f / 390f, -60f), Offset(slotX + 14.dp.toPx(), slotY), stroke)
    }
    Box(Modifier.align(Alignment.TopCenter).padding(top = 136.dp).size(232.dp, 316.dp)
        .graphicsLayer { rotationZ = swing.value; transformOrigin = TransformOrigin(.5f, 0f); shadowElevation = 0f }
        .shadow(18.dp, RoundedCornerShape(22.dp), spotColor = Color(0x57_0A192D)).clip(RoundedCornerShape(22.dp)).background(paper).border(2.5.dp, Enamel.WIRE, RoundedCornerShape(22.dp))) {
        // the head's enamel, with the slot of the lanyard
        Box(Modifier.fillMaxWidth().height(62.dp).enamel(Enamel.TURQUOISE, RoundedCornerShape(topStart = 22.dp, topEnd = 22.dp)))
        Column(Modifier.fillMaxWidth().padding(top = 11.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(50.dp, 11.dp).clip(RoundedCornerShape(5.5.dp)).background(Color(0xFF07272D)).border(1.5.dp, Enamel.WIRE, RoundedCornerShape(5.5.dp)))
            Text(stringResource(R.string.app_skipass_season, stringResource(R.string.map_place_gudauri), prices?.season ?: ""), Modifier.padding(top = 7.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Color.White, maxLines = 1)
            Crossfade(Triple(valid, q?.total, days to child), animationSpec = tween(150), label = "skipass") { (ok, total, _) ->
                Column(Modifier.fillMaxWidth().padding(horizontal = 14.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    when {
                        !ok -> Text(stringResource(R.string.app_skipass_no_info), Modifier.padding(top = 40.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp,
                            color = k.ink, textAlign = TextAlign.Center)
                        total == null -> Text(stringResource(R.string.app_skipass_too_long, days.toString()), Modifier.padding(top = 40.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold,
                            fontSize = 17.sp, color = k.ink, textAlign = TextAlign.Center)
                        else -> {
                            val big = stringResource(R.string.app_skipass_price, total.toString())
                            Row(Modifier.padding(top = 6.dp).clearAndSetSemantics { contentDescription = big }, verticalAlignment = Alignment.Bottom) {
                                Text(total.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(74f), lineHeight = 84.sp, color = k.ink,
                                    style = TextStyle(fontFeatureSettings = "tnum"))
                                Text("₾", Modifier.padding(start = 3.dp, bottom = 12.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(30f), color = k.ink)
                            }
                            Text(pluralStringResource(R.plurals.app_skipass_len, days, days.toString()) + " · " + who, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp,
                                color = k.ink, textAlign = TextAlign.Center)
                            if (fromTrip && trip != null) trip.skiDays()?.let { r ->
                                val dates = stringResource(R.string.app_trip_range, shortDate(r.start), shortDate(r.endInclusive))
                                Text(stringResource(R.string.app_skipass_by_trip, dates), fontFamily = Gudi, fontSize = 13.sp, color = k.ink2, textAlign = TextAlign.Center)
                            }
                            if (q != null && q.parts.size == 2)
                                Text(stringResource(R.string.app_skipass_two_tickets), Modifier.padding(top = 2.dp), fontFamily = Gudi, fontSize = 12.sp, lineHeight = 15.sp, color = k.ink2,
                                    textAlign = TextAlign.Center, maxLines = 3)
                            val daily = prices?.daily(child)
                            if (daily != null && daily * days > total)
                                Box(Modifier.padding(top = 8.dp).heightIn(min = 26.dp).clip(RoundedCornerShape(8.dp))
                                    .background(if (night) Color(0x3346D08A) else Color(0xFFDDF2E5)).padding(horizontal = 10.dp), contentAlignment = Alignment.Center) {
                                    Text(stringResource(R.string.app_skipass_saves, gel(daily * days - total)), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp,
                                        color = if (night) Color(0xFF7BE3AC) else Color(0xFF0F5C31), textAlign = TextAlign.Center)
                                }
                        }
                    }
                }
            }
        }
        // the foot of the pass: the accent band with a two-layer mountain
        PinArt(Pin.PASS, 84.dp, Modifier.align(Alignment.BottomCenter).padding(bottom = 8.dp))
    }
    }

    // the sheet
    Box(Modifier.align(Alignment.BottomCenter).onSizeChanged { sheetPx = it.height }) {
        LiveSheet(k, opaque = true) {
            // 1. adult or child
            Segments(listOf(stringResource(R.string.app_skipass_adult), stringResource(R.string.app_skipass_child, (prices?.childFrom ?: 6).toString(), (prices?.childTo ?: 12).toString())),
                if (child) 1 else 0, k) { n -> haptics.tick(.3f); child = n == 1 }
            // 2. how many days: the tiles are the control (none past `until`)
            if (valid) {
                Text(stringResource(R.string.app_skipass_days_q), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink)
                val scroll = rememberScrollState()
                LaunchedEffect(days) { if (days > 6) scroll.animateScrollTo(((days - 6) * 58 * 3).coerceAtMost(scroll.maxValue)) }
                Row(Modifier.fillMaxWidth().horizontalScroll(scroll), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    for (d in 1..MAX_TILES) {
                        val on = d == days
                        val pr = prices!!.price(d, child)?.total
                        val desc = pluralStringResource(R.plurals.app_skipass_len, d, d.toString()) + " · " + who + (pr?.let { ", " + stringResource(R.string.app_skipass_price, it.toString()) } ?: "")
                        Column(Modifier.width(54.dp).heightIn(min = 60.dp).let { m -> if (on) m.enamel(Enamel.TURQUOISE, RoundedCornerShape(14.dp)) else m.clip(RoundedCornerShape(14.dp)).background(k.plate).border(2.dp, k.line, RoundedCornerShape(14.dp)) }
                            .semantics(mergeDescendants = true) { role = Role.RadioButton; selected = on; contentDescription = desc }
                            .clickable { haptics.tick(.3f); days = d; fromTrip = false }.padding(vertical = 7.dp),
                            horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text(d.toString(), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = if (on) Color.White else k.ink)
                            Text(pr?.toString() ?: "—", fontFamily = Gudi, fontSize = 12.sp, color = if (on) Color.White else k.ink2,
                                style = TextStyle(fontFeatureSettings = "tnum"))
                            if (d == 7 || d == 10) Box(Modifier.size(4.dp).clip(CircleShape).background(if (on) Enamel.SAFFRON else k.acc))
                        }
                    }
                }
                if (days >= 7) Text(stringResource(R.string.app_skipass_named), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
            }
            if (prices != null) {
                // 3. three short rows: where to buy, the deposit, the night
                Column {
                    InfoRow(RowIcon.Pin, stringResource(R.string.app_skipass_office), k, last = false) {
                        OfficeButtons(k, haptics)
                    }
                    prices.deposit?.let { InfoRow(RowIcon.Card, stringResource(R.string.app_skipass_deposit), k, value = stringResource(R.string.app_skipass_deposit_value, gel(it)), last = false) }
                    val nightPrice = if (child) prices.nightChild else prices.nightAdult
                    val free = prices.freeUnder
                    nightPrice?.let { InfoRow(RowIcon.Moon, stringResource(R.string.app_skipass_night_row), k, value = stringResource(R.string.app_skipass_night_value, gel(it)), last = free == null) }
                    free?.let { InfoRow(RowIcon.Card, stringResource(R.string.app_skipass_child_free, it.toString()), k, last = true) }
                }
                // 4. one footnote
                val date = prices.checked.format(java.time.format.DateTimeFormatter.ofPattern("d.M.yyyy"))
                val foot = when {
                    !valid -> stringResource(R.string.app_skipass_check_site)
                    prices.vat -> stringResource(R.string.app_skipass_foot, prices.src, date)
                    else -> stringResource(R.string.app_skipass_checked, date, prices.src)
                }
                Text(foot, Modifier.fillMaxWidth(), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2, textAlign = TextAlign.Center)
            }
        }
    }
}

private enum class RowIcon { Pin, Card, Moon }

/** The ticket office's coordinate: "Ski Pass Office", OSM, medium certainty; to confirm on site in January (research/places.md). */
private const val OFFICE_NAV = "https://www.google.com/maps/dir/?api=1&destination=42.470828,44.487555&travelmode=walking"
private const val SKIPASS_PKG = "com.lemondo.skipass"

/** P.21: two round buttons ending the office row: walking directions to the office, and the SKIPASS app (or its store page). */
@Composable
private fun OfficeButtons(k: SheetInk, haptics: Haptics) {
    val ctx = androidx.compose.ui.platform.LocalContext.current
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
        RoundAction(k, stringResource(R.string.app_sr_office_nav), stringResource(R.string.app_sr_office_nav), false) {
            haptics.tick(.3f); Qa.log("redesign skipass office nav")
            runCatching { ctx.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(OFFICE_NAV)).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) }
        }
        val appName = stringResource(R.string.app_skipass_app, "Google Play")
        RoundAction(k, appName, appName, true) {
            haptics.tick(.3f); Qa.log("redesign skipass app")
            val launch = ctx.packageManager.getLaunchIntentForPackage(SKIPASS_PKG)
            val store = android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse("https://play.google.com/store/apps/details?id=$SKIPASS_PKG"))
            runCatching { ctx.startActivity((launch ?: store).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) }
        }
    }
}

/** A 40 round button (44 to touch) with a drawn icon: the arrow (navigation) or a phone (the app); a long press shows [name]. */
@Composable
private fun RoundAction(k: SheetInk, aria: String, name: String, phone: Boolean, onClick: () -> Unit) {
    val hold = rememberNameHold()
    Box(Modifier.size(44.dp).nameHold(hold, k, withClickSemantics = false, onClick = onClick)
        .clearAndSetSemantics { contentDescription = aria; role = Role.Button; onClick { onClick(); true } }, contentAlignment = Alignment.Center) {
        Box(Modifier.size(42.dp).enamel(Enamel.PETROL, CircleShape, rays = false, pool = .5f), contentAlignment = Alignment.Center) {
            Canvas(Modifier.size(19.dp)) {
                val w = size.width; val st = Stroke(width = 1.8.dp.toPx(), cap = androidx.compose.ui.graphics.StrokeCap.Round, join = androidx.compose.ui.graphics.StrokeJoin.Round)
                if (phone) {
                    drawRoundRect(Color.White, Offset(w * .27f, w * .05f), Size(w * .46f, w * .9f), CornerRadius(w * .1f), style = st)
                    drawLine(Color.White, Offset(w * .43f, w * .8f), Offset(w * .57f, w * .8f), st.width, cap = androidx.compose.ui.graphics.StrokeCap.Round)
                } else {
                    val p = Path().apply { moveTo(w * .92f, w * .08f); lineTo(w * .1f, w * .45f); lineTo(w * .52f, w * .52f); lineTo(w * .6f, w * .92f); close() }
                    drawPath(p, Color.White, style = st)
                }
            }
        }
        NamePill(hold, name, k, above = true)
    }
}

@Composable
private fun isRtl() = androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl

/** A row 44 high: an icon and the words at the start, the value (or the link) at the end, a divider under it. */
@Composable
private fun InfoRow(icon: RowIcon, text: String, k: SheetInk, value: String? = null, last: Boolean, end: (@Composable () -> Unit)? = null) {
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 44.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Canvas(Modifier.size(19.dp).clearAndSetSemantics { }) { drawRowIcon(icon, k.ink2) }
            Text(text, Modifier.weight(1f), fontFamily = Gudi, fontSize = 15.5.sp, color = k.ink)
            if (value != null) Text(value, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, textAlign = TextAlign.End)
            end?.invoke()
        }
        if (!last) LineH(k)
    }
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawRowIcon(icon: RowIcon, c: Color) {
    val w = size.width; val s = Stroke(width = 1.8.dp.toPx())
    when (icon) {
        RowIcon.Pin -> {
            val p = Path().apply { moveTo(w * .5f, w * .95f); cubicTo(w * .1f, w * .55f, w * .15f, w * .05f, w * .5f, w * .05f); cubicTo(w * .85f, w * .05f, w * .9f, w * .55f, w * .5f, w * .95f); close() }
            drawPath(p, c, style = s); drawCircle(c, w * .12f, Offset(w * .5f, w * .4f))
        }
        RowIcon.Card -> {
            drawRoundRect(c, Offset(w * .05f, w * .2f), Size(w * .9f, w * .6f), CornerRadius(w * .1f), style = s)
            drawLine(c, Offset(w * .05f, w * .42f), Offset(w * .95f, w * .42f), s.width)
        }
        RowIcon.Moon -> {
            val p = Path().apply { moveTo(w * .7f, w * .1f); cubicTo(w * .2f, w * .15f, w * .1f, w * .8f, w * .6f, w * .9f); cubicTo(w * .85f, w * .93f, w * .95f, w * .8f, w * .95f, w * .8f); cubicTo(w * .55f, w * .7f, w * .5f, w * .3f, w * .7f, w * .1f); close() }
            drawPath(p, c, style = s)
        }
    }
}

/** The tiles go to two weeks: the rule's limit ([Prices.MAX_DAYS]). */
private const val MAX_TILES = Prices.MAX_DAYS
