package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.LayoutDirection
import io.github.pini236.skiapp.i18n.Lang
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.systemBars
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.style.TextOverflow
import io.github.pini236.skiapp.games.yaniv.YanivSaved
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

/** The names the game will use: typed first, else the set's (a real-cards table: none), else "player N". Seat 0 is me. */
@Composable
internal fun resolvedNames(typed: List<String>, set: String, n: Int, real: Boolean = false): List<String> {
    val names = if (real) emptyList() else setNames(set)
    val me = stringResource(R.string.yaniv_u_me)
    val ctx = LocalContext.current
    return List(n) { i -> if (i == 0) typed.getOrNull(0)?.trim()?.take(YSetup.NAME_MAX)?.ifEmpty { null } ?: me else Names.resolve(typed.getOrNull(i), names, i) { k -> ctx.getString(R.string.yaniv_player_n, k) } }
}

@Composable
private fun OptionRow(label: String, options: List<String>, selected: Int, family: FontFamily, onSelect: (Int) -> Unit) {
    Column(Modifier.padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Lb(label, family)
        Seg(options, selected, family) { onSelect(it) }
    }
}

/** The name sets in the picker's order (board N1); in Georgian the everyday set is already Georgian, so the Georgian set is not repeated. */
internal fun setOrder(lang: String): List<String> = listOf("local", "georgian", "lifts", "ski", "bible", "bots").filter { !(lang == "ka" && it == "georgian") }

/**
 * Before the deal: the cloth, the title stamp, the mode (against the phone, or real cards), how many play, the name set and one
 * editable name per seat (names stay on this phone and are never sent), the table's rules in one line that opens a sheet, and the deal.
 */
