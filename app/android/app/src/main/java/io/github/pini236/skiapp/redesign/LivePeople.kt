package io.github.pini236.skiapp.redesign

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.BuildConfig
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.FxPrefs
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.group.ApiException
import io.github.pini236.skiapp.group.Group
import io.github.pini236.skiapp.group.GroupTab
import io.github.pini236.skiapp.group.InviteCode
import io.github.pini236.skiapp.group.JoinStatus
import io.github.pini236.skiapp.group.Me
import io.github.pini236.skiapp.group.Meetup
import io.github.pini236.skiapp.group.Member
import io.github.pini236.skiapp.group.MyGroup
import io.github.pini236.skiapp.group.Preview
import io.github.pini236.skiapp.group.Role as GRole
import io.github.pini236.skiapp.group.Score
import io.github.pini236.skiapp.group.errorRes
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.home.People
import io.github.pini236.skiapp.i18n.Lang
import io.github.pini236.skiapp.meet.MeetPlan
import io.github.pini236.skiapp.meet.Reminders
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.telemetry.Telemetry
import io.github.pini236.skiapp.trip.Trip
import io.github.pini236.skiapp.ui.Icons
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.layout.absoluteOffset
import java.time.Instant
import java.time.LocalDate

/**
 * Part 3 of the redesign (design/handoff/2026-11-23-redesign-people): the group and the invite, the sign-in and the
 * account, the settings, the language and about, over the mountain. The data and the actions are today's
 * (group/GroupApi.kt, the about screen's settings); only how they look is new. The games (R11, R12) come last.
 */
internal sealed class PLayer(val tag: String) {
    object Me : PLayer("me")
    object SignIn : PLayer("signin")
    object Gate : PLayer("gate")
    class Join(val code: String) : PLayer("join")
    /** [requests]: opened from a request alert (push, PU5): the Members tab, the box ringed for 1.2 s. */
    class Group(val id: String, val requests: Boolean = false) : PLayer("group")
    class Invite(val id: String) : PLayer("invite")
    object NewGroup : PLayer("new")
    object Settings : PLayer("settings")
    object Language : PLayer("lang")
    object About : PLayer("about")
    object Delete : PLayer("delete")
    object Licenses : PLayer("licenses")
    class License(val key: String) : PLayer("license")
    /** T09 for an admin: a member's flight, the full trip form (group, user). */
    class TripFor(val group: String, val user: String) : PLayer("tripfor")
    /** T09 for me, from the group's flights ("add my flight"): the same form as on the mountain, kept on the phone. */
    object MyTrip : PLayer("mytrip")
}

/** What of part 3 is open over the mountain, as a stack: the back arrow and the system's back go one down. */
internal class PeopleUi {
    val stack = mutableStateListOf<PLayer>()
    val top: PLayer? get() = stack.lastOrNull()
    val open: Boolean get() = stack.isNotEmpty()
    /** Bumped when the account or the groups change, so the screens read them again. */
    var changes by mutableIntStateOf(0)
    var toast by mutableStateOf<String?>(null)
    /** The test build's tools, as rows at the end of "me" (the mountain hands them over; none in a store build). */
    var tools: (@Composable () -> Unit)? = null
    fun go(l: PLayer) { stack.add(l); Qa.log("redesign people ${l.tag}") }
    fun back() { if (stack.isNotEmpty()) stack.removeAt(stack.size - 1); Qa.log("redesign people back ${top?.tag ?: "mountain"}") }
    fun close() { stack.clear(); Qa.log("redesign people closed") }
    /** Replace the top (a sign-in that leads on, a join that became the group). */
    fun swap(l: PLayer) { if (stack.isNotEmpty()) stack.removeAt(stack.size - 1); go(l) }
}

/** The person's circle (section 1): the first letter on their colour, white; no profile pictures. */
@Composable
internal fun Av(name: String?, id: String?, size: Int = 36, ring: Color? = null, group: Boolean = false) {
    val c = if (group) Color(PeopleRules.GROUP_COLOR) else Color(PeopleRules.COLORS[PeopleRules.colorIndex(id ?: name ?: "")])
    Box(Modifier.size(size.dp).let { m -> if (ring != null) m.border(2.dp, ring, CircleShape) else m }.padding(if (ring != null) 2.dp else 0.dp)
        .clip(CircleShape).background(c).clearAndSetSemantics { }, contentAlignment = Alignment.Center) {
        Text(PeopleRules.initial(name), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = (size * .42f).sp, color = Color.White)
    }
}

/** The guest's circle: a person on the line colour. */
@Composable
private fun GuestAv(k: SheetInk, size: Int) =
    Box(Modifier.size(size.dp).clip(CircleShape).background(k.line).clearAndSetSemantics { }, contentAlignment = Alignment.Center) {
        Icon(Icons.user, null, Modifier.size((size * .55f).dp), tint = k.ink)
    }

/** The main button (52, round, the accent). Half see-through and dead until [enabled]. */
@Composable
internal fun AccButton(text: String, k: SheetInk, modifier: Modifier = Modifier, enabled: Boolean = true, onClick: () -> Unit) {
    Box(modifier.fillMaxWidth().heightIn(min = 52.dp).graphicsAlpha(if (enabled) 1f else .45f).clip(RoundedCornerShape(26.dp)).background(k.acc)
        .semantics { role = Role.Button }.clickable(enabled = enabled, onClick = onClick).padding(horizontal = 16.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.onAcc, maxLines = 2)
    }
}

private fun Modifier.graphicsAlpha(a: Float) = this.alpha(a)

/** A text link (14.5 bold, the accent), at least 44 high. */
@Composable
internal fun TextLink(text: String, k: SheetInk, color: Color = k.acc, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Box(modifier.heightIn(min = 44.dp).semantics { role = Role.Button }.clickable(onClick = onClick).padding(horizontal = 4.dp), contentAlignment = Alignment.Center) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.5.sp, color = color)
    }
}

@Composable
internal fun Small(text: String, k: SheetInk, modifier: Modifier = Modifier, center: Boolean = false, color: Color = k.ink2) =
    Text(text, modifier, fontFamily = Gudi, fontSize = 12.5.sp, color = color, textAlign = if (center) TextAlign.Center else null)

@Composable
private fun Title(text: String, k: SheetInk) = Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)

/** A box of rows (section 1): 12 from the sides, radius 22, the sheet's surface (opaque on Android). */
@Composable
private fun PBox(k: SheetInk, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().padding(horizontal = 12.dp).clip(RoundedCornerShape(22.dp)).background(k.surf.copy(alpha = 1f))
        .border(1.dp, k.line, RoundedCornerShape(22.dp)).padding(horizontal = 16.dp, vertical = 4.dp), content = content)
}

/** A row (section 1): at least 54, a line under it but the last, the whole row is the button. */
@Composable
private fun PRow(title: String, k: SheetInk, sub: String? = null, end: String? = null, icon: ImageVector? = null, lead: (@Composable () -> Unit)? = null,
                 danger: Boolean = false, last: Boolean = false, tag: String? = null, subIcon: ImageVector? = null,
                 trailing: (@Composable () -> Unit)? = null, onClick: (() -> Unit)? = null) {
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).let { m -> if (onClick != null) m.semantics { role = Role.Button }.clickable(onClick = onClick) else m }
            .padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            if (lead != null) lead()
            else if (icon != null) Box(Modifier.size(36.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) {
                Icon(icon, null, Modifier.size(20.dp), tint = k.ink)
            }
            Column(Modifier.weight(1f)) {
                // GL12, GL40: the role tag right after the name on its line; the name ellipsizes, the tag never
                if (tag != null) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(title, Modifier.weight(1f, fill = false), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink,
                        maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                    Box(Modifier.height(22.dp).clip(RoundedCornerShape(11.dp)).background(k.line).padding(horizontal = 8.dp), contentAlignment = Alignment.Center) {
                        Text(tag, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = k.ink2, maxLines = 1, softWrap = false)
                    }
                }
                else Text(title, fontFamily = Gudi, fontWeight = if (danger) FontWeight.Bold else FontWeight.Medium, fontSize = 15.5.sp, color = if (danger) k.red else k.ink)
                if (sub != null) {
                    if (subIcon != null) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        Icon(subIcon, null, Modifier.size(14.dp), tint = k.acc); Small(sub, k)
                    } else Small(sub, k)
                }
            }
            if (end != null) Text(end, fontFamily = Gudi, fontSize = 13.5.sp, color = k.ink2, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            if (trailing != null) trailing()
            // a row that goes somewhere ends in an arrow (R13, R15; the review of part 3)
            else if (onClick != null && !danger) Icon(Icons.chevron, null, Modifier.size(18.dp), tint = k.ink2)
        }
        if (!last) Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
    }
}

@Composable
private fun PSwitch(on: Boolean, k: SheetInk, onChange: (Boolean) -> Unit) =
    Switch(on, onChange, colors = SwitchDefaults.colors(checkedTrackColor = k.acc, checkedThumbColor = Color.White, uncheckedTrackColor = k.line,
        uncheckedBorderColor = k.line, uncheckedThumbColor = Color.White))

/** A setting with a switch (R13): the whole row toggles; read as its name and "on" or "off". */
@Composable
private fun SwitchRow(title: String, sub: String?, on: Boolean, k: SheetInk, last: Boolean = false, icon: ImageVector? = null, onChange: (Boolean) -> Unit) {
    val st = stringResource(if (on) R.string.app_on else R.string.app_off)
    Column {
        Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).semantics(mergeDescendants = true) { role = Role.Switch; stateDescription = st }
            .clickable { onChange(!on) }.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            if (icon != null) Box(Modifier.size(36.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) {
                Icon(icon, null, Modifier.size(20.dp), tint = k.ink)
            }
            Column(Modifier.weight(1f)) {
                Text(title, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                if (sub != null) Small(sub, k)
            }
            Box(Modifier.clearAndSetSemantics { }) { PSwitch(on, k, onChange) }
        }
        if (!last) Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
    }
}

/** A full screen over the dimmed mountain (R02, R07, R09, R10, R13, R15): the back arrow at the start, a title. */
@Composable
private fun BoxScope.FullScreen(k: SheetInk, title: String?, onBack: () -> Unit, top: (@Composable ColumnScope.() -> Unit)? = null,
                                sheet: (@Composable ColumnScope.() -> Unit)? = null, ime: Boolean = false,
                                content: @Composable ColumnScope.() -> Unit = {}) {
    Box(Modifier.matchParentSize().background(k.veil).clickable(enabled = false) { })
    Column(Modifier.fillMaxSize().statusBarsPadding()) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            val back = stringResource(R.string.app_g_back)
            Box(Modifier.size(44.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)).semantics { contentDescription = back; role = Role.Button }
                .clickable(onClick = onBack), contentAlignment = Alignment.Center) {
                Icon(Icons.back, null, Modifier.size(22.dp), tint = k.ink)
            }
            if (title != null) Text(title, Modifier.padding(start = 12.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = Color.White)
        }
        Column(Modifier.fillMaxWidth().weight(1f).verticalScroll(rememberScrollState()).let { if (sheet == null) it.navigationBarsPadding() else it }
            .padding(bottom = 20.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            if (top != null) Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp), horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp), content = top)
            content()
        }
        // a sheet under the head (R02, R07, the new group): down to the screen's bottom, under the system's bar, its top
        // corners only (the boards; Pini, 25.11.2026: "the card is cut at the bottom"); a long one scrolls inside, at
        // most three quarters of the screen
        if (sheet != null) {
            val maxH = (androidx.compose.ui.platform.LocalConfiguration.current.screenHeightDp * .75f).dp
            Box(Modifier.fillMaxWidth().heightIn(max = maxH).let { if (ime) it.imePadding() else it }) {
                LiveSheet(k) { Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp), content = sheet) }
            }
        }
    }
}

/**
 * A sheet over the screen (R01, R08, R14): the whole screen dims evenly, no edge in the middle (Pini, 23.11.2026: an
 * edge under the pill reads as a line); a tap on the dim closes.
 */
@Composable
private fun BoxScope.PSheet(k: SheetInk, onDismiss: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    Box(Modifier.matchParentSize().background(Color(0x61060B16)).clickable(onClick = onDismiss))
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().pullSheet(onDown = onDismiss)) {
        LiveSheet(k) { Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp), content = content) }
    }
}

/** Three signs in a row, each in a 44 circle, its word under it (R01, R08); not buttons. Large text: a column. */
@Composable
private fun SignTrio(k: SheetInk, items: List<Pair<ImageVector, String>>) {
    val big = LocalContext.current.resources.configuration.fontScale >= 1.5f
    @Composable fun one(m: Modifier, i: ImageVector, t: String) = Column(m, horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(Modifier.size(44.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) { Icon(i, null, Modifier.size(22.dp), tint = k.ink) }
        Text(t, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 13.sp, color = k.ink, textAlign = TextAlign.Center)
    }
    if (big) Column(verticalArrangement = Arrangement.spacedBy(10.dp)) { for ((i, t) in items) one(Modifier.fillMaxWidth(), i, t) }
    else Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) { for ((i, t) in items) one(Modifier.weight(1f), i, t) }
}

/**
 * The six boxes of the code (section 1), always left to right: one field for the screen reader, typed in capitals,
 * only the server's letters (no I, no O); a pasted link fills them.
 */
@Composable
private fun CodeBoxes(code: String, k: SheetInk, bad: Boolean, enabled: Boolean, onChange: (String) -> Unit) {
    val aria = stringResource(R.string.app_g_code_aria, code.toList().joinToString(" "))
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        BasicTextField(code, { t -> onChange(PeopleRules.codeFrom(t)) }, Modifier.fillMaxWidth().semantics { contentDescription = aria }, enabled = enabled,
            singleLine = true, cursorBrush = SolidColor(Color.Transparent), textStyle = TextStyle(color = Color.Transparent),
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false)) { inner ->
            Box {
                Box(Modifier.size(1.dp)) { inner() }
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally)) {
                    for (i in 0 until 6) {
                        val active = i == code.length.coerceAtMost(5) && enabled
                        val border = when { bad -> k.red; active -> k.acc; else -> k.line }
                        Box(Modifier.size(46.dp, 56.dp).clip(RoundedCornerShape(14.dp)).border(if (bad || active) 2.dp else 1.dp, border, RoundedCornerShape(14.dp)),
                            contentAlignment = Alignment.Center) {
                            Text(code.getOrNull(i)?.toString() ?: "", fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 27.sp, color = k.ink)
                        }
                    }
                }
            }
        }
    }
}

/** A text field (section 1): 52 high, radius 16, the accent's border when focused. */
@Composable
private fun PField(value: String, hint: String, k: SheetInk, onChange: (String) -> Unit) {
    var focus by remember { mutableStateOf(false) }
    BasicTextField(value, onChange, Modifier.fillMaxWidth().onFocusChanged0 { focus = it }, singleLine = true,
        textStyle = TextStyle(fontFamily = Gudi, fontSize = 16.sp, color = k.ink), cursorBrush = SolidColor(k.acc)) { inner ->
        Box(Modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(16.dp)).background(k.surf)
            .border(if (focus) 2.dp else 1.dp, if (focus) k.acc else k.line, RoundedCornerShape(16.dp)).padding(horizontal = 16.dp), contentAlignment = Alignment.CenterStart) {
            if (value.isEmpty()) Text(hint, fontFamily = Gudi, fontSize = 16.sp, color = k.ink2)
            inner()
        }
    }
}

private fun Modifier.onFocusChanged0(f: (Boolean) -> Unit) = this.onFocusChanged { f(it.isFocused) }

/** A field with its label (part 5, section 1): the label 12.5 bold in ink2, 5 above. */
@Composable
private fun Labeled(label: String, k: SheetInk, content: @Composable () -> Unit) =
    Column(verticalArrangement = Arrangement.spacedBy(5.dp)) {
        Text(label, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
        content()
    }

/** A date pill (part 5, section 1): two in a row, 52 high, its label small and the date under it, or "pick a date". */
@Composable
private fun DatePill(label: String, date: LocalDate?, k: SheetInk, modifier: Modifier, onClick: () -> Unit) {
    Column(modifier.heightIn(min = 52.dp).clip(RoundedCornerShape(16.dp)).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, RoundedCornerShape(16.dp))
        .semantics(mergeDescendants = true) { role = Role.Button }.clickable(onClick = onClick).padding(horizontal = 14.dp, vertical = 6.dp),
        verticalArrangement = Arrangement.Center) {
        Text(label, fontFamily = Gudi, fontSize = 11.5.sp, color = k.ink2, maxLines = 2)
        Text(date?.let { io.github.pini236.skiapp.season.shortDate(it) } ?: stringResource(R.string.app_trip_pick_date), fontFamily = Gudi,
            fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = if (date == null) k.ink2 else k.ink, maxLines = 1)
    }
}

/** A choice's circle (part 5, section 1): 22, an ink2 edge; chosen, a 7 accent edge round a white dot. */
@Composable
private fun RadioDot(on: Boolean, k: SheetInk) =
    Box(Modifier.size(22.dp).clip(CircleShape).background(if (on) Color.White else Color.Transparent)
        .border(if (on) 7.dp else 1.5.dp, if (on) k.acc else k.ink2, CircleShape))

