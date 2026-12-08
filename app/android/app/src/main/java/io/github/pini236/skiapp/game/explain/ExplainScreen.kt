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

/** One word of the round on screen: `ok`, `skip`, or `last` (the word the time ran out on). */
private data class Rec(val word: String, val res: String)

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

    // the clock: runs only in a round that has begun and is not paused; a frame redraws the canvas, the second recomposes
    LaunchedEffect(phase, started, paused) {
        if (phase != Phase.ROUND || !started || paused) return@LaunchedEffect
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
        BackLink(stringResource(R.string.game_explain_back), onBack, PAPER)
        Text(stringResource(R.string.game_explain_name), style = heading(48), color = PAPER)
        if (saved != null) {
            SavedCard(saved.first, saved.second)
            Spacer(Modifier.height(6.dp))
            Button(stringResource(R.string.game_explain_new_game), Color.Transparent, PAPER, Modifier.fillMaxWidth().border(1.5.dp, PAPER.copy(alpha = .45f)), onNew)
            Button(stringResource(R.string.app_games_continue), PAPER, INK, Modifier.fillMaxWidth(), onContinue)
        } else {
        Text(stringResource(R.string.game_explain_tag), style = body(16), color = PAPER.copy(alpha = .8f))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Chip(stringResource(R.string.game_explain_mode_pass), !s.forehead, { onChange(s.copy(forehead = false)) }, Modifier.weight(1f))
            Chip(stringResource(R.string.game_explain_mode_forehead), s.forehead, { onChange(s.copy(forehead = true)) }, Modifier.weight(1f))
        }
        SetupRow(stringResource(R.string.game_explain_teams)) { (2..4).forEach { n -> Chip("$n", s.teams == n, { onChange(s.copy(teams = n)) }) } }
        SetupRow(stringResource(R.string.game_explain_target)) { listOf(15, 30, 45).forEach { n -> Chip("$n", s.target == n, { onChange(s.copy(target = n)) }) } }
        SetupRow(stringResource(R.string.game_explain_seconds)) { listOf(30, 45, 60, 90).forEach { n -> Chip("$n", s.seconds == n, { onChange(s.copy(seconds = n)) }) } }
        SetupRow(stringResource(R.string.game_explain_rule)) {
            Chip(stringResource(R.string.game_explain_rule_minus), s.rule == ExplainRules.SkipRule.MINUS, { onChange(s.copy(rule = ExplainRules.SkipRule.MINUS)) })
            Chip(stringResource(R.string.game_explain_rule_free), s.rule == ExplainRules.SkipRule.FREE, { onChange(s.copy(rule = ExplainRules.SkipRule.FREE)) })
            Chip(stringResource(R.string.game_explain_rule_three), s.rule == ExplainRules.SkipRule.THREE, { onChange(s.copy(rule = ExplainRules.SkipRule.THREE)) })
        }
        SetupRow(stringResource(R.string.game_explain_packs)) {
            packs.filter { it.id != "verbs" && it.id != "hard" }.forEach { p ->
                val on = p.id in s.packs
                // at least one pack stays on
                Chip(p.name, on, { val next = if (on) s.packs - p.id else s.packs + p.id; if (next.isNotEmpty()) onChange(s.copy(packs = next)) })
            }
        }
        Spacer(Modifier.height(6.dp))
        Button(stringResource(R.string.game_explain_start), TEAM_COLORS[0], PAPER, Modifier.fillMaxWidth(), onStart)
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

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SetupRow(title: String, content: @Composable () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(title, style = body(14, true), color = PAPER.copy(alpha = .75f))
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) { content() }
    }
}

