package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.games.yaniv.Names
import io.github.pini236.skiapp.games.yaniv.YOpts
import io.github.pini236.skiapp.games.yaniv.YSetup

/** The set's five names, in the app's language. */
@Composable
internal fun setNames(set: String): List<String> {
    val res = YanivRes.SETS[set] ?: YanivRes.SETS.getValue("local")
    return stringResource(res.second).split('|')
}

/** The names the game will use: typed first, else the set's, else "player N". Seat 0 is me. */
@Composable
internal fun resolvedNames(typed: List<String>, set: String, n: Int): List<String> {
    val names = setNames(set)
    val me = stringResource(R.string.yaniv_u_me)
    val ctx = LocalContext.current
    return List(n) { i -> if (i == 0) typed.getOrNull(0)?.trim()?.take(YSetup.NAME_MAX)?.ifEmpty { null } ?: me else Names.resolve(typed.getOrNull(i), names, i) { k -> ctx.getString(R.string.yaniv_player_n, k) } }
}

@Composable
private fun Segment(options: List<String>, selected: Int, family: FontFamily, onSelect: (Int) -> Unit) {
    Row(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(24.dp)).border(1.dp, Y.cream.copy(alpha = .45f), RoundedCornerShape(24.dp))) {
        options.forEachIndexed { i, label ->
            Box(Modifier.weight(1f).fillMaxSize().background(if (i == selected) Y.cream else Color.Transparent)
                .semantics { role = Role.RadioButton; contentDescription = label; stateDescription = if (i == selected) "selected" else "" }.clickable { onSelect(i) }, contentAlignment = Alignment.Center) {
                Text(label, fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp, color = if (i == selected) Y.ink else Y.cream, maxLines = 1)
            }
        }
    }
}

@Composable
private fun OptionRow(label: String, options: List<String>, selected: Int, family: FontFamily, onSelect: (Int) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(label, fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f))
        Segment(options, selected, family, onSelect)
    }
}

/**
 * Before the deal: the cloth, the title stamp, the mode (against the phone, or real cards), how many play, the name set and one
 * editable name per seat (names stay on this phone and are never sent), the table's rules in one line that opens a sheet, and the deal.
 */