@Composable
fun YanivSetup(store: YanivStore, fonts: YFonts, savedBots: YanivSaved?, savedReal: YanivSaved?, enter: () -> Float, onDeal: (YSetup) -> Unit, onResume: (String) -> Unit, onNew: (String) -> Unit, onBack: () -> Unit) {
    val fam = fonts.body
    var mode by remember { mutableStateOf(store.mode) }
    var seats by remember { mutableStateOf(store.seats.coerceIn(2, 6)) }
    var set by remember { mutableStateOf(store.nameSet.ifEmpty { "local" }.takeIf { it in YanivRes.SETS } ?: "local") }
    val typed = remember { mutableStateListOf<String>().also { it.addAll(store.names); while (it.size < 6) it.add("") } }
    var opts by remember { mutableStateOf(store.opts) }
    var rules by remember { mutableStateOf(false) }
    var picker by remember { mutableStateOf(false) }
    var editing by remember { mutableIntStateOf(-1) }
    val lang = Lang.current(LocalContext.current.resources).tag
    val editA11y = stringResource(R.string.yaniv_edit_a11y)
    val saved = if (mode == YSetup.MODE_BOTS) savedBots else savedReal
    val names = resolvedNames(typed, set, seats, real = mode != YSetup.MODE_BOTS)
    val back = stringResource(R.string.app_g_back)

    BoxWithConstraints(Modifier.fillMaxSize().background(Y.clothDeep)) {
        Cloth()
        // at least the screen's height, so the two buttons of a kept game sit at the thumb (board E3); taller content scrolls
        val bars = WindowInsets.systemBars.asPaddingValues()
        val room = maxHeight - bars.calculateTopPadding() - bars.calculateBottomPadding()
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().graphicsLayer { val e = enter(); alpha = e; translationY = (1f - e) * 14.dp.toPx() }
            .verticalScroll(rememberScrollState()).heightIn(min = room).padding(horizontal = 18.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            // the corner controls (board E1): back at the start side, the table's rules at the end side
            Row(Modifier.fillMaxWidth().padding(top = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                Ctl(GIcon.BACK, back) { onBack() }
                Spacer(Modifier.weight(1f))
                if (saved == null) Ctl(GIcon.RULES, stringResource(R.string.yaniv_u_rules)) { rules = true }
            }
            Box(Modifier.fillMaxWidth().padding(top = 2.dp, bottom = 10.dp), contentAlignment = Alignment.Center) { StampTitle(stringResource(R.string.yaniv_name), fonts) }
            Seg(listOf(stringResource(R.string.yaniv_mode_phone), stringResource(R.string.yaniv_mode_real)), if (mode == YSetup.MODE_BOTS) 0 else 1, fam) { mode = if (it == 0) YSetup.MODE_BOTS else YSetup.MODE_REAL; editing = -1 }
            if (saved != null) {
                // a game of this mode is kept (board E3): what it stands at, then `משחק חדש` and `ממשיכים`, the primary one at the thumb
                SavedGame(saved, fonts)
                Spacer(Modifier.weight(1f))
                FrontButton(stringResource(R.string.yaniv_u_newgame), false, fam) { onNew(mode) }
                FrontButton(stringResource(R.string.app_games_continue), true, fam) { store.mode = mode; onResume(mode) }
            } else {
            // how many play (me included), five options in one band
            Column(Modifier.padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Lb(stringResource(R.string.yaniv_u_howmany), fam)
                Seg((2..6).map { "$it" }, seats - 2, fam, fontSize = 17.sp) { seats = it + 2; editing = -1 }
            }
            // who plays: one row per seat, the shape and the name in full cream and a pencil; a tap makes it a field (board N1)
            Column(Modifier.padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Lb(stringResource(if (mode == YSetup.MODE_BOTS) R.string.yaniv_u_whoplays else R.string.yaniv_u_whosits), fam)
                for (i in 0 until seats) {
                    val fallback = typed[i].isBlank() && i > 0 && mode != YSetup.MODE_BOTS        // "player 2" at a real-cards table
                    if (editing == i) NameField(i, typed[i], names[i], fam) { v -> if (v == null) editing = -1 else typed[i] = v }
                    else RowRR(Modifier.semantics { role = Role.Button; contentDescription = "${names[i]}, $editA11y" }.clickable { editing = i }) {
                        SeatShape(i, 15.dp)
                        Text(names[i], Modifier.weight(1f), fontFamily = fam, fontWeight = if (fallback) FontWeight.Medium else FontWeight.Bold, fontSize = 16.sp,
                            color = if (fallback) Y.cream.copy(alpha = .7f) else Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        GameIcon(GIcon.PENCIL, 18.dp, Y.cream.copy(alpha = .72f))
                    }
                }
            }
            // the name set: one row with the chosen set; it opens the picker (a real-cards table has no set)
            if (mode == YSetup.MODE_BOTS) {
                val setTitle = stringResource((YanivRes.SETS[set] ?: YanivRes.SETS.getValue("local")).first)
                val namesLabel = stringResource(R.string.yaniv_names)
                RowRR(Modifier.padding(top = 4.dp).semantics { role = Role.Button; contentDescription = "$namesLabel, $setTitle" }.clickable { picker = true; editing = -1 }, minH = 56.dp, dashed = true) {
                    Text(namesLabel, fontFamily = fam, fontSize = 13.sp, color = Y.cream.copy(alpha = .8f))
                    Text(setTitle, Modifier.weight(1f), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Y.cream, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    GameIcon(GIcon.FWD, 18.dp, Y.cream.copy(alpha = .8f))
                }
            }
            Spacer(Modifier.weight(1f).heightIn(min = 12.dp))
            BtnC(stringResource(if (mode == YSetup.MODE_BOTS) R.string.yaniv_u_deal else R.string.yaniv_u_startcount), fam, Modifier.padding(bottom = 18.dp)) {
                store.mode = mode; store.seats = seats; store.nameSet = set; store.names = typed.toList(); store.opts = opts
                onDeal(YSetup(mode, seats, set, typed.take(seats).toList(), opts))
            }
            }
        }
        // the picker of name sets (board N1): a sheet on the cloth, the chosen row in cream; changing the set changes only names not typed
        if (picker) Sheet(fam, stringResource(R.string.yaniv_names), { picker = false }) {
            for (id in setOrder(lang)) {
                val res = YanivRes.SETS[id] ?: continue
                val on = id == set
                val shape = RoundedCornerShape(14.dp)
                val title = stringResource(res.first)
                val sample = stringResource(res.second).split('|').joinToString(" · ")
                Column(Modifier.fillMaxWidth().clip(shape).background(if (on) Y.cream else GK.veilRow).border(1.dp, if (on) Y.cream else GK.hairRow, shape)
                    .semantics(mergeDescendants = true) { role = Role.RadioButton; selected = on }.clickable { set = id; picker = false }.padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text(title, fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = if (on) Y.ink else Y.cream)
                    Text(sample, fontFamily = fam, fontSize = 13.5.sp, color = (if (on) Y.ink else Y.cream).copy(alpha = .78f), maxLines = 1, overflow = TextOverflow.Ellipsis,
                        style = TextStyle(textDirection = TextDirection.Content))
                }
            }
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

/**
 * A name being typed (board N1, `.fld`): a cream field with an amber ring, the seat's shape, the name in ink, a count of the 14
 * characters; empty shows the name it falls back to. Done on the keyboard, or a tap elsewhere, ends it ([onChange] null).
 */
@Composable
private fun NameField(seat: Int, value: String, fallback: String, family: FontFamily, onChange: (String?) -> Unit) {
    val focus = remember { FocusRequester() }
    var had by remember { mutableStateOf(false) }
    val a11y = stringResource(R.string.yaniv_edit_a11y)
    val shape = RoundedCornerShape(14.dp)
    Row(Modifier.fillMaxWidth().heightIn(min = 52.dp).drawBehind { drawRoundRect(Y.amber.copy(alpha = .9f), Offset(-3.dp.toPx(), -3.dp.toPx()), Size(size.width + 6.dp.toPx(), size.height + 6.dp.toPx()), CornerRadius(17.dp.toPx())) }
        .clip(shape).background(Y.cream).padding(horizontal = 14.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        SeatShape(seat, 15.dp)
        BasicTextField(value, { v -> onChange(v.replace("\n", "").take(YSetup.NAME_MAX)) },
            Modifier.weight(1f).focusRequester(focus).onFocusChanged { if (it.isFocused) had = true else if (had) onChange(null) }.semantics { contentDescription = a11y },
            singleLine = true, keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done), keyboardActions = KeyboardActions(onDone = { onChange(null) }),
            textStyle = TextStyle(fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = Y.ink, textDirection = TextDirection.Content), cursorBrush = SolidColor(Y.ink),
            decorationBox = { inner -> Box { if (value.isEmpty()) Text(fallback, fontFamily = family, fontWeight = FontWeight.Medium, fontSize = 17.sp, color = Y.ink.copy(alpha = .5f), maxLines = 1); inner() } })
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
            Text("${value.length}/${YSetup.NAME_MAX}", fontFamily = family, fontWeight = FontWeight.Bold, fontSize = 12.5.sp, color = Y.ink.copy(alpha = .62f))
        }
    }
    LaunchedEffect(Unit) { focus.requestFocus() }
}

/** The ink stamp of a kept game: the words in a double ink frame, tilted, on the paper card. */
@Composable
private fun InkStamp(text: String, fonts: YFonts) {
    Text(text, Modifier.rotate(-3f).drawBehind {
        drawRoundRect(Y.ink, Offset(1.25.dp.toPx(), 1.25.dp.toPx()), Size(size.width - 2.5.dp.toPx(), size.height - 2.5.dp.toPx()), CornerRadius(7.dp.toPx()), style = Stroke(2.5.dp.toPx()))
        val i = 5.1.dp.toPx()
        drawRoundRect(Y.ink, Offset(i, i), Size(size.width - 2 * i, size.height - 2 * i), CornerRadius(3.5.dp.toPx()), style = Stroke(1.2.dp.toPx()))
    }.padding(start = 14.dp, end = 14.dp, top = 6.dp, bottom = 5.dp), fontFamily = fonts.shout, fontSize = 22.sp, color = Y.ink, maxLines = 1)
}

/**
 * What a kept game stands at (board E3): the stamp and the round, each seat with its total (a seat that is out is dimmed), and how it is
 * played. A paper card with an inner ink line and a paper edge below. One item for the screen reader.
 */
@Composable
private fun SavedGame(sv: YanivSaved, fonts: YFonts) {
    val fam = fonts.body
    val names = resolvedNames(sv.setup.names, sv.setup.nameSet, sv.setup.seats, real = sv.setup.mode != YSetup.MODE_BOTS)
    val stamp = stringResource(R.string.app_games_midgame)
    val round = stringResource(R.string.yaniv_round_n, sv.round.toString())
    val how = stringResource(if (sv.setup.mode == YSetup.MODE_BOTS) R.string.yaniv_mode_phone else R.string.yaniv_mode_real) + " · " + stringResource(R.string.yaniv_u_upto) + " " + sv.setup.opts.limit
    val read = "$stamp. $round. " + names.indices.joinToString(". ") { "${names[it]} ${sv.totals[it]}" } + ". $how"
    Column(Modifier.fillMaxWidth().padding(bottom = 5.dp).drawBehind {
        val r = CornerRadius(14.dp.toPx())
        drawRoundRect(Y.paper2, Offset(0f, 5.dp.toPx()), size, r)
        drawRoundRect(Y.paper, Offset.Zero, size, r)
        val i = 7.5.dp.toPx()
        drawRoundRect(Y.ink.copy(alpha = .2f), Offset(i, i), Size(size.width - 2 * i, size.height - 2 * i), CornerRadius(7.dp.toPx()), style = Stroke(1.dp.toPx()))
    }.padding(start = 24.dp, end = 24.dp, top = 24.dp, bottom = 22.dp).clearAndSetSemantics { contentDescription = read }) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            InkStamp(stamp, fonts)
            Spacer(Modifier.weight(1f))
            Text(round, fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Y.ink, maxLines = 1)
        }
        Column(Modifier.padding(top = 18.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            for (i in names.indices) {
                val ink = if (sv.outs[i]) Y.ink.copy(alpha = .42f) else Y.ink
                Row(Modifier.fillMaxWidth().heightIn(min = 52.dp).drawBehind { drawLine(Y.ink.copy(alpha = .16f), Offset(0f, 0f), Offset(size.width, 0f), 1.dp.toPx()) }, verticalAlignment = Alignment.CenterVertically) {
                    SeatShape(i, 20.dp)
                    Text(names[i], Modifier.padding(horizontal = 12.dp).weight(1f), fontFamily = fam, fontWeight = FontWeight.Bold, fontSize = 18.sp, color = ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("${sv.totals[i]}", fontFamily = fam, fontWeight = FontWeight.ExtraBold, fontSize = 27.sp, color = ink, maxLines = 1, style = TextStyle(fontFeatureSettings = "tnum"))
                }
            }
        }
        Text(how, Modifier.padding(top = 10.dp), fontFamily = fam, fontWeight = FontWeight.Medium, fontSize = 13.5.sp, color = Y.ink.copy(alpha = .72f))
    }
}

/** A button of the front screen (board E3): 58 high, cream with a paper edge below when it is the primary one, an outline otherwise. */
@Composable
private fun FrontButton(label: String, primary: Boolean, family: FontFamily, onClick: () -> Unit) {
    val shape = RoundedCornerShape(16.dp)
    Box(Modifier.fillMaxWidth().padding(bottom = 3.dp).heightIn(min = 58.dp)
        .then(if (primary) Modifier.drawBehind { drawRoundRect(Color(0xFFBFB28C), Offset(0f, 3.dp.toPx()), size, CornerRadius(16.dp.toPx())) }.clip(shape).background(Y.cream)
              else Modifier.clip(shape).border(1.dp, Y.cream.copy(alpha = .34f), shape))
        .semantics { role = Role.Button }.clickable { onClick() }.padding(horizontal = 16.dp, vertical = 12.dp), contentAlignment = Alignment.Center) {
        Text(label, fontFamily = family, fontWeight = if (primary) FontWeight.ExtraBold else FontWeight.Bold, fontSize = 19.sp, color = if (primary) Y.ink else Y.cream, maxLines = 1)
    }
}