/** The red button (part 5, section 1): as the main one, on red; a spinner while it works. */
@Composable
private fun RedButton(text: String, k: SheetInk, busy: Boolean, onClick: () -> Unit) =
    Box(Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(26.dp)).background(k.red).semantics { role = Role.Button }
        .clickable(enabled = !busy, onClick = onClick), contentAlignment = Alignment.Center) {
        if (busy) androidx.compose.material3.CircularProgressIndicator(Modifier.size(22.dp), color = k.onRed, strokeWidth = 2.dp)
        else Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.onRed)
    }

/**
 * Errors of an action (part 6, U10, one rule for the whole app): red with a warning sign, in the sheet, by the button
 * that was pressed; what was typed stays, and the button is ready again. "offline" says so, a refusal its own words
 * (errorRes). An app too old for the action: "update" after it (the store); a session gone: "sign in" after it.
 */
@Composable
private fun ErrLine(code: String?, k: SheetInk) {
    if (code == null) return
    LaunchedEffect(code) { Qa.log("redesign edge error $code") }
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        ErrorNear(stringResource(if (code == "offline") R.string.app_err_offline else errorRes(code)), k)
        val ctx = LocalContext.current
        when (code) {
            "unknown_action" -> SecondaryButton(stringResource(R.string.app_update_go), k) {
                val id = ctx.packageName.removeSuffix(".test")
                runCatching { ctx.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse("market://details?id=$id"))) }
                    .onFailure { ctx.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse("https://play.google.com/store/apps/details?id=$id"))) }
            }
            "not_signed_in", "no_session" -> LocalPeopleUi.current?.let { ui -> SecondaryButton(stringResource(R.string.join_sign_in_btn), k) { ui.go(PLayer.SignIn) } }
        }
    }
}

/** The people's layers, for an error that leads to signing in (U10). */
internal val LocalPeopleUi = androidx.compose.runtime.staticCompositionLocalOf<PeopleUi?> { null }

/** Runs an action, keeping the server's code when it refuses. */
private class Act(private val scope: kotlinx.coroutines.CoroutineScope) {
    var busy by mutableStateOf(false)
    var error by mutableStateOf<String?>(null)
    fun run(block: suspend () -> Unit) {
        if (busy) return
        busy = true; error = null
        scope.launch {
            try { block() } catch (e: ApiException) { error = e.code } catch (e: java.io.IOException) { error = "offline" }
            catch (e: kotlinx.coroutines.CancellationException) { throw e } catch (e: Exception) { error = "server_error" }
            finally { busy = false }
        }
    }
}

@Composable
private fun rememberAct(): Act { val s = rememberCoroutineScope(); return remember { Act(s) } }

/**
 * The people of part 3 over the mountain. [onOpenMeetup] and [onNewMeetup] hand over to the meeting point (Q05, Q04).
 */
@Composable
internal fun BoxScope.LivePeople(p: People, ui: PeopleUi, night: Boolean, haptics: Haptics, plan: MeetPlan?, trip: Trip?, today: LocalDate,
                                 onOpenMeetup: (String, Meetup) -> Unit, onNewMeetup: (String) -> Unit) {
    val k = remember(night) { SheetInk(night) }
    val l = ui.top
    BackHandler(enabled = ui.open) { ui.back() }
    // a toast outlives the layers (the account deleted: back on the mountain, "the account was deleted")
    if (l != null) androidx.compose.runtime.CompositionLocalProvider(LocalPeopleUi provides ui) { when (l) {
        PLayer.Me -> MeScreen(p, ui, k)
        PLayer.SignIn -> SignInSheet(p, ui, k)
        PLayer.Gate -> GateSheet(p, ui, k)
        is PLayer.Join -> JoinScreen(p, ui, k, l.code)
        is PLayer.Group -> GroupSheet(p, ui, k, l.id, plan, trip, today, onOpenMeetup, onNewMeetup, haptics, fromAlert = l.requests)
        is PLayer.Invite -> InviteScreen(p, ui, k, l.id)
        PLayer.NewGroup -> NewGroupScreen(p, ui, k, trip, today, haptics)
        PLayer.Settings -> SettingsScreen(p, ui, k)
        PLayer.Language -> { SettingsScreen(p, ui, k); LanguageSheet(p, ui, k) }
        PLayer.About -> AboutScreen(p, ui, k)
        PLayer.Delete -> DeleteScreen(p, ui, k)
        PLayer.Licenses -> LicensesScreen(ui, k)
        is PLayer.License -> LicenseText(ui, k, l.key)
        is PLayer.TripFor -> TripForScreen(p, ui, night, haptics, l.group, l.user, today)
        PLayer.MyTrip -> LiveTripForm(trip, today, night, haptics,
            onSave = { t -> p.onMyTrip(t); Qa.log("trip saved"); ui.changes++; ui.back() }, onDelete = null, onBack = { ui.back() }, localNote = false)
    } }
    ui.toast?.let { t ->
        LaunchedEffect(t) { delay(4000); ui.toast = null }
        Box(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(bottom = 96.dp, start = 16.dp, end = 16.dp)
            .clip(RoundedCornerShape(22.dp)).background(k.ink).padding(horizontal = 18.dp, vertical = 12.dp)) {
            Text(t, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 14.sp, color = if (night) Color(0xFF0E2233) else Color.White)
        }
    }
}

/** The "me" button on the mountain (section 1): 44, my letter on my colour, or a person for a guest. */
@Composable
internal fun MeButton(me: Me?, night: Boolean, onClick: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    // part 8, section 2: "Me, {name}. Button." or "Me, guest." (the words say button, so no role is added)
    val aria = me?.name?.takeIf { it.isNotBlank() }?.let { stringResource(R.string.app_sr_me, it) } ?: stringResource(R.string.app_sr_me_guest)
    val hold = rememberNameHold()
    Box(Modifier.size(44.dp).hintTarget("me").shadow(10.dp, CircleShape, clip = false).clip(CircleShape).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, CircleShape)
        .nameHold(hold, k, withClickSemantics = false, onClick = onClick).clearAndSetSemantics { contentDescription = aria; onClick { onClick(); true } }, contentAlignment = Alignment.Center) {
        val name = me?.name
        if (name.isNullOrBlank()) GuestAv(k, 36) else Av(name, me?.userId, 36)
        NamePill(hold, stringResource(R.string.app_pass_me), k)
    }
}

// ---------------------------------------------------------------------------------------------- R09, R10: me

@Composable
private fun BoxScope.MeScreen(p: People, ui: PeopleUi, k: SheetInk) {
    val api = p.api
    var me by remember { mutableStateOf(api.me()) }
    val cacheCtx = androidx.compose.ui.platform.LocalContext.current
    var groups by remember { mutableStateOf<List<MyGroup>?>(GroupListCache.read(cacheCtx)) }
    LaunchedEffect(ui.changes) {
        me = api.me()
        val fresh = runCatching { api.myGroupRows() }.getOrNull()
        if (fresh != null) GroupListCache.write(cacheCtx, fresh)
        groups = fresh ?: groups ?: emptyList()
    }
    val kind = PeopleRules.meKind(me, groups?.size ?: 0)
    LaunchedEffect(kind, groups?.size) { if (groups != null) Qa.log("redesign people me ${kind.name.lowercase()} ${groups?.size ?: 0}") }
    val act = rememberAct()
    var renaming by remember { mutableStateOf(false) }
    var ways by remember { mutableStateOf(false) }
    FullScreen(k, stringResource(R.string.app_me_title), { ui.back() }) {
        // the head: 64, the name (27 bold), how I am in, and "change"
        Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            if (kind == PeopleRules.MeKind.ACCOUNT) Av(me?.name, me?.userId, 64) else GuestAv(k, 64)
            Column(Modifier.weight(1f)) {
                val name = when (kind) {
                    PeopleRules.MeKind.NOBODY -> stringResource(R.string.acct_no_account)
                    else -> me?.name ?: stringResource(R.string.acct_no_account)
                }
                if (renaming) {
                    var v by remember { mutableStateOf(me?.name ?: "") }
                    PField(v, stringResource(R.string.app_g_your_name_hint), k) { v = it.take(30) }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        TextLink(stringResource(R.string.app_save), k) { if (v.isNotBlank()) act.run { api.rename(v.trim()); renaming = false; ui.changes++ } }
                        TextLink(stringResource(R.string.app_cancel), k, k.ink2) { renaming = false }
                    }
                } else Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 27.sp, color = Color.White, maxLines = 2, overflow = TextOverflow.Ellipsis)
                Text(stringResource(when {
                    kind == PeopleRules.MeKind.ACCOUNT && me?.apple == true && me?.google != true -> R.string.acct_signed_apple
                    kind == PeopleRules.MeKind.ACCOUNT -> R.string.acct_signed_google
                    kind == PeopleRules.MeKind.GUEST -> R.string.acct_signed_guest
                    else -> R.string.app_a_not_signed_in
                }), fontFamily = Gudi, fontSize = 13.5.sp, color = Color(0xE6FFFFFF))
            }
            if (kind == PeopleRules.MeKind.ACCOUNT && !renaming) SecondaryButton(stringResource(R.string.app_a_change), k.onDark()) { renaming = true }
        }
        ErrLine(act.error, k.onDark())
        // my days (S10): the first row, in a box of its own with the accent's edge, only once there is a day (the sample not counted)
        val ctx = LocalContext.current
        val days by androidx.compose.runtime.produceState(0) { value = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            runCatching { DaysByDate.count(io.github.pini236.skiapp.dayrec.DayRec.store(ctx).days(), io.github.pini236.skiapp.dayrec.DayRec.current).first }.getOrDefault(0) } }
        LaunchedEffect(days) { Qa.log("redesign people me days $days") }
        if (days > 0) Column(Modifier.fillMaxWidth().padding(horizontal = 12.dp).clip(RoundedCornerShape(22.dp)).background(k.surf.copy(alpha = 1f))
            .border(1.5.dp, k.acc, RoundedCornerShape(22.dp)).padding(horizontal = 16.dp, vertical = 4.dp)) {
            PRow(stringResource(R.string.app_days_title), k, sub = pluralStringResource(R.plurals.app_me_days_sub, days, days), icon = Icons.calendar, last = true) { p.onDays() }
        }
        // a guest in a group: keep the place (R10)
        if (kind == PeopleRules.MeKind.GUEST) PBox(k) {
            Column(Modifier.padding(vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(stringResource(R.string.app_guest_save_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                Small(stringResource(R.string.app_a_guest_note), k)
                GoogleWide(stringResource(R.string.app_a_save_google), k, act.busy) { act.run { p.signInGoogle(); ui.changes++; p.onChanged() } }
            }
        }
        if (kind == PeopleRules.MeKind.NOBODY) Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            PBox(k) {
                PRow(stringResource(R.string.acct_signin_title), k, icon = Icons.key) { ui.go(PLayer.SignIn) }
                // until the village (part 4) holds "the group", the way to a code or a new group is here
                PRow(stringResource(R.string.app_grp_title), k, sub = stringResource(R.string.app_grp_sub), icon = Icons.people, last = true) { ui.go(PLayer.Gate) }
            }
            // (the head already says it: no second "no account yet" line, Pini 24.11.2026)
        }
        // my groups
        if (kind != PeopleRules.MeKind.NOBODY) PBox(k) {
            Text(stringResource(R.string.acct_my_groups), Modifier.padding(top = 12.dp, bottom = 4.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
            val gs = groups.orEmpty()
            // first load: two rows of the real height, never "no groups" before the answer
            if (groups == null) for (i in 0 until 2) Row(Modifier.fillMaxWidth().height(64.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                SkeletonBar(k, 36, 36)
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) { SkeletonBar(k, listOf(150, 120)[i], 14); SkeletonBar(k, listOf(90, 110)[i], 11) }
            }
            else if (gs.isEmpty()) {
                Small(stringResource(R.string.acct_no_groups), k, Modifier.padding(vertical = 6.dp))
                PRow(stringResource(R.string.app_g_create), k, icon = Icons.plus, last = true) { ui.go(PLayer.Gate) }
            }
            for ((i, g) in gs.withIndex()) PRow(g.name, k, sub = g.members?.let { pluralStringResource(R.plurals.app_g_members, it, it) },
                end = if (g.admin) stringResource(R.string.acct_role_admin) else null, last = i == gs.lastIndex,
                lead = { Av(g.name, g.id, 36, group = true) }) { ui.go(PLayer.Group(g.id)) }
        }
        // the test build's tools (moved off the mountain's top, the review of 24.11), under the badge's words
        // (no POC badge over them: only the field testers' rows, in the test build; the emulator's own rows in debug)
        ui.tools?.let { t -> PBox(k) {
            CompositionLocalProvider(LocalTestInk provides k) { t() }
        } }
        PBox(k) {
            PRow(stringResource(R.string.about_settings), k, sub = stringResource(R.string.app_me_settings_sub), icon = Icons.gear) { ui.go(PLayer.Settings) }
            PRow(stringResource(R.string.about_language), k, end = Lang.current(LocalContext.current.resources).name, icon = Icons.globe) { ui.go(PLayer.Language) }
            PRow(stringResource(R.string.app_about_title), k, sub = stringResource(R.string.app_me_about_sub), icon = Icons.info, last = true) { ui.go(PLayer.About) }
        }
        if (kind == PeopleRules.MeKind.ACCOUNT) {
            PBox(k) {
                val gOn = me?.google == true; val aOn = me?.apple == true
                PRow(stringResource(R.string.app_a_ways_in), k, sub = listOf(
                    stringResource(R.string.acct_google) + " " + stringResource(if (gOn) R.string.acct_connected else R.string.acct_not_connected),
                    stringResource(R.string.acct_apple) + " " + stringResource(if (aOn) R.string.acct_connected else R.string.acct_not_connected)).joinToString(" · "),
                    icon = Icons.key) { ways = !ways }
                if (ways) {
                    Small(stringResource(R.string.app_a_ways_in_sub), k, Modifier.padding(vertical = 6.dp))
                    PRow(stringResource(R.string.acct_google), k, end = if (gOn) stringResource(R.string.acct_connected) else null,
                        trailing = { if (!gOn) TextLink(stringResource(R.string.app_a_connect), k) { act.run { p.signInGoogle(); ui.changes++ } } })
                    PRow(stringResource(R.string.acct_apple), k, end = stringResource(if (aOn) R.string.acct_connected else R.string.acct_not_connected))
                }
                PRow(stringResource(R.string.app_a_sign_out), k, icon = Icons.out) {
                    act.run { api.signOut(); Qa.log("redesign people signed out"); p.onChanged(); ui.changes++; ui.close() }
                }
                PRow(stringResource(R.string.app_a_delete), k, danger = true, last = true) { ui.go(PLayer.Delete) }
            }
            Small(stringResource(R.string.acct_sync_note), k.onDark(), Modifier.padding(horizontal = 24.dp))
        }
    }
}

/** The white sheet's ink over the veil: the head of a full screen is on the dimmed mountain, so it is white. */
private fun SheetInk.onDark(): SheetInk = SheetInk(true)

/** Google's button (section 1): white, the official G, the same by day and night; at least 52. */
@Composable
private fun GoogleWide(text: String, k: SheetInk, busy: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().heightIn(min = 52.dp).graphicsAlpha(if (busy) .6f else 1f).clip(RoundedCornerShape(26.dp)).background(Color.White)
        .border(1.dp, Color(0xFF747775), RoundedCornerShape(26.dp)).semantics { role = Role.Button }.clickable(enabled = !busy, onClick = onClick)
        .padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally)) {
        Image(painterResource(R.drawable.ic_google_g), null, Modifier.size(20.dp))
        Text(if (busy) stringResource(R.string.app_loading) else text, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 16.sp, color = Color(0xFF1F1F1F))
    }
}

@Composable
private fun BoxScope.DeleteScreen(p: People, ui: PeopleUi, k: SheetInk) {
    val act = rememberAct()
    var armed by remember { mutableStateOf(false) }
    val deleted = stringResource(R.string.acct_deleted)
    LaunchedEffect(armed) { if (armed) { Qa.log("redesign people delete armed"); delay(4000); armed = false } }
    FullScreen(k, stringResource(R.string.acct_delete_title), { if (!act.busy) ui.back() }) {
        // T07: what goes, three lines with a red X, and the note
        PBox(k) {
            Column(Modifier.padding(vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(stringResource(R.string.acct_delete_what), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink)
                for (r in listOf(R.string.acct_delete_1, R.string.acct_delete_2, R.string.acct_delete_3)) Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Icon(Icons.x, null, Modifier.size(18.dp), tint = k.red)
                    Text(stringResource(r), Modifier.weight(1f), fontFamily = Gudi, fontSize = 14.sp, color = k.ink)
                }
                Small(stringResource(R.string.acct_delete_more), k)
            }
        }
    }
    // below, a sheet: the red button and "cancel"; the first tap arms it for four seconds, the second deletes
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth()) {
        LiveSheet(k) {
            if (armed) Text(stringResource(R.string.acct_delete_confirm), Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.red, textAlign = TextAlign.Center)
            RedButton(stringResource(R.string.acct_delete_now), k, act.busy) {
                if (!armed) armed = true
                else act.run { p.api.deleteAccount(); Qa.log("redesign people deleted"); p.onChanged(); ui.changes++; ui.close(); ui.toast = deleted }
            }
            ErrLine(act.error, k)
            Box(Modifier.fillMaxWidth().heightIn(min = 44.dp).semantics { role = Role.Button }.clickable(enabled = !act.busy) { ui.back() }, contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.app_cancel), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.sp, color = k.ink)
            }
        }
    }
    // while it deletes, the screen takes no taps
    if (act.busy) Box(Modifier.matchParentSize().clickable(enabled = true) { })
}

