package io.github.pini236.skiapp.redesign

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.map.Sky
import io.github.pini236.skiapp.qa.Qa

/** The colours of the recording cards, by the light over Gudauri now. */
private class CardInk(night: Boolean) {
    val ink = if (night) Color(0xFFEAF0F7) else Color(0xFF0E2233)
    val muted = if (night) Color(0xB3EAF0F7) else Color(0xFF5B6B7B)
    val glass = if (night) Color(0xF20F1828) else Color(0xFAFFFFFF)
    val rule = if (night) Color(0x33FFFFFF) else Color(0x1F0E2233)
    val accent = Color(0xFF7C4FE0)
    val link = if (night) Color(0xFFB99CFF) else accent
    val round = accent.copy(alpha = if (night) .28f else .12f)
}

@Composable
private fun rememberCardInk() = remember { CardInk(Sky.at(DayNight.lightTime(System.currentTimeMillis(), DayNight.Mode.AUTO)).dark) }

/**
 * The first recording (boards DD71 to DD76, before that L01): one sheet before the system's location question. What the day
 * does, which permission is enough, all day or one descent, and what is saved with us. Both buttons start the recording
 * ([onGo]: one descent, accepted); only the first one accepts. Closing the sheet starts nothing (Pini, 25.12.2026).
 */
@Composable
internal fun DayStart(single: Boolean, haptics: Haptics, onPrivacy: () -> Unit, onClose: () -> Unit, onGo: (Boolean, Boolean) -> Unit) {
    val k = rememberCardInk()
    var one by remember { mutableStateOf(single) }
    LaunchedEffect(Unit) { Qa.log("redesign rec first") }
    CardSheet(k, onClose, foot = {
        SavedNote(k, onPrivacy)
        // "start" with the recording's dot (board L01)
        MainButton(stringResource(R.string.app_rec_first_go), k, dot = true) { haptics.tick(.5f); Qa.log("redesign rec first go ${if (one) "run" else "day"}"); onGo(one, true) }
        PhoneOnly(k) { haptics.tick(.3f); onGo(one, false) }
    }) {
        Text(stringResource(R.string.app_rec_first_title), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 24.sp, color = k.ink)
        // two lines, each with its sign (board L01): the pocket, the pin
        for ((line, icon) in listOf(R.string.app_rec_first_text to 0, R.string.app_rec_perm_ok to 2))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Box(Modifier.size(34.dp).clip(CircleShape).background(k.round), contentAlignment = Alignment.Center) { StartSign(icon, k.link, Modifier.size(18.dp)) }
                Text(stringResource(line), Modifier.weight(1f), fontFamily = Gudi, fontWeight = if (icon == 0) FontWeight.Normal else FontWeight.Bold, fontSize = 14.sp, color = k.ink)
            }
        // P.16: all day or one descent, two tiles side by side, chosen before the start only (boards RM1-RM4)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            for ((on, key, sub) in listOf(Triple(false, R.string.app_rec_all, R.string.app_start_all_sub), Triple(true, R.string.app_rec_one, R.string.app_start_one_sub)))
                ModeTile(on, stringResource(key), stringResource(sub), one == on, k, Modifier.weight(1f)) { haptics.tick(.2f); one = on }
        }
    }
}

/**
 * The same line for whoever allowed location before it was there. [again] (DD87 to DD89): before a recording, and both
 * buttons start it. Otherwise (DD80 to DD83): once when the updated app opens; it starts nothing, and "not now" only closes
 * it. Closing either one starts nothing. [onDone]: a button that goes on, and whether it accepts.
 */
@Composable
internal fun SavedCard(again: Boolean, haptics: Haptics, onPrivacy: () -> Unit, onClose: () -> Unit, onDone: (Boolean) -> Unit) {
    val k = rememberCardInk()
    LaunchedEffect(Unit) { Qa.log("redesign rec card ${if (again) "again" else "open"}") }
    CardSheet(k, onClose, foot = {
        SavedNote(k, onPrivacy)
        MainButton(stringResource(R.string.app_rec_saved_ok), k, dot = false) { haptics.tick(.5f); onDone(true) }
        if (again) PhoneOnly(k) { haptics.tick(.3f); onDone(false) }
        else Box(Modifier.padding(top = 6.dp).fillMaxWidth().heightIn(min = 44.dp).clip(RoundedCornerShape(22.dp)).clickable(role = Role.Button, onClick = onClose), contentAlignment = Alignment.Center) {
            Text(stringResource(R.string.app_rec_first_later), fontFamily = Gudi, fontSize = 15.sp, color = k.muted, textAlign = TextAlign.Center)
        }
    }) { Text(stringResource(R.string.app_rec_sign), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 24.sp, color = k.ink) }
}

