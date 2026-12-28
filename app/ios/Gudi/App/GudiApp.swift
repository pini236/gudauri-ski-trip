import SwiftUI
import GudiData
import GudiDomain

/// The app's entry (stage 13.8): the texts and the language (decision 47), the site's data, and the screens.
@main
struct GudiApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase
    /// The first app_open of this process is a cold one (docs/GROWTH.md).
    @State private var opened = false
    /// Push (M-16): the system hands the APNs device token to this delegate.
    @UIApplicationDelegateAdaptor(PushAppDelegate.self) private var pushDelegate

    init() {
        CrashReporting.apply() // first: it must be up before anything that can crash
        DayUploadCenter.markSince()
        RecordStart.launched()
        if let url = Bundle.main.url(forResource: "strings", withExtension: "json", subdirectory: "Data"),
           let data = try? Data(contentsOf: url) {
            try? Strings.shared.load(data)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                // every finished ski day enters the skier's history by itself (DayRec/MomentsStore.swift)
                .modifier(DayCounting(model: model))
                // the summary so far during a recording (DayRec/Upload, off until the server takes it)
                .modifier(DayCheckpointing(model: model))
                .task {
                    Reminders.attach(model)
                    // finished ski days to the server, apart from the recorder (GudiDomain's DayUploader)
                    DayUploadCenter.shared.start(recorder: model.dayRecorder)
                    // a new record goes to the group's table (via the write queue when there is no signal)
                    Bests.onRecord = { _, _ in Task { await GroupService.shared.sendBests() } }
                    await GroupService.shared.sendBests()
                    await model.pollStatus()
                }
                .onOpenURL { url in
                    // app_open's source: a link the app or the site shared (utm_medium=share), or any other link
                    Telemetry.shared.opened(by: Measure.source(of: url))
                    if MeetLink.parse(url: url.absoluteString)?.station != nil { Telemetry.shared.event("meet_link_open") }
                    // an invitation (/j/<token>, /join/<code>, #join/<code>) opens the shell's invitation sheet; anything else the map or meeting point
                    if let code = GroupService.inviteCode(for: url) { model.path = []; model.pendingInvite = code } else { model.open(url) }
                }
        }
            .onChange(of: phase) { _, p in
                model.isActive = p == .active
                switch p {
                case .active:
                    Task { await GroupService.shared.flush() }
                    // push (M-16): the permission, the requests waiting in my groups, and a fresh token while allowed
                    Task { await PushCenter.shared.refresh() }
                    DayUploadCenter.shared.kick()
                    let cold = !opened
                    if cold { Telemetry.shared.start(); model.dayRecorder?.launched() } else { Telemetry.shared.retry() }
                    model.dayRecorder?.moved(front: true)
                    // a moment later, so the link or the reminder that opened the app has arrived (onOpenURL, the
                    // notification's delegate) and app_open carries it
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(600))
                        Telemetry.shared.appOpen(cold: cold)
                    }
                    if cold { Telemetry.shared.resolveChannel(); Telemetry.shared.screen("home") }
                    opened = true
                case .background:
                    Telemetry.shared.flush(); model.dayRecorder?.flush(); model.dayRecorder?.moved(front: false)
                    // also on the way out (as Android): a day just finished, with a little background time
                    DayUploadCenter.shared.kick()
                default: break
                }
            }
    }
}

/// Home, and the screens it leads to in a navigation stack (back with the system's edge swipe).
struct RootView: View {
    @Bindable var model: AppModel
    @AppStorage("dayNight") private var modeRaw = DayNight.Mode.auto.rawValue
    /// A language chosen in the app (empty: the phone's, decision 47).
    @AppStorage("lang") private var langRaw = ""
    @Environment(\.openURL) private var openURL

