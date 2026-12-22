package io.github.pini236.skiapp.redesign

import androidx.compose.foundation.layout.heightIn
import androidx.compose.ui.semantics.heading
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import io.github.pini236.skiapp.games.ClothRiseHandoff
import kotlinx.coroutines.launch
import android.graphics.BitmapFactory
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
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
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.rotate
import io.github.pini236.skiapp.i18n.Lang
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.game.Bests
import io.github.pini236.skiapp.game.GamesMemory
import io.github.pini236.skiapp.game.explain.ExplainStore
import io.github.pini236.skiapp.games.yaniv.ui.YanivStore
import io.github.pini236.skiapp.game.LESSONS
import io.github.pini236.skiapp.game.RUNGS
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.map.Sky
import io.github.pini236.skiapp.ui.Icons

/**
 * UX pass, part 6 (boards GA1, GA2): "משחקים" replaces "ערב בבקתה". The first card is the game last played (or the merge
 * game, to start), then the other four in a grid with my best. Only the entry and the list are new; the games and their
 * end screens do not change. The decisions are plain functions in [GamesRules] so a unit test can hold them.
 */
internal object GamesRules {
    val ALL = listOf("merge", "descent", "school", "snowball", "fresh")
    /** With no history: the merge game first, then the order of the board. */
    val FIRST = "merge"
    val DEFAULT_REST = listOf("descent", "school", "snowball", "fresh")

    /** The first game, and the other four: by last played ([last] is the key played last, null with no history). */
    fun order(last: String?): Pair<String, List<String>> {
        val first = last?.takeIf { it in ALL } ?: FIRST
        val rest = if (last == null || last !in ALL) DEFAULT_REST else ALL.filter { it != first }.sortedBy { DEFAULT_REST.indexOf(it).let { i -> if (i < 0) 99 else i } }
        return first to rest
    }
    /** Two columns up to font scale 1.3, then one. */
    fun columns(fontScale: Float): Int = if (fontScale <= 1.3f) 2 else 1
    const val LAST_PREF = "last_played"
}

private fun played(ctx: android.content.Context, game: String): Boolean = when (game) {
    "school" -> (1..LESSONS.size).any { Bests.lesson(ctx, it) > 0 }
    "snowball", "descent" -> Bests.get(ctx, game) > 0 || (1..RUNGS.size).any { Bests.level(ctx, game, it) > 0 }
    else -> Bests.get(ctx, game) > 0
}

private fun nameOf(game: String): Int = when (game) {
    "merge" -> R.string.games_merge_name; "descent" -> R.string.games_descent_name; "school" -> R.string.games_school_name
    "snowball" -> R.string.games_snowball_name; "yaniv" -> R.string.yaniv_name; "alias" -> R.string.game_explain_name; else -> R.string.games_fresh_name
}
private fun tagOf(game: String): Int = when (game) {
    "merge" -> R.string.games_merge_tag; "descent" -> R.string.games_descent_tag; "school" -> R.string.games_school_tag
    "snowball" -> R.string.games_snowball_tag; else -> R.string.games_fresh_tag
}

/** A game of the two new ones in the middle: Yaniv's file in the app's private folder, or the explaining game's saved game. */
private fun midGame(ctx: android.content.Context, game: String): Boolean = when (game) {
    "yaniv" -> java.io.File(ctx.filesDir, "yaniv").let { d -> java.io.File(d, "bots.json").exists() || java.io.File(d, "real.json").exists() }
    "alias" -> ctx.getSharedPreferences("explain", android.content.Context.MODE_PRIVATE).contains("game")
    else -> false
}

private class Status(val text: String, val live: Boolean)