// ---------------------------------------------------------------------------------------------- R08: sign in

@Composable
private fun BoxScope.SignInSheet(p: People, ui: PeopleUi, k: SheetInk) {
    val act = rememberAct()
    val cancelled = stringResource(R.string.app_err_cancelled)
    PSheet(k, { ui.back() }) {
        Title(stringResource(R.string.acct_signin_title), k)
        Small(stringResource(R.string.app_signin_sub), k)
        SignTrio(k, listOf(Icons.user to stringResource(R.string.acct_why_name_only), Icons.noMail to stringResource(R.string.acct_why_no_email),
            Icons.noKey to stringResource(R.string.acct_why_no_password)))
        GoogleWide(stringResource(R.string.app_a_google_continue), k, act.busy) {
            act.run {
                try { p.signInGoogle() } catch (e: androidx.credentials.exceptions.GetCredentialCancellationException) { ui.toast = cancelled; return@run }
                Qa.log("redesign people signed in"); ui.changes++; p.onChanged()
                // back to what asked for it: a new group, or me
                ui.back()
            }
        }
        ErrLine(act.error, k)
        TextLink(stringResource(R.string.app_a_not_now), k, modifier = Modifier.align(Alignment.CenterHorizontally)) { ui.back() }
        Small(stringResource(R.string.app_a_moves_over), k, Modifier.fillMaxWidth(), center = true)
    }
}

// ---------------------------------------------------------------------------------------------- R01: no group yet

@Composable
private fun BoxScope.GateSheet(p: People, ui: PeopleUi, k: SheetInk) {
    var code by remember { mutableStateOf("") }
    var state by remember { mutableStateOf<JoinStatus?>(null) }
    var err by remember { mutableStateOf<String?>(null) }
    var checking by remember { mutableStateOf(false) }
    // GR1 / GR2: the sheet opens on "new group"; "I have a code" changes it to the six boxes
    var codeMode by remember { mutableStateOf(false) }
    LaunchedEffect(code) {
        if (!InviteCode.isCode(code) && !InviteCode.isToken(code)) return@LaunchedEffect
        // with the sixth letter the check starts by itself
        checking = true; err = null; state = null
        try {
            if (p.api.me() == null) p.api.signInGuest()
            val pv = p.api.preview(code)
            if (pv.status == JoinStatus.OK || pv.status == JoinStatus.ALREADY_MEMBER) { Qa.log("redesign people code ok"); ui.go(PLayer.Join(code)) }
            else { state = pv.status; Qa.log("redesign people code ${pv.status.name.lowercase()}") }
        } catch (e: ApiException) { err = e.code } catch (e: java.io.IOException) { err = "offline" }
        checking = false
    }
    PSheet(k, { ui.back() }) {
        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Title(stringResource(R.string.app_gate_title), k)
            Small(stringResource(R.string.app_gate_sub), k)
        }
        WhyRow(k, listOf(0 to stringResource(R.string.app_gate_why_flights), 1 to stringResource(R.string.app_gate_why_meet),
            2 to stringResource(R.string.app_gate_why_scores)))
        if (!codeMode) {
            AccButton(stringResource(R.string.app_g_new_title), k) {
                if (p.api.me()?.registered == true) ui.go(PLayer.NewGroup) else { ui.go(PLayer.NewGroup); ui.go(PLayer.SignIn) }
            }
            SecondaryButton(stringResource(R.string.app_g_have_code), k) { codeMode = true }
        } else {
            Text(stringResource(R.string.app_gate_code_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.ink)
            val bad = state == JoinStatus.INVALID_CODE
            CodeBoxes(code, k, bad, enabled = !checking && state != JoinStatus.RATE_LIMITED) { c -> code = c; if (bad) state = null }
            when (state) {
                JoinStatus.INVALID_CODE -> { Small(stringResource(R.string.app_g_bad_code), k, color = k.red); Small(stringResource(R.string.app_g_bad_code_sub), k) }
                JoinStatus.RATE_LIMITED -> { Small(stringResource(R.string.app_g_too_many_tries), k, color = k.red); Small(stringResource(R.string.app_g_too_many_tries_sub), k) }
                JoinStatus.GROUP_FULL -> Small(stringResource(R.string.app_g_full), k, color = k.red)
                else -> if (code.isNotEmpty() && code.length < 6) Small(stringResource(R.string.app_g_code_letters), k)
            }
            ErrLine(err, k)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                SecondaryButton(stringResource(R.string.app_g_back), k, Modifier.weight(1f)) { codeMode = false; code = ""; state = null; err = null }
                AccButton(stringResource(if (checking) R.string.join_loading else R.string.app_g_join), k, Modifier.weight(1f), enabled = InviteCode.isCode(code) && !checking) {
                    ui.go(PLayer.Join(code))
                }
            }
        }
    }
}

/** GR1: three small pictures in a row (108 high, radius 18, tile background, 52 high drawing, caption under it); not buttons. */
@Composable
private fun WhyRow(k: SheetInk, items: List<Pair<Int, String>>) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for ((kind, t) in items) Column(Modifier.weight(1f).heightIn(min = 108.dp).clip(RoundedCornerShape(18.dp)).background(k.line.copy(alpha = .5f))
            .border(1.dp, k.line, RoundedCornerShape(18.dp)).padding(8.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            androidx.compose.foundation.Canvas(Modifier.height(52.dp).fillMaxWidth()) { drawWhy(kind, k) }
            Spacer(Modifier.height(8.dp))
            Text(t, fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 12.5.sp, color = k.ink, textAlign = TextAlign.Center)
        }
    }
}

