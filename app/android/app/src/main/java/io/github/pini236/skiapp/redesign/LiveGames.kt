package io.github.pini236.skiapp.redesign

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
private fun thumbOf(game: String) = if (game == "fresh") "fresh-snow" else game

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
    val ctx = LocalContext.current
    val night = remember(mode) { Sky.at(DayNight.lightTime(System.currentTimeMillis(), mode)).dark }
    val k = remember(night) { SheetInk(night) }
    val bg = if (night) Color(0xFF0A1322) else Color(0xFFE9EFF6)
    val tile = if (night) Color(0x12FFFFFF) else Color(0xBDFFFFFF)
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

    // the veiled mountain: the sunset picture by day, the night picture at night, under the sheet's veil
    val hero = remember(night) {
        runCatching { ctx.assets.open("redesign/img/hero-${if (night) "night" else "sunset"}.webp").use { BitmapFactory.decodeStream(it) }?.asImageBitmap() }.getOrNull()
    }
    Box(Modifier.fillMaxSize().drawWithContent { pageLayer.record { this@drawWithContent.drawContent() }; drawLayer(pageLayer) }.background(bg)) {
        if (hero != null) Image(hero, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        Box(Modifier.fillMaxSize().background(k.veil))
        Column(Modifier.fillMaxSize().statusBarsPadding()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp).clip(CircleShape).background(k.surf.copy(alpha = 1f)).semantics { contentDescription = back; role = Role.Button }
                    .clickable { haptics.tick(.2f); onBack() }, contentAlignment = Alignment.Center) {
                    Icon(Icons.back, null, Modifier.size(22.dp), tint = k.ink)
                }
                Text(stringResource(R.string.app_cabin_title), Modifier.padding(start = 12.dp).weight(1f), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 21.sp, color = Color.White)
                Box(Modifier.height(36.dp).clip(RoundedCornerShape(18.dp)).background(k.surf).border(1.dp, k.line, RoundedCornerShape(18.dp)).padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                    Text(stringResource(R.string.app_games_offline), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2)
                }
            }
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).navigationBarsPadding()
                .padding(start = 16.dp, end = 16.dp, bottom = 24.dp).widthIn(max = 560.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                FirstCard(lay.card, last != null, version, openedNew, k, tile, open)
                if (lay.columns == 1) lay.grid.forEach { g -> GridTile(g, TileKind.ROW, lay, version, openedNew, k, tile, open) }
                else {
                    val pairs = if (lay.wideTail != null) lay.grid.dropLast(1) else lay.grid
                    pairs.chunked(2).forEach { row ->
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            row.forEach { g -> Box(Modifier.weight(1f)) { GridTile(g, TileKind.GRID, lay, version, openedNew, k, tile, open) } }
                        }
                    }
                    lay.wideTail?.let { GridTile(it, TileKind.ROW, lay, version, openedNew, k, tile, open) }
                }
                if (onTable != null && tableName != null) {
                    Box(Modifier.padding(top = 6.dp).fillMaxWidth().height(48.dp).clip(RoundedCornerShape(24.dp)).background(k.surf).border(1.dp, k.line, RoundedCornerShape(24.dp))
                        .semantics { role = Role.Button }.clickable { haptics.tick(.3f); onTable() }, contentAlignment = Alignment.Center) {
                        Text(stringResource(R.string.app_cabin_table, tableName), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink)
                    }
                }
            }
        }
    }
}

private enum class TileKind { GRID, ROW }

/**
 * A tile's picture, clipped to its own box with a clean edge (the boards' `.pic{overflow:hidden}`), the one rule for all seven
 * tiles. G-16: the two pictures drawn in code (Yaniv, אליאס) cover their box by cropping and their vignette reaches past it; with
 * no clip that dark edge lay on the pale card as a grey or brown band under the text.
 */
@Composable
private fun Thumb(game: String, box: Modifier) {
    val ctx = LocalContext.current
    val modifier = box.clipToBounds()
    if (game == "yaniv") { ArtYaniv(modifier); return }
    if (game == "alias") { ArtAlias(modifier); return }
    val img = remember(game) { runCatching { ctx.assets.open("thumbs/${thumbOf(game)}.webp").use { BitmapFactory.decodeStream(it) }?.asImageBitmap() }.getOrNull() }
    if (img != null) Image(img, null, modifier, contentScale = ContentScale.Crop) else Box(modifier.background(Color(0x22000000)))
}

/** The `חדש` stamp: cream with ink, tilted 5 degrees, at the end-top corner of the picture. */
@Composable
private fun NewStamp(modifier: Modifier) {
    Text(stringResource(R.string.app_games_new), modifier.rotate(5f).clip(RoundedCornerShape(4.dp)).background(Color(0xFFF7EFD9)).border(1.dp, Color(0xFF1A1B25), RoundedCornerShape(4.dp))
        .padding(horizontal = 6.dp, vertical = 2.dp).clearAndSetSemantics { }, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Color(0xFF1A1B25))
}