/**
 * The sheet of both cards: [foot] (the line, the link, the buttons) always whole on the screen, [body] scrolling above it when
 * the text is large (DD75, DD82, DD89). Closed by back, a touch outside or a pull down; whatever answers it first is the only answer.
 */
@Composable
private fun CardSheet(k: CardInk, onClose: () -> Unit, foot: @Composable ColumnScope.() -> Unit, body: @Composable ColumnScope.() -> Unit) {
    val close by rememberUpdatedState(onClose)
    val scroll = rememberScrollState()
    var pulled by remember { mutableFloatStateOf(0f) }
    val far = with(LocalDensity.current) { 90.dp.toPx() }
    Dialog(onDismissRequest = { close() }, properties = DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        BackHandler { close() }
        Box(Modifier.fillMaxSize().background(Color(0x66050A16)).clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { close() }) {
            Column(Modifier.align(Alignment.BottomCenter).statusBarsPadding().navigationBarsPadding().padding(10.dp).fillMaxWidth()
                .graphicsLayer { translationY = pulled }
                .draggable(rememberDraggableState { d -> pulled = (pulled + d).coerceAtLeast(0f) }, Orientation.Vertical,
                    onDragStopped = { if (pulled > far) close() else pulled = 0f })
                .shadow(18.dp, RoundedCornerShape(28.dp)).clip(RoundedCornerShape(28.dp)).background(k.glass).border(1.dp, k.rule, RoundedCornerShape(28.dp))
                .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) {}
                .padding(horizontal = 20.dp, vertical = 18.dp)) {
                Box(Modifier.align(Alignment.CenterHorizontally).width(40.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(k.rule))
                Column(Modifier.weight(1f, fill = false).verticalScroll(scroll).padding(vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(12.dp), content = body)
                // the foot's edge, only while something scrolls under it
                if (scroll.maxValue in 1 until Int.MAX_VALUE) Box(Modifier.padding(bottom = 10.dp).fillMaxWidth().height(1.dp).background(k.rule))
                foot()
            }
        }
    }
}

/** What is saved with us (approved by Pini and the architect, never cut), and the way to the policy; the card stays open under the browser. */
@Composable
private fun ColumnScope.SavedNote(k: CardInk, onPrivacy: () -> Unit) {
    Text(stringResource(R.string.app_rec_saved_note), fontFamily = Gudi, fontSize = 14.sp, lineHeight = 20.sp, color = k.ink)
    Box(Modifier.align(Alignment.Start).heightIn(min = 44.dp).clip(RoundedCornerShape(10.dp)).clickable(role = Role.Button) { Qa.log("redesign rec card privacy"); onPrivacy() },
        contentAlignment = Alignment.CenterStart) {
        Text(stringResource(R.string.app_about_privacy), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = k.link, textDecoration = TextDecoration.Underline)
    }
}

@Composable
private fun MainButton(text: String, k: CardInk, dot: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(26.dp)).background(k.accent).clickable(role = Role.Button, onClick = onClick)
        .padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally)) {
        if (dot) Box(Modifier.size(12.dp).clip(CircleShape).background(Color.White).padding(2.dp).clip(CircleShape).background(Color(0xFFE5322D)))
        Text(text, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Color.White, textAlign = TextAlign.Center)
    }
}