/** The three drawings of GR1 in the sheet's tokens: 0 a plane over three avatars, 1 a flag on a slope, 2 three bars (the middle one tall, accent). */
private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawWhy(kind: Int, k: SheetInk) {
    val u = size.height / 52f
    val cx = size.width / 2f
    val round = androidx.compose.ui.graphics.StrokeCap.Round
    when (kind) {
        0 -> {
            // the plane: a body, two wings and a tail, nose to the end side
            val body = androidx.compose.ui.graphics.Path().apply {
                moveTo(cx - 14 * u, 15 * u); lineTo(cx + 12 * u, 15 * u)
                lineTo(cx + 17 * u, 12 * u); lineTo(cx + 12 * u, 9 * u)
                lineTo(cx - 14 * u, 9 * u); close()
            }
            drawPath(body, k.ink)
            val wing = androidx.compose.ui.graphics.Path().apply {
                moveTo(cx - 3 * u, 12 * u); lineTo(cx + 3 * u, 12 * u); lineTo(cx - 5 * u, 1 * u); lineTo(cx - 9 * u, 1 * u); close()
            }
            drawPath(wing, k.ink2)
            val tail = androidx.compose.ui.graphics.Path().apply {
                moveTo(cx - 14 * u, 11 * u); lineTo(cx - 9 * u, 11 * u); lineTo(cx - 14 * u, 4 * u); lineTo(cx - 17 * u, 4 * u); close()
            }
            drawPath(tail, k.ink2)
            // three avatars, overlapping
            val r = 9 * u
            val cols = listOf(k.ink2, k.acc, k.good)
            for (i in 0..2) {
                val x = cx + (i - 1) * 14 * u
                drawCircle(cols[i], r, androidx.compose.ui.geometry.Offset(x, 38 * u))
                drawCircle(k.surf.copy(alpha = 1f), r, androidx.compose.ui.geometry.Offset(x, 38 * u), style = androidx.compose.ui.graphics.drawscope.Stroke(1.5f * u))
                drawCircle(k.surf.copy(alpha = 1f), 3 * u, androidx.compose.ui.geometry.Offset(x, 35 * u))
            }
        }
        1 -> {
            val slope = androidx.compose.ui.graphics.Path().apply {
                moveTo(cx - 28 * u, 50 * u); lineTo(cx - 6 * u, 24 * u); lineTo(cx + 28 * u, 50 * u); close()
            }
            drawPath(slope, k.ink2.copy(alpha = .35f))
            drawLine(k.ink, androidx.compose.ui.geometry.Offset(cx - 6 * u, 24 * u), androidx.compose.ui.geometry.Offset(cx - 6 * u, 3 * u), 2f * u, round)
            val flag = androidx.compose.ui.graphics.Path().apply {
                moveTo(cx - 6 * u, 3 * u); lineTo(cx + 12 * u, 8 * u); lineTo(cx - 6 * u, 14 * u); close()
            }
            drawPath(flag, k.acc)
        }
        else -> {
            val w = 14 * u
            val base = 50 * u
            val hs = listOf(22 * u, 42 * u, 14 * u)
            for (i in 0..2) {
                val x = cx + (i - 1) * 19 * u - w / 2f
                drawRoundRect(if (i == 1) k.acc else k.ink2, androidx.compose.ui.geometry.Offset(x, base - hs[i]), androidx.compose.ui.geometry.Size(w, hs[i]),
                    androidx.compose.ui.geometry.CornerRadius(4 * u))
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------- R02: an invite

@Composable
private fun BoxScope.JoinScreen(p: People, ui: PeopleUi, k: SheetInk, code: String) {
    val api = p.api
    var pv by remember { mutableStateOf<Preview?>(null) }
    var failed by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(code) {
        try { if (api.me() == null) api.signInGuest(); pv = api.preview(code) } catch (e: ApiException) { failed = e.code } catch (e: java.io.IOException) { failed = "offline" }
    }
    val v = pv
    LaunchedEffect(v) { if (v != null && (v.alreadyMember || v.status == JoinStatus.ALREADY_MEMBER) && v.groupId != null) ui.swap(PLayer.Group(v.groupId)) }
    var pending by remember { mutableStateOf(false) }
    var reclaim by remember { mutableStateOf(false) }
    val act = rememberAct()
    val scope0 = rememberCoroutineScope()
    LaunchedEffectQa { c -> if (c == "people:reclaim") reclaim = true }
    // a request decided while this shows: the group opens by itself
    DisposableEffect(pending) {
        val stop = if (pending) api.watchMine { approved -> v?.groupId?.let { g -> if (g in approved) { ui.changes++; ui.swap(PLayer.Group(g)) } } } else ({})
        onDispose { stop() }
    }
    FullScreen(k, null, { ui.back() }, top = {
        Spacer(Modifier.height(24.dp))
        if (v != null && v.status == JoinStatus.OK) {
            Text(stringResource(if (reclaim && !pending) R.string.app_g_back_to else R.string.app_g_invited_to), fontFamily = Gudi, fontSize = 15.sp, color = Color.White)
            Text(v.name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = if (v.name.length > 14) 34.sp else 44.sp, color = Color.White,
                textAlign = TextAlign.Center, maxLines = 2, lineHeight = if (v.name.length > 14) 38.sp else 48.sp)
            if (v.startsOn != null && v.endsOn != null) Text(stringResource(R.string.app_trip_range, io.github.pini236.skiapp.season.shortDate(v.startsOn),
                io.github.pini236.skiapp.season.shortDate(v.endsOn)), fontFamily = Gudi, fontSize = 15.sp, color = Color.White)
            if (!pending && !v.requiresApproval && v.members.isNotEmpty()) {
                val (n, more) = PeopleRules.circles(v.members.size)
                Row(horizontalArrangement = Arrangement.spacedBy((-8).dp)) {
                    for ((id, name) in v.members.take(n)) Av(name, id, 28, ring = k.surf.copy(alpha = 1f))
                    if (more > 0) Box(Modifier.size(28.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) {
                        Text("+$more", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = Color.White)
                    }
                }
            }
            if (v.members.isNotEmpty()) Text(pluralStringResource(R.plurals.app_g_members, v.members.size, v.members.size), Modifier.clip(RoundedCornerShape(14.dp))
                .background(Color(0x33FFFFFF)).padding(horizontal = 12.dp, vertical = 4.dp), fontFamily = Gudi, fontSize = 13.sp, color = Color.White)
        }
    }, sheet = {
                when {
                    failed != null -> ErrLine(failed, k)
                    v == null -> Small(stringResource(R.string.app_loading), k)
                    v.status != JoinStatus.OK -> {
                        Text(stringResource(R.string.app_g_bad_code), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                        Small(stringResource(R.string.app_g_bad_code_sub), k)
                        AccButton(stringResource(R.string.app_g_retype), k) { ui.swap(PLayer.Gate) }
                    }
                    pending -> Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        // T03: the hourglass in a 52 circle, the title, the line, and "cancel the request"
                        LaunchedEffect(Unit) { Qa.log("redesign people pending") }
                        Box(Modifier.size(52.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) { Icon(Icons.hourglass, null, Modifier.size(26.dp), tint = k.ink) }
                        Text(stringResource(R.string.join_pending_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = k.ink, textAlign = TextAlign.Center)
                        Small(stringResource(R.string.join_st_pending), k, center = true)
                        TextLink(stringResource(R.string.join_cancel_request), k) { act.run { v.groupId?.let { api.cancelRequest(it) }; pending = false; reclaim = false } }
                    }
                    reclaim -> Reclaim(p, ui, k, code, v, onPending = { pending = true }, onGone = {
                        // the member left meanwhile: the list again
                        pv = null; scope0.launch { runCatching { pv = api.preview(code) } }
                    })
                    else -> {
                        var name by remember { mutableStateOf(api.me()?.name ?: "") }
                        Text(stringResource(R.string.app_g_your_name), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                        PField(name, stringResource(R.string.app_g_your_name_hint), k) { name = it.take(30) }
                        AccButton(stringResource(if (act.busy) R.string.join_loading else if (v.requiresApproval) R.string.app_g_ask_to_join else R.string.app_g_join), k,
                            enabled = name.isNotBlank() && !act.busy) {
                            act.run {
                                if (api.me() == null) api.signInGuest()
                                val r = api.join(code, name.trim())
                                Qa.log("redesign people join ${r.status.name.lowercase()}")
                                when (r.status) {
                                    JoinStatus.PENDING -> pending = true
                                    JoinStatus.JOINED, JoinStatus.OK, JoinStatus.ALREADY_MEMBER -> r.groupId?.let { g ->
                                        ui.changes++; p.onChanged(); ui.swap(PLayer.Group(g)); ui.toast = null
                                    }
                                    else -> throw ApiException(r.status.name.lowercase())
                                }
                            }
                        }
                        ErrLine(act.error, k)
                        if (!v.requiresApproval && v.members.isNotEmpty()) TextLink(stringResource(R.string.app_g_already_in), k) { reclaim = true }
                        Small(stringResource(R.string.app_join_later_note), k)
                    }
                }
            })
}

/**
 * "I'm already in the group" (T02): one choice among the members, each with its circle; "send to the admin" once one is
 * chosen. A name with an account (sign_in_instead): a line under it, and the button signs in instead.
 */
@Composable
private fun Reclaim(p: People, ui: PeopleUi, k: SheetInk, code: String, v: Preview, onPending: () -> Unit, onGone: () -> Unit) {
    val act = rememberAct()
    var picked by remember { mutableStateOf<String?>(null) }
    var signIn by remember { mutableStateOf<String?>(null) }
    var gone by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { Qa.log("redesign people reclaim") }
    Text(stringResource(R.string.app_g_already_in), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
    Small(stringResource(R.string.app_g_reclaim_intro, v.name), k)
    Column(Modifier.heightIn(max = (6 * 54).dp).verticalScroll(rememberScrollState()).selectableGroup()) {
        for ((id, name) in v.members) {
            val sel = picked == id
            Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).selectable(sel, role = Role.RadioButton) { picked = id; signIn = null; gone = false },
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Av(name, id, 36)
                Text("⁨$name⁩", Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                RadioDot(sel, k)
            }
            if (sel && signIn == id) Small(stringResource(R.string.app_g_sign_in_instead), k, Modifier.padding(start = 48.dp, bottom = 6.dp))
        }
    }
    if (gone) Small(stringResource(R.string.join_st_no_such_member), k, color = k.red)
    if (signIn != null && signIn == picked) AccButton(stringResource(R.string.join_sign_in_btn), k) { ui.go(PLayer.SignIn) }
    else AccButton(stringResource(R.string.app_g_send_request), k, enabled = picked != null && !act.busy) {
        act.run {
            if (p.api.me() == null) p.api.signInGuest()
            val r = p.api.reclaim(code, picked!!)
            Qa.log("redesign people reclaim ${r.status.name.lowercase()}")
            when (r.status) {
                JoinStatus.SIGN_IN_INSTEAD -> signIn = picked
                JoinStatus.PENDING -> onPending()
                JoinStatus.NO_SUCH_MEMBER -> { gone = true; picked = null; onGone() }
                JoinStatus.JOINED, JoinStatus.OK -> r.groupId?.let { ui.changes++; ui.swap(PLayer.Group(it)) }
                else -> throw ApiException(r.status.name.lowercase())
            }
        }
    }
    ErrLine(act.error, k)
}

// ---------------------------------------------------------------------------------------------- a new group

@Composable
private fun BoxScope.NewGroupScreen(p: People, ui: PeopleUi, k: SheetInk, trip: Trip?, today: LocalDate, haptics: Haptics) {
    val api = p.api
    var name by remember { mutableStateOf("") }
    var me by remember { mutableStateOf(api.me()?.name ?: "") }
    var from by remember { mutableStateOf(trip?.out?.date) }
    var to by remember { mutableStateOf(trip?.ret?.date) }
    var show by remember { mutableStateOf(trip != null) }
    var cal by remember { mutableStateOf(false) }
    val act = rememberAct()
    var which by remember { mutableStateOf(0) }
    val focus = remember { androidx.compose.ui.focus.FocusRequester() }
    LaunchedEffect(Unit) { runCatching { focus.requestFocus() } }
    FullScreen(k, stringResource(R.string.app_g_new_title), { ui.back() }, sheet = {
                Labeled(stringResource(R.string.app_g_group_name), k) {
                    Box(Modifier.focusRequester(focus)) { PField(name, stringResource(R.string.app_g_group_name_hint), k) { name = it.take(60) } }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    DatePill(stringResource(R.string.app_g_from_date), from, k, Modifier.weight(1f)) { which = 0; cal = true }
                    DatePill(stringResource(R.string.app_g_to_date), to, k, Modifier.weight(1f)) { which = 1; cal = true }
                }
                // the dates from "your trip" (T01): a note under them, while they are still the trip's
                if (trip != null && from == trip.out.date) Small(stringResource(R.string.app_g_dates_from_trip), k)
                Labeled(stringResource(R.string.app_g_your_name), k) { PField(me, stringResource(R.string.app_g_your_name_hint), k) { me = it.take(30) } }
                if (trip != null) SwitchRow(stringResource(R.string.group_show_my_trip), null, show, k, last = true) { show = it }
                AccButton(stringResource(R.string.app_g_create_it), k,
                    enabled = name.isNotBlank() && me.isNotBlank() && from != null && !act.busy) {
                    act.run {
                        val id = api.createGroup(name.trim(), me.trim(), from, to, if (show) trip else null)
                        Qa.log("redesign people group created"); ui.changes++; p.onChanged()
                        ui.swap(PLayer.Group(id)); ui.go(PLayer.Invite(id))
                    }
                }
                ErrLine(act.error, k)
            }, ime = true)
    if (cal) {
        Box(Modifier.matchParentSize().background(Color(0x61060B16)).clickable { cal = false })
        Box(Modifier.align(Alignment.BottomCenter)) {
            val f0 = from
            LiveCalendar(f0?.let { Trip(io.github.pini236.skiapp.trip.Leg(it), to?.let { r -> io.github.pini236.skiapp.trip.Leg(r) }) }, today, k, haptics) { nt ->
                from = nt.out.date; to = nt.ret?.date; cal = false
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------- R03 to R06: the group

@Composable
private fun BoxScope.GroupSheet(p: People, ui: PeopleUi, k: SheetInk, id: String, plan: MeetPlan?, trip: Trip?, today: LocalDate,
                                onOpenMeetup: (String, Meetup) -> Unit, onNewMeetup: (String) -> Unit, haptics: Haptics, fromAlert: Boolean = false) {
    val api = p.api
    val ctx = LocalContext.current
    val watch = remember(id) { api.watch(id) }
    DisposableEffect(watch) { watch.open(); onDispose { watch.close() } }
    val real by watch.state.collectAsState(watch.now)
    // the emulator's edges (part 6, U07 to U09): no signal, a change refused, a group never kept (people:edge:offline, ...)
    var edge by remember(id) { mutableStateOf<String?>(null) }
    LaunchedEffectQa { c -> if (c.startsWith("people:edge:")) edge = c.removePrefix("people:edge:").takeIf { it != "off" } }
    val shown = when (edge) {
        "offline" -> real.copy(offline = true, readAt = System.currentTimeMillis() - 47 * 60_000L, waiting = true)
        "refused" -> real.copy(refused = "conflict")
        "never" -> real.copy(group = null, offline = true)
        "loading" -> real.copy(group = null, offline = false, gone = false)
        else -> real
    }
    val g = shown.group
    // GR4: the content arrives in a 150 ms cross-fade, where the skeleton stood
    val arrive by androidx.compose.animation.core.animateFloatAsState(if (g != null) 1f else 0f, androidx.compose.animation.core.tween(150), label = "arrive")
    LaunchedEffect(g?.meetups) { if (g != null) p.onMeetups() }
    var tab by remember(id) { mutableStateOf<GroupTab?>(if (fromAlert) GroupTab.MEMBERS else null) }
    // push (PU5, question 2): an admin with requests waiting opens on Members, where the box is
    LaunchedEffect(g?.startsOn, g?.endsOn) {
        if (tab == null && g != null) tab = io.github.pini236.skiapp.push.PushRules.openingTab(g.startsOn, g.endsOn, today, if (g.admin) g.requests.size else 0)
    }
    // the counts follow what this page has just read (a decision here, or another admin's), and its alert goes
    val waitingHere = if (g?.admin == true) g.requests.size else 0
    LaunchedEffect(g?.id, g?.admin, waitingHere) {
        if (g != null) { io.github.pini236.skiapp.push.Push.setGroup(g.id, g.admin, waitingHere); io.github.pini236.skiapp.push.Push.cancel(ctx, g.id) }
    }
    val t = tab ?: GroupTab.MEETUPS
    // the emulator's tabs (people:tab:meetups)
    LaunchedEffectQa { c -> if (c.startsWith("people:tab:")) GroupTab.of(c.removePrefix("people:tab:")).let { tab = it; if (g != null) Qa.log("redesign people group ${it.key}") } }
    LaunchedEffect(t, g != null) { if (g != null) Qa.log("redesign people group ${t.key}") }
    val act = rememberAct()
    Box(Modifier.matchParentSize().clickable { ui.back() })
    Box(Modifier.fillMaxSize().statusBarsPadding().padding(top = (PeopleRules.sheetTop(t) - 44).dp)) {
        LiveSheet(k, fill = true) {
            // the head: the name, the members and the dates; "invite" at the end
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f).let { m -> if (g?.admin == true) m.clickable { ui.go(PLayer.Invite(id)) } else m }) {
                    if (g == null && !shown.gone && !shown.offline) Column(Modifier.height(48.dp), verticalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterVertically)) {
                        SkeletonBar(k, 150, 22); SkeletonBar(k, 110, 13)
                    } else Text(g?.name ?: "…", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    if (g != null) Small(listOfNotNull(pluralStringResource(R.plurals.app_g_members, g.members.size, g.members.size),
                        if (g.startsOn != null && g.endsOn != null) stringResource(R.string.app_trip_range, io.github.pini236.skiapp.season.shortDate(g.startsOn),
                            io.github.pini236.skiapp.season.shortDate(g.endsOn)) else null).joinToString(" · "), k)
                }
                Row(Modifier.heightIn(min = 44.dp).alpha(if (g == null) .45f else 1f).clip(RoundedCornerShape(22.dp)).border(1.dp, k.line, RoundedCornerShape(22.dp)).semantics { role = Role.Button }
                    .clickable(enabled = g != null) { ui.go(PLayer.Invite(id)) }.padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Icon(Icons.plus, null, Modifier.size(18.dp), tint = k.acc)
                    Text(stringResource(R.string.app_g_invite_short), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.acc)
                }
            }
            // the tabs: one picker, 44 a tab
            Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(k.line)) {
                for ((tb, label) in listOf(GroupTab.MEETUPS to R.string.app_g_tab_meetups, GroupTab.FLIGHTS to R.string.app_g_tab_flights,
                    GroupTab.SCORES to R.string.group_tab_scores, GroupTab.MEMBERS to R.string.app_g_tab_members)) {
                    val on = tb == t
                    // push (PU5, PU13): the Members tab carries the count of requests waiting, said in words to a reader
                    val count = if (tb == GroupTab.MEMBERS) waitingHere else 0
                    val tabA11y = if (count > 0) pluralStringResource(R.plurals.app_push_tab_a11y, count, count.toString()) else null
                    Box(Modifier.weight(1f).heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).let { if (on) it.background(k.acc) else it }
                        .semantics { role = Role.Tab; selected = on; tabA11y?.let { contentDescription = it } }.clickable { tab = tb }, contentAlignment = Alignment.Center) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text(stringResource(label), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (on) k.onAcc else k.ink, maxLines = 1)
                            if (count > 0) PushCount(count, k, onAccent = on, size = 18)
                        }
                    }
                }
            }
            // part 6 (U07 to U09, U11): the state of the group says itself in a line in the sheet, never over the mountain
            when {
                g == null && shown.gone -> Small(stringResource(R.string.app_g_gone), k)
                // U08: never kept on the phone and no signal: the title, the line, and "try again"; the tabs stay, empty
                g == null && shown.offline -> {
                    LaunchedEffect(Unit) { Qa.log("redesign edge group never saved") }
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        StatusLine(stringResource(R.string.app_offline_title), k, EdgeIcon.NO_SIGNAL)
                        Small(stringResource(R.string.app_g_offline_never), k)
                        SecondaryButton(stringResource(R.string.app_retry), k) { watch.refresh(); Qa.log("redesign edge group retry") }
                    }
                }
                // U11: the first time, rows in the shape of the content
                g == null -> GroupSkeletonBody(k)
            }
            if (g != null) {
                // GR3: a load that failed keeps the saved copy, with the offline pill at the top of the sheet
                if (shown.offline) {
                    LaunchedEffect(Unit) { Qa.log("redesign edge group offline") }
                    StatusLine(stringResource(R.string.app_err_offline), k, EdgeIcon.NO_SIGNAL)
                }
                // U09: a change that waited and was refused, until closed
                shown.refused?.let { c ->
                    LaunchedEffect(c) { Qa.log("redesign edge group refused $c") }
                    StatusLine(stringResource(R.string.app_g_refused, stringResource(errorRes(c))), k, EdgeIcon.WARN, bad = true, onClose = { watch.clearRefused() })
                }
                Column(Modifier.alpha(arrive).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    // group live location (GL1, GL2, GL12): who is on the mountain, "join the map" or "open" and "stop"
                    LiveGroupBox(id, g.members.filter { !it.me }.map { it.userId to it.name }, k, haptics) { ui.close() }
                    when (t) {
                        GroupTab.MEETUPS -> Meetups(g, k, plan, onOpen = { m -> onOpenMeetup(id, m) }, onNew = { onNewMeetup(id) }, onRemind = p.onMeetups,
                            onDelete = { m -> act.run { api.removeMeetup(id, m.id); watch.refresh() } })
                        GroupTab.FLIGHTS -> Flights(g, k, trip, act, onSame = { tid -> act.run { p.onMyTrip(api.sameFlight(id, tid)); watch.refresh() } },
                            onShowMine = { act.run { api.showMyTrip(id, g.me?.name ?: "", trip); watch.refresh() } }, onAdd = { ui.go(PLayer.MyTrip) })
                        GroupTab.SCORES -> Scores(p, g, k)
                        GroupTab.MEMBERS -> Members(p, ui, g, k, act, today, haptics, reload = { watch.refresh() }, ring = fromAlert)
                    }
                    // U07: under the list, while changes made here wait for signal
                    if (shown.waiting) Small(stringResource(R.string.app_g_waiting), k)
                    ErrLine(act.error, k)
                }
            }
        }
    }
}


/** R03: the next meetup in a box, the rest as rows; the bell remembers on the phone (meet/Reminders.kt). */
@Composable
@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
private fun Meetups(g: Group, k: SheetInk, plan: MeetPlan?, onOpen: (Meetup) -> Unit, onNew: () -> Unit, onRemind: () -> Unit, onDelete: (Meetup) -> Unit) {
    val ctx = LocalContext.current
    val zone = io.github.pini236.skiapp.meet.Meet.GUDAURI
    val now = Instant.now()
    val list = PeopleRules.upcoming(g.meetups, now)
    var toggled by remember { mutableIntStateOf(0) }
    var armed by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(armed) { if (armed != null) { delay(4000); armed = null } }
    fun hm(m: Meetup) = m.at.atOffset(zone).toLocalTime().let { "%02d:%02d".format(it.hour, it.minute) }
    @Composable fun where(m: Meetup) = plan?.byId?.get(m.station)
    if (list.isEmpty()) Small(stringResource(R.string.app_g_no_meetups), k)
    val next = list.firstOrNull { it.at > now }
    // part 6 (U03): are the phone's notifications on? Read again each time the app comes back (from the settings)
    var allowed by remember { mutableStateOf(Reminders.allowed(ctx)) }
    DisposableEffect(Unit) {
        val life = (ctx as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val o = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_RESUME) allowed = Reminders.allowed(ctx) }
        life?.addObserver(o); onDispose { life?.removeObserver(o) }
    }
    // U01: our sheet before the phone's question, for a meetup ahead with its reminder on (at most twice, once a meetup)
    val ahead = list.filter { it.at > now && Reminders.isOn(ctx, it.id) }.map { it.id }
    var asking by remember { mutableStateOf<Meetup?>(null) }
    // the emulator's (debug) build offers only when asked (people:notifask), and fakes the phone's switch (people:notifoff, :notifon)
    LaunchedEffectQa { c ->
        when (c) {
            "people:notifask" -> list.firstOrNull { it.at > now }?.let { asking = it; Qa.log("redesign edge notif ask") }
            "people:notifoff" -> allowed = false
            "people:notifon" -> allowed = Reminders.allowed(ctx)
        }
    }
    LaunchedEffect(ahead, allowed) {
        if (allowed || Qa.enabled || android.os.Build.VERSION.SDK_INT < 33) return@LaunchedEffect
        val id = NotifOffer.next(ahead, NotifOffers.offered(ctx), NotifOffers.count(ctx)) ?: return@LaunchedEffect
        NotifOffers.offer(ctx, id); asking = list.firstOrNull { it.id == id }; Qa.log("redesign edge notif ask")
    }
    val askPhone = androidx.activity.compose.rememberLauncherForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestPermission()) { ok ->
        allowed = Reminders.allowed(ctx); Qa.log("notifications ${if (ok) "allowed" else "refused"}"); onRemind()
    }
    asking?.let { m ->
        androidx.compose.material3.ModalBottomSheet(onDismissRequest = { asking = null; Qa.log("redesign edge notif later") }, containerColor = k.surf.copy(alpha = 1f)) {
            Column(Modifier.padding(horizontal = 16.dp).navigationBarsPadding().padding(bottom = 8.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Box(Modifier.size(52.dp).clip(CircleShape).background(k.acc.copy(alpha = .14f)), contentAlignment = Alignment.Center) {
                    Icon(Icons.bell, null, Modifier.size(26.dp), tint = k.acc)
                }
                Text(stringResource(R.string.app_notif_ask_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = k.ink)
                Small(stringResource(R.string.app_notif_ask_text), k)
                Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(k.line).padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text(hm(m), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 26.sp, color = k.ink)
                    Text("⁦${where(m)?.name ?: m.station}⁩ · ${g.name}", Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 14.sp, color = k.ink, maxLines = 2)
                }
                AccButton(stringResource(R.string.app_notif_ask_go), k) {
                    asking = null; Reminders.markAsked(ctx, Reminders.Ask.MEETUPS); Qa.log("redesign edge notif go")
                    askPhone.launch(android.Manifest.permission.POST_NOTIFICATIONS)
                }
                Small(stringResource(R.string.app_notif_ask_after), k, center = true, modifier = Modifier.fillMaxWidth())
                TextLink(stringResource(R.string.loc_ask_later), k, k.ink2, Modifier.fillMaxWidth()) { asking = null; Qa.log("redesign edge notif later") }
            }
        }
    }
    if (next != null) {
        val st = where(next)
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).border(1.dp, k.line, RoundedCornerShape(22.dp)).semantics { role = Role.Button }
            .clickable { onOpen(next) }.padding(horizontal = 16.dp, vertical = 10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.app_grp_next_meetup), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
                val mins = java.time.Duration.between(now, next.at).toMinutes()
                Text(stringResource(R.string.app_g_in, inWords0(mins, ctx)), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.acc)
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(hm(next), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = bigSp(40f), color = k.ink)
                Column {
                    Text("⁦${st?.name ?: next.station}⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                    if (st != null) Small(stationSub(st), k)
                }
            }
            val on = remember(next.id, toggled) { Reminders.isOn(ctx, next.id) }
            if (allowed) SwitchRow(stringResource(R.string.app_g_remind), null, on, k, last = true) { Reminders.set(ctx, next.id, it); toggled++; onRemind() }
            // U03: the phone's notifications are off: the bell crossed, "the reminder will not come", and the settings
            else Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).semantics(mergeDescendants = true) { }, verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                LaunchedEffect(Unit) { Qa.log("redesign edge notif off") }
                EdgeGlyph(EdgeIcon.BELL_OFF, k.ink2, 20.dp)
                Column(Modifier.weight(1f)) {
                    Text(stringResource(R.string.app_notif_off), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.sp, color = k.ink)
                    Small(stringResource(R.string.app_notif_off_sub), k)
                }
                TextLink(stringResource(R.string.loc_denied_action_phone), k) {
                    runCatching { ctx.startActivity(android.content.Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, ctx.packageName)) }
                }
            }
        }
    }
    for (m in list.filter { it != next }) {
        val st = where(m)
        val d = m.at.atOffset(zone).toLocalDate()
        val day = when (d) {
            LocalDate.now(zone) -> stringResource(R.string.app_grp_today)
            LocalDate.now(zone).plusDays(1) -> stringResource(R.string.app_grp_tomorrow)
            else -> io.github.pini236.skiapp.season.shortDate(d)
        }
        val on = remember(m.id, toggled) { Reminders.isOn(ctx, m.id) }
        Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).semantics { role = Role.Button }
            .androidxLongClick({ onOpen(m) }, { armed = m.id }), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Column(Modifier.weight(1f)) {
                Text("$day · ${hm(m)} · ⁦${st?.name ?: m.station}⁩", fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                // U07: made here with no signal, not sent yet
                if (m.id.startsWith("local:")) WaitTag(k)
                Small(listOfNotNull(st?.let { stationSub(it) }, m.byName?.let { stringResource(R.string.app_g_set_by, it) }).joinToString(" · "), k)
                if (armed == m.id) TextLink(stringResource(R.string.app_g_meetup_delete), k, k.red) { armed = null; onDelete(m) }
            }
            val bell = stringResource(R.string.app_g_remind)
            val st2 = stringResource(if (on) R.string.app_on else R.string.app_off)
            Box(Modifier.size(44.dp).semantics { contentDescription = bell; stateDescription = st2; role = Role.Switch }
                .clickable { Reminders.set(ctx, m.id, !on); toggled++; onRemind() }, contentAlignment = Alignment.Center) {
                if (allowed) Icon(Icons.bell, null, Modifier.size(20.dp), tint = if (on) k.acc else k.ink2)
                else Box(Modifier.alpha(.5f)) { EdgeGlyph(EdgeIcon.BELL_OFF, k.ink2, 20.dp) }
            }
        }
    }
    AccButton(stringResource(R.string.app_g_new_meetup), k, onClick = onNew)
    Small(stringResource(R.string.app_g_meetups_offline), k)
}

