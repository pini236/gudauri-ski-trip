package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.games.yaniv.Scoreboard
import io.github.pini236.skiapp.games.yaniv.YOpts
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.YanivSaved
import io.github.pini236.skiapp.games.yaniv.YanivSession
import io.github.pini236.skiapp.ui.Motion
import kotlin.random.Random

/**
 * The game's one door: setup, then the table against the phone's players, or the real-cards scoreboard. A plain entry for now;
 * the games page wires it (decision 98: Yaniv and אליאס are two ordinary games in the list). Everything stays on this phone.
 */
@Composable
fun YanivEntry(haptics: Haptics, onBack: () -> Unit) {
    val ctx = LocalContext.current
    val store = remember { YanivStore(ctx) }
    val sounds = remember { YanivSounds(ctx) }
    androidx.compose.runtime.DisposableEffect(Unit) { onDispose { sounds.release() } }
    val fonts = rememberYFonts()
    var screen by remember { mutableStateOf("setup") }
    var session by remember { mutableStateOf<YanivSession?>(null) }
    var board by remember { mutableStateOf<Scoreboard?>(null) }
    var setup by remember { mutableStateOf<YSetup?>(null) }
    var resumed by remember { mutableStateOf(false) }
    var keep by remember { mutableStateOf(true) }
    val rev = remember { mutableIntStateOf(0) }
    // what each kept game stands at, for the front screen (board E3); a file that does not read is no game
    val savedBots = remember(rev.intValue) { store.loadGame("bots")?.let { YanivSaved.of(it) } }
    val savedReal = remember(rev.intValue) { store.loadGame("real")?.let { YanivSaved.of(it) } }
    // the front screen settles onto the cloth once, after the cloth has risen from the tile (reduced motion: it is simply there)
    val enter = remember { Animatable(if (Motion.reduced(ctx)) 1f else 0f) }
    LaunchedEffect(Unit) { enter.animateTo(1f, tween(260, delayMillis = 40, easing = CubicBezierEasing(.2f, 0f, 0f, 1f))) }

    fun toSetup() { screen = "setup"; session = null; board = null; keep = true; rev.intValue++ }

    // the emulator's fixed table (debug builds only, qa.yaniv scored): the score README's test, five seats at 47 (me), 133, 12, 168, 48,
    // limit 200, the lifts' names; never saved, never measured, nothing counted
    LaunchedEffect(YanivQa.ask) {
        val ask = YanivQa.ask
        if (ask != "scored" && ask != "reveal") return@LaunchedEffect
        YanivQa.callNow = ask == "reveal"
        val st = YSetup(YSetup.MODE_BOTS, 5, "lifts", emptyList(), YOpts())
        val s = YanivSession(st, Random(7))
        listOf(47, 133, 12, 168, 48).forEachIndexed { i, t -> s.g.players[i].total = t }
        // leave the table for one frame first, so a table already open (an earlier qa scene) starts afresh on the new session
        if (screen == "table") { screen = "setup"; androidx.compose.runtime.withFrameNanos { } }
        setup = st; session = s; resumed = false; keep = false; screen = "table"
        YanivQa.ask = null   // last: clearing the key earlier would cancel this effect inside the frame wait
    }

    // the table centre's fixed tables (debug builds only, qa.yaniv thrown / frame; YanivQaTable)
    LaunchedEffect(YanivQa.ask) {
        val ask = YanivQa.ask ?: return@LaunchedEffect
        val t = YanivQaTable.of(ask) ?: return@LaunchedEffect
        YanivQa.ask = null
        if (ask == "frame") store.shown = false
        setup = t.first; session = t.second; resumed = false; keep = false; screen = "table"
    }

    when (screen) {
        "setup" -> YanivSetup(store, fonts, savedBots, savedReal, { enter.value },
            onDeal = { st ->
                setup = st; resumed = false
                if (st.mode == YSetup.MODE_BOTS) { store.clearGame("bots"); session = YanivSession(st, Random(System.nanoTime())); screen = "table" }
                else { store.clearGame("real"); board = Scoreboard(st); screen = "board" }
            },
            onResume = { mode ->
                resumed = true
                if (mode == YSetup.MODE_BOTS) { store.loadGame("bots")?.let { j -> val s = YanivSession.restore(j, Random(System.nanoTime())); setup = s.setup; session = s; screen = "table" } }
                else store.loadGame("real")?.let { j -> val b = Scoreboard.restore(j); setup = b.setup; board = b; screen = "board" }
            },
            // a new game asks nothing: the kept game of this mode is dropped and the setup shows
            onNew = { mode -> store.clearGame(mode); haptics.tick(.3f); rev.intValue++ },
            onBack = onBack)
        "table" -> { val s = session; val st = setup; if (s != null && st != null) androidx.compose.runtime.key(s) { YanivTable(s, resolvedNames(st.names, st.nameSet, st.seats), store, fonts, haptics, sounds, resumed, onNewGame = { toSetup() }, onExit = onBack, keep = keep) } }
        "board" -> { val b = board; val st = setup; if (b != null && st != null) YanivBoard(b, resolvedNames(st.names, st.nameSet, st.seats, real = true), store, fonts, haptics, sounds, onNewGame = { toSetup() }, onExit = onBack) }
    }
}

/** Test hook (debug builds only, the emulator's `qa.yaniv` extra): `scored` opens the table at the fixed mid-game score; `reveal` the same
 *  table, where on my first turn my hand becomes the lowest cards and I call, so the reveal can be shot. */
object YanivQa { var ask by mutableStateOf<String?>(null); var callNow by mutableStateOf(false) }
