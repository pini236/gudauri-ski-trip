package io.github.pini236.skiapp.game.explain

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshots.SnapshotStateList
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import io.github.pini236.skiapp.games.yaniv.ui.BtnC
import io.github.pini236.skiapp.games.yaniv.ui.Ctl
import io.github.pini236.skiapp.redesign.ArtAlias
import io.github.pini236.skiapp.games.yaniv.ui.Lb
import io.github.pini236.skiapp.games.yaniv.ui.Seg
import io.github.pini236.skiapp.games.yaniv.ui.GIcon
import io.github.pini236.skiapp.games.yaniv.ui.GK
import io.github.pini236.skiapp.games.yaniv.ui.Y
import io.github.pini236.skiapp.games.yaniv.ui.StampTitle
import io.github.pini236.skiapp.games.yaniv.ui.rememberYFonts
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.fx.Synth
import io.github.pini236.skiapp.game.GamesMemory
import io.github.pini236.skiapp.i18n.Lang
import io.github.pini236.skiapp.telemetry.Telemetry
import io.github.pini236.skiapp.ui.BackLink
import io.github.pini236.skiapp.ui.Motion
import kotlin.math.abs
import kotlin.math.ceil

private enum class Phase { SETUP, READY, ROUND, REVIEW, PICK, END }

/** A minus and its number as one left-to-right piece inside Hebrew: isolated (U+2066..2069) and joined (U+2060), so the line
 *  breaker never puts the 1 on a line of its own (it did, on the emulator, 8.12.2026). */
private fun joined(s: String) = "\u2066" + s.replace("−", "−\u2060") + "\u2069"
private fun minus(n: Int) = joined("−$n")

/** One word of the round on screen: `ok`, `skip`, or `last` (the word the time ran out on). */
private data class Rec(val word: String, val res: String)

/** What the round's chips show (board K3): correct and skipped so far, the run of correct words, the cards played, what the next skip costs. */
private data class Tally(val ok: Int, val skip: Int, val streak: Int, val cards: Int, val nextSkip: Int)

/** The explaining game is Hebrew only (its words are Hebrew): the games page lists it only then, and this guards the route too. */
fun explainAvailable(context: Context): Boolean = Lang.current(context.resources).tag == "he"

private fun teamName(c: Context, i: Int) = c.getString(when (i % 4) { 0 -> R.string.game_explain_team_0; 1 -> R.string.game_explain_team_1; 2 -> R.string.game_explain_team_2; else -> R.string.game_explain_team_3 })

/**
 * The explaining game (Android): teams take turns to explain words to their team before the snowball reaches the bottom;
 * the phone is passed, or held on the forehead (tilt down for a correct word, up to skip). Rules and scoring are
 * ExplainRules (proved by tools/fixtures/explain-rules.json); the screen only displays them.
 */