    var body: some View {
        let mode = DayNight.Mode(rawValue: modeRaw) ?? .auto
        // the sky changes by the minute; the whole app goes dark with it (the site's data-theme)
        TimelineView(.periodic(from: .now, by: 60)) { t in
            let date = model.clock(t.date)
            let now = Int64(date.timeIntervalSince1970 * 1000)
            let frame = DayNight.at(now, mode)
            let lang = Lang(rawValue: langRaw) ?? Lang.auto(Locale.preferredLanguages)
            let _ = { Strings.shared.lang = lang }()
            let _ = Telemetry.shared.set(lang: lang.rawValue, langSource: langRaw.isEmpty ? "auto" : "manual", theme: mode.rawValue)
            let ski = Ski(colors: SkiColors(p: frame.dark ? .night : .day), type: SkiType(lang: lang))
            NavigationStack(path: $model.path) {
                ShellView(model: model, date: date, lang: lang, mode: mode, onLang: { setLang($0, lang) }).gudiColors(night: frame.dark)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { r in
                    Group {
                        switch r {
                        case .map(let run): MapScreen(run: run)
                        // the meeting point: a grid of day and hour blocks, signs and the meeting card, all at fixed sizes
                        case .meet(let station): MeetScreen(station: station).fixedType()
                        // the games page follows Dynamic Type (one column at an accessibility size, the shared tile fixture; design
                        // review IP3); the games themselves keep their art and play fields at fixed sizes
                        case .games: GamesScreen()
                        case .game(let id): GameScreen(id: id).fixedType()
                        case .group: GroupScreen()
                        case .trip: TripFormScreen(live: true)
                        case .skipass: SkipassScreen(prices: model.prices, tripDays: model.skiDays, today: model.seasonToday(date))
                        case .record, .days, .others, .day, .daySample, .replay, .replaySample, .story, .storySample, .storyDate, .replayDate, .records: dayRecScreen(r)
                        case .groups(let g): GroupFlow(route: g)
                        }
                    }
                    .background(ski.colors.snow)
                }
            }
            // the DEBUG-only QA screens (the kit sheet, the picture stage): App/QARoutes.swift, one line per route
            .overlay { QARoutes.overlay(snow: ski.colors.snow) }
            .onChange(of: model.path) { old, new in
                if new.count > old.count, let r = new.last {
                    if r.isDayRec || r == .skipass { return }
                    if case .game(let g) = r { Telemetry.shared.screen("game", ["game": g]) } else { Telemetry.shared.screen(r.screenName) }
                } else if new.isEmpty { Telemetry.shared.screen("home") }
            }
            .tint(ski.colors.ink)
            .id(lang)
            .onAppear { model.rememberSeason(date) }
            .environment(model)
            .environment(\.ski, ski)
            .environment(\.layoutDirection, lang.rtl ? .rightToLeft : .leftToRight)
            .preferredColorScheme(frame.dark || GameChrome.shared.forceDark ? .dark : .light)
            // the app follows Dynamic Type up to AX2 (board IP5); the old screens draw their text at fixed sizes and
            // the new parts scale (GudiText); the screenshots can pin one (qa flag text=xxxl)
            .dynamicTypeSize(qaTextSize.map { $0...$0 } ?? (.xSmall ... .accessibility2))
        }
    }

    private var qaTextSize: DynamicTypeSize? {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "qa.text") ?? "" {
        case "xl": .xLarge
        case "xxl": .xxLarge
        case "xxxl": .xxxLarge
        case "ax2": .accessibility2
        case "ax3": .accessibility3
        // the screenshots run (it has a qaRoute) draws at the default size ("Large") unless a flag says otherwise, so the
        // shots do not depend on the simulator's own text size setting
        default: UserDefaults.standard.string(forKey: "qaRoute") != nil ? .large : nil
        }
        #else
        return nil
        #endif
    }

    private func setLang(_ l: Lang?, _ previous: Lang) {
        langRaw = l?.rawValue ?? ""
        let now = l ?? Lang.auto(Locale.preferredLanguages)
        Telemetry.shared.event("lang_set", ["lang": now.rawValue, "previous": previous.rawValue])
    }
}
