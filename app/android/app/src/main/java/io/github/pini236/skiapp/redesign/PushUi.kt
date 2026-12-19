package io.github.pini236.skiapp.redesign

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import kotlinx.coroutines.launch
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.push.PushRules

/**
 * The count of requests waiting for me (push design round 2, PU11 to PU13): the same number on the dock's menu button,
 * the group tile and the Members tab. The accent, never red (red is recording and help), ringed in [ring] (the colour
 * behind it); "9+" from 10. Hidden from screen readers: the place it sits on says the number in words. Appears with a
 * 150 ms scale, no pulse; no motion with reduced motion.
 */
@Composable
internal fun PushCount(n: Int, k: SheetInk, onAccent: Boolean = false, size: Int = 22, ring: Color? = null) {
    val text = PushRules.dotText(n) ?: return
    val reduced = io.github.pini236.skiapp.ui.Motion.reduced(LocalContext.current)
    var shown by remember { mutableStateOf(reduced) }
    LaunchedEffect(Unit) { shown = true }
    val s by animateFloatAsState(if (shown) 1f else 0f, if (reduced) tween(0) else tween(150), label = "push-count")
    // on the chosen tab (the accent behind it) the colours swap, so it still reads
    val bg = if (onAccent) k.onAcc else k.acc
    val fg = if (onAccent) k.acc else k.onAcc
    val shape = RoundedCornerShape((size / 2).dp)
    Box(Modifier.scale(s).clearAndSetSemantics { }.size(width = if (text.length > 1) (size + 8).dp else size.dp, height = size.dp)
        .background(bg, shape).let { m -> ring?.let { m.border(2.dp, it, shape) } ?: m }.padding(horizontal = 2.dp), contentAlignment = Alignment.Center) {
        androidx.compose.material3.Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = (size * .55f).sp, color = fg, maxLines = 1)
    }
}

/**
 * The admin's answer about request alerts, on the Members tab (PU1 to PU3): what the phone allows (read again each time
 * the app comes back from the settings), what we asked, and the phone's question. [refresh] puts the token on the server
 * or takes it off (IO thread) after an answer.
 */
internal class PushAsk(private val ctx: android.content.Context, private val admin: Boolean, private val refresh: (android.content.Context) -> Unit,
                       private val scope: kotlinx.coroutines.CoroutineScope) {
    var asked by mutableStateOf(io.github.pini236.skiapp.push.Push.asked(ctx))
    var phoneOk by mutableStateOf(io.github.pini236.skiapp.push.Push.phoneAllows(ctx))
    var systemAsked by mutableStateOf(io.github.pini236.skiapp.push.Push.systemAsked(ctx))
    var sheet by mutableStateOf(false)
    var launch: (() -> Unit)? = null

    val row: PushRules.Row get() = PushRules.row(admin, asked, phoneOk, systemAsked)

    fun reread() { phoneOk = io.github.pini236.skiapp.push.Push.phoneAllows(ctx); systemAsked = io.github.pini236.skiapp.push.Push.systemAsked(ctx) }

    private fun answer(a: PushRules.Asked) { io.github.pini236.skiapp.push.Push.setAsked(ctx, a); asked = a }
    private fun sync() { scope.launch(kotlinx.coroutines.Dispatchers.IO) { runCatching { refresh(ctx) } } }

    /** After the admin's approve or decline: the sheet once, or nothing (already allowed: the token quietly, `already`). */
    fun decided() {
        reread()
        when (PushRules.ask(admin, asked, phoneOk)) {
            PushRules.Ask.SHEET -> { sheet = true; io.github.pini236.skiapp.qa.Qa.log("push ask") }
            PushRules.Ask.ALREADY -> { answer(PushRules.Asked.YES); io.github.pini236.skiapp.push.Push.measure("already"); sync() }
            PushRules.Ask.NONE -> {}
        }
    }

    /** "Turn on alerts" (the sheet) or "Turn on" (the quiet row): the phone's question when it is still to ask. */
    fun turnOn() {
        sheet = false; answer(PushRules.Asked.YES)
        reread()
        when {
            phoneOk -> { io.github.pini236.skiapp.push.Push.measure("granted"); sync() }
            android.os.Build.VERSION.SDK_INT >= 33 && !io.github.pini236.skiapp.meet.Reminders.allowed(ctx) && !systemAsked -> launch?.invoke()
            else -> openSettings()
        }
    }

    /** The phone's answer to its own question. */
    fun answered(ok: Boolean) {
        io.github.pini236.skiapp.push.Push.markSystemAsked(ctx); reread()
        io.github.pini236.skiapp.push.Push.measure(if (ok) "granted" else "denied"); sync()
    }

    /** "Not now": never asked again on its own; the quiet row stays under the box (PU2). */
    fun later() {
        if (!sheet) return
        sheet = false; answer(PushRules.Asked.SKIPPED); io.github.pini236.skiapp.push.Push.measure("skipped"); sync()
    }

    /** The phone's settings for this app's notifications (PU3, "להגדרות"). */
    fun openSettings() {
        runCatching { ctx.startActivity(android.content.Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, ctx.packageName)) }
    }
}