/** The live line is amber; on the day tile a darker amber (about 5:1, design review 2 P1), the dot keeps the bright amber. */
@Composable
private fun StatusLine(st: Status, k: SheetInk, modifier: Modifier = Modifier) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        if (st.live) Box(Modifier.padding(end = 5.dp).size(7.dp).clip(CircleShape).background(Color(0xFFB8741A)))
        Text(st.text, fontFamily = Gudi, fontSize = 12.sp, color = if (st.live) (if (k.night) Color(0xFFB8741A) else Color(0xFF8A5600)) else k.ink2, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** A tile is one item: the name, then the status ("יניב, משחק באמצע"); the picture is not read; a press shrinks it to 98 percent. */
@Composable
private fun Modifier.tileFrame(tile: Color, k: SheetInk, a11y: String, onClick: () -> Unit): Modifier {
    val src = remember { MutableInteractionSource() }
    val pressed by src.collectIsPressedAsState()
    val sc by animateFloatAsState(if (pressed) .98f else 1f, label = "press")
    return this.scale(sc).clip(RoundedCornerShape(20.dp)).background(tile).border(1.dp, k.line, RoundedCornerShape(20.dp))
        .semantics(mergeDescendants = true) { role = Role.Button; contentDescription = a11y }.clickable(src, null) { onClick() }
}

@Composable
private fun FirstCard(game: String, hasLast: Boolean, version: Int, openedNew: Set<String>, k: SheetInk, tile: Color, open: (String) -> Unit) {
    val name = stringResource(nameOf(game))
    val st = statusOf(game, version, openedNew)
    val sub = if (hasLast || game == "yaniv" || game == "alias") st.text else stringResource(tagOf(game))
    val line = stringResource(if (hasLast) R.string.app_games_last else R.string.app_games_start_here)
    val going = hasLast && st.live
    Row(Modifier.fillMaxWidth().height(140.dp).onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(tile, k, "$name. $sub") { open(game) }) {
        // the picture at the start side; mirrored with the layout direction
        Box(Modifier.width(150.dp).fillMaxSize()) {
            Thumb(game, Modifier.fillMaxSize().clearAndSetSemantics { })
            if ((game == "yaniv" || game == "alias") && game !in openedNew) NewStamp(Modifier.align(Alignment.TopEnd).padding(8.dp))
        }
        Column(Modifier.weight(1f).fillMaxSize().padding(14.dp).clearAndSetSemantics { }, verticalArrangement = Arrangement.Center) {
            Text(line, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 12.sp, color = k.acc)
            Text(name, Modifier.padding(top = 2.dp), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 18.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
            if (going) StatusLine(st, k, Modifier.padding(top = 2.dp)) else Text(sub, Modifier.padding(top = 2.dp), fontFamily = Gudi, fontSize = 12.sp, color = k.ink2, maxLines = 2, overflow = TextOverflow.Ellipsis)
            Box(Modifier.padding(top = 8.dp).height(32.dp).clip(RoundedCornerShape(16.dp)).background(k.acc).padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
                Text(stringResource(if (going) R.string.app_games_continue else R.string.app_games_play), fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = k.onAcc)
            }
        }
    }
}

@Composable
private fun GridTile(game: String, kind: TileKind, lay: GamesTiles.Layout, version: Int, openedNew: Set<String>, k: SheetInk, tile: Color, open: (String) -> Unit) {
    val name = stringResource(nameOf(game))
    val st = statusOf(game, version, openedNew)
    val stamp = game in lay.newStamp
    val a11y = if (stamp && !st.live) "$name. ${stringResource(R.string.app_games_new)}" else "$name. ${st.text}"
    if (kind == TileKind.GRID) {
        Column(Modifier.fillMaxWidth().onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(tile, k, a11y) { open(game) }) {
            Box(Modifier.fillMaxWidth().height(96.dp)) {
                Thumb(game, Modifier.fillMaxSize().clearAndSetSemantics { })
                if (stamp) NewStamp(Modifier.align(Alignment.TopEnd).padding(6.dp))
            }
            Column(Modifier.padding(12.dp).clearAndSetSemantics { }) {
                Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
                StatusLine(st, k, Modifier.padding(top = 2.dp))
            }
        }
    } else {
        // a full-width row: 88 high with a 128 wide picture, or 104 wide in the one-column page
        val one = lay.columns == 1
        Row(Modifier.fillMaxWidth().height(88.dp).onGloballyPositioned { ClothRiseHandoff.bounds[game] = it.boundsInWindow() }.tileFrame(tile, k, a11y) { open(game) }, verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.width(if (one) 104.dp else 128.dp).fillMaxSize()) {
                Thumb(game, Modifier.fillMaxSize().clearAndSetSemantics { })
                if (stamp) NewStamp(Modifier.align(Alignment.TopEnd).padding(6.dp))
            }
            Column(Modifier.weight(1f).padding(horizontal = 14.dp).clearAndSetSemantics { }) {
                Text(name, fontFamily = Gudi, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = k.ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
                StatusLine(st, k, Modifier.padding(top = 2.dp))
            }
        }
    }
}