/** A row: a tap opens it, a long press offers deleting (Android, R03). */
private fun Modifier.androidxLongClick(onClick: () -> Unit, onLong: () -> Unit) = this.combinedClickable(onClick = onClick, onLongClick = onLong)

private fun inWords0(minutes: Long, context: android.content.Context): String {
    val loc = context.resources.configuration.locales[0]
    val f = android.icu.text.MeasureFormat.getInstance(loc, android.icu.text.MeasureFormat.FormatWidth.WIDE)
    val m = minutes.coerceAtLeast(1)
    return when {
        m < 60 -> f.formatMeasures(android.icu.util.Measure(m, android.icu.util.MeasureUnit.MINUTE))
        m < 24 * 60 -> if (m % 60 == 0L) f.formatMeasures(android.icu.util.Measure(m / 60, android.icu.util.MeasureUnit.HOUR))
            else f.formatMeasures(android.icu.util.Measure(m / 60, android.icu.util.MeasureUnit.HOUR), android.icu.util.Measure(m % 60, android.icu.util.MeasureUnit.MINUTE))
        else -> f.formatMeasures(android.icu.util.Measure((m + 24 * 60 - 1) / (24 * 60), android.icu.util.MeasureUnit.DAY))
    }
}

/** R04: a small paper card per flight, who is on it in its stub; who has no flight yet under them. */
@Composable
private fun Flights(g: Group, k: SheetInk, trip: Trip?, act: Act, onSame: (String) -> Unit, onShowMine: () -> Unit, onAdd: () -> Unit) {
    var ret by remember { mutableStateOf(false) }
    val cards = remember(g, ret) { PeopleRules.cards(g.members, ret) }
    val me = g.me
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for ((r, label) in listOf(false to R.string.app_pass_out, true to R.string.app_pass_ret)) {
            val on = r == ret
            Box(Modifier.heightIn(min = 44.dp).padding(vertical = 4.dp).clip(RoundedCornerShape(18.dp)).background(if (on) k.acc else k.line)
                .semantics { role = Role.Tab; selected = on }.clickable { ret = r }.padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(label), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = if (on) k.onAcc else k.ink)
            }
        }
        Spacer(Modifier.weight(1f))
        cards.firstOrNull()?.let { Small(io.github.pini236.skiapp.season.shortDate(it.leg.date), k) }
    }
    if (me != null && me.trip == null) {
        if (trip != null) SecondaryButton(stringResource(R.string.app_g_show_mine), k, Modifier.fillMaxWidth(), onShowMine)
        else SecondaryButton(stringResource(R.string.group_add_my_trip), k, Modifier.fillMaxWidth(), onAdd)
    }
    if (cards.isEmpty()) Small(stringResource(R.string.group_no_flights), k)
    val paper = PassPaper(k.acc == Color(0xFFB79CFF))
    val dash = k.line
    for (c in cards) {
        var open by remember(c.key) { mutableStateOf(false) }
        val l = c.leg
        val a11y = listOfNotNull(stringResource(if (ret) R.string.app_pass_ret else R.string.app_pass_out), io.github.pini236.skiapp.season.shortDate(l.date),
            "${l.fromCode ?: l.fromCity} ${l.toCode ?: l.toCity}", l.departs?.toString(), l.flight.takeIf { it.isNotBlank() }?.let { stringResource(R.string.ticket_flight) + " " + it },
            pluralStringResource(R.plurals.app_grp_on_flight_n, c.members.size, c.members.size)).joinToString(", ")
        Column(Modifier.fillMaxWidth().shadow(6.dp, RoundedCornerShape(18.dp)).clip(RoundedCornerShape(18.dp)).background(paper.paper)
            .border(1.dp, k.line, RoundedCornerShape(18.dp)).semantics(mergeDescendants = true) { contentDescription = a11y }.clickable { open = !open }
            .padding(horizontal = 14.dp, vertical = 12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                CompositionLocalProvider(LocalLayoutDirection provides LocalLayoutDirection.current) {
                    Column { Text(l.fromCode ?: l.fromCity.ifBlank { "—" }, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = paper.ink)
                        l.departs?.let { Text(it.toString(), fontFamily = Gudi, fontSize = 12.sp, color = paper.ink2) } }
                    Icon(Icons.plane, null, Modifier.padding(horizontal = 10.dp).size(20.dp), tint = k.acc)
                    Column { Text(l.toCode ?: l.toCity.ifBlank { "—" }, fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 30.sp, color = paper.ink)
                        l.arrives?.let { Text(it.toString(), fontFamily = Gudi, fontSize = 12.sp, color = paper.ink2) } }
                }
                Spacer(Modifier.weight(1f))
                if (l.flight.isNotBlank()) Column(horizontalAlignment = Alignment.End) {
                    Text(stringResource(R.string.ticket_flight), fontFamily = Gudi, fontSize = 11.5.sp, color = paper.ink2)
                    Text("⁦${l.flight}⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = paper.ink)
                }
            }
            Box(Modifier.padding(vertical = 8.dp).fillMaxWidth().height(2.dp).dashed(dash))
            Row(Modifier.heightIn(min = 32.dp), verticalAlignment = Alignment.CenterVertically) {
                Row(horizontalArrangement = Arrangement.spacedBy((-8).dp)) { for (m in c.members.take(6)) Av(m.name, m.userId, 28, ring = paper.paper) }
                Text(if (c.members.size == 1) "⁨${c.members[0].name}⁩" else pluralStringResource(R.plurals.app_grp_on_flight_n, c.members.size, c.members.size),
                    Modifier.padding(start = 10.dp).weight(1f), fontFamily = Gudi, fontSize = 13.sp, color = paper.ink)
                if (c.mine) Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.check, null, Modifier.size(16.dp), tint = k.good)
                    Text(stringResource(R.string.group_you), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.good)
                } else if (!ret) c.members.firstOrNull { it.tripId != null }?.tripId?.let { tid ->
                    TextLink(stringResource(R.string.app_g_same_flight), k) { onSame(tid) }
                }
            }
            c.byAdmin?.let { Small(stringResource(R.string.group_entered_by_admin), k, color = paper.ink2) }
            if (open) for (m in c.members) Text("⁨${m.name}⁩", fontFamily = Gudi, fontSize = 14.sp, color = paper.ink)
        }
    }
    val none = g.members.filter { it.trip == null && !it.me }
    for (m in none) PRow("⁨${m.name}⁩", k, sub = stringResource(R.string.group_no_flight), lead = { Av(m.name, m.userId, 36) }, last = m == none.last())
    Small(stringResource(R.string.app_g_flights_private), k)
}

/** A dashed rule, 2 high. */
private fun Modifier.dashed(c: Color) = this.drawBehind {
    drawLine(c, androidx.compose.ui.geometry.Offset(0f, size.height / 2), androidx.compose.ui.geometry.Offset(size.width, size.height / 2), size.height,
        pathEffect = androidx.compose.ui.graphics.PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx())))
}

/** R05: the games with scores as pills, the table with my row lit, ties sharing a place. */
@Composable
private fun Scores(p: People, g: Group, k: SheetInk) {
    val games = listOf("merge" to R.string.games_merge_name, "descent" to R.string.games_descent_name, "school" to R.string.games_school_name,
        "snowball" to R.string.games_snowball_name)
    var game by remember { mutableStateOf(games.first().first) }
    var rows by remember { mutableStateOf<List<Score>?>(null) }
    val act = rememberAct()
    LaunchedEffect(game, g.id) { rows = null; act.run { rows = p.api.leaderboard(g.id, game); Qa.log("redesign people scores $game ${rows?.size}") } }
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for ((key, name) in games) {
            val on = key == game
            Box(Modifier.heightIn(min = 44.dp).padding(vertical = 4.dp).clip(RoundedCornerShape(18.dp)).background(if (on) k.acc else k.line)
                .semantics { role = Role.Tab; selected = on }.clickable { game = key }.padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(name), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = if (on) k.onAcc else k.ink)
            }
        }
    }
    val list = rows
    when {
        list == null -> if (act.error == null) LoadingRows(k) else ErrLine(act.error, k)
        list.isEmpty() -> Small(stringResource(R.string.app_g_no_scores), k)
        else -> {
            val places = PeopleRules.places(list)
            val meSuffix = stringResource(R.string.app_g_me_suffix)
            for ((i, s) in list.withIndex()) {
                val a11y = "${places[i]}, ${s.name}, ${"%,d".format(s.best)}"
                Row(Modifier.fillMaxWidth().heightIn(min = 54.dp).let { if (s.me) it.offset(x = 0.dp).clip(RoundedCornerShape(14.dp)).background(k.ridgeFill) else it }
                    .semantics(mergeDescendants = true) { contentDescription = a11y }.padding(horizontal = 8.dp),
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text(places[i].toString(), Modifier.widthIn(min = 26.dp), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 23.sp, color = k.ink)
                    Av(s.name, s.userId, 36)
                    Text("⁨${s.name}⁩" + if (s.me) " $meSuffix" else "", Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        Text("%,d".format(s.best), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 25.sp, color = k.ink)
                    }
                }
            }
        }
    }
    Small(stringResource(R.string.app_g_scores_note), k)
    SecondaryButton(stringResource(R.string.app_grp_play_now), k, Modifier.fillMaxWidth()) { p.onGame(game) }
}