@Composable
fun ExplainScreen(haptics: Haptics, onBack: () -> Unit) {
    val context = LocalContext.current
    if (!explainAvailable(context)) { LaunchedEffect(Unit) { onBack() }; return }
    val store = remember { ExplainStore(context) }
    val packs = remember { ExplainPacks.load(context) }
    val synth = remember { Synth(context) }
    val still = remember { Motion.reduced(context) }
    val decks = remember { store.loadDecks() }
    val rnd = remember { val r = java.security.SecureRandom(); { r.nextDouble() } }
    val view = LocalView.current

    var settings by remember {
        val s = store.settings()
        mutableStateOf(if (s.packs.isEmpty()) s.copy(packs = packs.map { it.id }.filter { it != "verbs" && it != "hard" }.toSet()) else s)
    }
    // the game kept on the phone (a round was finished and the game is not over): the front screen offers it first (board E3)
    var saved by remember { mutableStateOf(store.loadGame()) }
    // the front screen settles onto the cloth once, after the cloth has risen from the tile (reduced motion: it is simply there)
    val enter = remember { Animatable(if (still) 1f else 0f) }
    LaunchedEffect(Unit) { enter.animateTo(1f, tween(260, delayMillis = 40, easing = CubicBezierEasing(.2f, 0f, 0f, 1f))) }
    var game by remember { mutableStateOf<ExplainRules.Game?>(null) }
    var rev by remember { mutableIntStateOf(0) }
    var phase by remember { mutableStateOf(Phase.SETUP) }
    var rounds by remember { mutableIntStateOf(0) }
    var startedAt by remember { mutableStateOf(0L) }
    var flip by remember { mutableStateOf(false) }

    // the round on screen
    var kind by remember { mutableStateOf(ExplainRules.Kind.NORMAL) }
    var team by remember { mutableIntStateOf(0) }
    var seconds by remember { mutableIntStateOf(60) }
    val recs: SnapshotStateList<Rec> = remember { mutableStateListOf() }
    var current by remember { mutableStateOf("") }
    var elapsed by remember { mutableFloatStateOf(0f) }
    var started by remember { mutableStateOf(false) }
    var paused by remember { mutableStateOf(false) }
    var lastBy by remember { mutableStateOf<Int?>(null) }
    val tilt = remember { ExplainTilt() }
    var frozen by remember { mutableStateOf(false) }        // the emulator's fixed forehead round: no clock, no sound

    fun send(name: String, extra: Map<String, Any>) {
        val g = game ?: return
        Telemetry.event(name, mapOf("game" to "explain", "mode" to settings.mode, "teams" to g.teams.size) + extra)
    }
    fun leaveEvent(result: String) {
        val g = game ?: return
        if (startedAt == 0L) return
        send("game_end", mapOf("rounds" to rounds, "seconds" to ((System.currentTimeMillis() - startedAt) / 1000).toInt(), "completed" to (result == "finished"), "result" to result))
        startedAt = 0L
    }

    fun drawWord(): String {
        val g = game ?: return ""
        val by = packs.associate { it.id to it.words }
        val ids = when {
            kind == ExplainRules.Kind.MIME -> listOf("verbs")
            kind == ExplainRules.Kind.OPEN && g.teams[team].st >= 2 -> listOf("hard")
            else -> ExplainPacks.playable(packs, settings.packs)
        }.filter { by[it]?.isNotEmpty() == true }
        if (ids.isEmpty()) return "?"
        val w = ExplainRules.draw(ids, by, decks, rnd).word
        store.saveDecks(decks)
        return w
    }

    fun beginGame(g: ExplainRules.Game, s: ExplainSettings) {
        game = g; settings = s; store.save(s); rounds = 0; startedAt = System.currentTimeMillis(); rev++
        send("game_start", emptyMap())
        GamesMemory.markStarted(context, "alias")       // the games page's `חדש` stamp ends at the first game_start
        phase = Phase.READY
    }

    fun startRound() {
        val g = game ?: return; val n = g.next() ?: return
        kind = n.kind; team = n.team
        seconds = if (n.kind == ExplainRules.Kind.MIME) 45 else settings.seconds
        recs.clear(); lastBy = null; elapsed = 0f; paused = false
        started = !settings.forehead; tilt.reset()
        current = drawWord(); phase = Phase.ROUND
    }

    fun toReviewOrPick() {
        val open = kind == ExplainRules.Kind.OPEN || kind == ExplainRules.Kind.TIE
        if (!open) recs.add(Rec(current, "last"))
        synth.tone(0.0, 200.0, 140.0, .5, .2f, square = true); haptics.thud(.9f)
        phase = if (open) Phase.PICK else Phase.REVIEW
    }

    fun mark(res: String) {
        if (phase != Phase.ROUND || !started || paused) return
        if (kind == ExplainRules.Kind.OPEN || kind == ExplainRules.Kind.TIE) {
            if (res == "ok") { toReviewOrPick() }; return
        }
        recs.add(Rec(current, res)); current = drawWord()
        if (res == "ok") { synth.ding(660.0); haptics.click(.7f) } else { synth.tone(0.0, 300.0, 200.0, .12, .15f, tri = true); haptics.tick(.5f) }
    }

    fun finishRound(picked: Int?) {
        val g = game ?: return
        val words = recs.map { if (it.res == "last") ExplainRules.Word("last", lastBy) else ExplainRules.Word(it.res) }
        val open = kind == ExplainRules.Kind.OPEN || kind == ExplainRules.Kind.TIE
        val round = if (open) ExplainRules.Round(kind) else ExplainRules.Round(kind, team, words)
        g.apply(round, settings.rule, if (open) picked else null)
        // the results stay on the phone (never sent, never measured): the words of the last finished round, and the finished games
        ExplainRules.guessed(round)?.let { store.record = store.record.roundFinished(it) }
        rounds++; rev++
        if (g.over) { store.clearGame(); store.record = store.record.gameFinished(); leaveEvent("finished"); phase = Phase.END } else { store.saveGame(g, settings); phase = Phase.READY }
    }

    // the emulator's fixed forehead round (debug builds only, qa.explain forehead): two teams, the orange team's turn, a fixed word,
    // the ball two fifths down; never saved, never measured, the clock stopped
    // the other fixed screens for the design review: `round` (passed phone, six words in with a run of three), `review` (those
    // words and the last one), `pick` (an open round's last word), `end` (orange reached the summit, 31 to 24)
    LaunchedEffect(ExplainQa.ask) {
        val ask = ExplainQa.ask ?: return@LaunchedEffect
        if (ask !in setOf("forehead", "round", "review", "pick", "end")) return@LaunchedEffect
        ExplainQa.ask = null
        settings = settings.copy(forehead = ask == "forehead", teams = 2)
        game = ExplainRules.Game(2, settings.target); kind = ExplainRules.Kind.NORMAL; team = 0; seconds = 60
        recs.clear(); paused = false; frozen = true; started = true; elapsed = 24f; current = "כדור שלג"; lastBy = null
        val words = listOf("רכבל" to "ok", "חצ׳אפורי" to "ok", "מגלשה" to "skip", "שלג טרי" to "ok", "קסדה" to "ok", "פסגה" to "ok")
        when (ask) {
            "forehead" -> phase = Phase.ROUND
            "round" -> { words.forEach { recs.add(Rec(it.first, it.second)) }; phase = Phase.ROUND }
            "review" -> { words.forEach { recs.add(Rec(it.first, it.second)) }; recs.add(Rec(current, "last")); phase = Phase.REVIEW }
            "pick" -> { kind = ExplainRules.Kind.OPEN; phase = Phase.PICK }
            "end" -> game?.let { g ->
                g.teams[0].score = 31; g.teams[1].score = 24; g.over = true; g.winner = 0; rev++; phase = Phase.END
            }
        }
    }
    // the clock: runs only in a round that has begun and is not paused; a frame redraws the canvas, the second recomposes
    LaunchedEffect(phase, started, paused) {
        if (phase != Phase.ROUND || !started || paused || frozen) return@LaunchedEffect
        var last = androidx.compose.runtime.withFrameNanos { it }
        var lastWhole = ceil(seconds - elapsed).toInt()
        while (true) {
            val now = androidx.compose.runtime.withFrameNanos { it }
            elapsed += (now - last) / 1e9f; last = now
            val whole = ceil(seconds - elapsed).toInt()
            if (whole != lastWhole && whole in 1..5) synth.tone(0.0, 880.0, 880.0, .06, .12f, tri = true)
            lastWhole = whole
            if (elapsed >= seconds) { toReviewOrPick(); break }
        }
    }

    // the screen stays awake only during a round
    DisposableEffect(phase == Phase.ROUND) {
        if (phase == Phase.ROUND) view.keepScreenOn = true
        onDispose { view.keepScreenOn = false }
    }
    // leaving the app pauses the round
    val inRound by rememberUpdatedState(phase == Phase.ROUND)
    DisposableEffect(Unit) {
        val life = (context as? androidx.lifecycle.LifecycleOwner)?.lifecycle
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e -> if (e == androidx.lifecycle.Lifecycle.Event.ON_PAUSE && inRound) paused = true }
        life?.addObserver(obs)
        onDispose { life?.removeObserver(obs) }
    }
    // forehead: the tilt of the phone
    val onTilt by rememberUpdatedState { n: Float ->
        when (tilt.update(n, System.currentTimeMillis())) {
            ExplainTilt.Event.READY -> { started = true; haptics.click(.6f) }
            ExplainTilt.Event.CORRECT -> mark("ok")
            ExplainTilt.Event.SKIP -> mark("skip")
            null -> {}
        }
    }
    DisposableEffect(settings.forehead && phase == Phase.ROUND) {
        if (!(settings.forehead && phase == Phase.ROUND)) return@DisposableEffect onDispose {}
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_GRAVITY) ?: sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val l = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) { if (!paused) onTilt((e.values[2] / 9.81f).coerceIn(-1f, 1f)) }
            override fun onAccuracyChanged(s: Sensor?, a: Int) {}
        }
        if (sensor != null) sm.registerListener(l, sensor, SensorManager.SENSOR_DELAY_GAME)
        onDispose { sm.unregisterListener(l) }
    }

    fun toSetup() { saved = store.loadGame(); phase = Phase.SETUP }
    BackHandler {
        when (phase) {
            Phase.SETUP -> onBack()
            Phase.ROUND -> paused = !paused
            else -> { if (phase != Phase.END) leaveEvent("left"); toSetup() }
        }
    }

    val r = rev // every screen below reads the game after a change
    Box(Modifier.fillMaxSize()) {
        ExplainCloth()
        val g = game
        when (phase) {
            Phase.SETUP -> SetupScreen(settings, packs, saved, { enter.value }, onChange = { settings = it; store.save(it) }, onBack = onBack,
                onStart = { beginGame(ExplainRules.Game(settings.teams, settings.target), settings) },
                onContinue = { saved?.let { (sg, ss) -> beginGame(sg, ss) } },
                // a new game asks nothing: the kept game is dropped and the setup shows
                onNew = { store.clearGame(); saved = null; haptics.tick(.3f) })
            Phase.READY -> if (g != null) ReadyScreen(g, r, settings, still, flip, onFlip = { flip = !flip }, onGo = ::startRound, onBack = { leaveEvent("left"); toSetup() })
            Phase.ROUND -> if (g != null) RoundScreen(settings.forehead, flip, kind, team, current, seconds, { elapsed }, started, paused,
                Tally(recs.count { it.res == "ok" }, recs.count { it.res == "skip" }, recs.takeLastWhile { it.res == "ok" }.size, recs.size,
                    ExplainRules.skipCosts(recs.map { ExplainRules.Word(it.res) } + ExplainRules.Word("skip"), settings.rule, kind).last()),
                onOk = { mark("ok") }, onSkip = { mark("skip") }, onPause = { paused = !paused }, onQuit = { leaveEvent("left"); paused = false; toSetup() })
            Phase.REVIEW -> if (g != null) ReviewScreen(recs, team, g.teams.size, lastBy, settings.rule, kind,
                onToggle = { i -> if (recs[i].res != "last") recs[i] = recs[i].copy(res = if (recs[i].res == "ok") "skip" else "ok") },
                onLastBy = { lastBy = it }, onConfirm = { finishRound(null) })
            Phase.PICK -> if (g != null) PickScreen(g.teams.size, current, onPick = { finishRound(it) })
            Phase.END -> if (g != null) EndScreen(g, r, still, onAgain = { toSetup() }, onBack = onBack)
        }
        Unit
    }
}

