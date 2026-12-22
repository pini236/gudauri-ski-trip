package io.github.pini236.skiapp.group

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.BiasAlignment
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.ui.res.painterResource
import androidx.compose.foundation.Image
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.home.drawSnow
import io.github.pini236.skiapp.home.snowCap
import io.github.pini236.skiapp.home.SnowKind
import io.github.pini236.skiapp.home.SnowPaint
import io.github.pini236.skiapp.ui.Icons
import io.github.pini236.skiapp.ui.Ski
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

/*
 * The pieces the account and group screens share (design/round10/build.py: the snowy cards, the sheet, the switch,
 * the buttons). Square corners, touch targets of at least 44, the tokens' colours.
 */

/** A paper card with a coloured top edge and fresh snow on it (A1, Q3). */
@Composable
fun SnowCard(edge: Color, seed: Int, modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    val c = Ski.colors
    Column(
        modifier.fillMaxWidth()
            .shadow(6.dp, RectangleShape, ambientColor = Color(0x1A13233A), spotColor = Color(0x1A13233A))
            .background(c.paper)
            .drawWithCache {
                // the site's .ac-card with data-snow-pile: piles over the 6 top border
                val snow = snowCap(seed, size.width, density, SnowKind.PILE, border = 6f); val paint = SnowPaint(c, snow)
                onDrawWithContent {
                    drawContent()
                    drawRect(edge, Offset.Zero, Size(size.width, 6.dp.toPx()))
                    drawSnow(snow, paint)
                }
            }
            .padding(start = 16.dp, end = 16.dp, top = 22.dp, bottom = 16.dp),
        content = content,
    )
}

/** A big title in the sign voice, at a given canvas size. */
@Composable
fun Display(text: String, size: Float, modifier: Modifier = Modifier, color: Color = Ski.colors.ink) =
    Text(text, modifier, style = Ski.type.title.copy(fontSize = Ski.type.title.fontSize * (size / 44f)), color = color)

@Composable
fun Muted(text: String, modifier: Modifier = Modifier, size: Float = 13.5f) =
    Text(text, modifier, style = Ski.type.small.copy(fontSize = size.sp), color = Ski.colors.muted)

/** A bottom sheet over the dimmed screen (A2, A5, Q7): a tap outside or Back closes it. */
@Composable
fun BoxScope.Sheet(onDismiss: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    BackHandler(onBack = onDismiss)
    Box(Modifier.matchParentSize().background(Color(0x8C07272D)).clickable(MutableInteractionSource(), null, onClick = onDismiss))
    Column(
        Modifier.align(Alignment.BottomCenter).fillMaxWidth()
            .shadow(16.dp, RoundedCornerShape(topStart = 26.dp, topEnd = 26.dp)).background(Ski.colors.paper)
            .clickable(MutableInteractionSource(), null) {} // taps inside stay inside
            .navigationBarsPadding().imePadding()
            .verticalScroll(rememberScrollState())
            .padding(start = 20.dp, end = 20.dp, top = 10.dp, bottom = 24.dp),
    ) {
        Box(Modifier.align(Alignment.CenterHorizontally).width(44.dp).height(5.dp).background(Ski.colors.rule, RoundedCornerShape(3.dp)))
        Box(Modifier.height(14.dp))
        content()
    }
}

/**
 * The switch of the site's settings (.ab-sw, round 18): 52 by 30, grey when off and green when on, a paper knob of 24
 * that slides from the start of the row's end to its end when on.
 */
@Composable
fun Toggle(label: String, sub: String?, on: Boolean, onChange: (Boolean) -> Unit, enabled: Boolean = true) {
    val c = Ski.colors
    val state = stringResource(if (on) R.string.app_on else R.string.app_off)
    Row(
        Modifier.fillMaxWidth().heightIn(min = 52.dp).clickable(enabled = enabled, role = Role.Switch) { onChange(!on) }
            .semantics { stateDescription = state }.padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Column(Modifier.weight(1f)) {
            Text(label, style = Ski.type.bodyBold.copy(fontSize = 15.5.sp), color = c.ink)
            if (sub != null) Text(sub, style = Ski.type.small, color = c.muted)
        }
        val slide by animateFloatAsState(if (on) 1f else -1f, tween(200), label = "switch")
        Box(Modifier.width(52.dp).height(30.dp).background(if (on) c.green else c.rule)) {
            Box(Modifier.align(BiasAlignment(slide, 0f)).padding(3.dp).size(24.dp)
                .shadow(1.5.dp, RectangleShape, ambientColor = c.shadow, spotColor = c.shadow).background(c.paper))
        }
    }
    Box(Modifier.fillMaxWidth().height(1.dp).background(c.rule))
}