/** R06: requests for admins, the members, and the group's actions; red ones ask twice. */
@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
private fun Members(p: People, ui: PeopleUi, g: Group, k: SheetInk, act: Act, today: LocalDate, haptics: Haptics, reload: () -> Unit, ring: Boolean = false) {
    val api = p.api
    val push = rememberPushAsk(g.admin) { io.github.pini236.skiapp.push.Push.refresh(it, api.me()?.registered == true, true) }
    // a red action asks twice (T04, T06): the first tap turns its row into a red confirmation for four seconds
    var armed by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(armed) { if (armed != null) { Qa.log("redesign people armed $armed"); delay(4000); armed = null } }
    var menuFor by remember { mutableStateOf<Member?>(null) }
    var fillFor by remember { mutableStateOf<Member?>(null) }
    var editing by remember { mutableStateOf(false) }
    val mustRegister = stringResource(R.string.group_err_admin_must_register)
    LaunchedEffectQa { c ->
        when (c) {
            "people:menu" -> g.members.firstOrNull { !it.me }?.let { menuFor = it; Qa.log("redesign people member menu") }
            "people:namedates" -> { editing = true; Qa.log("redesign people name dates") }
            "people:arm:leave" -> armed = "leave"
            "people:arm:remove" -> g.members.firstOrNull { !it.me }?.let { armed = "rm:" + it.userId }
            "people:closemenu" -> { menuFor = null; editing = false; fillFor = null }
        }
    }
    // push (PU14): opened from an alert, and another admin already decided: one status line instead of the box
    if (ring && g.admin && g.requests.isEmpty()) {
        LaunchedEffect(Unit) { Qa.log("push handled") }
        StatusLine(stringResource(R.string.app_push_handled), k, EdgeIcon.CLOCK)
    }
    val row = push.row
    // push (PU5): opened from an alert, the box carries a 3 dp accent ring for 1.2 s (reduced motion: none, the focus goes to it)
    val ctx = LocalContext.current
    val reduced = remember { io.github.pini236.skiapp.ui.Motion.reduced(ctx) }
    var ringOn by remember { mutableStateOf(ring && !reduced && g.requests.isNotEmpty()) }
    LaunchedEffect(ringOn) { if (ringOn) { Qa.log("push ring"); delay(1200); ringOn = false } }
    val boxFocus = remember { androidx.compose.ui.focus.FocusRequester() }
    LaunchedEffect(Unit) { if (ring && reduced && g.requests.isNotEmpty()) runCatching { boxFocus.requestFocus() } }
    if (g.admin && (g.requests.isNotEmpty() || row != io.github.pini236.skiapp.push.PushRules.Row.NONE)) Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp))
        .border(if (ringOn) 3.dp else 1.dp, if (ringOn) k.acc else k.line, RoundedCornerShape(22.dp))
        .focusRequester(boxFocus).focusable()
        .padding(horizontal = 16.dp, vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(stringResource(R.string.app_g_requests), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
        for (q in g.requests) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Av(q.name, q.userId, 36)
                Column(Modifier.weight(1f)) {
                    Text(stringResource(if (q.reclaim) R.string.app_g_request_reclaim else R.string.app_g_request_join, q.name), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                    Small(stringResource(if (q.reclaim) R.string.app_g_request_reclaim_sub else R.string.app_g_request_join_sub), k)
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                AccButton(stringResource(R.string.group_approve), k, Modifier.weight(1f)) { act.run { api.decide(q.id, true); reload(); push.decided() } }
                SecondaryButton(stringResource(R.string.app_g_reject), k, Modifier.weight(1f)) { act.run { api.decide(q.id, false); reload(); push.decided() } }
            }
        }
        PushRow(push, k)
    }
    PushAskSheet(push, k)
    val meSuffix = stringResource(R.string.app_g_me_suffix)
    // GL12: members on the map carry a small line instead of their flight (from the server's shares; nothing else)
    val liveShare = io.github.pini236.skiapp.live.Live.of(LocalContext.current)
    val liveState by liveShare.state.collectAsState()
    val onMapIds = remember(liveState, g.id) { liveShare.onMap(liveState, g.id).map { it.userId }.toSet() }
    val onMapLabel = stringResource(R.string.app_loc_people_on_map)
    for (m in g.members) {
        if (armed == "rm:" + m.userId) {
            RedConfirm(stringResource(R.string.group_remove_confirm, m.name), k) { armed = null; act.run { api.removeMember(g.id, m.userId); reload() } }
            continue
        }
        val leg = m.trip?.out
        val sub = if (leg != null) stringResource(R.string.app_grp_flight_line, stringResource(R.string.app_pass_out), io.github.pini236.skiapp.season.shortDate(leg.date),
            leg.flight.ifBlank { leg.toCode ?: "" }) else stringResource(R.string.group_no_flight)
        val onMap = m.userId in onMapIds
        PRow("⁨${m.name}⁩" + if (m.me) " $meSuffix" else "", k, sub = if (onMap) onMapLabel else sub, lead = { Av(m.name, m.userId, 36) },
            tag = if (m.role == GRole.ADMIN) stringResource(R.string.group_admin) else null, subIcon = if (onMap) Icons.pin else null,
            trailing = {
                if (g.admin && !m.me) {
                    val label = stringResource(R.string.app_g_actions_on, m.name)
                    Box(Modifier.size(44.dp).semantics { contentDescription = label; role = Role.Button }.clickable { menuFor = m; Qa.log("redesign people member menu") }, contentAlignment = Alignment.Center) {
                        Icon(Icons.more, null, Modifier.size(22.dp), tint = k.ink2)
                    }
                }
            })
    }
    // T06: under the members, the admin's two rows and the red ones (two taps each)
    PBoxless(k) {
        if (g.admin) PRow(stringResource(R.string.app_g_name_dates), k) { editing = true; Qa.log("redesign people name dates") }
        if (g.admin) PRow(stringResource(R.string.app_g_invite_settings_link), k) { ui.go(PLayer.Invite(g.id)) }
        if (armed == "leave") RedConfirm(stringResource(R.string.group_leave_confirm), k) { act.run { api.leave(g.id); ui.changes++; p.onChanged(); ui.back() } }
        else PRow(stringResource(R.string.app_g_leave), k, danger = true, last = !g.admin) { armed = "leave" }
        if (g.admin) {
            if (armed == "delete") RedConfirm(stringResource(R.string.group_delete_confirm), k) { act.run { api.deleteGroup(g.id); ui.changes++; p.onChanged(); ui.back() } }
            else PRow(stringResource(R.string.app_g_delete), k, danger = true, last = true) { armed = "delete" }
        }
    }
    if (g.members.none { it.role == GRole.ADMIN } && api.me()?.registered == true)
        TextLink(stringResource(R.string.group_claim_admin), k) { act.run { api.claimAdmin(g.id); reload() } }
    // T04: the three dots, Android's bottom sheet of the member's actions, rows of 54
    menuFor?.let { m ->
        androidx.compose.material3.ModalBottomSheet(onDismissRequest = { menuFor = null }, containerColor = k.surf.copy(alpha = 1f)) {
            Column(Modifier.padding(horizontal = 16.dp).navigationBarsPadding()) {
                Text("⁨${m.name}⁩", Modifier.padding(bottom = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                if (m.role == GRole.MEMBER) PRow(stringResource(R.string.app_g_make_admin), k) {
                    menuFor = null
                    if (!m.registered) ui.toast = mustRegister else act.run { api.setRole(g.id, m.userId, GRole.ADMIN); reload() }
                }
                else PRow(stringResource(R.string.app_g_unmake_admin), k) { menuFor = null; act.run { api.setRole(g.id, m.userId, GRole.MEMBER); reload() } }
                PRow(stringResource(R.string.app_g_fill_for), k) {
                    menuFor = null
                    if (g.members.any { it.trip != null }) fillFor = m else ui.go(PLayer.TripFor(g.id, m.userId))
                }
                PRow(stringResource(R.string.app_g_remove), k, danger = true, last = true) { menuFor = null; armed = "rm:" + m.userId }
            }
        }
    }
    // "fill for him": the flights already in the group, and "another flight" (the trip form for him)
    fillFor?.let { m ->
        androidx.compose.material3.ModalBottomSheet(onDismissRequest = { fillFor = null }, containerColor = k.surf.copy(alpha = 1f)) {
            Column(Modifier.padding(horizontal = 16.dp).navigationBarsPadding(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(stringResource(R.string.app_g_fill_for), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = k.ink)
                Small(stringResource(R.string.app_g_fill_sub), k)
                for (c in PeopleRules.cards(g.members, ret = false)) {
                    val src = c.members.firstNotNullOfOrNull { it.trip } ?: continue
                    PRow((c.leg.flight.ifBlank { "${c.leg.fromCode ?: ""} → ${c.leg.toCode ?: ""}" }) + " · " + io.github.pini236.skiapp.season.shortDate(c.leg.date), k,
                        sub = c.members.joinToString(", ") { it.name }) {
                        fillFor = null; act.run { api.setMemberTrip(g.id, m.userId, src); reload() }
                    }
                }
                PRow(stringResource(R.string.app_g_other_flight), k, sub = stringResource(R.string.app_g_fill_new_sub), last = true) { fillFor = null; ui.go(PLayer.TripFor(g.id, m.userId)) }
            }
        }
    }
    // T05: name and dates, a plain sheet (the whole screen dims)
    if (editing) androidx.compose.material3.ModalBottomSheet(onDismissRequest = { editing = false }, containerColor = k.surf.copy(alpha = 1f)) {
        var name by remember { mutableStateOf(g.name) }
        var from by remember { mutableStateOf(g.startsOn) }
        var to by remember { mutableStateOf(g.endsOn) }
        var cal by remember { mutableStateOf(false) }
        val edit = rememberAct()
        Column(Modifier.padding(horizontal = 16.dp).navigationBarsPadding().imePadding(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(stringResource(R.string.app_g_name_dates), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 19.sp, color = k.ink)
            if (cal) LiveCalendar(from?.let { Trip(io.github.pini236.skiapp.trip.Leg(it), to?.let { r -> io.github.pini236.skiapp.trip.Leg(r) }) }, today, k, haptics) { nt ->
                from = nt.out.date; to = nt.ret?.date; cal = false
            } else {
                Labeled(stringResource(R.string.app_g_group_name), k) { PField(name, stringResource(R.string.app_g_group_name_hint), k) { name = it.take(60) } }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    DatePill(stringResource(R.string.app_g_from_date), from, k, Modifier.weight(1f)) { cal = true }
                    DatePill(stringResource(R.string.app_g_to_date), to, k, Modifier.weight(1f)) { cal = true }
                }
                ErrLine(edit.error, k)
                AccButton(stringResource(R.string.app_save), k, enabled = name.isNotBlank() && !edit.busy) {
                    edit.run { api.updateGroup(g.id, name.trim(), from, to); reload(); editing = false }
                }
                Box(Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable { editing = false }, contentAlignment = Alignment.Center) {
                    Text(stringResource(R.string.app_cancel), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.sp, color = k.ink)
                }
            }
        }
    }
}

/** The red confirmation (part 5, section 1): the whole row on red, its text bold; announced when it shows. */
@Composable
private fun RedConfirm(text: String, k: SheetInk, onClick: () -> Unit) {
    Box(Modifier.fillMaxWidth().heightIn(min = 54.dp).clip(RoundedCornerShape(14.dp)).background(k.red)
        .semantics { role = Role.Button; liveRegion = LiveRegionMode.Assertive }.clickable(onClick = onClick).padding(horizontal = 12.dp),
        contentAlignment = Alignment.CenterStart) {
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.onRed)
    }
}

/**
 * T09 for an admin (section 4): "the flight of {name}" (group.trip_for), the note that the group sees it, no delete and
 * no "kept on the phone"; saved to the group (set_member_trip).
 */
@Composable
private fun BoxScope.TripForScreen(p: People, ui: PeopleUi, night: Boolean, haptics: Haptics, groupId: String, userId: String, today: LocalDate) {
    val act = rememberAct()
    var member by remember(groupId, userId) { mutableStateOf<Member?>(null) }
    var loaded by remember(groupId, userId) { mutableStateOf(false) }
    LaunchedEffect(groupId, userId) { member = runCatching { p.api.group(groupId).members.firstOrNull { it.userId == userId } }.getOrNull(); loaded = true }
    if (!loaded) return
    val err = act.error?.let { stringResource(if (it == "offline") R.string.app_err_offline else errorRes(it)) }
    key(member) {
        LiveTripForm(member?.trip, today, night, haptics,
            onSave = { t -> act.run { p.api.setMemberTrip(groupId, userId, t); Qa.log("redesign people member trip saved"); ui.changes++; ui.back() } },
            onDelete = null, onBack = { ui.back() },
            title = stringResource(R.string.group_trip_for, member?.name ?: "…"), intro = stringResource(R.string.app_g_fill_new_sub),
            localNote = false, busy = act.busy, err = err)
    }
}

/** Rows with no box around them (inside the group's sheet). */
@Composable
private fun PBoxless(k: SheetInk, content: @Composable ColumnScope.() -> Unit) = Column(Modifier.fillMaxWidth(), content = content)

// ---------------------------------------------------------------------------------------------- R07: invite

@Composable
private fun BoxScope.InviteScreen(p: People, ui: PeopleUi, k: SheetInk, id: String) {
    val api = p.api
    val ctx = LocalContext.current
    var g by remember { mutableStateOf<Group?>(null) }
    val act = rememberAct()
    LaunchedEffect(id) { act.run { g = api.group(id) } }
    var armed by remember { mutableStateOf(false) }
    LaunchedEffect(armed) { if (armed) { delay(4000); armed = false } }
    val gg = g
    val inv = gg?.invite
    val copied = stringResource(R.string.app_g_code_copied)
    val linkCopied = stringResource(R.string.common_link_copied)
    FullScreen(k, stringResource(R.string.app_g_invite_title), { ui.back() }, top = {
        if (gg != null) {
            Text(stringResource(R.string.app_g_to_group), fontFamily = Gudi, fontSize = 15.sp, color = Color.White)
            Text("⁨${gg.name}⁩", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 27.sp, color = Color.White, textAlign = TextAlign.Center)
            if (inv != null) {
                val aria = stringResource(R.string.app_g_code_aria, inv.code.toList().joinToString(" "))
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Row(Modifier.semantics(mergeDescendants = true) { contentDescription = aria; role = Role.Button }.clickable {
                        copyText(ctx, inv.code); ui.toast = copied; Qa.log("redesign people invite copied")
                    }, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        for (ch in inv.code) Box(Modifier.size(50.dp, 64.dp).clip(RoundedCornerShape(14.dp)).background(k.surf.copy(alpha = 1f)), contentAlignment = Alignment.Center) {
                            Text(ch.toString(), fontFamily = Gudi, fontWeight = FontWeight.Light, fontSize = 33.sp, color = k.ink)
                        }
                    }
                }
                Text(stringResource(R.string.app_g_invite_how), fontFamily = Gudi, fontSize = 13.5.sp, color = Color.White, textAlign = TextAlign.Center)
            }
        }
    }, sheet = {
                when {
                    gg == null -> if (act.error == null) LoadingRows(k, 2) else ErrLine(act.error, k)
                    inv == null -> {
                        Small(stringResource(R.string.group_no_invite), k)
                        if (gg.admin) AccButton(stringResource(R.string.group_new_invite), k) { act.run { api.newInvite(id, false); g = api.group(id) } }
                    }
                    else -> {
                        val text = stringResource(R.string.app_g_invite_message, gg.name, InviteCode.shared(inv.token), inv.code)
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            AccButton(stringResource(R.string.app_g_whatsapp), k, Modifier.weight(1f)) { io.github.pini236.skiapp.group.shareInvite(ctx, text, true) }
                            RoundIcon(Icons.link, stringResource(R.string.app_g_copy_link), k) { copyText(ctx, InviteCode.shared(inv.token)); ui.toast = linkCopied }
                            RoundIcon(Icons.share, stringResource(R.string.app_g_share), k) { io.github.pini236.skiapp.group.shareInvite(ctx, text, false) }
                        }
                        // M-15: one line where an invite is shared (group live location)
                        if (!inv.requiresApproval) Small(stringResource(R.string.app_loc_invite_hint), k)
                        if (gg.admin) {
                            Text(stringResource(R.string.app_g_invite_settings), Modifier.padding(top = 8.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
                            SwitchRow(stringResource(R.string.app_g_manual_title), stringResource(if (inv.requiresApproval) R.string.app_g_manual_on else R.string.app_g_manual_off),
                                inv.requiresApproval, k) { on -> act.run { api.newInvite(id, on); g = api.group(id) } }
                            PRow(stringResource(R.string.app_g_valid), k, sub = gg.endsOn?.let { stringResource(R.string.app_g_valid_until, io.github.pini236.skiapp.season.shortDate(it)) }
                                ?: stringResource(R.string.app_g_valid_90))
                            PRow(stringResource(if (armed) R.string.trip_delete_confirm else R.string.app_g_replace_link), k,
                                sub = stringResource(R.string.app_g_replace_note), danger = true, last = true) {
                                if (armed) { armed = false; act.run { api.newInvite(id, inv.requiresApproval); g = api.group(id) } } else armed = true
                            }
                        }
                        ErrLine(act.error, k)
                    }
                }
            })
}

@Composable
private fun RoundIcon(icon: ImageVector, label: String, k: SheetInk, onClick: () -> Unit) =
    Box(Modifier.size(52.dp).clip(CircleShape).border(1.dp, k.line, CircleShape).semantics { contentDescription = label; role = Role.Button }
        .clickable(onClick = onClick), contentAlignment = Alignment.Center) { Icon(icon, null, Modifier.size(22.dp), tint = k.ink) }

private fun copyText(ctx: android.content.Context, text: String) {
    val cm = ctx.getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
    cm.setPrimaryClip(android.content.ClipData.newPlainText("invite", text))
}

// ---------------------------------------------------------------------------------------------- R13 to R15

@Composable
private fun BoxScope.SettingsScreen(p: People, ui: PeopleUi, k: SheetInk) {
    val ctx = LocalContext.current
    var sound by remember { mutableStateOf(FxPrefs.sound(ctx)) }
    var haptic by remember { mutableStateOf(FxPrefs.haptics(ctx)) }
    var analytics by remember { mutableStateOf(Telemetry.enabled(ctx)) }
    var mode by remember { mutableStateOf(p.mode) }
    var armed by remember { mutableStateOf(false) }
    var done by remember { mutableStateOf(false) }
    LaunchedEffect(armed) { if (armed) { delay(4000); armed = false } }
    val canBuzz = remember { (ctx.getSystemService(android.content.Context.VIBRATOR_SERVICE) as? android.os.Vibrator)?.hasVibrator() == true }
    FullScreen(k, stringResource(R.string.about_settings), { ui.back() }) {
        PBox(k) {
            SwitchRow(stringResource(R.string.about_sound), stringResource(R.string.about_sound_sub), sound, k, last = !canBuzz, icon = Icons.sound) {
                sound = it; FxPrefs.set(ctx, "sound", it); Telemetry.event("settings_change", mapOf("setting" to "sound", "on" to it))
            }
            if (canBuzz) SwitchRow(stringResource(R.string.about_haptics), null, haptic, k, last = true, icon = Icons.vibrate) {
                haptic = it; FxPrefs.set(ctx, "haptics", it); Telemetry.event("settings_change", mapOf("setting" to "haptics", "on" to it))
            }
        }
        PBox(k) {
            Column(Modifier.padding(vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Box(Modifier.size(36.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) { Icon(Icons.dayNight, null, Modifier.size(20.dp), tint = k.ink) }
                    Text(stringResource(R.string.about_display), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink)
                }
                if (mode == DayNight.Mode.AUTO) Small(stringResource(R.string.app_set_display_auto), k)
                Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(k.line)) {
                    for ((m, label) in listOf(DayNight.Mode.AUTO to R.string.daynight_mode_auto, DayNight.Mode.DAY to R.string.daynight_mode_day, DayNight.Mode.NIGHT to R.string.daynight_mode_night)) {
                        val on = m == mode
                        Box(Modifier.weight(1f).heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).let { if (on) it.background(k.acc) else it }
                            .semantics { role = Role.RadioButton; selected = on }.clickable { mode = m; p.onMode(m); Qa.log("redesign people mode ${m.name.lowercase()}") },
                            contentAlignment = Alignment.Center) {
                            Text(stringResource(label), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = if (on) k.onAcc else k.ink)
                        }
                    }
                }
            }
        }
        PBox(k) {
            val auto = io.github.pini236.skiapp.i18n.Lang.chosen(ctx) == null
            PRow(stringResource(R.string.about_language), k, sub = if (auto) stringResource(R.string.app_set_lang_auto) else null,
                end = Lang.current(ctx.resources).name, icon = Icons.globe, last = true) { ui.swap(PLayer.Language) }
        }
        // GL27: the `שיתוף מיקום` sheet from settings (privacy), when I am in a group
        val liveSet = io.github.pini236.skiapp.live.Live.of(ctx)
        if (liveSet.myGroups().isNotEmpty()) PBox(k) {
            PRow(stringResource(R.string.app_loc_sheet_title), k, icon = Icons.pin, last = true) { LiveAsk.sheet = true; ui.close(); Qa.log("redesign live sheet open") }
        }
        PBox(k) {
            SwitchRow(stringResource(R.string.about_analytics), stringResource(if (analytics) R.string.about_analytics_on else R.string.about_analytics_off), analytics, k, icon = Icons.chart) {
                analytics = it; Telemetry.setEnabled(ctx, it, BuildConfig.FLAVOR)
            }
            PRow(stringResource(R.string.about_analytics_what), k, last = true) { p.onPrivacy() }
        }
        // part 6 (U12, Android only): the consent to record the games' screens, a box of its own under the measuring,
        // off until switched on, the full words always open; it needs the measuring on (as today's settings)
        PBox(k) {
            var replay by remember { mutableStateOf(io.github.pini236.skiapp.telemetry.ReplayController.consent(ctx)) }
            val on = replay && analytics
            LaunchedEffect(Unit) { Qa.log("redesign edge replay ${if (on) "on" else "off"}") }
            Box(Modifier.alpha(if (analytics) 1f else .45f)) {
                SwitchRow(stringResource(R.string.app_replay_title), stringResource(if (on) R.string.app_replay_on else R.string.app_replay_off), on, k) {
                    if (analytics) { io.github.pini236.skiapp.telemetry.ReplayController.setConsent(ctx, it); replay = io.github.pini236.skiapp.telemetry.ReplayController.consent(ctx) }
                }
            }
            Small(stringResource(R.string.app_replay_details), k, Modifier.padding(top = 4.dp, bottom = 12.dp))
        }
        PBox(k) {
            // the hints again (HN9): clears them all, closes the settings and the mountain starts them from the first
            PRow(stringResource(R.string.app_hints_again), k, icon = Icons.bulb) { Hints.reset(ctx); Hints.again++; Qa.log("redesign hints again"); ui.close() }
            PRow(stringResource(when { done -> R.string.about_reset_done; armed -> R.string.about_reset_confirm; else -> R.string.about_reset }), k, danger = armed, last = true) {
                if (armed) { armed = false; done = true; p.onResetBests(); Telemetry.event("best_reset") } else { armed = true; done = false }
            }
        }
    }
}

@Composable
private fun BoxScope.LanguageSheet(p: People, ui: PeopleUi, k: SheetInk) {
    val ctx = LocalContext.current
    val auto = Lang.chosen(ctx) == null
    val cur = Lang.current(ctx.resources)
    PSheet(k, { ui.swap(PLayer.Settings) }) {
        Title(stringResource(R.string.about_language), k)
        for (l in Lang.ALL) {
            val on = !auto && l.tag == cur.tag
            Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).semantics { role = Role.RadioButton; selected = on }.clickable { p.onLang(l.tag) },
                verticalAlignment = Alignment.CenterVertically) {
                Text(l.name, Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 19.sp, color = k.ink)
                if (on) Icon(Icons.check, null, Modifier.size(22.dp), tint = k.acc)
            }
            // a line between the languages (R14; the review of part 3)
            Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
        }
        Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).semantics { role = Role.RadioButton; selected = auto }.clickable { p.onLang(null) },
            verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(stringResource(R.string.app_lang_phone), fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 19.sp, color = k.ink)
                Small(stringResource(R.string.app_lang_auto_note), k)
            }
            if (auto) Icon(Icons.check, null, Modifier.size(22.dp), tint = k.acc)
        }
    }
}