/**
 * The front screen on the game's cloth. With a game kept on the phone it is board E3: what the game stands at, then `משחק חדש`
 * and `ממשיכים` (the primary one, at the thumb); otherwise the setup and the start button.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SetupScreen(s: ExplainSettings, packs: List<ExplainPacks.Pack>, saved: Pair<ExplainRules.Game, ExplainSettings>?, enter: () -> Float, onChange: (ExplainSettings) -> Unit, onBack: () -> Unit,
                        onStart: () -> Unit, onContinue: () -> Unit, onNew: () -> Unit) {
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().graphicsLayer { val e = enter(); alpha = e; translationY = (1f - e) * 14.dp.toPx() }
        .verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(Modifier.fillMaxWidth()) { Ctl(GIcon.BACK, stringResource(R.string.game_explain_back)) { onBack() } }
        Box(Modifier.fillMaxWidth().padding(vertical = 6.dp), contentAlignment = Alignment.Center) { StampTitle(stringResource(R.string.game_explain_name), rememberYFonts(), textSize = 56.sp) }
        if (saved != null) {
            SavedCard(saved.first, saved.second)
            Spacer(Modifier.height(6.dp))
            Button(stringResource(R.string.game_explain_new_game), GK.veil, Y.cream, Modifier.fillMaxWidth(), onNew)
            Button(stringResource(R.string.app_games_continue), Y.cream, INK, Modifier.fillMaxWidth(), onContinue)
        } else {
        // board E4: the mode, teams, packs, the clock, skipping, the way to the summit, then the one cream button
        val fam = rememberYFonts().body
        Seg(listOf(stringResource(R.string.game_explain_mode_pass), stringResource(R.string.game_explain_mode_forehead)), if (s.forehead) 1 else 0, fam) { onChange(s.copy(forehead = it == 1)) }
        // board E5: on the forehead the setup is the mode, the packs and the clock, then the game's picture; the rest keeps its last values
        if (!s.forehead) SegRow(stringResource(R.string.game_explain_teams), fam) { Seg((2..4).map { "$it" }, s.teams - 2, fam, fontSize = 17.sp) { onChange(s.copy(teams = it + 2)) } }
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Lb(stringResource(R.string.game_explain_packs), fam)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                packs.filter { it.id != "verbs" && it.id != "hard" }.forEach { p ->
                    val on = p.id in s.packs
                    // at least one pack stays on
                    Chip(p.name, on, { val next = if (on) s.packs - p.id else s.packs + p.id; if (next.isNotEmpty()) onChange(s.copy(packs = next)) })
                }
            }
        }
        val secs = listOf(30, 45, 60, 90)
        SegRow(stringResource(R.string.game_explain_seconds), fam) { Seg(secs.map { "$it" }, secs.indexOf(s.seconds).coerceAtLeast(0), fam, fontSize = 17.sp) { onChange(s.copy(seconds = secs[it])) } }
        val rules = listOf(ExplainRules.SkipRule.MINUS, ExplainRules.SkipRule.THREE, ExplainRules.SkipRule.FREE)
        if (s.forehead) {
            ArtAlias(Modifier.fillMaxWidth().height(190.dp).clip(RoundedCornerShape(18.dp)).border(1.dp, Y.cream.copy(alpha = .3f), RoundedCornerShape(18.dp)))
        } else {
        SegRow(stringResource(R.string.game_explain_rule), fam) {
            Seg(listOf(joined(stringResource(R.string.game_explain_rule_minus)), stringResource(R.string.game_explain_rule_three), stringResource(R.string.game_explain_rule_free)),
                rules.indexOf(s.rule).coerceAtLeast(0), fam) { onChange(s.copy(rule = rules[it])) }
        }
        val targets = listOf(15, 30, 45)
        val lens = listOf(stringResource(R.string.game_explain_len_short), stringResource(R.string.game_explain_len_normal), stringResource(R.string.game_explain_len_long))
        SegRow(stringResource(R.string.game_explain_target), fam) {
            Seg(targets.mapIndexed { i, n -> "${lens[i]} · $n" }, targets.indexOf(s.target).coerceAtLeast(0), fam, fontSize = 15.sp) { onChange(s.copy(target = targets[it])) }
        }
        }
        Spacer(Modifier.height(6.dp))
        BtnC(stringResource(R.string.game_explain_start), fam, Modifier.fillMaxWidth(), onStart)
        }
    }
}

/** What the kept game stands at (board E3): the stamp, the target, each team's score, and how it is played. One item for the screen reader. */
@Composable
private fun SavedCard(g: ExplainRules.Game, s: ExplainSettings) {
    val context = LocalContext.current
    val stamp = stringResource(R.string.app_games_midgame)
    val read = stamp + ". " + g.teams.joinToString(". ") { context.getString(R.string.game_explain_cd_wheel, teamName(context, it.id), it.score) }
    Column(Modifier.fillMaxWidth().background(PAPER).border(1.dp, PAPER_EDGE).padding(horizontal = 16.dp, vertical = 14.dp).clearAndSetSemantics { contentDescription = read }) {
        Row(Modifier.fillMaxWidth().padding(bottom = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(stamp, Modifier.rotate(-3f).border(2.dp, INK).padding(horizontal = 10.dp, vertical = 2.dp), style = heading(24), color = INK)
            Spacer(Modifier.weight(1f))
            Text("${stringResource(R.string.game_explain_target)}: ${g.target}", style = body(14, true), color = INK_MUTED)
        }
        g.teams.forEach { t ->
            Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).drawBehind { drawLine(INK.copy(alpha = .16f), Offset(0f, 0f), Offset(size.width, 0f), 1.dp.toPx()) },
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                TeamMark(t.id)
                Text(teamName(context, t.id), Modifier.weight(1f), style = body(18, true), color = INK, maxLines = 1)
                Text("${t.score}", style = heading(30), color = INK)
            }
        }
        Text(stringResource(if (s.forehead) R.string.game_explain_mode_forehead else R.string.game_explain_mode_pass), Modifier.padding(top = 6.dp), style = body(14), color = INK_MUTED)
    }
}