enum class Look { INK, GHOST, DANGER, GOLD }

/** The other buttons of the canvas: ink, an outlined one, red for a destructive one. */
@Composable
fun Button2(text: String, look: Look, onClick: () -> Unit, modifier: Modifier = Modifier, icon: ImageVector? = null, small: Boolean = false, full: Boolean = true, enabled: Boolean = true) {
    val c = Ski.colors
    val (bg, fg, line) = when (look) {
        // the site's .ac-btn: ink with paper text, so the light one by night (round 18)
        Look.INK -> Triple(c.ink, c.paper, null)
        Look.GHOST -> Triple(Color.Transparent, c.ink, c.ink)
        Look.DANGER -> Triple(Color.Transparent, c.red, c.red)
        Look.GOLD -> Triple(Color(0xFFF4B942), Color(0xFF13233A), null)
    }
    Row(
        modifier.let { if (full) it.fillMaxWidth() else it }.background(bg).let { if (line != null) it.border(2.dp, line) else it }
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick).heightIn(min = if (small) 44.dp else 52.dp).padding(horizontal = 18.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
    ) {
        if (icon != null) Icon(icon, null, Modifier.size(20.dp), tint = fg)
        Text(text, style = Ski.type.bodyBold.copy(fontSize = if (small) 15.sp else 16.5.sp), color = if (enabled) fg else fg.copy(alpha = .5f))
    }
}

/**
 * "Continue with Google": white, a grey outline and the G mark, as Google's button looks on Android. The real
 * sign-in sheet comes from the system (Credential Manager).
 */
@Composable
fun GoogleButton(text: String, onClick: () -> Unit, enabled: Boolean = true) {
    Row(
        Modifier.fillMaxWidth().background(Color.White).border(1.dp, Color(0xFF747775)).clickable(enabled = enabled, role = Role.Button, onClick = onClick)
            .heightIn(min = 52.dp).padding(horizontal = 18.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
    ) {
        // Google's own "G" (round 13, item 3), as on the site's button
        Image(painterResource(R.drawable.ic_google_g), null, Modifier.size(20.dp))
        Text(text, style = Ski.type.bodyBold.copy(fontSize = 16.5.sp), color = Color(0xFF1F1F1F))
    }
}

/** A person's first letter in a square (A4, Q10): ink for admins, pale for members. */
@Composable
fun Avatar(name: String, strong: Boolean, sizeDp: Int = 36) {
    val c = Ski.colors
    Box(Modifier.size(sizeDp.dp).background(if (strong) c.ink else c.grid), contentAlignment = Alignment.Center) {
        Text(name.trim().take(1), style = Ski.type.title.copy(fontSize = (sizeDp * .66f).sp), color = if (strong) c.paper else c.ink)
    }
}

/**
 * The way a refusal from the server reads in the user's language: a message for every code in server/CONTRACT.md that
 * a person can meet. The site's own words (group.err_*) where they fit the app as they are, so both read the same.
 */
@Composable
fun errorText(e: Throwable?): String? {
    if (e == null) return null
    return stringResource(errorRes((e as? ApiException)?.code ?: "offline"))
}

fun errorRes(code: String): Int = when (code) {
    "not_admin" -> R.string.group_err_not_admin
    "last_admin" -> R.string.group_err_last_admin
    "admin_must_register" -> R.string.group_err_admin_must_register
    "must_register", "not_registered" -> R.string.app_err_not_registered
    "not_a_guest" -> R.string.app_err_not_a_guest
    "not_signed_in", "no_session" -> R.string.app_err_not_signed_in
    "unknown_action" -> R.string.app_err_update_app
    "too_many_groups" -> R.string.app_err_too_many_groups
    "group_full" -> R.string.app_g_full
    "already_member" -> R.string.app_err_already_member
    "not_member" -> R.string.app_g_gone
    "sign_in_instead" -> R.string.app_g_sign_in_instead
    "group_has_admin" -> R.string.app_err_group_has_admin
    "use_leave_group" -> R.string.app_err_use_leave_group
    "trip_not_in_group" -> R.string.app_err_trip_not_in_group
    "invalid_ticket" -> R.string.app_err_invalid_ticket
    "member_owns_trip" -> R.string.group_err_member_owns_trip
    "request_closed" -> R.string.group_err_request_closed
    "member_gone" -> R.string.group_err_member_gone
    "too_many_trips" -> R.string.group_err_too_many_trips
    "too_many_meetups" -> R.string.group_err_too_many_meetups
    "trip_not_yours" -> R.string.group_err_trip_not_yours
    "invalid_name" -> R.string.group_err_invalid_name
    "invalid_input" -> R.string.group_err_invalid_input
    "not_allowed" -> R.string.group_err_not_allowed
    "not_found" -> R.string.app_err_not_found
    "conflict" -> R.string.app_err_conflict
    "server_error" -> R.string.group_err_server_error
    "rate_limited" -> R.string.join_st_rate_limited
    "not_sharing" -> R.string.app_loc_err_not_sharing
    "consent_ended" -> R.string.app_loc_err_consent_ended
    "trip_ended" -> R.string.app_loc_err_trip_ended
    "outside_area" -> R.string.app_loc_outside
    "not_yours" -> R.string.group_err_not_allowed
    "invalid_code" -> R.string.join_st_invalid_code
    "no_such_member" -> R.string.join_st_no_such_member
    "google_not_ready" -> R.string.app_err_google_not_ready
    "cancelled" -> R.string.app_err_cancelled
    "offline", "network" -> R.string.app_err_offline
    else -> R.string.app_err_general
}

/** One action at a time: busy while it runs, the error if it failed. */
class Runner(private val scope: CoroutineScope) {
    var busy by mutableStateOf(false); private set
    var error by mutableStateOf<Throwable?>(null)
    fun run(block: suspend () -> Unit) {
        if (busy) return
        busy = true; error = null
        scope.launch {
            try { block() } catch (e: Throwable) { if (e is kotlinx.coroutines.CancellationException) throw e; error = e } finally { busy = false }
        }
    }
}

@Composable
fun rememberRunner(): Runner { val scope = rememberCoroutineScope(); return remember { Runner(scope) } }

/** The error line under a form, in red, read out when it appears. */
@Composable
fun ErrorLine(r: Runner) {
    val t = errorText(r.error) ?: return
    Text(t, Modifier.fillMaxWidth().semantics { contentDescription = t }, style = Ski.type.bodyBold.copy(fontSize = 14.sp), color = Ski.colors.red)
}

/** A plain scrolling page under the top bar, with the canvas's side margins. */
@Composable
fun Page(content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).navigationBarsPadding().imePadding().padding(start = 16.dp, end = 16.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp), content = content)
}

