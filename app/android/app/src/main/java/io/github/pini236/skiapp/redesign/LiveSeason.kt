package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.clickable
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.draw.clip
import androidx.compose.animation.animateContentSize
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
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
import io.github.pini236.skiapp.season.Season
import io.github.pini236.skiapp.season.shortDate
import io.github.pini236.skiapp.trip.Trip
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Icon
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextOverflow
import io.github.pini236.skiapp.ui.Icons
import io.github.pini236.skiapp.ui.Motion

/**
 * The completion round, part 2 (Q10, design/handoff/2026-11-21-redesign-around, section 8): before the season, with no
 * fresh report on the lifts and the opening date (season.open in resorts.json) not behind us, the mountain opens with
 * the count of days, round 39's rules (Season.decide) for tomorrow, the day itself, a date gone by and a date moved.
 * The sheet under it: the planned date and its source, "your trip" (Q07, Q08) and the ski pass (Q09). A tap on the
 * number, or pulling the sheet down, gives the usual mountain; the count comes back the next time the app opens.
 */
internal object LiveSeasonRules {
    /** Whether the mountain opens on the count: a date ahead or today, or one gone by with no report; never when the season is live (Season.decide). */
    fun shown(around: Around?): Boolean = around != null && (around.opening != null || around.lateOpen != null)
}

@Composable
internal fun BoxScope.LiveSeason(around: Around, night: Boolean, haptics: Haptics, onTrip: () -> Unit, onSkipass: () -> Unit, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    val o = around.opening
    val late = around.lateOpen
    val open = o?.open ?: late ?: return
    val date = shortDate(open)
    androidx.activity.compose.BackHandler { onClose() }
    val loc = LocalConfiguration.current.locales[0] ?: Locale.getDefault()
    val wd = remember(open, loc) { open.format(DateTimeFormatter.ofPattern("EEEE", loc)) }
    // the head: what the top pill shows (kind, ring fraction), the days inside the ring
    val today = o?.kind == Season.Kind.OPENING_DAY
    val tomorrow = o?.kind == Season.Kind.COUNTDOWN && o.days == 1
    val title: String; val sub: String
    when {
        today -> { title = stringResource(R.string.app_season_today); sub = stringResource(R.string.app_season_today_sub) }
        o == null -> { title = stringResource(R.string.app_season_late, date); sub = stringResource(R.string.app_season_late_sub) }
        tomorrow -> { title = stringResource(R.string.app_season_tomorrow); sub = stringResource(R.string.app_season_tomorrow_sub, date) }
        o.postponed -> { title = stringResource(R.string.app_season_moved, date); sub = stringResource(R.string.app_season_moved_sub) }
        else -> { title = stringResource(R.string.app_tp_lifts_up_on, date); sub = "$wd · " + stringResource(R.string.app_season_source) }
    }
    val progress = o?.progress ?: 1f
    val days = if (o != null && o.kind == Season.Kind.COUNTDOWN) o.days else null
    val ringLabel = if (days != null) pluralStringResource(R.plurals.app_season_days_a11y, days, days.toString(), date) else "$title. $sub"
    val trip = around.trip
    val dFlight = trip?.let { (it.out.date.toEpochDay() - around.today.toEpochDay()).toInt() }
    val pr = around.prices?.takeIf { it.valid(around.today) }
    val nPass = trip?.skiDayCount()?.takeIf { it in 1..io.github.pini236.skiapp.skipass.Prices.MAX_DAYS } ?: 1
    val total = pr?.price(nPass, false)?.total
    val adult = stringResource(R.string.app_skipass_adult)
    val passLabel = pluralStringResource(R.plurals.app_skipass_hero, nPass, adult, nPass.toString())
    val buy = stringResource(R.string.app_season_tile_buy)
    val big = LocalDensity.current.fontScale > 1.5f
    val tripLine = trip?.let { skiLine(it) }
    // the sheet: pulled down, the usual mountain
    Box(Modifier.align(Alignment.BottomCenter).pullSheet(onDown = { Qa.log("redesign season closed pull"); onClose() })) {
        LiveSheet(k, opaque = true) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                SeasonRing(progress, days, k, ringLabel)
                Column(Modifier.weight(1f)) {
                    Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = k.ink, maxLines = 2)
                    Text(sub, fontFamily = Gudi, fontSize = 13.sp, color = k.ink2, maxLines = 2, overflow = TextOverflow.Ellipsis)
                }
            }
            val flightN = dFlight?.takeIf { it > 0 }
            val whenFly = stringResource(R.string.trip_when_fly)
            val whenSub = stringResource(R.string.app_season_tile_when_sub)
            val flightLabel = flightN?.let { pluralStringResource(R.plurals.app_season_tile_flight, it) }
            val flightA11y = flightN?.let { pluralStringResource(R.plurals.common_days_to_flight, it, it.toString()) }
            val tileA: @Composable (Modifier) -> Unit = { m ->
                if (trip == null) SeasonTile(m, k, Icons.plus, "$whenFly, $whenSub", big = null, bigText = whenFly, label = null, sub = whenSub) {
                    haptics.tick(.3f); Qa.log("redesign season trip"); onTrip() }
                else SeasonTile(m, k, Icons.plane, listOfNotNull(flightA11y, tripLine).joinToString(", "), big = flightN?.toString(), bigText = null,
                    label = flightLabel ?: tripLine, sub = if (flightN != null) tripLine else null) {
                    haptics.tick(.3f); Qa.log("redesign season trip"); onTrip() }
            }
            val tileB: @Composable (Modifier) -> Unit = { m ->
                val a11y = passLabel + (total?.let { ", " + stringResource(R.string.app_skipass_price, it.toString()) } ?: "") + ", " + buy
                SeasonTile(m, k, Icons.ticket, a11y, big = total?.toString(), bigText = null, price = true, label = passLabel, sub = buy) {
                    haptics.tick(.3f); Qa.log("redesign season skipass"); onSkipass() }
            }
            if (big) { tileA(Modifier.fillMaxWidth()); tileB(Modifier.fillMaxWidth()) }
            else Row(Modifier.fillMaxWidth().height(IntrinsicSize.Max), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                tileA(Modifier.weight(1f).fillMaxHeight()); tileB(Modifier.weight(1f).fillMaxHeight())
            }
            // WN19: the third row, "new this season" (the shelf on its lens), and the before-you-go card under it
            io.github.pini236.skiapp.whatsnew.WhatsNewSeasonTile(k, haptics) { io.github.pini236.skiapp.whatsnew.WhatsNewChrome.openLens(); onClose() }
        }
    }
}