/** `lb` over one `seg` (board E4). */
@Composable
private fun SegRow(title: String, family: FontFamily, content: @Composable () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) { Lb(title, family); content() }
}

@Composable
private fun ReadyScreen(g: ExplainRules.Game, rev: Int, s: ExplainSettings, still: Boolean, flip: Boolean, onFlip: () -> Unit, onGo: () -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    val next = g.next()
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth()) { Ctl(GIcon.BACK, stringResource(R.string.game_explain_back)) { onBack() } }
        g.teams.forEach { t ->
            val name = teamName(context, t.id)
            StampCard(t.id, name, t.score, g.target, next != null && next.team == t.id && next.kind != ExplainRules.Kind.TIE, still, stringResource(R.string.game_explain_cd_wheel, name, t.score))
        }
        Spacer(Modifier.height(4.dp))
        if (next != null) {
            when (next.kind) {
                ExplainRules.Kind.TIE -> {
                    Text(stringResource(R.string.game_explain_ready_tie), style = heading(30), color = PAPER)
                }
                else -> {
                    Text(stringResource(R.string.game_explain_turn, teamName(context, next.team)), style = heading(34), color = PAPER)
                    when (next.kind) {
                        ExplainRules.Kind.MIME -> Text(stringResource(R.string.game_explain_ready_mime), style = body(17, true), color = TEAM_COLORS[3])
                        ExplainRules.Kind.OPEN -> Text(stringResource(R.string.game_explain_ready_open), style = body(17, true), color = TEAM_COLORS[3])
                        else -> {}
                    }
                }
            }
            // the one cream button of the family (E4 `btnc`)
            BtnC(stringResource(R.string.game_explain_go), rememberYFonts().body, Modifier.fillMaxWidth(), onGo)
            if (s.forehead) Chip(stringResource(R.string.game_explain_flip), flip, onFlip)
        }
    }
}