/**
 * Three things as icons with a word under each (round 20, the canvas's .r20-why): what a group holds on its empty page,
 * and what signing in does not ask for.
 */
@Composable
fun IconTrio(items: List<Pair<ImageVector, String>>, modifier: Modifier = Modifier) {
    val c = Ski.colors
    Row(modifier.fillMaxWidth().padding(vertical = 8.dp), horizontalArrangement = Arrangement.spacedBy(18.dp)) {
        for ((icon, word) in items) Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(icon, null, Modifier.size(28.dp), tint = c.glacier)
            Text(word, style = Ski.type.bodyBold.copy(fontSize = 13.sp, textAlign = TextAlign.Center), color = c.ink)
        }
    }
}

/**
 * A request waiting for an admin (round 20, the canvas's .r20-pend): an hourglass, "waiting for the admin", and the
 * way to withdraw it, on paper with a gold edge at the start side.
 */
@Composable
fun PendingCard(onCancel: (() -> Unit)?) {
    val c = Ski.colors
    val gold = Color(0xFFF4B942)
    val rtl = androidx.compose.ui.platform.LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
    Row(
        Modifier.fillMaxWidth().padding(vertical = 6.dp)
            .shadow(4.dp, RectangleShape, ambientColor = Color(0x1A0D1522), spotColor = Color(0x1A0D1522)).background(c.paper)
            .drawBehind { val w = 6.dp.toPx(); drawRect(gold, Offset(if (rtl) size.width - w else 0f, 0f), Size(w, size.height)) }
            .padding(start = 22.dp, end = 16.dp, top = 14.dp, bottom = 14.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Icon(Icons.hourglass, null, Modifier.size(30.dp), tint = Color(0xFFA87300))
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Display(stringResource(R.string.join_pending_title), 24f)
            if (onCancel != null) Text(stringResource(R.string.join_cancel_request), Modifier.heightIn(min = 44.dp).clickable(role = Role.Button, onClick = onCancel).padding(vertical = 10.dp),
                style = Ski.type.bodyBold.copy(fontSize = 14.sp), color = c.glacier)
        }
    }
}
