package io.github.pini236.skiapp.whatsnew

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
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
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.data.SiteData
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.redesign.Gudi
import io.github.pini236.skiapp.redesign.Hints
import io.github.pini236.skiapp.redesign.RedesignQa
import io.github.pini236.skiapp.redesign.SheetInk
import io.github.pini236.skiapp.redesign.sheetShape
import io.github.pini236.skiapp.redesign.sheetWidth
import io.github.pini236.skiapp.skipass.Prices
import io.github.pini236.skiapp.ui.Icons
import java.io.File
import java.time.LocalDate

/**
 * The chrome of "new this season" (WN, design/handoff/2026-12-13-whats-new-2, boards WN13, WN19, WN2, WN7): the menu
 * tile, the pre-season sheet tile, the one-time discovery card after the update and the before-you-go card. Every
 * entry hands over through [WhatsNewState] (the mountain screen opens the shelf lens); nothing here is sent anywhere.
 */
object WhatsNewChromeRules {
    /** The phone's own preferences (the same file as the mountain's hints): the whats-new.json `rev` already shown. */
    const val PREFS = "redesign"
    const val SEEN_REV = "wn_seen_rev"
    const val CAMS_URL = "https://mta.ski/en/resorts/gudauri-kobi#webcams"
    const val BEFORE_ID = "before-you-go"

    /** The number on the tiles and the discovery card: only the MTA-announced items (WN00). */
    fun count(d: WhatsNew.Data?): Int = d?.announcedCount ?: 0

    /**
     * Whether the discovery card shows now: once per phone per `rev` of whats-new.json, only when there is something
     * announced, the mountain is bare (no sheet, card or lens up), and the first-run flow (the mountain's hints, the
     * location question) is over.
     */
    fun showDiscovery(seenRev: Int, rev: Int, count: Int, mountainBare: Boolean, firstRunDone: Boolean): Boolean =
        rev > 0 && count > 0 && seenRev < rev && mountainBare && firstRunDone

    /** The one-day adult price, only from the site's price list (prices.json, pass `d1`), and only while it is valid. */
    fun dayPrice(p: Prices?, today: LocalDate): Int? = p?.takeIf { it.valid(today) }?.passes?.firstOrNull { it.id == "d1" }?.adult

    fun before(d: WhatsNew.Data?): WhatsNew.Item? = d?.item(BEFORE_ID)?.takeIf { it.kind == WhatsNew.Kind.INFO }
}

/** The chrome's own state: the before-you-go card, opened from the pre-season sheet or the list's "more". Main thread only. */
object WhatsNewChrome {
    var beforeOpen by mutableStateOf(false)

    /** the last read, for a screen's first frame (never a file read on the main thread) */
    @Volatile var cached: WhatsNew.Data? = null
        private set

    /** whats-new.json and new-routes.json through the site data the app keeps (the downloaded copy, else the packaged one). */
    fun load(ctx: Context): WhatsNew.Data? = cached ?: runCatching {
        @Suppress("DEPRECATION")
        val info = ctx.packageManager.getPackageInfo(ctx.packageName, 0)
        val version = if (android.os.Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
        val site = SiteData(File(ctx.filesDir, "site-data"), version, { n: String -> ctx.assets.open("data/$n").bufferedReader().use { it.readText() } })
        WhatsNew.parse(site.read("whats-new.json"), runCatching { site.read("new-routes.json") }.getOrNull())
    }.getOrNull().also { if (it != null) cached = it }

    internal fun seenRev(ctx: Context) = ctx.getSharedPreferences(WhatsNewChromeRules.PREFS, Context.MODE_PRIVATE).getInt(WhatsNewChromeRules.SEEN_REV, 0)
    internal fun setSeen(ctx: Context, rev: Int) {
        ctx.getSharedPreferences(WhatsNewChromeRules.PREFS, Context.MODE_PRIVATE).edit().putInt(WhatsNewChromeRules.SEEN_REV, rev).apply()
    }

    /** Hand over to the mountain screen: the shelf on the "new this season" lens. */
    fun openLens() { WhatsNewState.requestedLens = WnLens.NEW; Qa.log("redesign wn lens requested") }
}

@Composable
private fun rememberWnData(): WhatsNew.Data? {
    val ctx = LocalContext.current
    val d by produceState(WhatsNewChrome.cached) {
        if (value == null) value = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) { WhatsNewChrome.load(ctx) }
    }
    return d
}