@Composable
fun YanivSetup(store: YanivStore, fonts: YFonts, hasSavedBots: Boolean, hasSavedReal: Boolean, onDeal: (YSetup) -> Unit, onResume: (String) -> Unit, onBack: () -> Unit) {
    val fam = fonts.body
    var mode by remember { mutableStateOf(store.mode) }
    var seats by remember { mutableStateOf(store.seats.coerceIn(2, 6)) }
    var set by remember { mutableStateOf(store.nameSet.ifEmpty { "local" }.takeIf { it in YanivRes.SETS } ?: "local") }
    val typed = remember { mutableStateListOf<String>().also { it.addAll(store.names); while (it.size < 6) it.add("") } }
    var opts by remember { mutableStateOf(store.opts) }
    var rules by remember { mutableStateOf(false) }
    val saved = if (mode == YSetup.MODE_BOTS) hasSavedBots else hasSavedReal
    val names = resolvedNames(typed, set, seats)
    val back = stringResource(R.string.app_g_back)

    Box(Modifier.fillMaxSize().background(Y.clothDeep)) {
        Cloth()
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 18.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Pill(back, fam) { onBack() }
            }
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.yaniv_name), Modifier.rotate(-4f).clip(RoundedCornerShape(14.dp)).background(Y.cream).padding(horizontal = 36.dp, vertical = 10.dp), fontFamily = fonts.shout, fontSize = 56.sp, color = Y.redDeep)
            }
            Segment(listOf(stringResource(R.string.yaniv_mode_phone), stringResource(R.string.yaniv_mode_real)), if (mode == YSetup.MODE_BOTS) 0 else 1, fam) { mode = if (it == 0) YSetup.MODE_BOTS else YSetup.MODE_REAL }
            if (saved) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(stringResource(R.string.yaniv_u_cont), Modifier.weight(1f).clip(RoundedCornerShape(24.dp)).background(Y.cream).semantics { role = Role.Button }.clickable { onResume(mode) }.padding(vertical = 13.dp), fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 16.sp, color = Y.ink, textAlign = TextAlign.Center)
                }
            }
            // how many play (me included)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(stringResource(R.string.yaniv_u_players), Modifier.weight(1f), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream)
                Stepper("−", fam, seats > 2) { seats-- }
                Text("$seats", Modifier.width(40.dp), fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 22.sp, color = Y.cream, textAlign = TextAlign.Center)
                Stepper("+", fam, seats < 6) { seats++ }
            }
            // the name set
            Text(stringResource(R.string.yaniv_names), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f))
            Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for ((id, res) in YanivRes.SETS) {
                    val on = id == set
                    Text(stringResource(res.first), Modifier.height(44.dp).clip(RoundedCornerShape(22.dp)).background(if (on) Y.cream else Color.Transparent).border(1.dp, Y.cream.copy(alpha = .45f), RoundedCornerShape(22.dp))
                        .semantics { role = Role.RadioButton; stateDescription = if (on) "selected" else "" }.clickable { set = id }.padding(horizontal = 16.dp, vertical = 12.dp),
                        fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = if (on) Y.ink else Y.cream, maxLines = 1)
                }
            }
            // one editable name per seat: one line, at most 14 characters; an empty name brings back the set's
            val fieldA11y = stringResource(R.string.yaniv_edit_a11y)
            for (i in 0 until seats) {
                Row(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(12.dp)).background(Y.cream.copy(alpha = .08f)).padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    SeatShape(i, 18.dp)
                    BasicTextField(typed[i], { v -> typed[i] = v.replace("\n", "").take(YSetup.NAME_MAX) }, Modifier.weight(1f).padding(horizontal = 12.dp).semantics { contentDescription = fieldA11y },
                        singleLine = true, textStyle = TextStyle(fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = Y.cream), cursorBrush = SolidColor(Y.cream),
                        decorationBox = { inner -> if (typed[i].isEmpty()) Text(names[i], fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = Y.cream.copy(alpha = .55f), maxLines = 1); inner() })
                }
            }
            // the table's rules, in one line
            Text("${opts.handSize} · ${stringResource(R.string.yaniv_u_yanivat)}${opts.yanivAt} · ${stringResource(R.string.yaniv_u_penalty)} ${opts.penalty} · ${stringResource(R.string.yaniv_u_upto)} ${opts.limit}",
                Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).border(1.dp, Y.cream.copy(alpha = .3f), RoundedCornerShape(12.dp)).semantics { role = Role.Button }.clickable { rules = true }.padding(14.dp),
                fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Y.cream, textAlign = TextAlign.Center)
            Text(stringResource(R.string.yaniv_u_deal), Modifier.fillMaxWidth().clip(RoundedCornerShape(28.dp)).background(Y.red).semantics { role = Role.Button }.clickable {
                store.mode = mode; store.seats = seats; store.nameSet = set; store.names = typed.toList(); store.opts = opts
                onDeal(YSetup(mode, seats, set, typed.take(seats).toList(), opts))
            }.padding(vertical = 16.dp), fontFamily = fonts.shout, fontSize = 26.sp, color = Y.cream, textAlign = TextAlign.Center)
        }
        if (rules) Sheet(fam, stringResource(R.string.yaniv_u_rules), { rules = false }) {
            val exact = stringResource(R.string.yaniv_u_exact); val fifties = stringResource(R.string.yaniv_u_fifties); val off = stringResource(R.string.yaniv_u_off)
            val yes = "✓"; val no = "–"
            OptionRow(stringResource(R.string.yaniv_u_cards), listOf("5", "7"), if (opts.handSize == 5) 0 else 1, fam) { opts = opts.copy(handSize = if (it == 0) 5 else 7) }
            OptionRow(stringResource(R.string.yaniv_u_yanivat), listOf("7", "5"), if (opts.yanivAt == 7) 0 else 1, fam) { opts = opts.copy(yanivAt = if (it == 0) 7 else 5) }
            OptionRow(stringResource(R.string.yaniv_u_penalty), listOf("30", "25"), if (opts.penalty == 30) 0 else 1, fam) { opts = opts.copy(penalty = if (it == 0) 30 else 25) }
            OptionRow(stringResource(R.string.yaniv_u_upto), listOf("200", "100"), if (opts.limit == 200) 0 else 1, fam) { opts = opts.copy(limit = if (it == 0) 200 else 100) }
            OptionRow(stringResource(R.string.yaniv_u_landings), listOf(exact, fifties, off), listOf("exact", "fifties", "off").indexOf(opts.landings).coerceAtLeast(0), fam) { opts = opts.copy(landings = listOf("exact", "fifties", "off")[it]) }
            OptionRow(stringResource(R.string.yaniv_u_slapdown), listOf(yes, no), if (opts.slapdown) 0 else 1, fam) { opts = opts.copy(slapdown = it == 0) }
            OptionRow(stringResource(R.string.yaniv_u_lowest), listOf(yes, no), if (opts.lowestZero) 0 else 1, fam) { opts = opts.copy(lowestZero = it == 0) }
            OptionRow(stringResource(R.string.yaniv_u_jokersets), listOf(no, yes), if (opts.jokerInSets) 1 else 0, fam) { opts = opts.copy(jokerInSets = it == 1) }
        }
    }
}

@Composable
private fun Stepper(label: String, family: FontFamily, enabled: Boolean, onClick: () -> Unit) {
    Text(label, Modifier.size(48.dp).clip(RoundedCornerShape(24.dp)).border(1.dp, Y.cream.copy(alpha = if (enabled) .6f else .2f), RoundedCornerShape(24.dp)).semantics { role = Role.Button }
        .clickable(enabled = enabled) { onClick() }.padding(top = 8.dp), fontFamily = family, fontWeight = FontWeight.ExtraBold, fontSize = 24.sp, color = Y.cream.copy(alpha = if (enabled) 1f else .35f), textAlign = TextAlign.Center)
}