/** My best, one line, from the strings the old list used; never played says so. */
@Composable
private fun statusOf(game: String, version: Int, openedNew: Set<String>): Status {
    val ctx = LocalContext.current
    if (version < 0) return Status("", false)
    if (game == "yaniv" || game == "alias") {
        // round 2: the one status rule (GamesStatus, tools/fixtures/games-status.json) over the records kept on this phone
        val rec = if (game == "yaniv") YanivStore(ctx).record.let { GamesStatus.Record(it.played, it.phonePlayed, it.phoneWins) }
            else ExplainStore(ctx).record.let { GamesStatus.Record(played = it.played, lastRoundWords = it.lastRoundWords) }
        val l = GamesStatus.line(game, midGame(ctx, game), rec, false)
        return Status(when (l.key) {
            GamesStatus.MIDGAME -> stringResource(R.string.app_games_midgame)
            GamesStatus.YANIV_WON -> stringResource(R.string.app_games_yaniv_won, l.args[0].toString(), l.args[1].toString())
            GamesStatus.YANIV_PLAYED -> stringResource(R.string.app_games_yaniv_played, l.args[0].toString())
            GamesStatus.ALIAS_WORDS -> stringResource(R.string.app_games_alias_words, l.args[0].toString())
            else -> stringResource(R.string.app_games_fresh_meta)
        }, l.live)
    }
    if (!played(ctx, game)) return Status(stringResource(R.string.app_games_fresh_meta), false)
    return Status(when (game) {
        "school" -> {
            val n = (1..LESSONS.size).count { Bests.lesson(ctx, it) > 0 }.coerceAtLeast(1)
            stringResource(R.string.app_cabin_lesson, n.toString(), LESSONS.size.toString())
        }
        "snowball" -> {
            val n = (1..RUNGS.size).count { Bests.level(ctx, game, it) > 0 }.coerceAtLeast(1)
            stringResource(R.string.app_cabin_level, n.toString(), RUNGS.size.toString())
        }
        else -> Bests.get(ctx, game).let { s -> if (s > 0) stringResource(R.string.app_cabin_best, s.toString()) else stringResource(R.string.games_fresh_meta) }
    }, false)
}

@Composable
internal fun GamesPage(mode: DayNight.Mode, haptics: Haptics, onOpen: (String) -> Unit, onTable: (() -> Unit)?, tableName: String?, onBack: () -> Unit) {
    BackHandler { onBack() }
    StatusIcons.Light(true)
    val ctx = LocalContext.current
    val night = remember(mode) { Sky.at(DayNight.lightTime(System.currentTimeMillis(), mode)).dark }
    val k = remember(night) { SheetInk(night) }
    val prefs = remember { ctx.getSharedPreferences("games_page", android.content.Context.MODE_PRIVATE) }
    var version by remember { mutableStateOf(0) }
    LaunchedEffect(Unit) { version++ }
    val lang = remember { Lang.current(ctx.resources).tag }
    val last = remember(version) { prefs.getString(GamesRules.LAST_PREF, null)?.takeIf { it in GamesTiles.available(lang) } }
    val openedNew = remember(version) { GamesMemory.started(ctx) }  // the `חדש` stamp ends at the game's first game_start
    val lay = GamesTiles.layout(lang, last, openedNew, LocalDensity.current.fontScale)
    // the page records itself, so the cloth of Yaniv and אליאס can rise over it from the tapped tile (board PL1)
    val pageLayer = rememberGraphicsLayer()
    val scope = rememberCoroutineScope()
    var opening by remember { mutableStateOf(false) }
    val open = { g: String ->
        if (!opening) {
            haptics.tick(.3f)
            prefs.edit().putString(GamesRules.LAST_PREF, g).apply()
            if (g == "yaniv" || g == "alias") { opening = true; scope.launch { ClothRiseHandoff.take(g, pageLayer); opening = false; onOpen(g) } }
            else onOpen(g)
        }
    }
    val back = stringResource(R.string.app_g_back)

    Box(Modifier.fillMaxSize().drawWithContent { pageLayer.record { this@drawWithContent.drawContent() }; drawLayer(pageLayer) }.background(GROUND)) {
        Column(Modifier.fillMaxSize().statusBarsPadding()) {
            Row(Modifier.fillMaxWidth().padding(start = 8.dp, end = 16.dp, top = 10.dp, bottom = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(48.dp).clip(CircleShape).semantics { contentDescription = back; role = Role.Button }
                    .clickable { haptics.tick(.2f); onBack() }, contentAlignment = Alignment.Center) {
                    Icon(Icons.back, null, Modifier.size(26.dp), tint = Color.White)
                }
                FitText(stringResource(R.string.app_cabin_title), 40f, 26f, Color.White, Modifier.padding(start = 4.dp).weight(1f).semantics { heading() })
                Text(stringResource(R.string.app_games_offline), Modifier.widthIn(max = 150.dp).padding(start = 8.dp), fontFamily = Gudi, fontSize = 13.sp, color = Enamel.ON_PETROL2, maxLines = 2, textAlign = androidx.compose.ui.text.style.TextAlign.End)
            }
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).navigationBarsPadding()
                .padding(start = 10.dp, end = 10.dp, top = 2.dp, bottom = 24.dp).widthIn(max = 560.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                // the mosaic: enamels held in one metal frame
                Column(Modifier.fillMaxWidth().clip(FRAME).background(Enamel.METAL).padding(4.dp).clip(RoundedCornerShape(24.dp)), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    FirstCard(lay.card, last != null, version, openedNew, open)
                    if (lay.columns == 1) lay.grid.forEach { g -> GridTile(g, TileKind.ROW, lay, version, openedNew, open) }
                    else {
                        val pairs = if (lay.wideTail != null) lay.grid.dropLast(1) else lay.grid
                        pairs.chunked(2).forEach { row ->
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                                row.forEach { g -> Box(Modifier.weight(1f)) { GridTile(g, TileKind.GRID, lay, version, openedNew, open) } }
                            }
                        }
                        lay.wideTail?.let { GridTile(it, TileKind.ROW, lay, version, openedNew, open) }
                    }
                }
                if (onTable != null && tableName != null)
                    Second(stringResource(R.string.app_cabin_table, tableName), k, Modifier.fillMaxWidth(), color = Color.White, edge = Color(0x8CD9E5E4)) { haptics.tick(.3f); onTable() }
            }
        }
    }
}