/** "Record on this phone only": the recording starts and nothing of it is sent (DD86). */
@Composable
private fun PhoneOnly(k: CardInk, onClick: () -> Unit) {
    val shape = RoundedCornerShape(26.dp)
    Box(Modifier.padding(top = 10.dp).fillMaxWidth().heightIn(min = 52.dp).clip(shape).border(1.5.dp, k.rule, shape).clickable(role = Role.Button, onClick = onClick)
        .padding(horizontal = 12.dp, vertical = 6.dp), contentAlignment = Alignment.Center) {
        Text(stringResource(R.string.app_rec_phone_only), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink, textAlign = TextAlign.Center)
    }
}

/** All day (a clock) or one descent (a line going down to a stop). */
@Composable
private fun ModeTile(one: Boolean, title: String, sub: String, sel: Boolean, k: CardInk, modifier: Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(18.dp)
    Column(modifier.clip(shape).background(if (sel) k.accent.copy(alpha = .08f) else Color.Transparent)
        .border(1.5.dp, if (sel) k.accent else k.rule, shape)
        .semantics { selected = sel }.clickable(role = Role.RadioButton, onClick = onClick).padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp)) {
        androidx.compose.foundation.Canvas(Modifier.size(22.dp)) {
            val w = size.width; val st = androidx.compose.ui.graphics.drawscope.Stroke(w * .09f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
            fun line(x0: Float, y0: Float, x1: Float, y1: Float) = drawLine(k.accent, androidx.compose.ui.geometry.Offset(w * x0, w * y0),
                androidx.compose.ui.geometry.Offset(w * x1, w * y1), st.width, cap = androidx.compose.ui.graphics.StrokeCap.Round)
            if (!one) { drawCircle(k.accent, w * .45f, style = st); line(.5f, .25f, .5f, .5f); line(.5f, .5f, .68f, .6f) }
            else { line(.2f, .15f, .8f, .7f); line(.2f, .92f, .9f, .92f) }
        }
        Text(title, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = k.ink)
        Text(sub, fontFamily = Gudi, fontSize = 12.5.sp, color = k.muted)
    }
}

/** The first-time sheet's three signs (board L01), drawn: 0 the pocket, 1 the lock, 2 the pin. */
@Composable
private fun StartSign(kind: Int, c: Color, modifier: Modifier) {
    androidx.compose.foundation.Canvas(modifier) {
        val w = size.width; val h = size.height; val st = androidx.compose.ui.graphics.drawscope.Stroke(w * .11f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
        when (kind) {
            0 -> { // a pocket: its outline and its seam, the phone peeking out
                drawRoundRect(c, androidx.compose.ui.geometry.Offset(w * .32f, 0f), androidx.compose.ui.geometry.Size(w * .36f, h * .5f),
                    androidx.compose.ui.geometry.CornerRadius(w * .06f), style = st)
                val p = androidx.compose.ui.graphics.Path().apply {
                    moveTo(w * .1f, h * .32f); lineTo(w * .9f, h * .32f); lineTo(w * .9f, h * .72f)
                    quadraticTo(w * .5f, h * 1.02f, w * .1f, h * .72f); close()
                }
                drawPath(p, c, style = st)
            }
            1 -> { // a lock
                drawRoundRect(c, androidx.compose.ui.geometry.Offset(w * .16f, h * .44f), androidx.compose.ui.geometry.Size(w * .68f, h * .52f),
                    androidx.compose.ui.geometry.CornerRadius(w * .08f), style = st)
                drawArc(c, 180f, 180f, false, androidx.compose.ui.geometry.Offset(w * .3f, h * .06f), androidx.compose.ui.geometry.Size(w * .4f, h * .66f), style = st)
            }
            else -> { // a pin
                val p = androidx.compose.ui.graphics.Path().apply {
                    moveTo(w * .5f, h * .98f)
                    cubicTo(w * .14f, h * .6f, w * .1f, h * .42f, w * .1f, h * .4f)
                    cubicTo(w * .1f, h * .1f, w * .3f, h * .02f, w * .5f, h * .02f)
                    cubicTo(w * .7f, h * .02f, w * .9f, h * .1f, w * .9f, h * .4f)
                    cubicTo(w * .9f, h * .42f, w * .86f, h * .6f, w * .5f, h * .98f); close()
                }
                drawPath(p, c, style = st)
                drawCircle(c, w * .12f, androidx.compose.ui.geometry.Offset(w * .5f, h * .4f))
            }
        }
    }
}
