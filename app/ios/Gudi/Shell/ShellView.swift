import SwiftUI
import GudiData
import GudiDomain

/// The mountain-first shell (I3, decision 91): the mountain is the screen, and everything else sits on it in glass: the top pill, the
/// "me" button, the dock with the menu, the menu sheet, the first-run hints and the far-from-the-mountain card. Behind `ShellFlag`
/// until Pini sees it on his iPhone. The stage is the picture stage (`MountainStage`); the live one (I2b) swaps in when it merges.
struct ShellView: View {
    @Bindable var model: AppModel
    let date: Date
    let lang: Lang
    let mode: DayNight.Mode
    let onLang: (Lang?) -> Void
    @State private var shell = ShellState()
    @State private var stage: PictureStageModel?
    @State private var frames: [String: CGRect] = [:]
    @State private var langSheet = false
    @State private var where_: WhereAmI?
    /// My groups as last read (nil while loading: the tile never says "none" before the answer, A-107).
    @State private var groups: [GroupSummary]?
    @State private var runSpot: CGRect?
    @Environment(\.openURL) private var openURL
    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            // the mountain, always filling the screen under every sheet
            Group {
                if let s = stage { PictureStageView(model: s) } else { g.surf.ignoresSafeArea() }
            }
            .accessibilityHidden(shell.menuOpen)