@Composable
private fun ReadyScreen(g: ExplainRules.Game, rev: Int, s: ExplainSettings, still: Boolean, flip: Boolean, onFlip: () -> Unit, onGo: () -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    val next = g.next()
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        BackLink(stringResource(R.string.game_explain_back), onBack, PAPER)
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
            Button(stringResource(R.string.game_explain_go), TEAM_COLORS[0], PAPER, Modifier.fillMaxWidth(), onGo)
            if (s.forehead) Chip(stringResource(R.string.game_explain_flip), flip, onFlip)
        }
    }
}

@Composable
private fun RoundScreen(forehead: Boolean, flip: Boolean, kind: ExplainRules.Kind, team: Int, word: String, seconds: Int, elapsed: () -> Float, started: Boolean, paused: Boolean,
                        onOk: () -> Unit, onSkip: () -> Unit, onPause: () -> Unit, onQuit: () -> Unit) {
    val left by remember(seconds) { derivedStateOf { secondsLabel(seconds - elapsed()) } }
    val open = kind == ExplainRules.Kind.OPEN || kind == ExplainRules.Kind.TIE
    val content: @Composable (Modifier) -> Unit = { m ->
        Column(m.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (kind != ExplainRules.Kind.TIE) TeamMark(team)
                Spacer(Modifier.padding(4.dp))
                Text(if (started) "$left" else stringResource(R.string.game_explain_level_phone), style = heading(if (forehead) 44 else 38), color = PAPER, modifier = Modifier.weight(1f))
                Chip(stringResource(if (paused) R.string.game_explain_resume else R.string.game_explain_pause), paused, onPause)
            }
            SnowClock(seconds, elapsed)
            BoxWithConstraints(Modifier.fillMaxWidth().weight(1f).background(PAPER).border(2.dp, PAPER_EDGE)) {
                if (started && !paused) {
                    FitText(word, maxWidth.value - 39f, maxHeight.value - 52f, if (forehead) 40 else 22, if (forehead) 150 else 84, INK, Modifier.align(Alignment.Center).padding(20.dp))
                } else if (paused) {
                    Column(Modifier.align(Alignment.Center), verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Button(stringResource(R.string.game_explain_resume), TEAM_COLORS[2], PAPER, onClick = onPause)
                        Button(stringResource(R.string.game_explain_quit), INK, PAPER, onClick = onQuit)
                    }
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                if (!open) Button(stringResource(R.string.game_explain_skip), INK_MUTED, PAPER, Modifier.weight(1f), onSkip)
                Button(stringResource(R.string.game_explain_correct), TEAM_COLORS[2], PAPER, Modifier.weight(1f), onOk)
            }
        }
    }
    if (forehead) Box(Modifier.fillMaxSize().quarterTurn(flip)) { content(Modifier.fillMaxSize()) }
    else content(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding())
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
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            recs.forEachIndexed { i, rec ->
                val last = rec.res == "last"
                Column(Modifier.fillMaxWidth().background(PAPER).clickable(enabled = !last) { onToggle(i) }.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(rec.word, Modifier.weight(1f), style = body(18, true), color = INK)
                        val mark = when { last -> "★"; rec.res == "ok" -> "✓"; costs[i] > 0 -> "−${costs[i]}"; else -> "·" }
                        Text(mark, style = heading(26), color = if (rec.res == "ok") TEAM_COLORS[2] else if (last) TEAM_COLORS[3] else TEAM_COLORS[0])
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
        Button(stringResource(R.string.game_explain_confirm), TEAM_COLORS[2], PAPER, Modifier.fillMaxWidth(), onConfirm)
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
        (0 until teams).forEach { t ->
            Row(Modifier.fillMaxWidth().heightIn(min = 56.dp).background(PAPER).clickable { onPick(t) }.padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                TeamMark(t); Text(teamName(context, t), style = heading(26), color = INK)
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
        Button(stringResource(R.string.game_explain_new_game), TEAM_COLORS[0], PAPER, Modifier.fillMaxWidth(), onAgain)
        Button(stringResource(R.string.game_explain_back), INK, PAPER, Modifier.fillMaxWidth(), onBack)
    }
}