private val GROUND = Color(0xFF07272D)
private val FRAME = RoundedCornerShape(28.dp)

/** Each game's pin and its enamel. */
private fun pinOf(game: String): Pair<Int, Color> = when (game) {
    "yaniv" -> R.drawable.en_g_yaniv to Enamel.LAPIS; "alias" -> R.drawable.en_g_alias to Enamel.POMEGRANATE
    "descent" -> R.drawable.en_g_descent to Enamel.TURQUOISE; "school" -> R.drawable.en_g_school to Enamel.SAFFRON
    "merge" -> R.drawable.en_g_merge to Enamel.SKY; "snowball" -> R.drawable.en_g_snowball to Enamel.PERSIMMON
    else -> R.drawable.en_g_fresh to Enamel.PLUM
}

private enum class TileKind { GRID, ROW }

/** The `חדש` stamp: saffron with ink, tilted 5 degrees, at the end-top corner of the tile. */
@Composable
private fun NewStamp(modifier: Modifier, on: Color) {
    val c = if (on == Enamel.SAFFRON) Color.White else Enamel.SAFFRON
    Text(stringResource(R.string.app_games_new), modifier.rotate(5f).clip(RoundedCornerShape(8.dp)).background(c)
        .padding(horizontal = 8.dp, vertical = 3.dp).clearAndSetSemantics { }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Enamel.INK)
}