// ---------------------------------------------------------------------------------------------------------- WN13

/** WN13: the wide tile above the menu's grid (the menu's own tile kind); hidden while nothing is announced. */
@Composable
internal fun WhatsNewMenuTile(k: SheetInk, bg: Color, tint: Color, haptics: Haptics, onTap: () -> Unit) {
    val n = WhatsNewChromeRules.count(rememberWnData())
    if (n <= 0) return
    val title = stringResource(R.string.app_wn_title)
    val line = pluralStringResource(R.plurals.app_wn_count, n, n.toString())
    Column(Modifier.fillMaxWidth().heightIn(min = 104.dp).clip(RoundedCornerShape(22.dp)).background(bg)
        .border(1.dp, k.line, RoundedCornerShape(22.dp))
        .semantics(mergeDescendants = true) { role = Role.Button }
        .clickable { haptics.tick(.3f); Qa.log("redesign wn menu tile"); onTap() }.padding(horizontal = 14.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.SpaceBetween) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
            Box(Modifier.size(36.dp).clip(CircleShape).background(tint), contentAlignment = Alignment.Center) { WnFlag(k.acc, 20.dp) }
            Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = k.acc, maxLines = 1,
                style = TextStyle(fontFeatureSettings = "tnum"))
        }
        Column {
            Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(line, fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

// ---------------------------------------------------------------------------------------------------------- WN19

/** WN19: the third row of the pre-season sheet: the flag, the title and count, the numeral, a chevron; under it the before-you-go row. */
@Composable
internal fun WhatsNewSeasonTile(k: SheetInk, haptics: Haptics, onTap: () -> Unit) {
    val d = rememberWnData()
    val n = WhatsNewChromeRules.count(d)
    if (n <= 0) return
    val shape = RoundedCornerShape(20.dp)
    val fill = if (k.night) Color(0x0FFFFFFF) else Color(0x09141E32)
    Row(Modifier.fillMaxWidth().heightIn(min = 64.dp).clip(shape).background(fill).border(1.dp, k.line, shape)
        .semantics(mergeDescendants = true) { role = Role.Button }
        .clickable { haptics.tick(.3f); Qa.log("redesign wn season tile"); onTap() }.padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(44.dp).clip(CircleShape).background(k.acc.copy(alpha = if (k.night) .18f else .12f)), contentAlignment = Alignment.Center) { WnFlag(k.acc, 24.dp) }
        Column(Modifier.weight(1f)) {
            Text(stringResource(R.string.app_wn_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(pluralStringResource(R.plurals.app_wn_count, n, n.toString()), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 2)
        }
        Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 34.sp, color = k.acc, maxLines = 1, style = TextStyle(fontFeatureSettings = "tnum"))
        Icon(Icons.chevron, null, Modifier.size(18.dp), tint = k.ink2)
    }
    if (WhatsNewChromeRules.before(d) != null) Row(Modifier.fillMaxWidth().heightIn(min = 44.dp).clip(RoundedCornerShape(14.dp))
        .semantics(mergeDescendants = true) { role = Role.Button }
        .clickable { haptics.tick(.3f); Qa.log("redesign wn before open"); WhatsNewChrome.beforeOpen = true }.padding(horizontal = 6.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Icon(Icons.info, null, Modifier.size(18.dp), tint = k.acc)
        Text(stringResource(R.string.app_wn_before), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 14.sp, color = k.ink, maxLines = 1)
        Icon(Icons.chevron, null, Modifier.size(16.dp), tint = k.ink2)
    }
}

// ---------------------------------------------------------------------------------------------- the host (WN2, WN7)

/**
 * Everything of the chrome that floats over the mountain: the one-time discovery card and the before-you-go card.
 * [mountainBare]: no sheet, card or lens is up and nothing asks the user anything (the mountain screen's own rule).
 */
@Composable
internal fun WhatsNewOverlays(night: Boolean, haptics: Haptics, prices: Prices?, today: LocalDate, mountainBare: Boolean) {
    val ctx = LocalContext.current
    val d = rememberWnData()
    val k = remember(night) { SheetInk(night) }
    var discover by remember { mutableStateOf(false) }
    // the emulator's commands (qa/run.sh, debug only): the discovery card regardless of the stored rev, the before-you-go card
    LaunchedEffect(RedesignQa.seq) {
        when (RedesignQa.cmd) {
            "wn:discover" -> { discover = true; Qa.log("redesign wn discover shown qa") }
            "wn:discover:off" -> discover = false
            "wn:before" -> WhatsNewChrome.beforeOpen = true
            "wn:before:off" -> WhatsNewChrome.beforeOpen = false
        }
    }
    // never on its own in an emulator run: it would cover the other parts' pictures
    val auto = !(Qa.enabled && RedesignQa.asked)
    LaunchedEffect(mountainBare, d, auto) {
        val data = d ?: return@LaunchedEffect
        if (!auto || discover) return@LaunchedEffect
        val firstRunDone = Hints.next(ctx, Hints.MOUNTAIN) == -1
        if (!WhatsNewChromeRules.showDiscovery(WhatsNewChrome.seenRev(ctx), data.rev, WhatsNewChromeRules.count(data), mountainBare, firstRunDone)) return@LaunchedEffect
        kotlinx.coroutines.delay(1200) // the mountain settles first; a sheet opened meanwhile cancels this (the key changes)
        WhatsNewChrome.setSeen(ctx, data.rev)
        discover = true
        Qa.log("redesign wn discover shown")
    }
    if (discover && d != null && (mountainBare || !auto)) WnDiscovery(d, k, haptics,
        onTour = { discover = false; WhatsNewChrome.openLens() }, onLater = { discover = false; Qa.log("redesign wn discover later") })
    if (WhatsNewChrome.beforeOpen) WnBefore(WhatsNewChromeRules.before(d), WhatsNewChromeRules.dayPrice(prices, today), k, haptics) {
        WhatsNewChrome.beforeOpen = false; Qa.log("redesign wn before closed")
    }
}

/** WN2: the small card over the mountain once after the update: the mark and the title, the count, tour and later. */
@Composable
private fun WnDiscovery(d: WhatsNew.Data, k: SheetInk, haptics: Haptics, onTour: () -> Unit, onLater: () -> Unit) {
    val n = WhatsNewChromeRules.count(d)
    androidx.activity.compose.BackHandler { onLater() }
    Box(Modifier.fillMaxSize()) {
        val shape = RoundedCornerShape(26.dp)
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().navigationBarsPadding().padding(start = 12.dp, end = 12.dp, bottom = 14.dp)
            .shadow(10.dp, shape).clip(shape).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, shape)
            .padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.heightIn(min = 40.dp)) {
                WnMarkPin(k)
                Text(stringResource(R.string.app_wn_title), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 22.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(n.toString(), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = k.acc, maxLines = 1, style = TextStyle(fontFeatureSettings = "tnum"))
            }
            Text(pluralStringResource(R.plurals.app_wn_count, n, n.toString()), fontFamily = Gudi, fontSize = 14.sp, color = k.ink2, maxLines = 2)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                WnButton(stringResource(R.string.app_wn_tour), k, true, haptics, Modifier.weight(1f), onTour)
                WnButton(stringResource(R.string.app_wn_later), k, false, haptics, Modifier.weight(1f), onLater)
            }
        }
    }
}