@Composable
private fun BoxScope.AboutScreen(p: People, ui: PeopleUi, k: SheetInk) {
    val uri = androidx.compose.ui.platform.LocalUriHandler.current
    FullScreen(k, stringResource(R.string.app_about_title), { ui.back() }, top = {
        Text("Gudi", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = bigSp(44f), color = Color.White)
        // a hidden long press marks this phone as internal for the measurement (is_internal): no text, a tick for on and two for off
        val ictx = LocalContext.current
        val haptic = androidx.compose.ui.platform.LocalHapticFeedback.current
        val iscope = rememberCoroutineScope()
        Text(stringResource(R.string.app_about_version, p.version), Modifier.pointerInput(Unit) {
            detectTapGestures(onLongPress = {
                val now = !io.github.pini236.skiapp.telemetry.InternalFlag.on(ictx)
                Telemetry.setInternal(ictx, now)
                haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.LongPress)
                if (!now) iscope.launch { kotlinx.coroutines.delay(150); haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.LongPress) }
            })
        }, fontFamily = Gudi, fontSize = 13.5.sp, color = Color.White)
        Text(stringResource(R.string.about_unofficial), fontFamily = Gudi, fontSize = 13.5.sp, color = Color.White, textAlign = TextAlign.Center)
    }) {
        PBox(k) {
            PRow(stringResource(R.string.about_builder_name), k, sub = stringResource(R.string.about_who) + " · " + stringResource(R.string.app_about_with, "Claude"),
                end = "GitHub", last = true) { uri.openUri("https://github.com/pini236") }
        }
        PBox(k) {
            Text(stringResource(R.string.app_about_data_title), Modifier.padding(top = 12.dp, bottom = 4.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
            PRow(stringResource(R.string.about_credit_osm_label), k, sub = stringResource(R.string.about_credit_osm_link) + " · ODbL") { uri.openUri("https://www.openstreetmap.org/copyright") }
            PRow(stringResource(R.string.about_credit_terrain_label), k, sub = stringResource(R.string.about_credit_terrain))
            PRow(stringResource(R.string.about_credit_weather_label), k, sub = "Open-Meteo · CC BY 4.0") { uri.openUri("https://open-meteo.com/") }
            Small(stringResource(R.string.about_credit_mta), k, Modifier.padding(vertical = 10.dp))
        }
        PBox(k) {
            PRow(stringResource(R.string.app_about_privacy), k, sub = stringResource(R.string.app_rec_saved_note)) { p.onPrivacy() } // DD85
            PRow(stringResource(R.string.about_support), k) { p.onSupport() }
            PRow(stringResource(R.string.app_licenses_row), k, sub = stringResource(R.string.app_licenses_sub), last = true) { ui.go(PLayer.Licenses) }
        }
    }
}

// ---------------------------------------------------------------------------------------------- T08: the licences

/**
 * T08: the tearing sound's credit alone first (its licence asks for it, CC BY 4.0), then the fonts and the libraries, a row
 * each with its licence; a tap opens the full text here, the SDK's terms in the browser.
 */
@Composable
private fun BoxScope.LicensesScreen(ui: PeopleUi, k: SheetInk) {
    val uri = androidx.compose.ui.platform.LocalUriHandler.current
    FullScreen(k, stringResource(R.string.app_licenses_title), { ui.back() }) {
        PBox(k) {
            PRow(stringResource(R.string.about_credit_tear_label), k, sub = stringResource(R.string.about_credit_licensed, stringResource(R.string.about_credit_tear_link), "CC BY 4.0"),
                last = true, trailing = { Icon(Icons.forward, null, Modifier.size(18.dp), tint = k.ink2) }) { runCatching { uri.openUri("https://freesound.org/people/everythingsounds/sounds/198233/") } }
        }
        val fonts = io.github.pini236.skiapp.home.OPEN_LICENSES.filter { it.license.startsWith("SIL") }
        val libs = io.github.pini236.skiapp.home.OPEN_LICENSES - fonts.toSet()
        for ((head, list) in listOf(R.string.app_licenses_fonts to fonts, R.string.app_licenses_libs to libs)) {
            Text(stringResource(head), Modifier.padding(horizontal = 28.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = Color(0xE6FFFFFF))
            PBox(k) {
                for ((i, l) in list.withIndex()) PRow("⁨${l.name}⁩", k, sub = l.license.ifEmpty { stringResource(R.string.app_licenses_android_sdk) },
                    last = i == list.lastIndex, trailing = { if (l.file == null) Icon(Icons.forward, null, Modifier.size(18.dp), tint = k.ink2) }) {
                    if (l.file != null) ui.go(PLayer.License(l.key)) else l.url?.let { u -> runCatching { uri.openUri(u) } }
                }
            }
        }
    }
}

/** One licence's full text, as written: 13 in ink, left to right, scrolling. */
@Composable
private fun BoxScope.LicenseText(ui: PeopleUi, k: SheetInk, key: String) {
    val ctx = LocalContext.current
    val l = io.github.pini236.skiapp.home.OPEN_LICENSES.firstOrNull { it.key == key }
    val text by androidx.compose.runtime.produceState("", l) {
        value = l?.file?.let { f -> kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            runCatching { ctx.assets.open("licenses/$f").bufferedReader().use { it.readText() } }.getOrNull() } }.orEmpty()
    }
    LaunchedEffect(text.isNotEmpty()) { if (text.isNotEmpty()) Qa.log("redesign people license $key") }
    FullScreen(k, l?.name, { ui.back() }) {
        PBox(k) {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                Text(text, Modifier.fillMaxWidth().padding(vertical = 12.dp), fontFamily = Gudi, fontSize = 13.sp, lineHeight = 19.sp, color = k.ink, textAlign = TextAlign.Left)
            }
        }
    }
}

internal val LocalTestInk = androidx.compose.runtime.staticCompositionLocalOf<SheetInk?> { null }

/** One test-build tool in "me": the words, a tap. */
@Composable
internal fun TestRow(text: String, onClick: () -> Unit) {
    val k = LocalTestInk.current ?: return
    PRow(text, k, last = false, onClick = onClick)
}


/**
 * Group live location, the group sheet's box (GL1, GL2, GL12): faces and "3 on the mountain now" with "join the map" (the
 * same card), or, when I am on the map, "me and 3 more", the end date, "open on the mountain" and "stop".
 */
@Composable
private fun LiveGroupBox(groupId: String, @Suppress("UNUSED_PARAMETER") others: List<Pair<String, String>>, k: SheetInk, haptics: Haptics, onOpen: () -> Unit) {
    val live = io.github.pini236.skiapp.live.Live.of(LocalContext.current)
    val s by live.state.collectAsState()
    val now = rememberLiveNow()
    val st = live.myState(s, groupId, now)
    val on = live.onMap(s, groupId, now)
    DisposableEffect(groupId) { LiveAsk.shownGroup = groupId; onDispose { if (LiveAsk.shownGroup == groupId) LiveAsk.shownGroup = null } }
    if (s.shares[groupId] == null) return
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(k.line).padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        when (st) {
            io.github.pini236.skiapp.live.LiveRules.ShareState.ACTIVE -> {
                // GL12: what is shared, until when and how many share too; then the small map (C) as the way in
                Column {
                    Text(stringResource(R.string.app_loc_box_on), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink)
                    live.myShare(s, groupId)?.let { sh ->
                        val date = io.github.pini236.skiapp.season.shortDate(java.time.Instant.ofEpochMilli(sh.consentUntilMs).atZone(java.time.ZoneOffset.UTC).toLocalDate())
                        Small(pluralStringResource(R.plurals.app_loc_box_sub, on.size, date, on.size.toString()), k)
                    }
                }
                LiveSmallMap(live, s, now, groupId, k) { haptics.tick(.3f); LiveAsk.mode = groupId; onOpen(); Qa.log("redesign live box open") }
                SecondaryButton(stringResource(R.string.app_loc_pause), k, Modifier.fillMaxWidth()) { haptics.tick(.3f); live.pause(groupId, true); Qa.log("redesign live box stop") }
            }
            io.github.pini236.skiapp.live.LiveRules.ShareState.PAUSED -> {
                Text(stringResource(R.string.app_loc_paused), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.5.sp, color = k.ink)
                SecondaryButton(stringResource(R.string.app_loc_resume), k, Modifier.fillMaxWidth()) { haptics.tick(.3f); live.pause(groupId, false) }
            }
            else -> {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    if (on.isNotEmpty()) Row(horizontalArrangement = Arrangement.spacedBy((-8).dp)) { for (m in on.take(4)) Av(m.name, m.userId, 28, ring = k.surf.copy(alpha = 1f)) }
                    Text(pluralStringResource(R.plurals.app_loc_on_mountain, on.size, on.size.toString()), Modifier.weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
                }
                AccButton(stringResource(R.string.app_loc_join), k) { haptics.tick(.3f); LiveAsk.card = groupId; onOpen(); Qa.log("redesign live box join") }
            }
        }
        LiveShareLine(live, s, now, k) { haptics.tick(.3f); LiveAsk.sheet = true; onOpen(); Qa.log("redesign live sheet open") }
    }
    LaunchedEffect(st) { Qa.log("redesign live box ${st?.name?.lowercase() ?: "none"}") }
}

/** With two groups or more: `המיקום שלך משותף עם N מתוך M קבוצות · שינוי`, opening the `שיתוף מיקום` sheet (GL27, GL28). */
@Composable
internal fun LiveShareLine(live: io.github.pini236.skiapp.live.LiveShare, s: io.github.pini236.skiapp.live.LiveState, now: Long, k: SheetInk, onChange: () -> Unit) {
    val all = live.myGroups()
    if (all.size < 2) return
    val n = live.activeGroups(s, now).size
    val change = stringResource(R.string.app_loc_change)
    val line = stringResource(R.string.app_loc_sheet_sub, n.toString(), all.size.toString())
    Row(Modifier.fillMaxWidth().heightIn(min = 44.dp).semantics(mergeDescendants = true) { role = Role.Button; contentDescription = "$line. $change" }.clickable(onClick = onChange),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(line, Modifier.weight(1f, fill = false), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
        Text("·", fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2)
        Text(change, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.acc)
    }
}

/**
 * The small map (C, GL12, GL28): about 104 dp, a fixed crop around the ski area drawn flat (no 3D pass, no second
 * live-model instance), the sharing members as their circles from the same read as the mountain, my blue dot, and the
 * label `לראות את החברים במפה` with a chevron. The whole tile is the button. Nobody inside the crop: the empty tile.
 */
@Composable
private fun LiveSmallMap(live: io.github.pini236.skiapp.live.LiveShare, s: io.github.pini236.skiapp.live.LiveState, now: Long, groupId: String, k: SheetInk, onOpen: () -> Unit) {
    val people = remember(s, now, groupId) { live.people(s, now, groupId) }
    val mine = live.myPos(s)
    val label = stringResource(R.string.app_loc_open_mountain)
    val night = k.night
    val runs = LiveAsk.runs
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxWidth().height(104.dp).clip(RoundedCornerShape(18.dp))
        .semantics(mergeDescendants = true) { role = Role.Button; contentDescription = label }.clickable(onClick = onOpen),
        contentAlignment = androidx.compose.ui.AbsoluteAlignment.TopLeft) {
        val wDp = maxWidth.value; val hDp = maxHeight.value
        // the crop: fitted to the members' own spread and mine (SmallMapFit), in the site's projected metres; nobody: the fixed crop
        fun m(latE4: Int, lonE4: Int) = io.github.pini236.skiapp.data.Geo.x(lonE4 / 1e4) to io.github.pini236.skiapp.data.Geo.y(latE4 / 1e4)
        val crop = remember(people, mine, wDp, hDp) {
            SmallMapFit.fit(people.take(8).map { m(it.pos.latE4, it.pos.lonE4) } + listOfNotNull(mine?.let { m(it.latE4, it.lonE4) }), wDp, hDp)
        }
        val mPerDp = crop.mPerDp; val cx = crop.cx; val cy = crop.cy
        fun at(latE4: Int, lonE4: Int): Pair<Float, Float>? {
            val (x, y) = m(latE4, lonE4).let { (mx, my) -> SmallMapFit.dp(crop, mx, my, wDp, hDp) }
            val e = SmallMapFit.EDGE - .1f; val b = SmallMapFit.LABEL - .1f
            return if (x in e..(wDp - e) && y in e..(hDp - b)) x to y else null
        }
        val sky = if (night) listOf(Color(0xFF1B2A40), Color(0xFF26364F)) else listOf(Color(0xFFE6EEF5), Color(0xFFF7F9FB))
        androidx.compose.foundation.Canvas(Modifier.matchParentSize()) {
            drawRect(androidx.compose.ui.graphics.Brush.verticalGradient(sky))
            // the runs of the crop from the run data, thin, in their colours (no 3D pass, no second live model)
            val pxPerM = size.height / (hDp * mPerDp)
            val ox = size.width / 2f - cx * pxPerM; val oy = size.height / 2f - cy * pxPerM
            // the runs stop above the label row's band (they used to run under the pill)
            clipRect(bottom = size.height - SmallMapFit.LABEL_TOP.dp.toPx()) {
            runs?.pistes?.forEach { p ->
                val col = when (p.color) { "green" -> Color(0xFF2E9E5B); "red" -> Color(0xFFD1342B); "black" -> Color(0xFF1B2330); else -> Color(0xFF2F6FD6) }
                    .copy(alpha = if (night) .75f else .6f)
                for (ln in p.lines) {
                    if (ln.size < 4) continue
                    val path = androidx.compose.ui.graphics.Path()
                    path.moveTo(ox + ln[0] * pxPerM, oy + ln[1] * pxPerM)
                    var i = 2; while (i + 1 < ln.size) { path.lineTo(ox + ln[i] * pxPerM, oy + ln[i + 1] * pxPerM); i += 2 }
                    drawPath(path, col, style = androidx.compose.ui.graphics.drawscope.Stroke(1.4.dp.toPx(), cap = androidx.compose.ui.graphics.StrokeCap.Round))
                }
            }
            }
        }
        // the members' circles: one on top of another is pushed aside round its place (every circle legible); all above the label row
        val placed = ArrayList<Pair<Float, Float>>()
        val mine0 = mine?.let { m -> at(m.latE4, m.lonE4) }
        if (mine0 != null) placed += mine0
        var inside = 0
        for (p in people.take(8)) {
            val xy0 = at(p.pos.latE4, p.pos.lonE4) ?: continue
            var xy = xy0; var k = 0
            while (placed.any { (a, b) -> kotlin.math.hypot(a - xy.first, b - xy.second) < 22f } && k < 12) {
                val ang = k * 1.0472f; val r = 22f + 8f * (k / 6)
                xy = (xy0.first + r * kotlin.math.cos(ang)).coerceIn(SmallMapFit.EDGE, wDp - SmallMapFit.EDGE) to (xy0.second + r * kotlin.math.sin(ang)).coerceIn(SmallMapFit.EDGE, hDp - SmallMapFit.LABEL); k++
            }
            placed += xy; inside++
            Box(Modifier.absoluteOffset(x = (xy.first - 12f).dp, y = (xy.second - 12f).dp).alpha(if (p.age is io.github.pini236.skiapp.live.LiveRules.Age.LastSeen) .5f else 1f)) {
                Av(p.name, p.userId, 24, ring = Color.White)
            }
        }
        mine0?.let { xy ->
            Box(Modifier.absoluteOffset(x = (xy.first - 6f).dp, y = (xy.second - 6f).dp).size(12.dp).clip(CircleShape).background(Color(0xFF2F7DF6)).border(2.dp, Color.White, CircleShape))
        }
        LaunchedEffect(inside, people.size, crop) { Qa.log("redesign live smallmap $inside of ${people.size}${if (mine != null) " me${if (mine0 != null) " in" else " out"}" else ""} runs ${runs?.pistes?.size ?: 0} crop ${(hDp * mPerDp).toInt()} m") }
        Row(Modifier.align(Alignment.BottomStart).padding(8.dp).heightIn(min = 28.dp).clip(RoundedCornerShape(14.dp)).background(k.surf.copy(alpha = .94f))
            .padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(label, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.ink, maxLines = 1)
            Icon(Icons.chevron, null, Modifier.size(14.dp), tint = k.ink)
        }
    }
}