/** A tile's second line; a game in the middle has a bright dot and bold words. */
@Composable
private fun StatusLine(st: Status, on: Color, modifier: Modifier = Modifier) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        if (st.live) Box(Modifier.padding(end = 6.dp).size(9.dp).clip(CircleShape).background(if (Enamel.on(on) == Color.White) Enamel.SAFFRON else Enamel.POMEGRANATE))
        Text(st.text, fontFamily = Gudi, fontWeight = if (st.live) FontWeight.Bold else FontWeight.Normal, fontSize = 13.sp, color = if (st.live) Enamel.on(on) else Enamel.on2(on), maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** A tile is one item: the name, then the status ("יניב, משחק באמצע"); the picture is not read; a press shrinks it to 98 percent. */
@Composable
private fun Modifier.tileFrame(color: Color, a11y: String, onClick: () -> Unit): Modifier {
    val src = remember { MutableInteractionSource() }
    val pressed by src.collectIsPressedAsState()
    val sc by animateFloatAsState(if (pressed) .98f else 1f, label = "press")
    return this.scale(sc).enamel(color, RoundedCornerShape(8.dp), wire = 0.dp)
        .semantics(mergeDescendants = true) { role = Role.Button; contentDescription = a11y }.clickable(src, null) { onClick() }
}

@Composable
private fun FirstCard(game: String, hasLast: Boolean, version: Int, openedNew: Set<String>, open: (String) -> Unit) {
    val name = stringResource(nameOf(game))
    val st = statusOf(game, version, openedNew)
    val sub = if (hasLast || game == "yaniv" || game == "alias") st.text else stringResource(tagOf(game))
    val line = stringResource(if (hasLast) R.string.app_games_last else R.string.app_games_start_here)
    val going = hasLast && st.live
    val (art, c) = pinOf(game)
    Box(Modifier.fillMaxWidth().heightIn(min = 220.dp).onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(c, "$name. $sub") { open(game) }) {
        ArtPic(art, Modifier.align(Alignment.CenterEnd).padding(end = 8.dp).size(if (bigText()) 96.dp else 172.dp))
        if ((game == "yaniv" || game == "alias") && game !in openedNew) NewStamp(Modifier.align(Alignment.TopEnd).padding(12.dp), c)
        Column(Modifier.align(Alignment.CenterStart).fillMaxWidth(.56f).padding(start = 18.dp, top = 14.dp, bottom = 14.dp).clearAndSetSemantics { }, verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(line, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = Enamel.on2(c), maxLines = 2)
            FitText(name, 34f, 22f, Enamel.on(c), maxLines = 2)
            if (going) StatusLine(st, c) else Text(sub, fontFamily = Gudi, fontSize = 14.sp, lineHeight = 18.sp, color = Enamel.on2(c), maxLines = 3, overflow = TextOverflow.Ellipsis)
            Box(Modifier.padding(top = 9.dp).heightIn(min = 40.dp).widthIn(min = 96.dp).let { m -> if (c == Enamel.SAFFRON) m.enamel(Enamel.PETROL, RoundedCornerShape(13.dp), rays = false) else m.clip(RoundedCornerShape(13.dp)).background(Enamel.SAFFRON).border(2.dp, Enamel.SAFFRON_RIM, RoundedCornerShape(13.dp)) }
                .padding(horizontal = 18.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(if (going) R.string.app_games_continue else R.string.app_games_play), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 17.sp, color = if (c == Enamel.SAFFRON) Color.White else Enamel.INK, maxLines = 1)
            }
        }
    }
}

@Composable
private fun GridTile(game: String, kind: TileKind, lay: GamesTiles.Layout, version: Int, openedNew: Set<String>, open: (String) -> Unit) {
    val name = stringResource(nameOf(game))
    val st = statusOf(game, version, openedNew)
    val stamp = game in lay.newStamp
    val a11y = if (stamp && !st.live) "$name. ${stringResource(R.string.app_games_new)}" else "$name. ${st.text}"
    val (art, c) = pinOf(game)
    if (kind == TileKind.GRID) {
        Box(Modifier.fillMaxWidth().height(192.dp).onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(c, a11y) { open(game) }) {
            ArtPic(art, Modifier.align(Alignment.TopCenter).padding(top = 10.dp).size(112.dp))
            if (stamp) NewStamp(Modifier.align(Alignment.TopEnd).padding(8.dp), c)
            Column(Modifier.align(Alignment.BottomStart).padding(start = 13.dp, end = 13.dp, bottom = 11.dp).clearAndSetSemantics { }) {
                FitText(name, 20f, 14f, Enamel.on(c), maxLines = 1)
                StatusLine(st, c, Modifier.padding(top = 1.dp))
            }
        }
    } else Box(Modifier.fillMaxWidth().heightIn(min = 112.dp).onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(c, a11y) { open(game) }) {
        // a full-width tile: the words at the start, the pin at the end
        ArtPic(art, Modifier.align(Alignment.CenterEnd).padding(end = 12.dp).size(98.dp))
        if (stamp) NewStamp(Modifier.align(Alignment.TopEnd).padding(8.dp), c)
        Column(Modifier.align(Alignment.CenterStart).fillMaxWidth().padding(start = 16.dp, end = 122.dp, top = 10.dp, bottom = 10.dp).clearAndSetSemantics { }) {
            FitText(name, 23f, 15f, Enamel.on(c), maxLines = 2)
            StatusLine(st, c, Modifier.padding(top = 2.dp))
        }
    }
}