@Composable
private fun WnButton(text: String, k: SheetInk, primary: Boolean, haptics: Haptics, mod: Modifier, onTap: () -> Unit) {
    val shape = RoundedCornerShape(24.dp)
    Box(mod.heightIn(min = 48.dp).clip(shape).background(if (primary) k.acc else Color.Transparent)
        .let { if (primary) it else it.border(1.dp, k.line, shape) }
        .semantics { role = Role.Button }.clickable { haptics.tick(.3f); onTap() }.padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = if (primary) k.onAcc else k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** WN7: before you travel: the opening, the day price, Fast Track, the entry insurance and MTA's cameras (a link out). */
@Composable
private fun WnBefore(item: WhatsNew.Item?, dayPrice: Int?, k: SheetInk, haptics: Haptics, onClose: () -> Unit) {
    val ctx = LocalContext.current
    androidx.activity.compose.BackHandler { onClose() }
    LaunchedEffect(Unit) { Qa.log("redesign wn before shown") }
    Box(Modifier.fillMaxSize().background(k.veil).pointerInput(Unit) { detectTapGestures { onClose() } }) {
        val top = sheetShape()
        Column(Modifier.align(Alignment.BottomCenter).sheetWidth().pointerInput(Unit) { detectTapGestures { } }
            .shadow(8.dp, top).clip(top).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, top)
            .navigationBarsPadding().padding(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 18.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Box(Modifier.align(Alignment.CenterHorizontally).size(38.dp, 5.dp).clip(RoundedCornerShape(3.dp)).background(k.line))
            Row(Modifier.fillMaxWidth().heightIn(min = 40.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.app_wn_before), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 20.sp, color = k.ink, maxLines = 1)
                WnMarkPin(k)
            }
            if (item?.opening != null) WnRow(Icons.calendar, stringResource(R.string.app_wn_opening), k)
            if (dayPrice != null) WnRow(Icons.ticket, stringResource(R.string.app_wn_day_price, java.text.NumberFormat.getIntegerInstance().format(dayPrice)), k)
            WnRow(Icons.lift, stringResource(R.string.app_wn_fast_track), k)
            WnRow(Icons.info, stringResource(R.string.app_wn_insurance), k)
            WnRow(Icons.out, stringResource(R.string.app_wn_cams), k) {
                haptics.tick(.3f); Qa.log("redesign wn cams link")
                runCatching { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(WhatsNewChromeRules.CAMS_URL)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }
        }
    }
}

@Composable
private fun WnRow(icon: ImageVector, text: String, k: SheetInk, onTap: (() -> Unit)? = null) {
    val shape = RoundedCornerShape(18.dp)
    val fill = if (k.night) Color(0x0FFFFFFF) else Color(0x09141E32)
    Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).clip(shape).background(fill)
        .let { if (onTap != null) it.semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onTap) else it.semantics(mergeDescendants = true) { } }
        .padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(34.dp).clip(CircleShape).background(k.acc.copy(alpha = if (k.night) .18f else .12f)), contentAlignment = Alignment.Center) {
            Icon(icon, null, Modifier.size(18.dp), tint = k.acc)
        }
        Text(text, Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 14.5.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
        if (onTap != null) Icon(Icons.chevron, null, Modifier.size(18.dp), tint = k.ink2)
    }
}

