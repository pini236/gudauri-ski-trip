package io.github.pini236.skiapp

import android.content.Intent
import io.github.pini236.skiapp.telemetry.OpenSource
import io.github.pini236.skiapp.telemetry.Telemetry
import io.github.pini236.skiapp.telemetry.ReplayController
import io.github.pini236.skiapp.telemetry.InstallAnalytics
import io.github.pini236.skiapp.telemetry.InstallChannel
import io.github.pini236.skiapp.telemetry.OpenLifecyclePolicy
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import android.view.FrameMetrics
import android.view.ViewTreeObserver
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.setValue
import java.time.ZoneId
import java.time.LocalDateTime
import java.time.Instant
import androidx.core.view.WindowCompat
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.platform.LocalView
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.data.Profile
import io.github.pini236.skiapp.data.Runs
import io.github.pini236.skiapp.data.SiteData
import io.github.pini236.skiapp.dayrec.DayAnalysis
import io.github.pini236.skiapp.dayrec.DayFeature
import io.github.pini236.skiapp.dayrec.DayLog
import io.github.pini236.skiapp.dayrec.DayParams
import io.github.pini236.skiapp.dayrec.DayRec
import io.github.pini236.skiapp.dayrec.Disclosure
import io.github.pini236.skiapp.dayrec.DisclosureStore
import io.github.pini236.skiapp.dayrec.DayStore
import io.github.pini236.skiapp.data.Terrain
import io.github.pini236.skiapp.data.Video
import io.github.pini236.skiapp.fx.Haptics
import io.github.pini236.skiapp.fx.Sounds
import io.github.pini236.skiapp.game.Bests
import io.github.pini236.skiapp.game.DescentScreen
import io.github.pini236.skiapp.game.FreshSnowScreen
import io.github.pini236.skiapp.game.SchoolScreen
import io.github.pini236.skiapp.game.GamesScreen
import io.github.pini236.skiapp.game.MergeScreen
import io.github.pini236.skiapp.game.appGames
import io.github.pini236.skiapp.map.MapScene
import io.github.pini236.skiapp.map.MapScreen
import io.github.pini236.skiapp.map.MapView
import io.github.pini236.skiapp.map.OrbitCamera
import io.github.pini236.skiapp.map.Sky
import io.github.pini236.skiapp.map.Sun
import io.github.pini236.skiapp.i18n.Lang
import androidx.compose.ui.res.stringResource
import io.github.pini236.skiapp.nav.Nav
import io.github.pini236.skiapp.nav.Route
import io.github.pini236.skiapp.perf.FrameStats
import io.github.pini236.skiapp.perf.Startup
import io.github.pini236.skiapp.qa.GesturePlayer
import io.github.pini236.skiapp.qa.Diag
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.home.AboutScreen
import io.github.pini236.skiapp.home.DayNight
import io.github.pini236.skiapp.home.HomeAction
import io.github.pini236.skiapp.home.HomeScreen
import io.github.pini236.skiapp.home.SoonScreen
import io.github.pini236.skiapp.meet.Meet
import io.github.pini236.skiapp.meet.MeetPlan
import io.github.pini236.skiapp.meet.MeetSave
import io.github.pini236.skiapp.meet.MeetScreen
import io.github.pini236.skiapp.meet.Relief2D
import io.github.pini236.skiapp.meet.Preset
import io.github.pini236.skiapp.meet.Reminders
import androidx.compose.runtime.produceState
import io.github.pini236.skiapp.group.ErrorLine
import io.github.pini236.skiapp.group.rememberRunner
import androidx.activity.result.contract.ActivityResultContracts
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.repeatOnLifecycle
import org.json.JSONObject
import io.github.pini236.skiapp.status.LiftStatus
import io.github.pini236.skiapp.status.Report
import io.github.pini236.skiapp.status.StatusSource
import io.github.pini236.skiapp.map.StatusPaint
import io.github.pini236.skiapp.map.MapStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import io.github.pini236.skiapp.account.AccountScreen
import io.github.pini236.skiapp.account.GoogleSignIn
import io.github.pini236.skiapp.group.CodeScreen
import io.github.pini236.skiapp.group.DevServer
import io.github.pini236.skiapp.group.GroupApi
import io.github.pini236.skiapp.group.GroupEntryScreen
import io.github.pini236.skiapp.group.GroupHub
import io.github.pini236.skiapp.group.GroupScreen
import io.github.pini236.skiapp.group.GroupTab
import io.github.pini236.skiapp.group.InviteCode
import io.github.pini236.skiapp.group.InviteScreen
import io.github.pini236.skiapp.group.InvitedScreen
import io.github.pini236.skiapp.group.NewGroupScreen
import io.github.pini236.skiapp.group.LiveGroupApi
import io.github.pini236.skiapp.group.MeasuredGroupApi
import io.github.pini236.skiapp.server.PrefsSessionStore
import io.github.pini236.skiapp.server.Server
import io.github.pini236.skiapp.server.Sync
import io.github.pini236.skiapp.server.ServerTripSync
import io.github.pini236.skiapp.group.ReclaimScreen
import io.github.pini236.skiapp.trip.Trip
import io.github.pini236.skiapp.trip.TripForm
import io.github.pini236.skiapp.trip.TripStore
import io.github.pini236.skiapp.ui.BackLink
import io.github.pini236.skiapp.ui.Ski
import io.github.pini236.skiapp.ui.SkiTheme
import io.github.pini236.skiapp.ui.Palette
import io.github.pini236.skiapp.ui.Plex
import kotlinx.coroutines.delay
import java.util.concurrent.Executors

/**
 * The app (docs/APP-NATIVE.md): it opens on the home page (round 10, H1 to H4) with the user's own trip and the post of
 * signs; the signs lead to the 3D map and the descent game of the feasibility spike (13.1), and to the places still
 * to come. Debug and test builds keep the spike's frame counter on the map and the game.
 */
class MainActivity : ComponentActivity() {
    companion object {
        private const val REC_PERMISSION = 4129
        private const val SKY_EVERY_MS = 5 * 60_000L
        /** A place to open (a path of nav/Nav.kt), from the app's own notifications: a meetup's reminder (meet/Reminders.kt). */
        const val OPEN = "open"
        /** The app went to the background (not a turn of the screen): coming back is a warm app_open. */
        @Volatile private var backgrounded = false
        private val openLifecycle = OpenLifecyclePolicy()
    }
    /** How the app was brought back (onNewIntent), for the warm app_open. */
    private var warmSource: String? = null
    private val uiStats = FrameStats()
    private val glStats = FrameStats()
    private var refreshHz = 60f
    private lateinit var haptics: Haptics
    private lateinit var sounds: Sounds
    private lateinit var mapView: MapView
    private val metricsThread = HandlerThread("frame-metrics").apply { start() }
    private val loader = Executors.newSingleThreadExecutor()
    /**
     * The sky's tick waits on the main thread's own handler, not on the map's view: a view that is off the screen (the
     * home page is showing) cannot take back what it posted, and the tick then ran after onDestroy (GUDI-ANDROID-2).
     */
    private val ui = Handler(Looper.getMainLooper())

    /** Work for the loader thread from the main thread; none once the screen is gone (its loader is shut down). */
    private fun inBackground(work: () -> Unit) { if (!loader.isShutdown) loader.execute(work) }
    private lateinit var siteData: SiteData