@Composable
internal fun rememberPushAsk(admin: Boolean, refresh: (android.content.Context) -> Unit): PushAsk {
    val ctx = LocalContext.current
    val scope = androidx.compose.runtime.rememberCoroutineScope()
    val a = remember(admin) { PushAsk(ctx, admin, refresh, scope) }
    val phone = androidx.activity.compose.rememberLauncherForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestPermission()) { a.answered(it) }
    a.launch = { phone.launch(android.Manifest.permission.POST_NOTIFICATIONS) }
    androidx.compose.runtime.DisposableEffect(a) {
        val life = (ctx as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val o = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_RESUME) a.reread() }
        life?.addObserver(o); onDispose { life?.removeObserver(o) }
    }
    // the emulator's switches: the sheet (push:ask), "not now" (push:skipped), and the phone's switch off (push:blocked)
    LaunchedEffectQa { c ->
        when (c) {
            "push:ask" -> { a.sheet = true; io.github.pini236.skiapp.qa.Qa.log("push ask") }
            "push:skipped" -> { a.sheet = true; a.later() }
            "push:blocked" -> { a.asked = PushRules.Asked.YES; a.phoneOk = false; a.systemAsked = true }
            "push:reset" -> { io.github.pini236.skiapp.push.Push.setAsked(ctx, PushRules.Asked.NEVER); a.asked = PushRules.Asked.NEVER; a.reread() }
        }
    }
    return a
}

/** The row at the bottom of the requests box: quiet after "not now" (PU2), the struck bell when the phone blocks (PU3). */
@Composable
internal fun PushRow(a: PushAsk, k: SheetInk) {
    val row = a.row
    if (row == PushRules.Row.NONE) return
    val blocked = row == PushRules.Row.BLOCKED
    LaunchedEffect(row) { io.github.pini236.skiapp.qa.Qa.log("push row ${row.name.lowercase()}") }
    val label = androidx.compose.ui.res.stringResource(if (blocked) io.github.pini236.skiapp.R.string.app_push_blocked_a11y else io.github.pini236.skiapp.R.string.app_push_row_a11y)
    androidx.compose.foundation.layout.Row(Modifier.fillMaxWidth().heightIn(min = 54.dp)
        .semantics(mergeDescendants = true) { contentDescription = label; role = Role.Button }
        .clickable { if (blocked) a.openSettings() else a.turnOn() },
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        if (blocked) EdgeGlyph(EdgeIcon.BELL_OFF, k.ink2, 20.dp)
        else androidx.compose.material3.Icon(io.github.pini236.skiapp.ui.Icons.bell, null, Modifier.size(20.dp), tint = k.ink2)
        Column(Modifier.weight(1f)) {
            androidx.compose.material3.Text(androidx.compose.ui.res.stringResource(if (blocked) io.github.pini236.skiapp.R.string.app_notif_off else io.github.pini236.skiapp.R.string.app_push_row),
                fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.sp, color = k.ink)
            Small(androidx.compose.ui.res.stringResource(if (blocked) io.github.pini236.skiapp.R.string.app_push_blocked_sub else io.github.pini236.skiapp.R.string.app_push_row_off), k)
        }
        TextLink(androidx.compose.ui.res.stringResource(if (blocked) io.github.pini236.skiapp.R.string.loc_denied_action_phone else io.github.pini236.skiapp.R.string.app_push_row_on), k) {
            if (blocked) a.openSettings() else a.turnOn()
        }
    }
}

/** The ask (PU1): the reminders' sheet (U01) word for word in structure, with a preview of the alert itself. */
@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
internal fun PushAskSheet(a: PushAsk, k: SheetInk) {
    if (!a.sheet) return
    val title = androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_title)
    val body = androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_body)
    val preview = androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_ask_preview_a11y, "$title. $body")
    androidx.compose.material3.ModalBottomSheet(onDismissRequest = { a.later() }, containerColor = k.surf.copy(alpha = 1f)) {
        Column(Modifier.padding(horizontal = 16.dp).navigationBarsPadding().padding(bottom = 8.dp).verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(52.dp).clip(CircleShape).background(k.acc.copy(alpha = .14f)), contentAlignment = Alignment.Center) {
                androidx.compose.material3.Icon(io.github.pini236.skiapp.ui.Icons.bell, null, Modifier.size(26.dp), tint = k.acc)
            }
            androidx.compose.material3.Text(androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_ask_title),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)
            Small(androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_ask_text), k)
            // the alert as the phone will show it: the app's small icon, the title and the line; one image to a reader
            androidx.compose.foundation.layout.Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(k.line)
                .clearAndSetSemantics { contentDescription = preview }.padding(horizontal = 14.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Box(Modifier.size(36.dp).clip(RoundedCornerShape(9.dp)).background(k.acc), contentAlignment = Alignment.Center) {
                    androidx.compose.foundation.Image(androidx.compose.ui.res.painterResource(io.github.pini236.skiapp.R.drawable.ic_notify), null, Modifier.size(22.dp),
                        colorFilter = androidx.compose.ui.graphics.ColorFilter.tint(k.onAcc))
                }
                Column(Modifier.weight(1f)) {
                    androidx.compose.material3.Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, maxLines = 2)
                    androidx.compose.material3.Text(body, fontFamily = Gudi, fontSize = 14.sp, color = k.ink2, maxLines = 2)
                }
            }
            AccButton(androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_ask_go), k) { a.turnOn() }
            Small(androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.app_push_ask_after), k, center = true, modifier = Modifier.fillMaxWidth())
            TextLink(androidx.compose.ui.res.stringResource(io.github.pini236.skiapp.R.string.loc_ask_later), k, k.ink2, Modifier.fillMaxWidth()) { a.later() }
        }
    }
}