// --------------------------------------------------------------------------------------------------- the marks

/**
 * The "new" mark as a plain round accent pin with its word.
 * TODO(WN): replace with the shared mark in whatsnew/WhatsNewStyle.kt once the manager unifies it (a designer is redoing it).
 */
@Composable
private fun WnMarkPin(k: SheetInk) {
    Box(Modifier.heightIn(min = 26.dp).clip(RoundedCornerShape(13.dp)).background(k.acc).padding(horizontal = 10.dp, vertical = 3.dp), contentAlignment = Alignment.Center) {
        Text(stringResource(R.string.app_wn_mark), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.onAcc, maxLines = 1)
    }
}

/** A small planted flag (WN13, WN19 icon): a pole and a pennant. TODO(WN): take the flag from WhatsNewStyle.kt when unified. */
@Composable
private fun WnFlag(color: Color, size: Dp) {
    Canvas(Modifier.size(size)) {
        val w = this.size.width; val h = this.size.height
        val x = w * .3f
        drawLine(color, Offset(x, h * .12f), Offset(x, h * .9f), strokeWidth = w * .09f, cap = StrokeCap.Round)
        val p = Path().apply { moveTo(x, h * .14f); lineTo(w * .86f, h * .3f); lineTo(x, h * .48f); close() }
        drawPath(p, color)
    }
}