@Composable
private fun RoundScreen(forehead: Boolean, flip: Boolean, kind: ExplainRules.Kind, team: Int, word: String, seconds: Int, elapsed: () -> Float, started: Boolean, paused: Boolean, tally: Tally,
                        onOk: () -> Unit, onSkip: () -> Unit, onPause: () -> Unit, onQuit: () -> Unit) {
    val context = LocalContext.current
    // the seconds stay for the screen reader only: on screen the ball's place on the slope is the clock (K1)
    val left by remember(seconds) { derivedStateOf { secondsLabel(seconds - elapsed()) } }
    val open = kind == ExplainRules.Kind.OPEN || kind == ExplainRules.Kind.TIE
    val tc = if (kind == ExplainRules.Kind.TIE) Y.cream else TEAM_COLORS[team % 4]
    val clockA11y = stringResource(R.string.game_explain_seconds_a11y, left)
    val content: @Composable (Modifier) -> Unit = { m ->
        BoxWithConstraints(m) {
            val h = maxHeight
            Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                // the top row: pause at the start, the team's chip beside it
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Ctl(GIcon.PAUSE, stringResource(if (paused) R.string.game_explain_resume else R.string.game_explain_pause)) { onPause() }
                    if (kind != ExplainRules.Kind.TIE) Row(Modifier.clip(RoundedCornerShape(12.dp)).background(GK.veil).border(1.dp, GK.hair, RoundedCornerShape(12.dp)).padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        TeamMark(team, Modifier.size(16.dp))
                        Text(teamName(context, team), style = body(15, true).copy(fontWeight = FontWeight.ExtraBold), color = Y.cream, maxLines = 1)
                    }
                    Spacer(Modifier.weight(1f))
                    // the counts chip at the end: correct and skipped so far (K3)
                    val countsA11y = stringResource(R.string.game_explain_counts_a11y, tally.ok.toString(), tally.skip.toString())
                    Text("${tally.ok} ✓  ${tally.skip} ↷", Modifier.clip(RoundedCornerShape(12.dp)).background(GK.veil).border(1.dp, GK.hair, RoundedCornerShape(12.dp))
                        .padding(horizontal = 12.dp, vertical = 8.dp).semantics { contentDescription = countsA11y }, style = body(15, true).copy(fontWeight = FontWeight.ExtraBold), color = Y.cream, maxLines = 1)
                }
                SnowClock(seconds, elapsed, Modifier.semantics { contentDescription = clockA11y })
                // the word on a tilted paper card: inner hairline, soft lower edge
                BoxWithConstraints(Modifier.fillMaxWidth().weight(1f).padding(horizontal = 4.dp, vertical = 6.dp).rotate(-1.5f)
                    .drawBehind { drawRoundRect(Y.night.copy(alpha = .4f), Offset(0f, 6.dp.toPx()), size, CornerRadius(14.dp.toPx())) }
                    .clip(RoundedCornerShape(14.dp)).background(PAPER)
                    .drawBehind { val i = 6.dp.toPx(); drawRoundRect(INK.copy(alpha = .16f), Offset(i, i), Size(size.width - 2 * i, size.height - 2 * i), CornerRadius(9.dp.toPx()), style = Stroke(1.dp.toPx())) }) {
                    if (started && !paused) {
                        FitText(word, maxWidth.value - 44f, maxHeight.value - 44f, if (forehead) 40 else 22, if (forehead) 150 else 84, INK, Modifier.align(Alignment.Center).padding(22.dp))
                    } else if (paused) {
                        Column(Modifier.align(Alignment.Center), verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                            Button(stringResource(R.string.game_explain_resume), tc, INK, onClick = onPause)
                            Button(stringResource(R.string.game_explain_quit), INK, PAPER, onClick = onQuit)
                        }
                    } else {
                        Text(stringResource(R.string.game_explain_level_phone), Modifier.align(Alignment.Center).padding(20.dp), style = heading(28), color = INK, textAlign = TextAlign.Center)
                    }
                }
                // skip: a small dark control at the end side; correct: one huge block in the team's colour (K2)
                if (!open && !forehead) Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    // the start side: the small stack of cards played and the run of correct words (K3)
                    CardStack(tally.cards, Modifier.size(34.dp, 40.dp))
                    if (tally.streak >= 2) Text(stringResource(R.string.game_explain_streak, tally.streak.toString()), style = body(15, true).copy(fontWeight = FontWeight.ExtraBold), color = tc, maxLines = 1)
                    Spacer(Modifier.weight(1f))
                    val skipLabel = stringResource(R.string.game_explain_skip) + if (tally.nextSkip > 0) " " + minus(tally.nextSkip) else ""
                    Text(skipLabel, Modifier.heightIn(min = 46.dp).clip(RoundedCornerShape(12.dp)).background(GK.veil).border(1.dp, GK.hair, RoundedCornerShape(12.dp))
                        .clickable(role = Role.Button, onClick = onSkip).padding(horizontal = 16.dp, vertical = 12.dp), style = body(15, true), color = Y.cream)
                }
                if (forehead && !open) Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(stringResource(R.string.game_explain_skip), INK_MUTED, PAPER, Modifier.weight(1f), onSkip)
                    Button(stringResource(R.string.game_explain_correct), tc, INK, Modifier.weight(2f), onOk)
                }
                if (!forehead) OkBlock(stringResource(R.string.game_explain_correct), tc, (h * .27f).coerceIn(150.dp, 236.dp), onOk)
                else if (open) Button(stringResource(R.string.game_explain_correct), tc, INK, Modifier.fillMaxWidth(), onOk)
            }
        }
    }
    if (forehead) Box(Modifier.fillMaxSize().quarterTurn(flip)) { content(Modifier.fillMaxSize()) }
    else content(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding())
}