/**
 * The one consent card (round 3, GL21 to GL26; architect 17.12 conditions): every listed group is a row with a round
 * check, all checked when the card opens; the main button names the action and the checked count and is dead at zero;
 * `לא עכשיו` is a full button of equal weight that records nothing on the server. Nothing is sent before the press.
 * At the press: one consent per checked group, a phone mark for each unchecked one; a failure keeps the card with each
 * row's result (GL25). Never inside the join or sign-in flow.
 */
@Composable
internal fun BoxScope.LiveShareCard(gs: List<io.github.pini236.skiapp.server.Groups.Group>, night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    val context = LocalContext.current
    val live = io.github.pini236.skiapp.live.Live.of(context)
    val s by live.state.collectAsState()
    val ask = androidx.activity.compose.rememberLauncherForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestMultiplePermissions()) { _ -> live.setVisible(false); live.refresh() }
    val ids = remember(gs) { gs.map { it.id } }
    var checked by remember(ids) { mutableStateOf(LiveAsk.qaChecked?.let { q -> ids.filter { it in q } }?.toSet() ?: ids.toSet()) }
    var results by remember(ids) { mutableStateOf(LiveAsk.qaResults) }
    var sending by remember(ids) { mutableStateOf(false) }
    val many = gs.size > 1
    val now = System.currentTimeMillis()
    val also = remember(s) { live.alsoCount(s, now) }
    val scale = context.resources.configuration.fontScale
    val he = context.resources.configuration.locales[0].language.let { it == "iw" || it == "he" }
    // the picture only when the card fits without scrolling (GL31 to GL33: ru and ka with four groups, large text drop it)
    val picture = scale < 1.3f && (gs.size <= 2 || (gs.size <= 4 && (he || context.resources.configuration.locales[0].language == "en")))
    val main = android.os.Handler(android.os.Looper.getMainLooper())
    fun permission() {
        val granted = context.checkSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) == android.content.pm.PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) == android.content.pm.PackageManager.PERMISSION_GRANTED
        if (!granted) ask.launch(arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, android.Manifest.permission.ACCESS_COARSE_LOCATION))
    }
    fun send(yes: List<String>, out: List<String>) {
        sending = true
        live.press(yes, out) { res ->
            main.post {
                sending = false
                Qa.log("redesign live card result ${res.values.count { it }} of ${res.size}")
                if (res.values.all { it }) { permission(); onClose() } else results = (results.orEmpty() + res)
            }
        }
    }
    val notNow = { live.notNow(ids); onClose(); Qa.log("redesign live card not now") }
    LaunchedEffect(ids) { Qa.log("redesign live card ${gs.size} checked ${checked.size}${if (also > 0 && !many) " also $also" else ""}") }
    LaunchedEffect(checked) { Qa.log("redesign live card checked ${checked.size}") }
    BackHandler { if (results != null) onClose() else notNow() }
    PSheet(k, onDismiss = { if (results != null) onClose() else notNow() }) {
        Title(stringResource(if (many) R.string.app_loc_card_title_n else R.string.app_loc_card_title), k)
        if (!many && also > 0) Small(pluralStringResource(R.plurals.app_loc_card_also, also, also.toString()), k)
        if (picture) LiveCardPicture(live, gs, k)
        // four plain lines (policy sentences 1 to 5), each with a small sign
        val untils = remember(gs) { gs.map { io.github.pini236.skiapp.live.LiveShare.until(it, now) }.distinct() }
        val lines = listOf(
            Icons.people to stringResource(if (many) R.string.app_loc_card_see_n else R.string.app_loc_card_see),
            Icons.phone to stringResource(R.string.app_loc_card_open),
            Icons.clock to (if (untils.size == 1) stringResource(R.string.app_loc_card_end, io.github.pini236.skiapp.season.shortDate(untils[0]))
                else stringResource(R.string.app_loc_card_end_each)),
            Icons.pin to stringResource(R.string.app_loc_card_stop))
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            for ((i, t) in lines) Row(verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Icon(i, null, Modifier.padding(top = 1.dp).size(18.dp), tint = k.ink2)
                Text(t, Modifier.weight(1f), fontFamily = Gudi, fontSize = 14.sp, color = k.ink)
            }
        }
        if (many) Text(stringResource(R.string.app_loc_card_groups), Modifier.padding(top = 4.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = k.ink2)
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, RoundedCornerShape(18.dp))) {
            gs.forEachIndexed { i, g ->
                val res = results?.get(g.id)
                LiveCardRow(live, g, he, g.id in checked, res, toggle = if (results == null && !sending && many) ({
                    haptics.tick(.2f); checked = if (g.id in checked) checked - g.id else checked + g.id
                }) else null, k = k)
                if (i < gs.size - 1) Box(Modifier.fillMaxWidth().padding(horizontal = 14.dp).height(1.dp).background(k.line))
            }
        }
        val failed = results?.filterValues { !it }?.keys?.toList().orEmpty()
        if (results != null && failed.isNotEmpty()) {
            AccButton(stringResource(R.string.app_retry), k, enabled = !sending) { haptics.tick(.3f); send(failed, emptyList()); Qa.log("redesign live card retry") }
            SecondaryButton(stringResource(R.string.app_loc_done), k, Modifier.fillMaxWidth()) { onClose() }
        } else {
            val n = checked.size
            val label = if (n == 0 || !many && n == 1) stringResource(R.string.app_loc_join) else pluralStringResource(R.plurals.app_loc_join_n, n, n.toString())
            AccButton(label, k, enabled = n > 0 && !sending) {
                haptics.tick(.3f)
                Qa.log("redesign live card yes $n")
                send(ids.filter { it in checked }, ids.filter { it !in checked })
            }
            SecondaryButton(stringResource(R.string.app_loc_not_now), k, Modifier.fillMaxWidth()) { haptics.tick(.3f); notNow() }
        }
    }
}

/** What the others see (GL21): my circle and first name on a piece of drawn mountain; no image, no 3D. */
@Composable
private fun LiveCardPicture(live: io.github.pini236.skiapp.live.LiveShare, gs: List<io.github.pini236.skiapp.server.Groups.Group>, k: SheetInk) {
    // my name and colour from any group I am a member of (the first card took the member row of one group only: the `?`)
    val me = remember(gs) { gs.firstNotNullOfOrNull { live.myMember(it.id) } ?: live.myGroups().firstNotNullOfOrNull { live.myMember(it.id) } }
    val sky = if (k.night) listOf(Color(0xFF1B2A40), Color(0xFF2B3B55)) else listOf(Color(0xFFDCE8F3), Color(0xFFF4F7FA))
    val ridge = if (k.night) Color(0xFF3C4E6B) else Color(0xFFC3D3E2)
    Box(Modifier.fillMaxWidth().height(88.dp).clip(RoundedCornerShape(18.dp)).clearAndSetSemantics { }, contentAlignment = Alignment.Center) {
        androidx.compose.foundation.Canvas(Modifier.matchParentSize()) {
            drawRect(androidx.compose.ui.graphics.Brush.verticalGradient(sky))
            val w = size.width; val h = size.height
            drawPath(androidx.compose.ui.graphics.Path().apply {
                moveTo(0f, h * .7f); lineTo(w * .25f, h * .45f); lineTo(w * .45f, h * .6f); lineTo(w * .65f, h * .3f); lineTo(w, h * .62f); lineTo(w, h); lineTo(0f, h); close()
            }, ridge)
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Av(me?.name, me?.userId, 34, ring = Color.White)
            if (me != null) Text(me.name.substringBefore(' '), Modifier.clip(RoundedCornerShape(8.dp)).background(Color(0xD1FFFFFF)).padding(horizontal = 6.dp, vertical = 1.dp),
                fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = Color(0xFF0E2233))
        }
    }
}

/**
 * One group on the card (GL22, GL23, GL25): the whole row is the 44 dp checkbox (architect condition 4), the round
 * check, the name, up to five member circles and a `+N`, the first names that fit and `ועוד N`; taken out: faint. After
 * a failed press: `משותף` with a green check or `לא נשמר` with a red sign (never red alone).
 */
@Composable
private fun LiveCardRow(live: io.github.pini236.skiapp.live.LiveShare, g: io.github.pini236.skiapp.server.Groups.Group, he: Boolean, on: Boolean, res: Boolean?,
                        toggle: (() -> Unit)?, k: SheetInk) {
    val others = remember(g.id) { live.groupMembers(g.id).filter { it.userId != live.myMember(g.id)?.userId } }
    val firsts = others.map { "⁨${it.name.trim().substringBefore(' ')}⁩" }
    val fit = if (he) 3 else 2
    val names = when {
        others.isEmpty() -> stringResource(R.string.app_loc_card_alone)
        others.size <= fit -> firsts.joinToString(", ")
        else -> stringResource(R.string.app_loc_more_n, firsts.take(fit).joinToString(", "), (others.size - fit).toString())
    }
    val a11y = stringResource(if (on) R.string.app_loc_card_row_a11y else R.string.app_loc_card_row_out_a11y, "⁨${g.name}⁩", names) +
        (when (res) { true -> ". " + stringResource(R.string.app_loc_saved); false -> ". " + stringResource(R.string.app_loc_failed); null -> "" })
    Row(Modifier.fillMaxWidth().heightIn(min = 56.dp)
        .let { m -> if (toggle != null) m.toggleable(on, role = Role.Checkbox) { toggle() } else m }
        .semantics(mergeDescendants = true) { contentDescription = a11y }
        .padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Column(Modifier.weight(1f).alpha(if (on || res != null) 1f else .45f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("⁨${g.name}⁩", Modifier.weight(1f, fill = false), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink,
                    maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                if (res != null) Text(stringResource(if (res) R.string.app_loc_saved else R.string.app_loc_failed), fontFamily = Gudi, fontWeight = FontWeight.Bold,
                    fontSize = 12.5.sp, color = if (res) k.good else k.red, maxLines = 1)
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (others.isNotEmpty()) Row(horizontalArrangement = Arrangement.spacedBy((-6).dp)) {
                    for (m in others.take(5)) Av(m.name, m.userId, 20, ring = k.surf.copy(alpha = 1f))
                    if (others.size > 5) Box(Modifier.size(20.dp).clip(CircleShape).background(k.line), contentAlignment = Alignment.Center) {
                        Text("+${others.size - 5}", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 8.5.sp, color = k.ink)
                    }
                }
                Text(names, Modifier.weight(1f), fontFamily = Gudi, fontSize = 12.5.sp, color = k.ink2, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            }
        }
        when (res) {
            true -> Box(Modifier.size(24.dp).clip(CircleShape).background(k.good), contentAlignment = Alignment.Center) { Icon(Icons.check, null, Modifier.size(15.dp), tint = Color.White) }
            false -> Box(Modifier.size(24.dp).clip(CircleShape).background(k.red), contentAlignment = Alignment.Center) { Text("!", fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Color.White) }
            null -> if (toggle != null) Box(Modifier.size(24.dp).clip(CircleShape).let { m -> if (on) m.background(k.acc) else m.border(2.dp, k.ink2, CircleShape) },
                contentAlignment = Alignment.Center) { if (on) Icon(Icons.check, null, Modifier.size(15.dp), tint = k.onAcc) }
        }
    }
}

/**
 * The `שיתוף מיקום` sheet (GL27): a switch per group. Off: pause there. On for a paused group: resume. On for a group
 * never agreed, left out or ended: that group's own card (never a silent consent). `עצירה בכל הקבוצות` at the bottom.
 */
@Composable
internal fun BoxScope.LiveShareSheet(night: Boolean, haptics: Haptics, onClose: () -> Unit) {
    val k = remember(night) { SheetInk(night) }
    val live = io.github.pini236.skiapp.live.Live.of(LocalContext.current)
    val s by live.state.collectAsState()
    val now = rememberLiveNow()
    val gs = live.myGroups()
    val active = live.activeGroups(s, now)
    LaunchedEffect(Unit) { live.refresh(); Qa.log("redesign live sheet ${gs.size}") }
    BackHandler { onClose() }
    PSheet(k, onDismiss = onClose) {
        Column {
            Title(stringResource(R.string.app_loc_sheet_title), k)
            Small(stringResource(R.string.app_loc_sheet_sub, active.size.toString(), gs.size.toString()), k)
        }
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(k.surf.copy(alpha = 1f)).border(1.dp, k.line, RoundedCornerShape(18.dp)).padding(horizontal = 14.dp)) {
            gs.forEachIndexed { i, g ->
                val st = live.myState(s, g.id, now)
                val sub = when (st) {
                    io.github.pini236.skiapp.live.LiveRules.ShareState.ACTIVE -> live.myShare(s, g.id)?.let { sh ->
                        stringResource(R.string.app_loc_until, io.github.pini236.skiapp.season.shortDate(java.time.Instant.ofEpochMilli(sh.consentUntilMs).atZone(java.time.ZoneOffset.UTC).toLocalDate()))
                    }
                    io.github.pini236.skiapp.live.LiveRules.ShareState.PAUSED -> stringResource(R.string.app_loc_paused)
                    else -> stringResource(R.string.app_loc_not_shared)
                }
                val on = st == io.github.pini236.skiapp.live.LiveRules.ShareState.ACTIVE
                val stD = stringResource(if (on) R.string.app_on else R.string.app_off)
                val members = live.groupMembers(g.id).filter { it.userId != live.myMember(g.id)?.userId }
                val flip = {
                    haptics.tick(.3f)
                    when (st) {
                        io.github.pini236.skiapp.live.LiveRules.ShareState.ACTIVE -> { live.pause(g.id, true); Qa.log("redesign live sheet off") }
                        io.github.pini236.skiapp.live.LiveRules.ShareState.PAUSED -> { live.pause(g.id, false); Qa.log("redesign live sheet resume") }
                        else -> { LiveAsk.card = g.id; onClose(); Qa.log("redesign live sheet card") }
                    }
                }
                Row(Modifier.fillMaxWidth().heightIn(min = 60.dp).semantics(mergeDescendants = true) { role = Role.Switch; stateDescription = stD }
                    .clickable { flip() }.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Box(Modifier.width(44.dp)) {
                        Row(horizontalArrangement = Arrangement.spacedBy((-10).dp)) { for (m in members.take(3)) Av(m.name, m.userId, 22, ring = k.surf.copy(alpha = 1f)) }
                    }
                    Column(Modifier.weight(1f)) {
                        Text("⁨${g.name}⁩", fontFamily = Gudi, fontWeight = FontWeight.Medium, fontSize = 15.5.sp, color = k.ink, maxLines = 1,
                            overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                        if (sub != null) Small(sub, k)
                    }
                    Box(Modifier.clearAndSetSemantics { }) { PSwitch(on, k) { flip() } }
                }
                if (i < gs.size - 1) Box(Modifier.fillMaxWidth().height(1.dp).background(k.line))
            }
        }
        if (active.isNotEmpty()) SecondaryButton(stringResource(R.string.app_loc_pause_all), k, Modifier.fillMaxWidth()) { haptics.tick(.3f); live.pauseAll(true); Qa.log("redesign live sheet pause all") }
    }
}