    private var scene by mutableStateOf<MapScene?>(null)
    /** The recording card with the line on what is saved with us (dayrec/Disclosure.kt), and what the tap on "Record" asked for. */
    private var recCard by mutableStateOf<Disclosure.Card?>(null)
    private var recSingle = false
    private var recAnyway = false
    /** The card of the start going on was answered: it does not come again on the way through the system's questions. */
    private var recCarded = false
    /** What is in the way of recording, said on a screen of its own with the way to the settings: "perm", "precise" or "off". */
    private var recBlocked by mutableStateOf<String?>(null)
    /** A day the phone cut short, found when the app opened (round 29): asks whether to go on with it. */
    private var cutDay by mutableStateOf<java.io.File?>(null)
    // the system's question, by the classic call (the new one needs a newer Fragment library than the app carries)
    @Deprecated("the platform's callback")
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REC_PERMISSION) return
        fun granted(p: String) = permissions.indexOf(p).let { it >= 0 && grantResults.getOrNull(it) == android.content.pm.PackageManager.PERMISSION_GRANTED }
        when {
            granted(android.Manifest.permission.ACCESS_FINE_LOCATION) -> recordNow(recSingle)
            granted(android.Manifest.permission.ACCESS_COARSE_LOCATION) -> recBlocked = "precise"
            else -> recBlocked = "perm"
        }
    }

    /** The notification permission (Android 13+), asked when it is first needed: the first tap on "Record" (15.11.2026), as on the iPhone. */
    private var recAfterAsk: Boolean? = null

    // The activity is a ComponentActivity with no fragments, so the lint warning about an old Fragment version does not apply.
    @android.annotation.SuppressLint("InvalidFragmentVersionForActivityResult")
    private val askNotifications = registerForActivityResult(ActivityResultContracts.RequestPermission()) { ok ->
        Qa.log("notifications ${if (ok) "allowed" else "refused"}"); armReminders()
        recAfterAsk?.let { recAfterAsk = null; recordNow(it) }
    }

    /** "Record": the first time, the phone is asked about notifications first (the stop button outside the app needs them); then as before. */
    private fun record(single: Boolean) {
        recCarded = false
        if (Reminders.shouldAsk(this, Reminders.Ask.RECORD)) {
            Reminders.markAsked(this, Reminders.Ask.RECORD); Qa.log("notifications asked")
            recAfterAsk = single
            askNotifications.launch(android.Manifest.permission.POST_NOTIFICATIONS)
            return
        }
        recordNow(single)
    }

    /** "Record": the ski day starts at once, from anywhere (round 29); the screen only has to say what is in the way. */
    /** UX part 7 (NM2): a fresh reading far from the mountain held the start back; the sheet asks first. */
    private var farRec by mutableStateOf<Triple<Double, Double, Boolean>?>(null)

    private fun recordNow(single: Boolean, anyway: Boolean = false) {
        recSingle = single
        if (!DayRec.recording) {
            val missing = DayRec.check(this)
            // far from the mountain the tap does not start; the sheet comes before the service (nothing else changes)
            if (!anyway && io.github.pini236.skiapp.redesign.Redesign.dayUi() && missing == null)
                io.github.pini236.skiapp.redesign.FarRules.recentOutside(this)?.let { (lat, lon) -> farRec = Triple(lat, lon, single); return }
            DayRec.farOk = anyway
            // the card with what is saved with us comes before the recording, never during one, until it is accepted
            if (!recCarded && (missing == null || missing == DayRec.Start.NeedPermission))
                Disclosure.beforeRecording(DisclosureStore.accepted(this), locationAllowed = missing == null)?.let { recAnyway = anyway; recCard = it; return }
        }
        when (DayRec.start(this, run = single)) {
            DayRec.Start.Started, DayRec.Start.Already -> if (nav.top !is Route.Day) nav.push(Route.Day)
            DayRec.Start.NeedPermission -> requestPermissions(arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, android.Manifest.permission.ACCESS_COARSE_LOCATION), REC_PERMISSION)
            DayRec.Start.NeedPrecise -> recBlocked = "precise"
            DayRec.Start.NoLocation -> recBlocked = "off"
        }
    }

    /** The card's answer. Only [accept] (its accept button) is an acceptance; without it the recording starts all the same, and stays on the phone. */
    private fun recAnswer(card: Disclosure.Card, accept: Boolean, single: Boolean = recSingle) {
        if (recCard != card) return // answered already (a second touch while it closes)
        recCard = null
        if (accept) DisclosureStore.accept(this)
        DisclosureStore.answered(this)
        Qa.log("redesign rec card ${if (accept) "accepted" else "not accepted"}")
        if (card == Disclosure.Card.OPEN) return
        recCarded = true
        recordNow(single, recAnyway)
    }

    /** Closed without a button (back, a touch outside, a pull down, "not now"): nothing starts; it comes again at the next start. */
    private fun recClose() {
        if (recCard == null) return
        recCard = null
        DisclosureStore.answered(this)
        Qa.log("redesign rec card closed")
    }

    @Composable
    private fun RecCard(dayUi: Boolean) {
        // the updated app opened: once, after every other card of the opening (the emulator's runs ask for it by qa.dayrec card:open)
        val free = dayUi && !BuildConfig.DEBUG && io.github.pini236.skiapp.redesign.Redesign.calm && cutDay == null && recBlocked == null && farRec == null && recCard == null
        LaunchedEffect(free) {
            if (!free || DayRec.recording || !DisclosureStore.dueAtOpen(this@MainActivity)) return@LaunchedEffect
            delay(2500)
            while (!io.github.pini236.skiapp.redesign.Redesign.hintsDone(this@MainActivity)) delay(1000)
            if (!DayRec.recording) recCard = Disclosure.Card.OPEN
        }
        when (val card = recCard) {
            null -> {}
            Disclosure.Card.START -> io.github.pini236.skiapp.redesign.DayStart(recSingle, haptics, ::openPrivacy, ::recClose) { single, ok -> recAnswer(card, ok, single) }
            else -> io.github.pini236.skiapp.redesign.SavedCard(card == Disclosure.Card.AGAIN, haptics, ::openPrivacy, ::recClose) { ok -> recAnswer(card, ok) }
        }
    }

    /** From all day to one descent, or back (the choice at the top of the live screen): the same recording goes on, nothing restarts. */
    private fun switchRecording(single: Boolean) { recSingle = single; DayRec.switchMode(this, single) }
    /** The meeting point's stations (from the same data as the map), and its top view, read the first time it opens. */
    private var meetPlan by mutableStateOf<MeetPlan?>(null)
    /** The runs' videos (site/data/videos-seed.json), for the run's panel (13.3). */
    private var videos by mutableStateOf(emptyList<Video>())
    private var relief by mutableStateOf<Relief2D?>(null)
    private var reliefAsked = false
    private var profiles by mutableStateOf<List<Profile>>(emptyList())
    private var sunNote by mutableStateOf("")
    private lateinit var nav: Nav
    // the frame counter of the feasibility check: development and test builds only, never the store build
    private var showStats by mutableStateOf(BuildConfig.DEBUG || BuildConfig.FLAVOR == "preview")
    private var qaPending: Intent? = null
    private var clockMs: Long? = null // the QA run pins the time of day; otherwise it is now
    private fun nowMs() = clockMs ?: System.currentTimeMillis()

    // the user's own trip (decision 27), kept only on this phone
    private lateinit var trips: TripStore
    private var trip by mutableStateOf<Trip?>(null)
    // day and night (6.3, N1): the choice is kept; auto follows the clock in Gudauri
    private var dnMode by mutableStateOf(DayNight.Mode.AUTO)
    private var tick by mutableStateOf(0L)
    // accounts and the group (13.5): the real server (server/), or the pretend one of debug builds for the emulator run.
    // My trip goes to the server only once this phone has a session there (it joined or made a group).
    private val server by lazy { Server.of(this) }
    private val tripSync by lazy { ServerTripSync(this, server) }
    private val accountPrefs by lazy { getSharedPreferences("account", MODE_PRIVATE) }
    /** The server (or, in debug builds, the pretend one) as is; [groupApi] is the same with the measuring events. */
    private val rawGroupApi: GroupApi by lazy {
        DevServer.create() ?: LiveGroupApi(server, PrefsSessionStore(this), tripSync, { Lang.current(resources).tag },
            ready = GoogleSignIn.WEB_CLIENT_ID.isNotEmpty(), saved = accountPrefs.getString("me", null),
            keep = { v -> accountPrefs.edit().apply { if (v == null) remove("me") else putString("me", v) }.apply(); if (v == null) getSharedPreferences("group_list_cache", MODE_PRIVATE).edit().clear().apply() }, sync = Sync.of(this, Bests.GAMES),
            beforeSignOut = { io.github.pini236.skiapp.push.Push.signOut(this) })
    }
    private val groupApi: GroupApi by lazy { MeasuredGroupApi(rawGroupApi, getSharedPreferences("join_via", MODE_PRIVATE)) }
    private var justJoined by mutableStateOf(false)

    // the lift status (13.4, S1 to S3): the site's /api/status, read every five minutes while the app is open
    private val statusSource by lazy { StatusSource(this) }
    private var report by mutableStateOf<Report?>(null)
    private var statusLoaded by mutableStateOf(false)
    private var statusPinned = false // the emulator run's own report
    private var liftNames by mutableStateOf<List<String>>(emptyList())
    private var forMe by mutableStateOf(false)

    // the weather by altitude (round 19, m-6): the site's /api/weather, every ten minutes at most while the app is open
    private val weatherSource by lazy { io.github.pini236.skiapp.weather.WeatherSource(this) }
    private var forecast by mutableStateOf<io.github.pini236.skiapp.weather.Forecast?>(null)
    private var weatherPinned = false // the emulator run's own answer
    private var statusSheet by mutableStateOf(false)

    /**
     * Google's sheet, then the server. A debug build talks to the pretend server (DevServer), so it signs in there
     * directly: the emulator run never meets Google's real sheet, now that the web client id is set.
     */
    private suspend fun signInGoogle() {
        if (BuildConfig.DEBUG && groupApi.ready) { groupApi.signInWithGoogle("dev", "dev"); return }
        val g = GoogleSignIn.signIn(this)
        groupApi.signInWithGoogle(g.idToken, g.nonce)
        // a new phone (or the app installed again) with no trip yet: the trip this account keeps on the server comes back
        if (trip == null) runCatching { groupApi.myTripOnServer() }.getOrNull()?.let { trips.save(it); trip = it; Qa.log("trip restored") }
    }

    /** "Your trip": on the phone, and on the server when this phone has a session there (server/TripSync.kt). */
    private fun keepTrip(t: Trip?) {
        if (t == null) trips.clear() else trips.save(t)
        trip = t
        if (rawGroupApi is LiveGroupApi) tripSync.pushed(t)
    }

    /**
     * The privacy page in the app's language: #he, #en, #ru or #ka opens that article. Hebrew too: without a hash the
     * page goes by the browser's languages, and a browser without Hebrew opens English (decision 48).
     */
    private fun openPrivacy() {
        val tag = Lang.current(resources).tag
        startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https://${Route.SITE_HOST}/privacy?utm_source=app#$tag")))
    }

    /** The support page (round 33), in the app's language like the privacy page; the site's own link carries the hash. */
    private fun openSupport() {
        val tag = Lang.current(resources).tag
        startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https://${Route.SITE_HOST}/support?utm_source=app#$tag")))
    }

    /** The window changed (a foldable opened, a split window): the lock is worked out again by its new width. */
    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        io.github.pini236.skiapp.ui.Orientation.apply(this, newConfig)
    }

    /**
     * Makes the Compose state held by these objects now, on the main thread and before anything is composed. An object is made
     * at its first touch: when a background thread touches it first while the mountain is being composed, that composition
     * reads a state newer than its snapshot and the app crashes ("Reading a state that was created after the snapshot was
     * taken"; seen once, 25.12.2026, on [KobiDiag][io.github.pini236.skiapp.redesign.KobiDiag] in the tester's release build).
     */
    private fun createSharedStates() {
        io.github.pini236.skiapp.redesign.KobiDiag.line // first noted by the picture's loading threads
        io.github.pini236.skiapp.push.Push.dirty // first touched by Firebase's thread when a push comes
        io.github.pini236.skiapp.redesign.DaysByDate.qa
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // a phone upright, a tablet free (redesign part 8), before anything is drawn
        io.github.pini236.skiapp.ui.Orientation.apply(this)
        createSharedStates()
        ReplayController.enableQa(BuildConfig.DEBUG && intent?.getBooleanExtra("qa.replay", false) == true)
        nav = Nav(Route.Home, savedInstanceState?.getStringArrayList("nav"), ReplayController::beforeNavigation)
        Qa.init(this)
        Diag.init(this)
        Diag.startup(this, BuildConfig.VERSION_NAME)
        Qa.log("language ${Lang.current(resources).tag} · phone ${android.content.res.Resources.getSystem().configuration.locales.toLanguageTags()} · ${if (Lang.manual(this)) "chosen in the app" else "automatic"}")
        trips = TripStore(this)
        trip = trips.load()
        dnMode = getSharedPreferences("daynight", MODE_PRIVATE).getString("mode", null)?.let { m -> DayNight.Mode.entries.firstOrNull { it.name == m } } ?: DayNight.Mode.AUTO
        tick = nowMs()
        startTelemetry()
        enableEdgeToEdge()
        preferTopRefreshRate()
        haptics = Haptics(this)
        sounds = Sounds(this)
        mapView = MapView(this, refreshHz, glStats)
        mapView.onChosen = { p, via ->
            if (nav.top is Route.Map) nav.replaceTop(Route.Map(p?.key))
            if (p != null) Telemetry.event("run_open", mapOf("run" to p.key, "color" to p.color, "via" to via))
        }
        @Suppress("DEPRECATION")
        val version = if (Build.VERSION.SDK_INT >= 28) packageManager.getPackageInfo(packageName, 0).longVersionCode else packageManager.getPackageInfo(packageName, 0).versionCode.toLong()
        siteData = SiteData(java.io.File(filesDir, "site-data"), version, { name -> assets.open("data/$name").bufferedReader().use { it.readText() } })

        if (Build.VERSION.SDK_INT >= 26) {
            window.addOnFrameMetricsAvailableListener({ _, m, _ ->
                uiStats.onFrame(m.getMetric(FrameMetrics.INTENDED_VSYNC_TIMESTAMP), m.getMetric(FrameMetrics.TOTAL_DURATION))
            }, Handler(metricsThread.looper))
        }
        val start = Process.getStartUptimeMillis()
        window.decorView.viewTreeObserver.addOnPreDrawListener(object : ViewTreeObserver.OnPreDrawListener {
            override fun onPreDraw(): Boolean {
                if (Startup.firstFrameMs < 0) Startup.firstFrameMs = SystemClock.uptimeMillis() - start
                window.decorView.viewTreeObserver.removeOnPreDrawListener(this)
                return true
            }
        })
        report = statusSource.cached()
        forecast = weatherSource.cached()
        handleQa(intent)
        handleOpen(intent)
        lifecycleScope.launch { repeatOnLifecycle(Lifecycle.State.STARTED) { while (true) { loadStatus(); delay(LiftStatus.EVERY_MS) } } }
        lifecycleScope.launch { repeatOnLifecycle(Lifecycle.State.STARTED) { while (true) { loadWeather(); delay(io.github.pini236.skiapp.weather.WeatherSource.EVERY_MS) } } }
        // a trip, a score or a meetup saved without signal goes now
        if (rawGroupApi is LiveGroupApi) { tripSync.flush(); Sync.of(this, Bests.GAMES).flush() }
        loadInBackground()
        setContent { App() }
    }

    /** Usage and crashes (telemetry/Telemetry.kt), with the properties every event carries, then app_open. */
    private fun startTelemetry() {
        val firstOpen = InstallAnalytics.recordLaunch(this)
        val lang = Lang.current(resources)
        val manual = Lang.manual(this)
        Telemetry.start(this, BuildConfig.FLAVOR, Telemetry.Common(
            appVersion = BuildConfig.VERSION_NAME,
            build = if (BuildConfig.DEBUG) "debug" else if (BuildConfig.FLAVOR == "preview") "test" else "store",
            lang = lang.tag,
            langSource = if (manual) "manual" else "auto",
            theme = dnMode.name.lowercase(),
            deviceClass = if (io.github.pini236.skiapp.ui.Orientation.isTablet(resources.configuration)) "tablet" else "phone",
            installChannel = InstallChannel.detect(this, Telemetry.qaRun(), BuildConfig.FLAVOR == "preview"),
        ))
        // Locale/rotation recreates the Activity in this process; keep common properties fresh without a fake open.
        // A recreated Activity returning from the background still goes through onResume's warm-open flag.
        if (!openLifecycle.claimColdOpenOnce()) {
            warmSource = OpenSource.of(intent, OPEN)
            return
        }
        // a notification, a link (shared from the app or the site: share_link), or the first open of a Play install
        backgrounded = false
        val source = OpenSource.of(intent, OPEN)
        if (source != "direct") Telemetry.event("app_open", mapOf("source" to source, "cold" to true, "first_open" to firstOpen))
        else OpenSource.firstFromStore(this) { store ->
            Telemetry.event("app_open", (if (store == null) mapOf("source" to "direct") else mapOf<String, Any>("source" to "store") + store) + mapOf("cold" to true, "first_open" to firstOpen))
        }
    }

    override fun attachBaseContext(base: android.content.Context) = super.attachBaseContext(Lang.wrap(base))

    override fun onSaveInstanceState(out: Bundle) {
        super.onSaveInstanceState(out)
        out.putStringArrayList("nav", nav.save())
        Qa.log("state saved ${nav.save()}")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent); setIntent(intent)
        warmSource = OpenSource.of(intent, OPEN)
        handleQa(intent); handleOpen(intent)
    }

    /**
     * A reminder's tap opens its meetup's card, over home; a link to the site (a run, a meeting point, an invite) opens
     * the same place in the app. Each once: a turn of the screen does not open it again.
     */
    /** A run a link opened before the map was ready: chosen (and measured) when it is. */
    private var linkRun: String? = null

    private fun handleOpen(i: Intent?) {
        i?.data?.let { uri ->
            i.data = null
            // the old replay is gone from sight: its link opens the day itself (with its film, on the mountain)
            val r = Route.fromSiteLink(uri.toString())?.let { if (it is Route.Replay) Route.DayOf(it.id) else it } ?: return@let
            // the new design opens links on the mountain; the old screens only if the mountain does not take it
            if (r != Route.Home && io.github.pini236.skiapp.redesign.Redesign.link(r)) { nav.toStart(); if (r is Route.Meet && r.station != null) Telemetry.event("meet_link_open"); return@let }
            nav.toStart(); if (r != Route.Home) nav.push(r)
            if (r is Route.Meet && r.station != null) Telemetry.event("meet_link_open")
            // a run's link: chosen on the map now if it is ready, or as soon as it is; run_open with via=link (P-D2)
            if (r is Route.Map && r.run != null) {
                val p = scene?.runs?.pistes?.firstOrNull { it.key == r.run }
                if (p != null) mapView.select(p, via = "link") else linkRun = r.run
            }
        }
        val r = Route.parse(i?.getStringExtra(OPEN) ?: return)?.let { if (it is Route.Replay) Route.DayOf(it.id) else it } ?: return
        i.removeExtra(OPEN)
        nav.toStart(); if (!io.github.pini236.skiapp.redesign.Redesign.link(r)) nav.push(r)
    }

    /**
     * The reminders of every meetup of my groups (Q8), from what the phone keeps: armed again when the app opens, when a
     * group's meetups change, after a meetup is saved, and after signing out (then none are left).
     */
    /**
     * The games' high scores on this phone that the group's table has not had yet (the site's sendBests): when the app
     * opens home in a group, and after a new best. Through the queue, so no signal is fine.
     */
    private fun sendBests() {
        if (!groupApi.ready) return
        lifecycleScope.launch {
            for ((g, b) in Bests.unsent(this@MainActivity)) {
                if (runCatching { groupApi.submitBest(g, b) }.getOrDefault(false)) Bests.markSent(this@MainActivity, g, b) else break
            }
        }
    }

    private fun armReminders() {
        if (!groupApi.ready) return
        val plan = meetPlan ?: return
        lifecycleScope.launch {
            val all = runCatching { groupApi.allMeetups() }.getOrNull() ?: return@launch
            val items = all.map { (g, m) ->
                val at = m.at.atOffset(Meet.GUDAURI)
                Reminders.Item(m.id, m.at, plan.byId[m.station]?.name ?: m.station, g.name, "%02d:%02d".format(at.hour, at.minute),
                    Meet.route(m.station, at.toLocalTime(), at.toLocalDate()).path)
            }
            withContext(Dispatchers.IO) { Reminders.arm(this@MainActivity, items) }
        }
    }

    /** The flat relief, for the meeting point's map and the run map from above: read once, on its own thread (the loader may still be casting the map's shadows). */
    private fun askRelief() {
        if (reliefAsked) return
        reliefAsked = true
        Thread({ val r = Relief2D.parse(assets.open("data/terrain.json").bufferedReader().use { it.readText() }); runOnUiThread { relief = r; Qa.log("meet relief ready") } }, "meet-relief").start()
    }

    /** The lift status from the site, or the last good one on the phone (status/LiftStatus.kt). */
    private suspend fun loadStatus() {
        if (statusPinned) return
        val season = LiftStatus.inSeason(LocalDateTime.ofInstant(Instant.ofEpochMilli(nowMs()), Meet.GUDAURI).monthValue)
        val r = withContext(Dispatchers.IO) { statusSource.load(season) }
        if (statusPinned) return
        report = r; statusLoaded = true
        Qa.log("status ${if (r == null) "none" else "report"}")
    }

    /** The forecast from the site, or the last good one on the phone (weather/Weather.kt). */
    private suspend fun loadWeather() {
        if (weatherPinned) return
        val f = withContext(Dispatchers.IO) { weatherSource.load() }
        if (weatherPinned) return
        forecast = f
        Qa.log("weather ${f?.state(Instant.ofEpochMilli(nowMs()))?.name?.lowercase() ?: "none"}")
    }

    /** The emulator run's forecast (qa.weather): "fresh" (20 minutes old), "stale" (20 hours old) or "none"; never the site. */
    private fun pinWeather(kind: String) {
        val ago = if (kind == "stale") 20 * 3600_000L else 20 * 60_000L
        val f = if (kind == "none") null else io.github.pini236.skiapp.weather.Forecast.sample(Instant.ofEpochMilli(nowMs() - ago))
        weatherPinned = true
        weatherSource.pin(f?.json)
        forecast = f
        Qa.log("weather pinned $kind")
    }

    /**
     * The emulator run's report (qa.status): "fresh" (six minutes old: two lifts closed, Tatra 2 closed, and Goodaura
     * opened since the last look), "stale" (two hours old) or "none". The site is not read while it is pinned.
     */
    private fun pinStatus(kind: String) {
        val names = listOf("Snow Park", "Pirveli", "Sadzele", "Khada", "Goodaura", "Soliko", "Zuma", "Shino", "Kudebi", "Firni", "Kikilo", "New Goodaura")
        val shut = mapOf("Sadzele" to "wind", "Kudebi" to "maintenance")
        val ago = if (kind == "stale") 2 * 3600_000L else 6 * 60_000L
        val r = if (kind == "none") null else Report.parse(JSONObject()
            .put("updated", Instant.ofEpochMilli(nowMs() - ago).toString())
            .put("lifts", JSONObject().apply { for (n in names) put(n, JSONObject().put("open", n !in shut).apply { shut[n]?.let { put("reason", it) } }) })
            .put("pistes", JSONObject().put("Tatra 2", JSONObject().put("open", false)))
            .toString())
        statusPinned = true
        statusSource.pin(r, r?.let { names.associateWith { n -> n != "Goodaura" } })
        report = r; statusLoaded = true
        Qa.log("status pinned $kind")
    }

    private fun preferTopRefreshRate() {
        @Suppress("DEPRECATION")
        val display = if (Build.VERSION.SDK_INT >= 30) display else windowManager.defaultDisplay
        display ?: return
        val cur = display.mode
        val best = display.supportedModes.filter { it.physicalWidth == cur.physicalWidth && it.physicalHeight == cur.physicalHeight }.maxByOrNull { it.refreshRate } ?: cur
        window.attributes = window.attributes.also { it.preferredDisplayModeId = best.modeId }
        refreshHz = best.refreshRate
    }

    private fun loadInBackground() = loader.execute {
        val t0 = SystemClock.uptimeMillis()
        fun asset(name: String) = assets.open(name).bufferedReader().use { it.readText() }
        val terrain = Terrain.parse(asset("data/terrain.json"))
        val runs = Runs.parse(siteData.read("runs-and-lifts.json"))
        Qa.log("data runs from ${siteData.source("runs-and-lifts.json")}")
        val profiles = Profile.parse(asset("data/profiles.json"))
        Startup.dataMs = SystemClock.uptimeMillis() - t0
        runOnUiThread { this.profiles = profiles; liftNames = LiftStatus.names(runs.lifts) }
        val vids = runCatching { Video.parse(siteData.read("videos-seed.json")) }.getOrElse { Telemetry.handled(it); emptyList() }
        runOnUiThread { videos = vids }
        // "new this season" (WN): the list and the approximate routes, read like every site file
        val wn = runCatching { io.github.pini236.skiapp.whatsnew.WhatsNew.parse(siteData.read("whats-new.json"), runCatching { siteData.read("new-routes.json") }.getOrNull()) }.getOrNull()
        runOnUiThread { io.github.pini236.skiapp.whatsnew.WnStore.data = wn }
        val plan = MeetPlan.build(runs, terrain)
        runOnUiThread { meetPlan = plan; armReminders() }
        val t1 = SystemClock.uptimeMillis()
        val s = MapScene(terrain, runs)
        Startup.meshMs = SystemClock.uptimeMillis() - t1
        val note = placeSun(s, clockMs ?: System.currentTimeMillis())
        runOnUiThread {
            sunNote = note
            scene = s; mapView.setScene(s); reportFullyDrawn()
            // back where the user was: the run chosen before the system closed the app
            val fromLink = linkRun; linkRun = null
            nav.find<Route.Map>()?.run?.let { key -> s.runs.pistes.firstOrNull { it.key == key }?.let { mapView.select(it, chosen = key == fromLink, via = "link"); Qa.log("restored run $key") } }
            Qa.log("scene ready")
        }
        castShadows(s)
        runOnUiThread { if (isDestroyed) return@runOnUiThread; qaPending?.let { qaPending = null; applyQaMap(it, sunDone = true) }; lastSkyMs = SystemClock.uptimeMillis(); ui.removeCallbacks(skyTick); ui.postDelayed(skyTick, SKY_EVERY_MS) }
        // new runs, lifts and videos from the site, if there are any: read at the next launch (data/SiteData.kt)
        // whatever goes wrong with a refresh, the app keeps the data it has (it never crashes over it)
        val refreshed = runCatching { siteData.refresh() }.getOrElse { Telemetry.handled(it); emptyMap() }
        Qa.log("data refresh ${refreshed.entries.joinToString { "${it.key} ${it.value}" }}")
    }

    /** The sun moves: light and shadows again every few minutes (unless the QA run pinned the time). */
    private val skyTick: Runnable = object : Runnable {
        override fun run() {
            val s = scene ?: return
            if (isDestroyed) return
            lastSkyMs = SystemClock.uptimeMillis()
            if (clockMs == null) {
                // light and shadows are the map's: with the map not on screen they wait for its next visit (refreshSkyOnMap)
                if (nav.top is Route.Map) refreshSky(s) else skyStale = true
            }
            ui.postDelayed(this, SKY_EVERY_MS)
        }
    }

    private var lastSkyMs = 0L
    /** The light and shadows are older than a tick: the map brings them up to date when it is next shown. */
    private var skyStale = false

    private fun refreshSky(s: MapScene) {
        skyStale = false
        inBackground { val note = placeSun(s, System.currentTimeMillis()); runOnUiThread { sunNote = note }; castShadows(s) }
    }

    /** The tick runs only while the app is on screen (15.11.2026): a phone in a pocket does not work out the sun. */
    override fun onStart() {
        super.onStart()
        io.github.pini236.skiapp.dayrec.upload.DayUpload.kick(this) // finished ski days, if any (never while recording)
        if (scene == null || clockMs != null) return
        ui.removeCallbacks(skyTick)
        ui.postDelayed(skyTick, (SKY_EVERY_MS - (SystemClock.uptimeMillis() - lastSkyMs)).coerceIn(0L, SKY_EVERY_MS))
    }

    /** Light: the sky over Gudauri at that time, as on the site: the sun by day, the moon at night (map/Sky.kt). */
    /** The mountain's light: now, or noon or 22:00 in Gudauri when the switch says day or night, as on the site (A-11). */
    private fun placeSun(s: MapScene, timeMs: Long): String {
        s.light = Sky.at(DayNight.lightTime(timeMs, dnMode))
        return s.light.note
    }

    private fun castShadows(s: MapScene) {
        val t2 = SystemClock.uptimeMillis()
        s.shadow = Sun.shadows(s.terrain, s.light.dir)
        Startup.shadowMs = SystemClock.uptimeMillis() - t2
        runOnUiThread {
            mapView.updateShadow()
            Qa.log("shadow ready · first frame ${Startup.firstFrameMs} · data ${Startup.dataMs} · mesh ${Startup.meshMs} · shadow ${Startup.shadowMs} ms")
        }
    }

    // ---- test hooks, debug builds only (app/android/qa/README.md): the emulator run drives the app with "qa." extras ----
    private fun handleQa(i: Intent?) {
        if (i == null || !Qa.enabled) return
        val keys = i.extras?.keySet()?.filter { it.startsWith("qa.") }.orEmpty()
        if (keys.isEmpty()) return
        // the group's starting point on the pretend server: none (a stranger), member (a guest in a group), admin
        i.getStringExtra("qa.group")?.let { DevServer.seed(rawGroupApi, it); accountPrefs.edit().clear().apply(); justJoined = false; Qa.log("group seed $it") }
        // the merging game's board (13.6): "near" (one swipe left from a whole snowman), or a new game
        i.getStringExtra("qa.merge")?.let { b ->
            val m = io.github.pini236.skiapp.game.Merge(kotlin.random.Random(7))
            if (b == "near") m.set(listOf(listOf(6, 6, -1, -1), listOf(4, 3, 2, 1), listOf(-1, -1, -1, -1), listOf(-1, -1, -1, -1))) else m.newGame()
            getSharedPreferences("merge", MODE_PRIVATE).edit().putString("save", m.save()).putInt("got", if (b == "near") 6 else 0).apply(); Qa.log("merge board $b")
        }
        // the ski school: every lesson open, or the lesson on the slope ended now
        i.getStringExtra("qa.school")?.let { a -> when (a) {
            "open" -> { io.github.pini236.skiapp.game.Bests.openAllLessons(this); Qa.log("school lessons open") }
            "finish" -> io.github.pini236.skiapp.game.SchoolQa.finish?.invoke()
        } }
        // the descent: the run started now, or skied to the bottom at once
        i.getStringExtra("qa.descent")?.let { a -> when (a) {
            "go" -> io.github.pini236.skiapp.game.DescentQa.go?.invoke()
            "bottom" -> io.github.pini236.skiapp.game.DescentQa.bottom?.invoke()
        } }
        // the snowball fight: every rung open, or the fight now won at once
        i.getStringExtra("qa.snowball")?.let { a -> when (a) {
            "open" -> { for (n in 1..io.github.pini236.skiapp.game.RUNGS.size) io.github.pini236.skiapp.game.Bests.setLevel(this, "snowball", n, 1); Qa.log("snowball rungs open") }
            "win" -> io.github.pini236.skiapp.game.SnowballQa.win?.invoke()
        } }
        i.getStringExtra("qa.yaniv")?.let { io.github.pini236.skiapp.games.yaniv.ui.YanivQa.ask = it; Qa.log("yaniv $it") }
        i.getStringExtra("qa.explain")?.let { io.github.pini236.skiapp.game.explain.ExplainQa.ask = it; Qa.log("explain $it") }
        i.getStringExtra("qa.tab")?.let { t -> when (t) {
            "map" -> nav.switchTo(Route.Map(nav.find<Route.Map>()?.run)); "games" -> nav.switchTo(Route.Games); "merge", "fresh", "school", "snowball", "descent", "yaniv", "explain" -> { nav.switchTo(Route.Games); nav.push(Route.Game(t)) }; "trip" -> nav.switchTo(Route.Trip)
            "home" -> nav.toStart()
            else -> Route.parse(t)?.let { nav.toStart(); nav.push(it) } ?: Qa.log("bad tab $t")
        } }
        i.getStringExtra("qa.stats")?.let { showStats = it != "off"; io.github.pini236.skiapp.redesign.KobiDiag.hidden = it == "off" }
        i.getStringExtra("qa.redesign")?.let { io.github.pini236.skiapp.redesign.Redesign.qa(it) }
        i.getStringExtra("qa.time")?.let { clockMs = Qa.gudauriTime(it); tick = nowMs() }
        i.getStringExtra("qa.status")?.let { pinStatus(it) }
        i.getStringExtra("qa.weather")?.let { pinWeather(it) }
        i.getStringExtra("qa.sheet")?.let { statusSheet = it == "on"; Qa.log("status sheet ${if (statusSheet) "open" else "closed"}") }
        i.getStringExtra("qa.forme")?.let { forMe = it == "on"; Qa.log("for me ${if (forMe) "on" else "off"}") }
        // the next meetup's reminder, now (the run cannot wait for the real quarter of an hour before)
        // the ski day's recorder (decision 76): the emulator run starts and stops it and reads back counts, never a place
        i.getStringExtra("qa.dayrec")?.let { a -> when (a) {
            "start" -> Qa.log("dayrec start result ${DayRec.start(this)}")
            "resume" -> Qa.log("dayrec resume result ${DayRec.store(this).unfinished()?.let { DayRec.start(this, it) } ?: "none"}")
            "startrun" -> Qa.log("dayrec start result ${DayRec.start(this, run = true)}")
            // "Record" as the button presses it: without the permission, the sheet before the system's question
            "ask" -> { Qa.log("dayrec ask"); record(false) }
            "stop" -> DayRec.stop(this)
            "finish" -> inBackground { DayRec.store(this).unfinished()?.let { DayRec.finishCut(this, it) } ?: Qa.log("dayrec nothing cut") }
            // a recorded day pushed to the app's folder (the test values of the reference tool), analysed as the service does at the end of a day
            "replay" -> inBackground { replayDayQa() }
            // the same day as one descent (the redesign's card when it ends, P04): the header says "run"
            "replayrun" -> inBackground { replayDayQa(run = true) }
            "live" -> DayRec.live.let { Qa.log("dayrec live ${if (it == null) "none" else "act=${it.act} runs=${it.runs?.size ?: 0} falls=${it.falls.size} max=${it.maxKmh != null}"}") }
            "feature" -> Qa.log("dayrec feature ${DayFeature.enabled(siteData.read("resorts.json"))}")
            "report" -> DayRec.store(this).days().forEach { f ->
                runCatching { DayLog.read(f) }.getOrNull()?.let { d ->
                    Qa.log("dayrec day points=${d.points.size} holes=${d.points.zipWithNext().count { (a, b) -> b.t - a.t > DayParams.GAP_MS }} resumes=${d.resumes} impacts=${d.events.count { it.optString("ev") == "impact" }} dropped=${d.dropped} cut=${d.cut} end=${d.endReason ?: "-"} " +
                        "speed=${d.points.count { it.speed != null }} acc=${d.points.count { it.speedAcc != null }} motion=${d.points.count { it.motion != null }} bytes=${f.length()} result=${DayStore.resultOf(f).isFile}")
                }
            }
            "wipe" -> { DayRec.store(this).deleteAll(); io.github.pini236.skiapp.dayrec.upload.DayUpload.deletedAll(this) }
            // the two windows for their shots (X01, X02), without a real cut day or a revoked permission
            "cut" -> cutDay = java.io.File(cacheDir, "qa-cut-day.jsonl")
            "uncut" -> cutDay = null
            // the recording card: accepted without a touch, or never answered; and a card for its shot (card:open, card:off)
            "accept" -> { DisclosureStore.accept(this); Qa.log("dayrec card accepted") }
            "unaccept" -> { DisclosureStore.forget(this); Qa.log("dayrec card forgotten") }
            "card:open" -> recCard = Disclosure.Card.OPEN
            "card:off" -> recCard = null
            // the checkpoints against the stand-in server, this many seconds apart (0: off)
            else -> if (a.startsWith("standin:")) io.github.pini236.skiapp.dayrec.upload.QaDayServer.use(this, a.removePrefix("standin:").toIntOrNull() ?: 0)
                else if (a.startsWith("blocked:")) recBlocked = a.removePrefix("blocked:").ifEmpty { null }
        } }
        // push (PU4): the alert as Firebase's message would make it, for the shot (qa.push <group id>)
        i.getStringExtra("qa.push")?.let { g -> io.github.pini236.skiapp.push.Push.show(this, g) }
        i.getStringExtra("qa.remind")?.let { Reminders.armed(this).minByOrNull { it.at }?.let { r -> Reminders.show(this, r) } ?: Qa.log("no reminder armed") }
        i.getStringExtra("qa.sentry")?.let { Telemetry.testCrashReport(it); inBackground { Telemetry.flush(); Qa.log("telemetry ${if (Telemetry.hasKeys) "keys" else "no keys"}, flushed") } }
        i.getStringExtra("qa.mode")?.let { m -> DayNight.Mode.entries.firstOrNull { it.name.equals(m, true) }?.let { dnMode = it } }
        // a trip for the run, from the script (never packed in the app: decision 27), or "none" for the guest's home
        i.getStringExtra("qa.trip")?.let { t -> if (t == "none") { trips.clear(); trip = null } else Trip.fromJson(t)?.let { trips.save(it); trip = it } ?: Qa.log("bad trip $t"); Qa.log("trip ${if (trip == null) "none" else "set"}") }
        Qa.log("intent ${keys.sorted()}")
        if (scene == null) qaPending = i else applyQaMap(i) // the rest needs the mountain
    }

    /** The emulator run's way to put a whole recorded day through the analysis: counts only, never a place (condition 1). */
    private fun replayDayQa(run: Boolean = false) {
        val src = java.io.File(getExternalFilesDir(null), "replay.jsonl")
        if (!src.isFile) { Qa.log("dayrec replay none"); return }
        val dst = DayRec.store(this).newFile(System.currentTimeMillis())
        if (!run) src.copyTo(dst, true)
        else src.bufferedReader().useLines { ls -> dst.bufferedWriter().use { w ->
            ls.forEachIndexed { i, l -> w.write(if (i == 0) org.json.JSONObject(l).put("mode", "run").toString() else l); w.newLine() } } }
        Qa.log("dayrec replay id ${dst.name.removePrefix("day-").removeSuffix(".jsonl")}")
        val t0 = android.os.SystemClock.elapsedRealtime()
        val out = runCatching { DayAnalysis.ensure(this, dst) }.onFailure { Qa.log("dayrec replay failed: ${it.javaClass.simpleName} ${it.message}") }.getOrNull()
        val r = out?.let { org.json.JSONObject(it.readText()) }
        val st = r?.optJSONObject("stats")
        Qa.log("dayrec replay analysis=${r?.optInt("analysis", -1)} segments=${r?.optJSONArray("segments")?.length()} descents=${st?.optInt("descents", -1)} " +
            "lifts=${st?.optInt("lifts", -1)} moments=${DayStore.momentsOf(dst).isFile} falls=${r?.optJSONArray("falls")?.length()} max=${st?.optDouble("max_kmh")} ms=${android.os.SystemClock.elapsedRealtime() - t0}")
        if (run && out != null) io.github.pini236.skiapp.redesign.Redesign.runDone(this, dst, "station", null)
    }

    private fun applyQaMap(i: Intent, sunDone: Boolean = false) {
        val s = scene ?: return
        if (i.hasExtra("qa.time") && !sunDone) {
            val ms = clockMs ?: return
            inBackground { val note = placeSun(s, ms); runOnUiThread { sunNote = note }; castShadows(s) }
        }
        i.getStringExtra("qa.face")?.let { body ->
            // turn to the sun or the moon, almost level, to see it over the ridges (after the new time's light is in)
            inBackground {
                runOnUiThread {
                    val d = if (body == "moon") s.light.moonDir else s.light.sunDir
                    val st = mapView.camera.state()
                    mapView.look(st.copy(yaw = -kotlin.math.atan2(d[0], -d[2]), pitch = io.github.pini236.skiapp.map.Moves.MIN_PITCH))
                    Qa.log("facing $body")
                }
            }
        }
        i.getStringExtra("qa.cam")?.let { c ->
            val v = Qa.parseCamera(c) ?: return@let Qa.log("bad camera $c")
            mapView.look(OrbitCamera.State(v[0], s.terrain.elev(v[0], v[1]), v[1], v[2], Math.toRadians(v[3].toDouble()).toFloat(), Math.toRadians(v[4].toDouble()).toFloat()))
        }
        i.getStringExtra("qa.mapview")?.let { io.github.pini236.skiapp.map.MapMode.qa = it }
        i.getStringExtra("qa.run")?.let { key ->
            if (key == "none") mapView.select(null)
            else s.runs.pistes.firstOrNull { it.key == key || it.name == key }?.let { mapView.select(it) } ?: Qa.log("no run $key")
        }
        if (i.getBooleanExtra("qa.fly", false)) mapView.postDelayed({ mapView.flyDown() }, 1500)
        i.getStringExtra("qa.gesture")?.let { GesturePlayer.play(mapView, it) }
    }

    override fun onPause() { ReplayController.foreground(false); super.onPause(); mapView.onPause() }
    override fun onResume() {
        super.onResume(); mapView.onResume()
        ReplayController.foreground(true)
        ReplayController.contentShown(nav.top.path, window.decorView)
        if (backgrounded) { backgrounded = false; Telemetry.event("app_open", mapOf("source" to (warmSource ?: "direct"), "cold" to false, "first_open" to false)) }
        warmSource = null
        pushStart()
    }

    /**
     * Push to admins (M-16): on every start the counts of requests waiting in the groups I run, and the device token on
     * the server while it should be there (push/Push.kt); without Firebase in the build only the counts.
     */
    private fun pushStart() {
        if (!groupApi.ready) return
        lifecycleScope.launch {
            val m = groupApi.me() ?: run { io.github.pini236.skiapp.push.Push.clear(); return@launch }
            val counts = runCatching { groupApi.adminPending() }.getOrNull()
            counts?.let { io.github.pini236.skiapp.push.Push.setAll(it) }
            withContext(Dispatchers.IO) { runCatching { io.github.pini236.skiapp.push.Push.refresh(this@MainActivity, m.registered, counts?.isNotEmpty() == true) } }
        }
    }

    override fun onStop() { super.onStop(); ui.removeCallbacks(skyTick); if (!isChangingConfigurations) { backgrounded = true; io.github.pini236.skiapp.dayrec.upload.DayUpload.kick(this) } }

    /** A language from the sheet (home or settings; null: by the phone): the app comes back in it (the phone recreates the screen). */
    private fun setLang(tag: String?) {
        Telemetry.event("lang_set", mapOf("lang" to (tag ?: "auto"), "previous" to Lang.current(resources).tag))
        Qa.log("lang set ${tag ?: "auto"}")
        Lang.set(this, tag)
    }

    /** The day and night switch (home, the invitation, settings): kept, measured, and the events after it carry the new mode. */
    private fun nextMode() = setMode(dnMode.next())

    /** A display mode picked by name (the new settings, R13), kept and measured as the switch does. */
    private fun setMode(m: DayNight.Mode) {
        dnMode = m; haptics.tick(.4f)
        getSharedPreferences("daynight", MODE_PRIVATE).edit().putString("mode", dnMode.name).apply()
        Telemetry.event("theme_set", mapOf("mode" to dnMode.name.lowercase()))
        Telemetry.setTheme(dnMode.name.lowercase())
        // the mountain's light and shadows follow the switch
        scene?.let { s -> inBackground { val note = placeSun(s, clockMs ?: System.currentTimeMillis()); runOnUiThread { sunNote = note }; castShadows(s) } }
    }
    override fun onDestroy() { super.onDestroy(); ui.removeCallbacks(skyTick); sounds.release(); mapView.release(); metricsThread.quitSafely(); loader.shutdownNow() }

    @Composable
    private fun App() {
        BackHandler(enabled = nav.canBack) { nav.back() }
        // the clock: Gudauri's hour for the sky and the countdown, once every half minute (or pinned by the QA run)
        LaunchedEffect(Unit) { repeatOnLifecycle(Lifecycle.State.STARTED) { tick = nowMs(); while (true) { delay(30_000); tick = nowMs() } } }
        // the notification permission is no longer asked when the app opens (15.11.2026): at the first "Record" (record()),
        // and at the first meetup ahead (group/GroupScreen.kt)
        val frame = remember(tick, dnMode) { DayNight.at(tick, dnMode) }
        val top = nav.top
        // the map is shown after a while without it: the light and shadows of the last ticks are brought up to date (the old ones stay until then)
        LaunchedEffect(top is Route.Map, scene) { val s = scene; if (top is Route.Map && s != null && skyStale && clockMs == null) refreshSky(s) }
        // Nav revokes permission BEFORE its stack changes. Resume only after the new public content commits.
        SideEffect { ReplayController.contentShown(top.path, window.decorView) }
        // the lift status now; on the mountain, closed lifts and runs (S1), and "only what's open for me"
        val lstat = remember(tick, report, liftNames) { LiftStatus(liftNames, report, tick) }
        val paint = remember(lstat.fresh, report, forMe, scene) {
            val runs = scene?.runs
            if (!lstat.fresh || runs == null) StatusPaint.NONE
            else StatusPaint(runs.pistes.filter { lstat.runOpen(it) == false }.map { it.key }.toSet(),
                runs.mainLifts.filter { lstat.isOpen(it.name.ifBlank { null }) == false }.map { it.name }.toSet(), forMe,
                runs.mainLifts.filter { lstat.isOpen(it.name.ifBlank { null }) == true }.map { it.name }.toSet())
        }
        // the group sign's line on home: my first group, read again each time home shows (A-27)
        var firstGroup by remember { mutableStateOf<Pair<String, Int>?>(null) }
        // me, for the pass's passenger (A-32): read again each time home shows (after signing in or out elsewhere)
        var me by remember { mutableStateOf(if (groupApi.ready) groupApi.me() else null) }
        LaunchedEffect(top) {
            if ((top == Route.Home || top == Route.About) && groupApi.ready) { me = groupApi.me(); if (top == Route.Home) { firstGroup = runCatching { groupApi.firstGroup() }.getOrNull(); if (firstGroup != null) sendBests() } }
        }
        // the account on the pass and on the settings' ski pass (A-32)
        val account = if (groupApi.ready) io.github.pini236.skiapp.home.Account(me, onManage = { if (!io.github.pini236.skiapp.redesign.Redesign.people(false)) nav.push(Route.Account) },
            onSignIn = { if (!io.github.pini236.skiapp.redesign.Redesign.people(true)) nav.push(Route.Account) },
            onSignOut = { lifecycleScope.launch { runCatching { groupApi.signOut() }; me = groupApi.me(); firstGroup = null; armReminders() } }) else null
        LaunchedEffect(paint) { mapView.setStatus(paint); if (paint !== StatusPaint.NONE) Qa.log("status on map: ${paint.closedLifts.size} lifts, ${paint.closedRuns.size} runs closed${if (paint.forMe) ", for me" else ""}") }
        // "opened since you checked": against the state the board showed last time, which is then kept
        val changes = remember(statusSheet, report) { if (statusSheet && lstat.fresh) lstat.changes(statusSource.before()) else emptyList() }
        LaunchedEffect(statusSheet, report) { if (statusSheet && lstat.fresh) statusSource.seen(lstat.snapshot()) }
        // status_view: once per visit to the map, after the first answer (docs/GROWTH.md)
        val onMap = top is Route.Map
        var statusViewed by remember(onMap) { mutableStateOf(false) }
        LaunchedEffect(onMap, statusLoaded) {
            if (onMap && statusLoaded && !statusViewed) {
                statusViewed = true
                Telemetry.event("status_view", if (lstat.fresh) mapOf("state" to "fresh", "open" to lstat.open, "total" to lstat.names.size) else mapOf("state" to if (report == null) "none" else "stale"))
            }
        }
        LaunchedEffect(statusSheet) { if (statusSheet) Qa.log("status board ${if (lstat.fresh) "live" else "snowy"}") }
        // screen_view with the contract's screen names (docs/GROWTH.md); a chosen run is run_open, not a screen. The way
        // into the groups (A1) is "signin" when nobody is signed in on this phone.
        // the ski day's entry points (round 29): only where the build and the site's data both allow it
        val dayUi = remember { DayFeature.visible(runCatching { siteData.read("resorts.json") }.getOrNull()) }
        // food and services near the stations (round 31): only when resorts.json lists "places" for the resort, and the file reads
        val places = remember {
            if (io.github.pini236.skiapp.places.Places.enabled(runCatching { siteData.read("resorts.json") }.getOrNull()))
                io.github.pini236.skiapp.places.Places.parse(runCatching { siteData.read("places.json") }.getOrNull()) else null
        }
        // useful places and MTA's cameras (canvas page svc): null when the file is missing or unreadable
        val services = remember { io.github.pini236.skiapp.services.Services.parse(runCatching { siteData.read("services.json") }.getOrNull()) }
        // the countdown to the opening and the ski-pass prices (rounds 39 and 40): the resort's own date and price list, read from the site's files
        val resortsJson = remember { runCatching { siteData.read("resorts.json") }.getOrNull() }
        val season = remember { io.github.pini236.skiapp.season.Season.parse(resortsJson) }
        val seasonSeen = remember { io.github.pini236.skiapp.season.SeasonSeen(this@MainActivity) }
        val seenOpen = remember { seasonSeen.open() } // what this phone saw before this launch: the move is told against it
        val seasonToday = Instant.ofEpochMilli(tick).atZone(season?.tz ?: io.github.pini236.skiapp.season.Season.DEFAULT_TZ).toLocalDate()
        val seasonState = remember(season, seasonToday, lstat.fresh, lstat.anyOpen) { io.github.pini236.skiapp.season.Season.decide(season, seasonToday, lstat.fresh, lstat.anyOpen, seenOpen) }
        LaunchedEffect(season, seasonState.kind) { if (season != null && seasonState.kind == io.github.pini236.skiapp.season.Season.Kind.COUNTDOWN) seasonSeen.remember(season.open) }
        val prices = remember {
            if (io.github.pini236.skiapp.skipass.Prices.enabled(resortsJson)) io.github.pini236.skiapp.skipass.Prices.parse(runCatching { siteData.read("prices.json") }.getOrNull()) else null
        }
        val skipDays = trip?.skiDayCount()?.takeIf { it > 0 }
        val skipEntry = remember(prices, seasonToday, skipDays) {
            if (prices == null || !prices.valid(seasonToday)) null else prices.daily(false)?.let { d ->
                val q = skipDays?.let { prices.price(it, false) }
                io.github.pini236.skiapp.season.SkipassEntry(if (q != null) skipDays else null, q?.total, d)
            }
        }
        LaunchedEffect(dayUi) {
            if (dayUi && !DayRec.recording) cutDay = withContext(kotlinx.coroutines.Dispatchers.IO) { DayRec.store(this@MainActivity).unfinished() }
        }
        val screen = when (top) {
            Route.Home -> "home"; is Route.Map -> "map"; is Route.Meet -> "meet"; Route.Games -> "games"; Route.Trip -> "trip"
            // the licenses are a part of about (the contract has no screen for them)
            Route.About, Route.Licenses, is Route.License -> "about"
            is Route.Game -> "game:" + top.name
            is Route.Group -> if (top.id == null && groupApi.me() == null) "signin" else "group"
            Route.GroupNew, is Route.GroupInvite, is Route.TripFor -> "group"
            is Route.Join, Route.JoinCode, is Route.Reclaim -> "join"
            Route.Account -> "account"
            Route.Day -> "day"
            is Route.DayOf, is Route.Replay, Route.Days -> "day"
            else -> null
        }
        LaunchedEffect(screen) {
            if (screen != null) Telemetry.event("screen_view", if (screen.startsWith("game:")) mapOf("screen" to "game", "game" to screen.removePrefix("game:")) else mapOf("screen" to screen))
        }
        // the whole app goes dark at night, as the site does; the spike's map and game keep their day colours
        // the game keeps its day colours; the map follows the day and night switch, as on the site (A-11)
        val spike = top is Route.Game
        // the merging game is a blue evening whatever the hour, and the snowball fight and the descent a blue sky; Yaniv and the explaining
        // game sit on their dark printed cloth (review C1): light icons over all of them
        val evening = top == Route.Game("merge") || top == Route.Game("snowball") || top == Route.Game("descent") ||
            top == Route.Game("yaniv") || top == Route.Game("explain")
        val view = LocalView.current
        SideEffect { WindowCompat.getInsetsController(window, view).isAppearanceLightStatusBars = !evening && (spike || !frame.dark) }
        SkiTheme(dark = frame.dark) {
          androidx.compose.runtime.CompositionLocalProvider(io.github.pini236.skiapp.weather.LocalWeather provides
              remember(forecast, tick) { io.github.pini236.skiapp.weather.WeatherNow(forecast, Instant.ofEpochMilli(tick)) },
              io.github.pini236.skiapp.places.LocalPlaces provides places,
              io.github.pini236.skiapp.services.LocalServices provides services) {
            Box(Modifier.fillMaxSize().background(if (spike) Palette.snow else Ski.colors.snow)) {
                cutDay?.let { f ->
                    val resume: () -> Unit = {
                        cutDay = null
                        val r = DayRec.start(this@MainActivity, resume = f)
                        if (r == DayRec.Start.Started || r == DayRec.Start.Already) { if (nav.top !is Route.Day) nav.push(Route.Day) } else record(false)
                    }
                    val close: () -> Unit = { cutDay = null; inBackground { DayRec.finishCut(this@MainActivity, f) } }
                    // the new design's X01 over the mountain; otherwise today's
                    if (!io.github.pini236.skiapp.redesign.Redesign.cutDay(frame.dark, resume, close))
                        io.github.pini236.skiapp.dayrec.ui.CutDayDialog(onResume = resume, onClose = close)
                }
                recBlocked?.let { kind ->
                    val settings: () -> Unit = {
                        recBlocked = null
                        val i = if (kind == "off") android.content.Intent(android.provider.Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                        else android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.fromParts("package", packageName, null))
                        runCatching { startActivity(i) }; Unit
                    }
                    val dismiss: () -> Unit = { recBlocked = null }
                    // the new design's X02; otherwise today's
                    if (!io.github.pini236.skiapp.redesign.Redesign.blocked(kind, frame.dark, settings, dismiss))
                        io.github.pini236.skiapp.dayrec.ui.BlockedSheet(kind, onSettings = settings, onDismiss = dismiss)
                }
                farRec?.let { (lat, lon, single) ->
                    io.github.pini236.skiapp.redesign.Redesign.far(frame.dark, lat, lon,
                        onSample = { farRec = null; nav.push(Route.DayOf(io.github.pini236.skiapp.dayrec.SampleDay.ID)) },
                        onAnyway = { farRec = null; recordNow(single, anyway = true) },
                        onDismiss = { farRec = null })
                }
                RecCard(dayUi)
                // under the new mountain the old screens are not read aloud (the designer's condition before the store)
                Box(Modifier.fillMaxSize().then(if (io.github.pini236.skiapp.redesign.Redesign.covering) Modifier.clearAndSetSemantics {} else Modifier)) {
                when (top) {
                    // the store and test builds have no old home: under the mountain only its sky (nothing to flash
                    // before the mountain draws); the emulator's runs still drive the old screens there
                    Route.Home -> if (!BuildConfig.DEBUG && io.github.pini236.skiapp.redesign.Redesign.on()) Box(Modifier.fillMaxSize().background(androidx.compose.ui.graphics.Color(0xFF9DB6D8))) else HomeScreen(trip, frame, dnMode, LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()), haptics, sounds, status = lstat, group = firstGroup,
                        onLang = ::setLang,
                        onMode = ::nextMode,
                        record = dayUi,
                        opening = io.github.pini236.skiapp.season.OpeningView.of(season, seasonState, seasonToday),
                        lateOpen = if (seasonState.kind == io.github.pini236.skiapp.season.Season.Kind.NO_INFO) season?.open else null,
                        skipass = skipEntry,
                        account = account,
                        onTrip = { t -> keepTrip(t); Qa.log("trip saved") },
                        go = { a ->
                            haptics.tick(.4f)
                            if (a == HomeAction.STATUS) statusSheet = true
                            if (a == HomeAction.PRIVACY) { openPrivacy(); return@HomeScreen }
                            if (a == HomeAction.RECORD) { record(false); return@HomeScreen }
                            if (a == HomeAction.DAYS) { nav.push(Route.Days); return@HomeScreen }
                            nav.push(when (a) {
                                HomeAction.MAP, HomeAction.STATUS -> Route.Map(nav.find<Route.Map>()?.run)
                                HomeAction.MEET -> Route.Meet()
                                HomeAction.GAMES -> Route.Games
                                HomeAction.GROUP -> Route.Group()
                                HomeAction.ABOUT -> Route.About
                                HomeAction.TRIP -> Route.Trip
                                HomeAction.SKIPASS -> Route.Skipass
                                HomeAction.PRIVACY, HomeAction.RECORD, HomeAction.DAYS -> Route.Home
                            })
                        })
                    Route.Trip -> TripForm(trip, LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()).toLocalDate(), onSave = { t -> keepTrip(t); Qa.log("trip saved"); nav.back() },
                        onDelete = { keepTrip(null); Qa.log("trip deleted"); nav.back() }, onCancel = { nav.back() })
                    is Route.Meet -> {
                        LaunchedEffect(Unit) {
                            // its own thread: the loader may still be casting the map's shadows
                            askRelief()
                        }
                        // from a group's page, a new meetup goes back to that group (Q8)
                        val fromGroup = (nav.routes.getOrNull(nav.routes.size - 2) as? Route.Group)?.id
                        MeetScreen(meetPlan, scene?.runs, relief, trip, tick, top,
                            save = if (groupApi.ready) MeetSave(groupApi, fromGroup, after = ::armReminders) { id -> nav.back(); if (nav.top is Route.Group) nav.replaceTop(Route.Group(id, GroupTab.MEETUPS.key)) } else null,
                            onRoute = { r -> if (nav.top is Route.Meet && nav.top != r) nav.replaceTop(r) },
                            onOnMap = { st -> nav.push(Route.Map(nav.find<Route.Map>()?.run)); mapView.showLift(st.ends.first().lift.id) },
                            onBack = { nav.back() })
                    }
                    is Route.Group -> if (!groupApi.ready) SoonScreen(stringResource(R.string.app_sign_group), stringResource(R.string.app_soon_group)) { nav.back() }
                        else if (top.id == null) GroupHub(groupApi, onGroup = { id -> nav.replaceTop(Route.Group(id, GroupTab.FLIGHTS.key)) }, onMany = { nav.replaceTop(Route.Account) }) { changes ->
                            GroupEntryScreen(groupApi, changes = changes, onBack = { nav.back() },
                                onCode = { c -> nav.push(if (InviteCode.isCode(c) || InviteCode.isToken(c)) Route.Join(c) else Route.JoinCode) },
                                onCreate = { nav.push(Route.GroupNew) }, signInGoogle = ::signInGoogle, onPrivacy = ::openPrivacy)
                        }
                        else GroupScreen(groupApi, top.id, GroupTab.of(top.tab), frame, trip, LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()),
                            justJoined = justJoined, saveOffers = accountPrefs.getInt("save_offers", 0),
                            station = { key -> meetPlan?.byId?.get(key) },
                            spot = { m -> val plan = meetPlan; val at = m.at.atOffset(Meet.GUDAURI); val hm = "%02d:%02d".format(at.hour, at.minute)
                                Preset.entries.firstOrNull { p -> p.time == hm && plan?.preset(p)?.id == m.station } },
                            onOpenMeetup = { m -> val at = m.at.atOffset(Meet.GUDAURI); nav.push(Meet.route(m.station, at.toLocalTime(), at.toLocalDate())) },
                            onMeetups = ::armReminders,
                            onTab = { nav.replaceTop(Route.Group(top.id, it.key)) }, onBack = { nav.toStart() },
                            onInvite = { nav.push(Route.GroupInvite(top.id)) }, onNewMeetup = { nav.push(Route.Meet()) }, onEditTrip = { nav.push(Route.Trip) },
                            onFillNew = { uid -> nav.push(Route.TripFor(top.id, uid)) },
                            onMyTrip = { t -> keepTrip(t) }, onLeft = { nav.toStart() }, signInGoogle = ::signInGoogle,
                            onSaveOffered = { justJoined = false; accountPrefs.edit().putInt("save_offers", accountPrefs.getInt("save_offers", 0) + 1).apply() })
                    Route.GroupNew -> NewGroupScreen(groupApi, trip, LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()).toLocalDate(), onCancel = { nav.back() },
                        onCreated = { id -> nav.back(); if (nav.top is Route.Group) nav.replaceTop(Route.Group(id, GroupTab.FLIGHTS.key)) else nav.push(Route.Group(id, GroupTab.FLIGHTS.key)) })
                    is Route.GroupInvite -> InviteScreen(groupApi, top.id) { nav.back() }
                    is Route.TripFor -> {
                        // an admin fills in a flight for a member, or fixes one an admin entered (A-20): the same form, filled
                        // with that flight, sent to the group (set_member_trip)
                        val member by produceState<Pair<String, Trip?>?>(null, top) {
                            value = runCatching { groupApi.group(top.group).members.firstOrNull { it.userId == top.user } }.getOrNull()?.let { it.name to it.trip } ?: ("…" to null)
                        }
                        val name = member?.first
                        val r = rememberRunner()
                        if (member != null) key(member) { TripForm(member?.second, LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()).toLocalDate(),
                            onSave = { t -> r.run { groupApi.setMemberTrip(top.group, top.user, t); Qa.log("member trip saved"); nav.back() } },
                            onDelete = {}, onCancel = { nav.back() },
                            title = stringResource(R.string.group_trip_for, name ?: "…"), intro = stringResource(R.string.app_g_fill_new_sub), footer = { ErrorLine(r) }, canDelete = false) }
                    }
                    Route.JoinCode -> CodeScreen("", onBack = { nav.back() }) { c -> nav.replaceTop(Route.Join(c)) }
                    is Route.Join -> InvitedScreen(groupApi, top.code, frame, dnMode, onMode = ::nextMode, onAbout = { nav.push(Route.About) },
                        onBack = { nav.back() }, onTypeCode = { nav.replaceTop(Route.JoinCode) }, onReclaim = { nav.push(Route.Reclaim(top.code)) },
                        onJoined = { id, guest -> justJoined = guest; nav.toStart(); nav.push(Route.Group(id, GroupTab.FLIGHTS.key)) })
                    is Route.Reclaim -> ReclaimScreen(groupApi, top.code, onBack = { nav.back() }, signInGoogle = ::signInGoogle) { id ->
                        nav.toStart(); nav.push(Route.Group(id, GroupTab.FLIGHTS.key))
                    }
                    Route.Account -> AccountScreen(groupApi, onBack = { nav.back() }, signInGoogle = ::signInGoogle,
                        onGroup = { id -> nav.push(Route.Group(id, GroupTab.FLIGHTS.key)) }) { nav.toStart(); armReminders() }
                    // the games page (13.6, the site's #games, GP2), and the games the app has
                    Route.Games -> {
                        // UX pass part 6: "משחקים" on the new mountain; the group's table only for a member
                        var myGroups by androidx.compose.runtime.remember { androidx.compose.runtime.mutableStateOf<List<io.github.pini236.skiapp.group.GroupSummary>>(emptyList()) }
                        androidx.compose.runtime.LaunchedEffect(Unit) { if (groupApi.ready) myGroups = runCatching { groupApi.myGroups() }.getOrDefault(emptyList()) }
                        val grp = myGroups.firstOrNull()
                        if (!io.github.pini236.skiapp.redesign.Redesign.games(dnMode, haptics, onOpen = { g -> nav.push(Route.Game(if (g == "alias") "explain" else g)) }, tableName = grp?.name,
                                onTable = grp?.let { gg -> { nav.push(Route.Group(gg.id, GroupTab.SCORES.key)) } }) {
                                // back from the menu's games returns to the menu
                                io.github.pini236.skiapp.redesign.Redesign.reopenMenu = io.github.pini236.skiapp.redesign.Redesign.gamesFromMenu
                                io.github.pini236.skiapp.redesign.Redesign.gamesFromMenu = false
                                nav.back() })
                            GamesScreen(appGames(), onOpen = { g -> haptics.tick(.4f); nav.push(Route.Game(g)) }) { nav.back() }
                    }
                    Route.Game("merge") -> MergeScreen(haptics, onBack = { nav.back() }) { sendBests() }
                    Route.Game("fresh") -> FreshSnowScreen(haptics, onBack = { nav.back() }) { sendBests() }
                    Route.Game("school") -> SchoolScreen(haptics, onBack = { nav.back() }) { sendBests() }
                    Route.Game("snowball") -> io.github.pini236.skiapp.game.SnowballScreen(haptics, onBack = { nav.back() }, onBest = { sendBests() })
                    // the explaining game: Hebrew only (the games page lists it only then); the route guards itself too
                    // Yaniv and אליאס: the game's cloth rises from its tile over the games page (board PL1), and back runs it down
                    Route.Game("explain") -> io.github.pini236.skiapp.games.ClothRiseHost("alias", onBack = { nav.back() }, art = { io.github.pini236.skiapp.redesign.ArtAlias(it) }) { back ->
                        io.github.pini236.skiapp.game.explain.ExplainScreen(haptics, onBack = back) }
                    Route.Game("yaniv") -> io.github.pini236.skiapp.games.ClothRiseHost("yaniv", onBack = { nav.back() }, art = { io.github.pini236.skiapp.redesign.ArtYaniv(it) }) { back ->
                        io.github.pini236.skiapp.games.yaniv.ui.YanivEntry(haptics, onBack = back) }
                    Route.Game("descent") -> io.github.pini236.skiapp.game.DescentScreen(profiles, haptics, onBack = { nav.back() }, onBest = { sendBests() })
                    Route.About -> AboutScreen(BuildConfig.VERSION_NAME, onPrivacy = ::openPrivacy, onSupport = ::openSupport, account = account, mode = dnMode, onMode = ::nextMode,
                        lang = Lang.current(resources), onLang = ::setLang,
                        onResetBests = { Bests.reset(this@MainActivity); Qa.log("bests reset") }, onLicenses = { nav.push(Route.Licenses) }) { nav.back() }
                    Route.Licenses -> io.github.pini236.skiapp.home.LicensesScreen(onOpen = { nav.push(Route.License(it)) }) { nav.back() }
                    is Route.License -> io.github.pini236.skiapp.home.LicenseScreen(top.name) { nav.back() }
                    Route.Day -> {
                        val liftName = { id: String -> scene?.runs?.lifts?.firstOrNull { it.id == id }?.name ?: id }
                        val runName = { k: String -> scene?.runs?.pistes?.firstOrNull { it.key == k }?.title ?: k }
                        val onEnded: (java.io.File?) -> Unit = { f ->
                            // the day ended outside this screen (Stop in the notification): the same place as the screen's own Stop
                            if (nav.top == Route.Day) {
                                val id = f?.name?.removePrefix("day-")?.removeSuffix(".jsonl")
                                if (id != null) nav.replaceTop(Route.DayOf(id)) else nav.back()
                            }
                        }
                        val onStop: () -> Unit = {
                            // the day that ends is shown at once; its screen waits for the recorder to close it
                            val id = DayRec.current?.name?.removePrefix("day-")?.removeSuffix(".jsonl")
                            DayRec.stop(this@MainActivity)
                            if (id != null) nav.replaceTop(Route.DayOf(id)) else nav.back()
                        }
                        // the test build's redesign (round 4) records on the mountain; the store build, today's screen
                        val onMountain = io.github.pini236.skiapp.redesign.Redesign.live(scene, dnMode, haptics, liftName, runName, ::switchRecording, onStop, onEnded,
                                liftState = { n -> lstat.isOpen(n)?.let { it to lstat.reason(n) } },
                                onSample = { nav.replaceTop(Route.DayOf(io.github.pini236.skiapp.dayrec.SampleDay.ID)) }) { nav.back() }
                        if (!onMountain)
                            io.github.pini236.skiapp.dayrec.ui.DayLiveScreen(liftName = liftName, runName = runName, runs = scene?.runs,
                                onSwitch = ::switchRecording, onBack = { nav.back() }, onEnded = onEnded, onStop = onStop)
                        // the test build's counter (frames, missed frames) and the recorder's pulse, over today's live screen, for a
                        // screenshot; not over the redesign's live screen, where it sat on "looking for satellites" (Pini, 25.11.2026).
                        // The diagnostic log goes on as it is.
                        if (showStats && !onMountain) StatsBar(false, Modifier.align(Alignment.BottomStart).padding(bottom = 100.dp))
                    }
                    Route.Skipass -> io.github.pini236.skiapp.skipass.SkipassScreen(prices, skipDays, seasonToday) { nav.back() }
                    Route.Days -> if (!io.github.pini236.skiapp.redesign.Redesign.days(dnMode, haptics, onOpen = { id -> nav.push(Route.DayOf(id)) }, scene = scene, onRecord = { record(false) }) { nav.back() })
                        io.github.pini236.skiapp.dayrec.ui.DaysScreen(onOpen = { id -> nav.push(Route.DayOf(id)) }) { nav.back() }
                    is Route.DayOf -> {
                        val sample = top.id == io.github.pini236.skiapp.dayrec.SampleDay.ID
                        val dayFile = if (sample) io.github.pini236.skiapp.dayrec.SampleDay.file(this@MainActivity) else DayRec.store(this@MainActivity).newFile(top.id.toLong())
                        // the test build's redesign (round 4) draws the day on the mountain; the store build, today's screen
                        if (!io.github.pini236.skiapp.redesign.Redesign.day(dayFile, sample, scene, dnMode, haptics, onAgain = { nav.back(); record(true) }, onSample = { nav.push(Route.DayOf(io.github.pini236.skiapp.dayrec.SampleDay.ID)) }) { nav.back() })
                            io.github.pini236.skiapp.dayrec.ui.DayViewScreen(dayFile, scene?.runs, sample, onReplay = { nav.push(Route.Replay(top.id)) }) { nav.back() }
                    }
                    is Route.Replay -> io.github.pini236.skiapp.dayrec.ui.ReplayScreen(mapView,
                        if (top.id == io.github.pini236.skiapp.dayrec.SampleDay.ID) io.github.pini236.skiapp.dayrec.SampleDay.file(this@MainActivity) else DayRec.store(this@MainActivity).newFile(top.id.toLong())) { nav.back() }
                    else -> {
                        MapScreen(mapView, scene, videos = videos, ms = MapStatus(lstat, changes, LiftStatus.inSeason(LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()).monthValue),
                            forMe, { on -> forMe = on; Telemetry.event("status_only_open", mapOf("on" to on)); Qa.log("for me ${if (on) "on" else "off"}") },
                            statusSheet, { open -> statusSheet = open }), dark = frame.dark, relief = relief, askRelief = ::askRelief,
                            onRecord = if (dayUi) ({ record(false) }) else null)
                        // on the map the counter sits under the bar of the view switch and the lift status, and from above
                        // (no 3D to count) it is not shown
                        if (showStats && (top is Route.Game || !io.github.pini236.skiapp.map.MapMode.top))
                            StatsBar(top !is Route.Game, Modifier.align(Alignment.TopStart).then(if (top is Route.Game) Modifier else Modifier.padding(top = 128.dp)))
                        // the way home, over the mountain or the game
                        Box(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(6.dp).background(Color(0xE6FFFFFF))) {
                            BackLink(stringResource(R.string.nav_home), { nav.back() }, Palette.glacier)
                        }
                    }
                }
                }
                // the redesign POC (decisions 83, 84): in the test build the app opens on the new mountain; nothing in the store build
                with(io.github.pini236.skiapp.redesign.Redesign) { Host(top == Route.Home, dnMode, haptics, scene, lstat,
                    LiftStatus.inSeason(LocalDateTime.ofInstant(Instant.ofEpochMilli(tick), ZoneId.systemDefault()).monthValue), forMe, { forMe = it },
                    io.github.pini236.skiapp.home.Around(
                        io.github.pini236.skiapp.meet.MeetHere(meetPlan, trip, if (groupApi.ready) MeetSave(groupApi, null, after = ::armReminders) {} else null,
                            if (rawGroupApi is LiveGroupApi) Sync.of(this@MainActivity, Bests.GAMES) else null),
                        trip, { t -> keepTrip(t); Qa.log("trip saved") },
                        account?.let { a -> io.github.pini236.skiapp.home.Passenger(a.me?.name ?: a.me?.let { "?" }) { if (a.me == null) a.onSignIn() else a.onManage() } },
                        sounds, { nav.push(Route.Trip) }, prices, seasonToday,
                        io.github.pini236.skiapp.season.OpeningView.of(season, seasonState, seasonToday),
                        if (seasonState.kind == io.github.pini236.skiapp.season.Season.Kind.NO_INFO) season?.open else null,
                        if (groupApi.ready) io.github.pini236.skiapp.home.People(groupApi, ::signInGoogle, ::openPrivacy, ::openSupport,
                            onLicenses = { nav.push(Route.Licenses) }, onLang = ::setLang, mode = dnMode, onMode = ::setMode,
                            onResetBests = { Bests.reset(this@MainActivity); Qa.log("bests reset") }, onGame = { g -> nav.push(Route.Game(g)) },
                            onMeetups = ::armReminders, onTripForm = { nav.push(Route.Trip) }, onChanged = ::armReminders,
                            version = BuildConfig.VERSION_NAME, onMyTrip = { t -> keepTrip(t) }, onDays = { nav.push(Route.Days) }, onTripFor = { g, u -> nav.push(Route.TripFor(g, u)) }) else null, videos = videos,
                        onRecord = if (dayUi) ({ record(false) }) else null, onGames = { nav.switchTo(Route.Games) }, games = appGames().size)) }
            }
          }
        }
    }

    /** The spike's instruments: frames per second, missed frames, refresh rate and start-up times. */
    @Composable
    private fun StatsBar(gl: Boolean, modifier: Modifier) {
        var line by remember { mutableStateOf("") }
        LaunchedEffect(gl) {
            var n = 0
            while (true) {
                val now = System.nanoTime()
                val st = (if (gl) glStats else uiStats).snapshot(refreshHz, now)
                val frames = if (st.active) "${st.fps.toInt()} פריימים · החמצות ${"%.1f".format(st.jankPct)}% · הגרוע ${st.worstMs.toInt()} מ״ש" else "במנוחה"
                val extra = if (gl) " · ${if (mapView.msaa) "החלקה 4×" else "בלי החלקה"} · $sunNote" else ""
                val rec = if (DayRec.recording) {
                    val last = DayRec.lastFixAt
                    "\nהקלטה: ${if (last > 0) "קריאה אחרונה לפני ${(System.currentTimeMillis() - last) / 1000} שנ׳" else "עוד אין קריאה"} · ${DayRec.fixCount} קריאות · ${if (DayRec.single) "ירידה אחת" else "כל היום"}"
                } else ""
                line = "${refreshHz.toInt()}Hz · $frames$extra\nפתיחה ${Startup.firstFrameMs} · נתונים ${Startup.dataMs} · רשת ${Startup.meshMs} · צל ${Startup.shadowMs} מ״ש · ${haptics.level}$rec"
                if (n++ % 4 == 0) Qa.log("stats ${if (gl) "map" else "ui"} · ${line.replace('\n', ' ')}")
                // while recording, the screen's figures go to the diagnostic log every 10 seconds (what the live screen costs on this phone)
                if (n % 20 == 0 && DayRec.recording) Diag.log("dayrec screen ${if (st.active) "${st.fps.toInt()}fps jank ${"%.1f".format(st.jankPct)}% worst ${st.worstMs.toInt()}ms" else "idle"} · route ${nav.top.let { it::class.simpleName }}")
                delay(500)
            }
        }
        Text(line, modifier.statusBarsPadding().padding(4.dp).background(Color(0xB313233A)).padding(horizontal = 6.dp, vertical = 2.dp),
            fontFamily = Plex, fontSize = 11.sp, lineHeight = 14.sp, color = Color.White)
    }
}