            // a veil under the menu sheet (day .22, night .36)
            if shell.menuOpen {
                Color.black.opacity(scheme == .dark ? 0.36 : 0.22).ignoresSafeArea().onTapGesture { shell.menuOpen = false }
                    .transition(.opacity)
            }

            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    TopPillView(lifts: lifts, liftsDate: model.opening(date).map { shortDateText($0.open, lang) }, weather: weather, compact: compactWeather,
                                onLifts: { model.statusSheet = true; model.go(.map()) }, onWeather: { model.go(.map()) })
                    MeButton(signedIn: false) { model.go(.about) }.hintTarget("me")
                }
                .padding(.horizontal, 12).padding(.top, 8)
                if let far = shell.far {
                    FarCard(seen: far) { shell.far = nil }
                        .padding(.horizontal, 12).padding(.top, 8)
                        .transition(.opacity)
                } else if let w = where_, let runs = model.runs, let words = whereWords(w.state, runs: runs) {
                    WhereBox(words: words) { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }
                        .padding(.horizontal, 12).padding(.top, 8)
                        .transition(.opacity)
                }
                Spacer(minLength: 0)
                if !shell.menuOpen {
                    Dock(runsCount: namedRuns, recording: isRecording,
                         onMenu: openMenu, onRuns: { model.go(.map()) }, onRecord: { model.go(.record) })
                        .padding(.horizontal, 12).padding(.bottom, 8)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: shell.far)
            .accessibilityHidden(false)

            // the dot: only inside the model, never a marker stuck to the rim (A-064)
            if let w = where_, case let .fixed(fix, x, y, _, _, _) = w.state, fix != .outside, let st = stage, let p = st.toScreen(x: x, y: y, up: 0) {
                Circle().fill(Color(red: 0.18, green: 0.48, blue: 1)).frame(width: 16, height: 16)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: Color(red: 0.18, green: 0.48, blue: 1).opacity(0.35), radius: 7)
                    .position(p).allowsHitTesting(false).accessibilityHidden(true)
            }
            if !shell.menuOpen {
                MapColumn(locateOn: where_?.on == true) { where_?.toggle(); Fx.shared.tick() }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 12).padding(.bottom, 84)
            }

            // first-run hints, once, when the mountain is quiet
            HintOverlay(key: HintRules.mountainKey, steps: HintRules.mountain, frames: runSpot.map { frames.merging(["run": $0]) { $1 } } ?? frames,
                        ready: hintsAllowed && HintRules.ready(drawn: stage?.drawn == true, quietView: stage.map { !$0.awayFromHome() } ?? false,
                                                               sheetOpen: shell.menuOpen || langSheet, recording: isRecording, fromLink: false),
                        again: shell.again)
        }
        .coordinateSpace(name: "shell")
        .onPreferenceChange(HintFramesKey.self) { frames = $0 }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $shell.menuOpen) {
            MenuSheet(info: menuInfo, onTrip: { shell.menuOpen = false; model.go(.trip) }, onTile: tile,
                      onAccount: { shell.menuOpen = false; model.go(.groups(.account)) },
                      onSettings: { shell.menuOpen = false; model.go(.about) },
                      onLang: { langSheet = true })
                .presentationDetents([.fraction(0.68), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(g.surf)
                .presentationBackgroundInteraction(.disabled)
                .sheet(isPresented: $langSheet) { LangSheet(onPick: { onLang($0); langSheet = false }) }
        }
        .onChange(of: where_?.state) { _, st in
            // outside the model: no dot, no camera move, only how far and which way (NM1); anything else clears the card
            if case let .fixed(fix, x, y, _, _, _)? = st, fix == .outside {
                let p = FarRules.latLon(x: x, y: y)
                shell.far = ShellState.FarSeen(lat: p.lat, lon: p.lon, at: Date())
            } else { shell.far = nil }
        }
        .sheet(isPresented: Binding(get: { where_?.asking == true }, set: { if !$0 { where_?.asking = false } })) {
            AskSheet(onGo: { where_?.ask() }, onLater: { where_?.asking = false }).presentationDetents([.medium])
        }
        .onReceive(NotificationCenter.default.publisher(for: .hintsAgain)) { _ in shell.again += 1 }
        .onChange(of: shell.menuOpen) { _, open in if open { Task { groups = await GroupService.shared.myGroups().byStart() } } }
        .onChange(of: stage?.drawn == true) { _, d in if d { runSpot = hintRunSpot() } }
        .task { await load() }
        .task { await qaStart() }
    }

    // MARK: pieces

    /// The screenshots keep the hints out of every shot but `shell:hint`; a real run always allows them.
    private var hintsAllowed: Bool {
        #if DEBUG
        let q = ShellFlag.qa
        return q.name != "shell" || q.arg == "hint"
        #else
        return true
        #endif
    }

    /// Hint 1 (A-068): a named blue run near the centre of the screen; none on the screen: the step is skipped.
    private func hintRunSpot() -> CGRect? {
        guard let st = stage, st.size.width > 0 else { return nil }
        let c = CGPoint(x: st.size.width / 2, y: st.size.height / 2)
        let near = (model.runs?.pistes ?? []).filter { $0.color == "blue" && $0.named }.compactMap { p -> (CGPoint, Double)? in
            guard let pt = st.spotOf(key: p.key), pt.x > 40, pt.x < st.size.width - 40, pt.y > 140, pt.y < st.size.height - 160 else { return nil }
            return (pt, hypot(pt.x - c.x, pt.y - c.y))
        }.min { $0.1 < $1.1 }
        return near.map { CGRect(x: $0.0.x - 22, y: $0.0.y - 22, width: 44, height: 44) }
    }

    private func openMenu() { Fx.shared.tick(0.3); shell.menuOpen = true }

    private func tile(_ t: MenuSheet.Tile) {
        shell.menuOpen = false
        switch t {
        case .skipass: model.go(.skipass)
        case .group: model.go(.group)
        case .games: model.go(.games)
        case .days: model.go(.days)
        case .lifts: model.statusSheet = true; model.go(.map())
        }
    }

    /// The 1.0 build's recorder is an empty stand-in, so the flag exists only with `DAYREC`.
    private var isRecording: Bool {
        #if DAYREC
        model.dayRecorder?.recording == true
        #else
        false
        #endif
    }

    private var namedRuns: Int { model.runs?.pistes.filter { $0.named }.count ?? 0 }

    private var lifts: TopPill.Lifts {
        let s = model.status
        let status = s.report != nil && !s.names.isEmpty
            ? TopPill.Status(fresh: s.fresh, total: s.names.count, open: s.open, wind: s.names.filter { s.reason($0) == "wind" }.count) : nil
        let o = model.opening(date)
        let opening = o.map { TopPill.Opening(kind: $0.kind == .openingDay ? .openingDay : .countdown, days: $0.days, progress: Float($0.progress), postponed: $0.postponed) }
        let hour = Int(Forecast.local(Int64(date.timeIntervalSince1970 * 1000)).time.prefix(2)) ?? 12
        return TopPill.lifts(status: status, opening: opening, lateOpen: model.lateOpen(date) != nil, localHour: hour)
    }

    private var weather: TopPill.Weather? {
        let w = model.weather(date)
        guard let f = w.usable, let n = f.now("village", at: w.local) else { return nil }
        let hour = Int(w.local.prefix(2)) ?? 12
        let pre = lifts.kind == .count || lifts.kind == .late || lifts.kind == .noData && model.season != nil
        // the forecast carries no weather code yet: a missing code reads as clear by day (TopPill.cond)
        return TopPill.weather(temp: n.temp, gust: n.gust, snow24: n.snow24, code: nil, hour: hour, preSeason: pre, snowAhead: nil)
    }

    private var compactWeather: Bool { TopPill.compactWeather(fontScale: dts.isAccessibilitySize ? 1.4 : 1, liftsChars: TopPill.liftsChars(lifts)) }

    /// The trip tile's line: the flight and the ski days, or nothing (then the tile asks to add the flight).
    private var tripLine: String? {
        guard let t = model.trip else { return nil }
        let dates = shortDateText(t.out.date, lang) + (t.ret.map { " – " + shortDateText($0.date, lang) } ?? "")
        return model.skiDays.map { S.appVillTripDates(count: $0, dates: dates) } ?? dates
    }

    private var groupLine: String {
        guard let g = groups else { return "" }
        switch g.count {
        case 0: return S.appMenuGrpNone
        case 1: return g[0].name
        default: return S.appVillGrpN(count: g.count)
        }
    }

    private var menuInfo: MenuSheet.Info {
        let st = model.status
        let temp = weather.map { "\($0.temp)°" } ?? ""
        let liftsLine: String
        if let o = model.opening(date), lifts.kind == .count {
            liftsLine = S.appMenuLiftsPre(count: o.days, date: shortDateText(o.open, lang))
        } else if st.fresh, !st.names.isEmpty {
            liftsLine = S.appMenuLiftsNow(open: "\(st.open)", total: "\(st.names.count)", temp: temp)
        } else { liftsLine = S.statusBarNoRecent }
        let entry = model.skipassEntry(date)
        let skipass = entry.map { e in e.total.map { S.appVillPassTrip(count: e.days ?? 1, price: "\($0)") } ?? S.appVillPassDay(price: "\(e.daily)") }
        return MenuSheet.Info(tripLine: tripLine, groupLine: groupLine, skipassLine: skipass, liftsLine: liftsLine, showSkipass: entry != nil,
                              showDays: model.dayRecorder != nil, daysLine: S.appMenuDaysNone, signedIn: false, langName: lang.name)
    }

    // MARK: stage and QA

    private func load() async {
        if where_ == nil, let runs = model.runs, let url = model.terrainURL {
            let t = await Task.detached { (try? Data(contentsOf: url)).flatMap { try? Terrain.parse($0) } }.value
            if let t { where_ = WhereAmI(runs: runs, terrain: t) }
        }
        guard stage == nil, let url = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
              let c = (try? Data(contentsOf: url)).flatMap({ try? PeakContract.parse($0) }) else { return }
        let meta = Dictionary(uniqueKeysWithValues: (model.runs?.pistes ?? []).map { ($0.key, $0) })
        stage = PictureStageModel(contract: c, meta: meta, mode: mode, forcedLight: UserDefaults.standard.string(forKey: "qa.light"))
    }

    /// The screenshots' states (DEBUG only): `shell:menu`, `shell:far`, `shell:hint`.
    private func qaStart() async {
        #if DEBUG
        try? await Task.sleep(for: .milliseconds(600))
        switch ShellFlag.qa.arg {
        case "menu": shell.menuOpen = true
        case "far": shell.far = ShellState.FarSeen(lat: 32.0853, lon: 34.7818, at: Date())
        default: break
        }
        #endif
    }
}