/** The cards played this round as a small paper stack, one sheet per card up to five, each a little turned. */
@Composable
private fun CardStack(cards: Int, modifier: Modifier) {
    Canvas(modifier) {
        val n = cards.coerceIn(0, 5)
        val w = size.width * .62f; val h = size.height * .78f
        val r = CornerRadius(3.dp.toPx())
        if (n == 0) { drawRoundRect(PAPER.copy(alpha = .25f), Offset((size.width - w) / 2, (size.height - h) / 2), Size(w, h), r, style = Stroke(1.dp.toPx())); return@Canvas }
        for (i in 0 until n) {
            val a = (i - (n - 1) / 2f) * 5f
            withTransform({ rotate(a, Offset(size.width / 2, size.height * .9f)) }) {
                val tl = Offset((size.width - w) / 2, (size.height - h) / 2 - i * 1.dp.toPx())
                drawRoundRect(Y.night.copy(alpha = .35f), tl + Offset(0f, 1.5.dp.toPx()), Size(w, h), r)
                drawRoundRect(PAPER, tl, Size(w, h), r)
                drawRoundRect(INK.copy(alpha = .14f), tl, Size(w, h), r, style = Stroke(1.dp.toPx()))
            }
        }
    }
}

/** `נכון`: one block in the team's colour, a hairline inner frame, a check and the word in Suez One; its 6 dp edge closes when pressed. */
@Composable
private fun OkBlock(text: String, color: Color, height: Dp, onOk: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    val down by src.collectIsPressedAsState()
    val shape = RoundedCornerShape(22.dp)
    Box(Modifier.fillMaxWidth().height(height).padding(bottom = 6.dp).offset(y = if (down) 6.dp else 0.dp)
        .drawBehind { if (!down) drawRoundRect(Y.night.copy(alpha = .5f), Offset(0f, 6.dp.toPx()), size, CornerRadius(22.dp.toPx())) }
        .clip(shape).background(color)
        .drawBehind { val i = 8.dp.toPx(); drawRoundRect(INK.copy(alpha = .3f), Offset(i, i), Size(size.width - 2 * i, size.height - 2 * i), CornerRadius(15.dp.toPx()), style = Stroke(1.dp.toPx())) }
        .clickable(interactionSource = src, indication = null, role = Role.Button, onClick = onOk), contentAlignment = Alignment.Center) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            Canvas(Modifier.size(40.dp)) {
                val w = size.width
                drawPath(Path().apply { moveTo(w * .12f, w * .54f); lineTo(w * .4f, w * .8f); lineTo(w * .9f, w * .2f) }, INK, style = Stroke(w * .14f, cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
            Text(text, style = shout(46), color = INK)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ReviewScreen(recs: List<Rec>, team: Int, teams: Int, lastBy: Int?, rule: ExplainRules.SkipRule, kind: ExplainRules.Kind,
                         onToggle: (Int) -> Unit, onLastBy: (Int?) -> Unit, onConfirm: () -> Unit) {
    val context = LocalContext.current
    val words = recs.map { if (it.res == "last") ExplainRules.Word("last", lastBy) else ExplainRules.Word(it.res) }
    val total = ExplainRules.roundTotal(ExplainRules.Round(kind, team, words), rule).total
    val costs = ExplainRules.skipCosts(words, rule, kind)
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(stringResource(R.string.game_explain_review_title), style = heading(36), color = PAPER)
        // the round's words on one paper card, a hairline between them (tap a word to change ✓ and skip)
        Column(Modifier.weight(1f, fill = false).paperCard().verticalScroll(rememberScrollState())) {
            recs.forEachIndexed { i, rec ->
                val last = rec.res == "last"
                Column(Modifier.fillMaxWidth().paperRule(i == 0).clickable(enabled = !last) { onToggle(i) }.padding(horizontal = 16.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(rec.word, Modifier.weight(1f), style = body(18, true), color = INK)
                        val mark = when { last -> "★"; rec.res == "ok" -> "✓"; costs[i] > 0 -> minus(costs[i]); else -> "·" }
                        Text(mark, maxLines = 1, softWrap = false, style = heading(26), color = if (rec.res == "ok") TEAM_INK[2] else if (last) TEAM_INK[3] else INK_MUTED)
                    }
                    if (last) {
                        Text(stringResource(R.string.game_explain_review_last), style = body(14), color = INK_MUTED)
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            ReviewChip(stringResource(R.string.game_explain_nobody), lastBy == null) { onLastBy(null) }
                            (0 until teams).forEach { t -> ReviewChip(teamName(context, t), lastBy == t) { onLastBy(t) } }
                        }
                    }
                }
            }
        }
        Text(stringResource(R.string.game_explain_review_total, total), style = heading(30), color = PAPER)
        BtnC(stringResource(R.string.game_explain_confirm), rememberYFonts().body, Modifier.fillMaxWidth(), onConfirm)
    }
}

@Composable
private fun ReviewChip(text: String, selected: Boolean, onClick: () -> Unit) {
    Row(Modifier.heightIn(min = 44.dp).background(if (selected) INK else PAPER).border(1.5.dp, INK).clickable(onClick = onClick).padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(text, style = body(15, true), color = if (selected) PAPER else INK)
    }
}

@Composable
private fun PickScreen(teams: Int, word: String, onPick: (Int?) -> Unit) {
    val context = LocalContext.current
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.game_explain_pick_open), style = heading(40), color = PAPER)
        Text(word, style = body(18), color = PAPER.copy(alpha = .8f))
        Column(Modifier.fillMaxWidth().paperCard()) {
            (0 until teams).forEach { t ->
                Row(Modifier.fillMaxWidth().paperRule(t == 0).heightIn(min = 60.dp).clickable { onPick(t) }.padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    TeamMark(t); Text(teamName(context, t), style = heading(26), color = INK)
                }
            }
        }
        Button(stringResource(R.string.game_explain_nobody), INK, PAPER, Modifier.fillMaxWidth()) { onPick(null) }
    }
}

@Composable
private fun EndScreen(g: ExplainRules.Game, rev: Int, still: Boolean, onAgain: () -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(stringResource(R.string.game_explain_end_won, teamName(context, g.winner ?: 0)), style = heading(44), color = PAPER)
        g.teams.forEach { t -> StampCard(t.id, teamName(context, t.id), t.score, g.target, t.id == g.winner, still, stringResource(R.string.game_explain_cd_wheel, teamName(context, t.id), t.score)) }
        Spacer(Modifier.height(4.dp))
        BtnC(stringResource(R.string.game_explain_new_game), rememberYFonts().body, Modifier.fillMaxWidth(), onAgain)
        Button(stringResource(R.string.game_explain_back), GK.veil, Y.cream, Modifier.fillMaxWidth(), onBack)
    }
}

/** Test hook (debug builds only, the emulator's `qa.explain` extra): `forehead`, `round`, `review`, `pick` or `end` opens that fixed screen. */
object ExplainQa { var ask by mutableStateOf<String?>(null) }