/** The pill's wait ring grown to 84 dp (stroke 5), the days inside; on open it grows in (250 ms), none with animations off. */
@Composable
private fun SeasonRing(progress: Float, days: Int?, k: SheetInk, label: String) {
    val ctx = LocalContext.current
    val reduced = remember { Motion.reduced(ctx) }
    val grow = remember { Animatable(if (reduced) 1f else 0.45f) }
    LaunchedEffect(Unit) { if (!reduced) grow.animateTo(1f, tween(250)) }
    Box(Modifier.size(84.dp).graphicsLayer { scaleX = grow.value; scaleY = grow.value }
        .semantics { contentDescription = label }, contentAlignment = Alignment.Center) {
        Canvas(Modifier.size(84.dp)) {
            val w = 5.dp.toPx(); val r = (size.minDimension - w) / 2
            val tl = Offset(w / 2, w / 2); val sz = Size(2 * r, 2 * r)
            drawArc(k.line, 0f, 360f, false, tl, sz, style = Stroke(w))
            drawArc(k.acc, -90f, 360f * progress, false, tl, sz, style = Stroke(w, cap = StrokeCap.Round))
        }
        if (days != null) Text(days.toString(), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = if (days >= 100) 26.sp else 32.sp, color = k.ink,
            style = TextStyle(fontFeatureSettings = "tnum"), maxLines = 1)
    }
}

@Composable
private fun SeasonTile(modifier: Modifier, k: SheetInk, icon: androidx.compose.ui.graphics.vector.ImageVector, a11y: String, big: String?,
                       bigText: String?, price: Boolean = false, label: String?, sub: String?, go: () -> Unit) {
    val shape = RoundedCornerShape(20.dp)
    val fill = if (k.night) Color(0x0FFFFFFF) else Color(0x09141E32)
    Box(modifier.heightIn(min = 128.dp).clip(shape).background(fill).border(1.dp, k.line, shape)
        .clearAndSetSemantics { contentDescription = a11y; role = Role.Button; onClick { go(); true } }.clickable(onClick = go)) {
        Column(Modifier.fillMaxWidth().padding(start = 14.dp, end = 14.dp, top = 12.dp, bottom = 13.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Box(Modifier.size(30.dp).clip(CircleShape).background(k.acc.copy(alpha = if (k.night) .18f else .12f)), contentAlignment = Alignment.Center) {
                Icon(icon, null, Modifier.size(16.dp), tint = k.acc)
            }
            Spacer(Modifier.height(6.dp))
            if (bigText != null) Text(bigText, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 20.sp, color = k.acc, maxLines = 2)
            else if (big != null) Row(verticalAlignment = Alignment.Bottom) {
                Text(big, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 34.sp, color = k.ink, style = TextStyle(fontFeatureSettings = "tnum"), maxLines = 1)
                if (price) Text("\u20BE", fontFamily = Gudi, fontWeight = FontWeight.Normal, fontSize = 20.sp, color = k.ink, modifier = Modifier.padding(start = 2.dp, bottom = 5.dp))
            }
            if (label != null) Text(label, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = k.ink, maxLines = 3)
            if (sub != null) Text(sub, fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 3)
        }
        Icon(Icons.chevron, null, Modifier.align(Alignment.TopEnd).padding(top = 10.dp, end = 10.dp).size(16.dp), tint = k.ink2.copy(alpha = .7f))
    }
}
