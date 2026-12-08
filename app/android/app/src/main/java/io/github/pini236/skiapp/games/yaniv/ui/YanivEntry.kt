package io.github.pini236.skiapp.games.yaniv.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.games.yaniv.Scoreboard
import io.github.pini236.skiapp.games.yaniv.YSetup
import io.github.pini236.skiapp.games.yaniv.YanivSession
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
    val fonts = rememberYFonts()
    var screen by remember { mutableStateOf("setup") }
    var session by remember { mutableStateOf<YanivSession?>(null) }
    var board by remember { mutableStateOf<Scoreboard?>(null) }
    var setup by remember { mutableStateOf<YSetup?>(null) }
    var resumed by remember { mutableStateOf(false) }
    val rev = remember { mutableIntStateOf(0) }
    val savedBots = remember(rev.intValue) { store.loadGame("bots") != null }
    val savedReal = remember(rev.intValue) { store.loadGame("real") != null }

    fun toSetup() { screen = "setup"; session = null; board = null; rev.intValue++ }

    when (screen) {
        "setup" -> YanivSetup(store, fonts, savedBots, savedReal,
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
            onBack = onBack)
        "table" -> { val s = session; val st = setup; if (s != null && st != null) YanivTable(s, resolvedNames(st.names, st.nameSet, st.seats), store, fonts, haptics, sounds, resumed, onNewGame = { toSetup() }, onExit = onBack) }
        "board" -> { val b = board; val st = setup; if (b != null && st != null) YanivBoard(b, resolvedNames(st.names, st.nameSet, st.seats), store, fonts, haptics, sounds, onNewGame = { toSetup() }, onExit = onBack) }
    }
}
