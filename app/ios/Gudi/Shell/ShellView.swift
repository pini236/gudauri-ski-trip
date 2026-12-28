import SwiftUI
import Metal
import GudiData
import GudiDomain

/// The mountain-first shell (I3, decision 91): the mountain is the screen, and everything else sits on it in glass: the top pill, the
/// "me" button, the dock with the menu, the menu sheet, the first-run hints and the far-from-the-mountain card. Always on.
/// The stage is the picture stage (`MountainStage`); the live one (I2b) swaps in when it merges.
struct ShellView: View {
    @Bindable var model: AppModel
    let date: Date
    let lang: Lang
    let mode: DayNight.Mode
    let onLang: (Lang?) -> Void
    @State private var shell = ShellState()
    /// The one path the picture and the live model swap by (A-037): never both on the GPU.
    @StateObject private var swapper = StageSwapper()
    @State private var contract: PeakContract?
    @State private var stageReady = false
    @State private var screen: CGSize = .zero
    /// The dock's height as drawn (it grows with the text): the button column stands above it.
    @State private var dockHeight: CGFloat = 64
    /// Where the top pill ends on the screen: the picture's names stay under it (AX2 pill over Bidara).
    @State private var pillBottom: CGFloat = 0
    /// The same edge from the window top: the picture stage ignores the safe area, so its points are window points.
    @State private var pillBottomGlobal: CGFloat = 0
    /// What the poll below reads from the stage (it is not observable: the live model draws on its own).
    @State private var away = false
    @State private var north = 0.0
    @State private var drawn = false
    /// QA: the global top of the stage view and of the WN layer; the readout prints their gap (I-W7: it was the top safe inset)
    @State private var qaStageY: Double = 0
    @State private var qaLayerY: Double = 0
    @State private var onKobi = false
    /// The user's choice (the switch in the button column); a moment of the live model (`shell.temp`) does not change it.
    @AppStorage("stage.live") private var liveChosen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The controls' frames as measured on the screen (global), and the shell's own origin on it: `frames` is in the shell's space,
    /// physical in both layout directions (a named space is mirrored in Hebrew; the spotlight was).
    @State private var rawFrames: [String: CGRect] = [:]
    @State private var shellOrigin: CGPoint = .zero
    @Environment(\.layoutDirection) private var layoutDir
    /// WN: the item drawn chosen: the open WN card, else the shelf's middle card when it is a WN item.
    private var wnSelected: String? {
        if let c = shell.wnCard { return c }
        guard shell.shelf, let m = shell.shelfMid, WnRules.isWn(m) else { return nil }
        return WnRules.itemId(m)
    }
    /// WN: where the free screen ends for the marks: above the shelf, a card or a station's sheet (half the screen), or the dock.
    private var wnFreeBottom: Double {
        let h = Double(screen.height)
        // the shelf's panel, chips and cards reach about 55 percent of the screen (seen in the wn shots), above its camera band
        if shell.shelf { return h * 0.55 }
        if shell.wnCard != nil || shell.run != nil || shell.station != nil { return h * 0.5 }
        return h - 110
    }
    /// WN: while the shelf is up the routes of its lens are lit and the rest quiet (none lit outside a WN lens).
    private func wnLit(_ wn: WhatsNew.Data, _ d: RunsData) -> Set<String> {
        guard let l = shell.wnLens else { return [] }
        return Set(WnRules.lensKeys(wn, l, pistes: Set(d.byKey.keys)).filter(WnRules.isWn).map(WnRules.itemId))
    }
    /// A rectangle in the shell's physical space as the overlays place it: they draw from the trailing edge in Hebrew, so the
    /// rectangle is reflected there (the hint spotlight and the shelf's travelling surface were mirrored in he).
    private func drawn(_ r: CGRect) -> CGRect {
        layoutDir == .rightToLeft ? CGRect(x: screen.width - r.maxX, y: r.minY, width: r.width, height: r.height) : r
    }
    private var frames: [String: CGRect] { rawFrames.mapValues { $0.offsetBy(dx: -shellOrigin.x, dy: -shellOrigin.y) } }
    @State private var langSheet = false
    /// The days tile's line by the list by date's count (nil while that is off, or without a day).
    @State private var daysLine: String?
    @State private var where_: WhereAmI?
    /// My groups as last read (nil while loading: the tile never says "none" before the answer, A-107).
    @State private var groups: [GroupSummary]?
    /// The members of my first group, for the group tile's "n friends" line (nil until read).
    @State private var firstGroupMembers: Int?
    /// The meetup the reminders' question is asked for (U01), then the phone's own question.
    @State private var askMeetup: String?
    @State private var farRec: ShellState.FarSeen?
    @State private var livePaint = LivePaint()
    /// QA only (`shell:rec-*`): forces the record start windows, the search page and the recording page without a recorder.
    @State private var qaRec: String?
    /// The way to every recording from the mountain: the card with the line on what is saved with us, then the recorder.
    @State private var recStart = RecordStart()
    @State private var farAnyway = false
    @State private var runSpot: CGRect?
    /// The runs part's data (I4): the shelf's runs, lift bottoms, run shapes; built once the terrain is parsed.
    @State private var runsData: RunsData?
    @State private var videos: [Video] = []
    /// The runs button's window: the crop of the hero picture of the light now (only the crop is kept, never the whole picture).
    /// The meetup flags shown now (the phone's copy of my groups' meetups, read again every half minute).
    @State private var rotateHint = false
    @State private var flagInputs: [MeetFlags.In] = []
    @State private var heroCrop: CGImage?
    @State private var heroNight = false
    private let heroPictures = StagePictures()
    @Environment(\.openURL) private var openURL
    @Environment(\.ski) private var ski
    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    /// Group live location (M-15): my shares, the members' points and the pill.
    @State private var live = LiveLoc.shared

    var body: some View {
        pushEffects(stageEffects(sheetsAndAsks(layers)))
            // Android's search page: until the first location the day shows only the pulse (the day's clock starts at the first fix)
            .overlay {
                if let rec = model.dayRecorder, case .recording(let since, _) = rec.state, rec.last == nil {
                    SearchPage(began: since) { rec.stop() }
                } else if qaRec == "search" {
                    SearchPage(began: Date().addingTimeInterval(-40)) {}
                } else if qaRec == "page" {
                    ZStack {
                        DayPaintLayerQA()
                        VStack { DayTopRow(since: Date().addingTimeInterval(-754), oneDescent: false).padding(.horizontal, 12).padding(.top, 8); Spacer() }
                        DaySpeedPage(kmh: 47, dayBest: 64, placeText: "Tatra 2", runRef: "2", runColor: runPlate("red"), probably: true, outside: false, weak: false, onFinish: {})
                    }
                }
            }
    }

    private var layers: some View {
        ZStack {
            // the mountain, always filling the screen under every sheet
            ZStack {
                g.surf.ignoresSafeArea()
                if swapper.kind == .live, let m = swapper.live { LiveStageView(model: m).ignoresSafeArea().modifier(QAOrigin(y: $qaStageY)) }
                else if swapper.kind == .picture, let p = swapper.picture { PictureStageView(model: p).modifier(QAOrigin(y: $qaStageY)) }
                // the leaving stage's last frame, over the coming one until it has drawn (StageSwapper)
                if let snap = swapper.snapshot {
                    Image(decorative: snap, scale: 1).resizable().scaledToFill()
                        .frame(width: max(screen.width, 1), height: max(screen.height, 1)).clipped()
                        .opacity(swapper.snapshotOpacity).ignoresSafeArea().allowsHitTesting(false)
                }
            }
            .environment(\.stageTopClear, pillBottomGlobal)
            // round 5: any touch on the mountain pauses the "new this season" tour (the gesture is on only while it plays)
            .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in shell.wnTour.pause() },
                                 including: shell.wnTour.playing ? .all : .none)
            .accessibilityHidden(shell.menuOpen)

            // a veil under the menu sheet (day .22, night .36)
            if shell.menuOpen {
                Color.black.opacity(scheme == .dark ? 0.36 : 0.22).ignoresSafeArea().onTapGesture { shell.menuOpen = false }
                    .transition(.opacity)
            }

            VStack(spacing: 0) {
                if !shell.food, shell.sheet != .skipass, !dayPage {
                HStack(alignment: .center, spacing: 8) {
                    TopPillView(lifts: lifts, liftsDate: model.opening(date).map { shortDateText($0.open, lang) }, weather: weather, compact: compactWeather,
                                onLifts: { if lifts.kind == .count, model.season != nil { shell.sheet = .season } else { shell.sheet = .lifts } }, onWeather: { shell.sheet = .weather })
                    MeButton(signedIn: false) { Fx.shared.tick(0.3); shell.sheet = .me }.hintTarget("me")
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12).padding(.top, 8)
                .background(GeometryReader { geo in Color.clear
                    .onChange(of: geo.frame(in: .named("shell")).maxY, initial: true) { _, y in pillBottom = y }
                    .onChange(of: geo.frame(in: .global).maxY, initial: true) { _, y in pillBottomGlobal = y } })
                }
                // group live location (GL5): the sharing pill, always on screen while the app sends; above the cameras chip
                if live.hasPill, !shell.food, shell.sheet != .skipass, !dayPage, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen {
                    HStack {
                        LivePill(live: live, night: scheme == .dark,
                                 onOpen: { Fx.shared.tick(0.3); live.modeGroup = nil; shell.sheet = .liveMode },
                                 onSettings: { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } })
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12).padding(.top, 4)
                }
                if let n = live.notice, !shell.food, !dayPage {
                    HStack {
                        Button { live.notice = nil } label: {
                            GudiText(n, 13, 600).foregroundStyle(g.ink).padding(.horizontal, 14).frame(minHeight: 36)
                                .background(Capsule().fill(g.surf)).overlay(Capsule().stroke(g.line, lineWidth: 1)).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12).padding(.top, 4).transition(.opacity)
                    .task { try? await Task.sleep(for: .seconds(8)); live.notice = nil }
                }
                // the cameras chip (SC10), under the pill at the start side: opens the cameras mode
                if !shell.food, shell.sheet != .skipass, !dayPage, shell.run == nil, !shell.shelf, shell.station == nil,
                   let svc = model.services, !svc.shownCams.isEmpty {
                    HStack { CamsChip(on: false, state: camsState, night: scheme == .dark) { Fx.shared.tick(0.3); shell.svc = 2; shell.food = true }; Spacer(minLength: 0) }
                        .padding(.horizontal, 12).padding(.top, 4)
                }
                if let far = shell.far {
                    FarCard(seen: far) { shell.far = nil }
                        .padding(.horizontal, 12).padding(.top, 8)
                        .transition(.opacity)
                } else if let w = where_, let runs = model.runs, let words = whereWords(w.state, runs: runs) {
                    WhereBox(words: words) { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }
                        .padding(.horizontal, 12).padding(.top, 8)
                        .transition(.opacity)
                }
                if !dayPage, let s = (ShellRecord.since(model.dayRecorder) ?? shell.recQA) {
                    HStack { ShellRecordPill(since: s) { shell.finishSheet = true }; Spacer(minLength: 0) }
                        .padding(.horizontal, 12).padding(.top, 8).transition(.opacity)
                }
                if rotateHint, swapper.kind == .picture, canLive {
                    StageRotateHint(onGo: { rotateHint = false; choosePhoto(false) }, onOff: { rotateHint = false })
                        .padding(.horizontal, 12).padding(.top, 8).transition(.opacity)
                }
                if shell.temp != nil, shell.temp != "tour", swapper.kind == .live, !shell.food {
                    HStack { Spacer(minLength: 0); TempTag() }
                        .padding(.horizontal, 12).padding(.top, 8).transition(.opacity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            // the ski pass page is open: nothing of the top rows shows through it (I-34)
            .opacity(shell.sheet == .skipass ? 0 : 1).allowsHitTesting(shell.sheet != .skipass)
            .animation(.easeInOut(duration: 0.2), value: shell.far)
            // VoiceOver reads the pill and the cards first, then the buttons, then the dock (the hint, when up, before all)
            .accessibilityElement(children: .contain)
            .accessibilitySortPriority(5)

            // the dot: only inside the model, never a marker stuck to the rim (A-064)
            if let w = where_, case let .fixed(fix, x, y, _, _, _) = w.state, fix != .outside, let st = swapper.stage, let p = st.toScreen(x: x, y: y, up: 0) {
                Circle().fill(Color(red: 0.18, green: 0.48, blue: 1)).frame(width: 16, height: 16)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: Color(red: 0.18, green: 0.48, blue: 1).opacity(0.35), radius: 7)
                    .position(p).allowsHitTesting(false).accessibilityHidden(true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea()
            }
            // new this season (WN, decision 110): the approximate routes, the "new" marks and the chosen route's tag, on both stages
            // I-W7 (Pini 15.12, Kobi 3 drawn wrong on the painted picture): while the swap's snapshot of the leaving stage is up, or the coming
            // stage has not drawn, the stage's projection is not the picture under it, so nothing of the layer is drawn then
            if let d = runsData, let wn = model.whatsNew, let st = swapper.stage, swapper.snapshot == nil, drawn, !shell.food, !shell.film.active {
                WnRouteLayer(lines: WnLines(wn, runs: d), stage: st, selected: wnSelected,
                             lit: shell.shelf && shell.wnCard == nil ? wnLit(wn, d) : nil, showTag: shell.shelf || shell.wnCard != nil,
                             screenW: Double(screen.width), freeBottom: wnFreeBottom,
                             tour: shell.shelf && shell.wnLens == .new && shell.wnCard == nil ? shell.wnTour : nil)
                    // I-W7 (Pini 15.12, Tatra 3 and the snow off their runs on the live model): both stages draw edge to edge and
                    // answer `toScreen` in full-screen points; this layer drew from the safe area's top, so every line, star and
                    // tag sat one top inset (59 to 62 pt) low. It now draws in the stages' own space.
                    .ignoresSafeArea()
                    .modifier(QAOrigin(y: $qaLayerY))
                    .accessibilitySortPriority(2)
                #if DEBUG
                // QA `shell:wnprobe` / `wnliveprobe`: the real Tatra 1 drawn through this same space in thin red, to lie on the
                // stage's own Tatra 1 (the proof that the layer and the stage share one space)
                if QARoute.qa.arg.hasSuffix("probe"), let t1 = d.piste("Tatra 1") {
                    Canvas { ctx, _ in
                        for sg in t1.segs where sg.g.count >= 2 {
                            var path = Path(), first = true
                            for q in sg.g {
                                guard let p = st.toScreen(x: Geo.x(q[1]), y: Geo.y(q[0]), up: 0) else { continue }
                                if first { path.move(to: p); first = false } else { path.addLine(to: p) }
                            }
                            ctx.stroke(path, with: .color(.red), lineWidth: 1.5)
                        }
                    }
                    .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
                }
                #endif
            }
            if let q = shell.qaTap {
                Circle().stroke(Color.red, lineWidth: 2).frame(width: 18, height: 18).position(q)
                    .allowsHitTesting(false).accessibilityHidden(true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea()
            }
            // qa only: the tour stop's framing by numbers (C-1), under the top pill, for the screenshot
            if let f = shell.qaFrame {
                Text(f + String(format: " space %+.1f", qaLayerY - qaStageY) + (shell.qaPace.map { " pace " + $0 } ?? "")).font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(.black)
                    .padding(3).background(Color.white.opacity(0.85))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(.top, 102).padding(.leading, 4)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            if shell.film.active { ShellFilmDot(film: shell.film, stageNow: { swapper.stage }) }
            if let d = runsData, shell.run != nil || shell.wnCard != nil || shell.shelf || shell.flight.ms > 0 || shell.station != nil, !shell.menuOpen {
                ShellRunLayer(data: d, shell: shell, videos: videos, topTemp: weather?.temp, stage: swapper.stage,
                              stageNow: { swapper.stage }, weather: model.weather(date), screenH: screen.height)
                    .padding(.horizontal, 8).padding(.bottom, 8)
                    .accessibilitySortPriority(3)
            }
            // L-2, L-3: the chosen lift's name flag, the shelf's run name pill, the edge chip and the Kobi compass over the shelf
            // I-W7: the flags and the edge chip are placed from `toScreen` too: the stages' full-screen space
            if let d = runsData { ShellMapLabels(data: d, shell: shell, stage: swapper.stage, screen: screen).ignoresSafeArea().accessibilitySortPriority(3) }
            // A-121: the button's own surface travels into the shelf's strip panel (nothing travels with reduced motion)
            if !reduceMotion, shell.shelf || shell.flight.ms > 0, shell.run == nil, shell.station == nil, !shell.menuOpen,
               let from = shell.flight.button, let to = shell.flight.panel {
                FlightGhost(ms: shell.flight.ms, from: drawn(from), to: drawn(to), crop: heroCrop, night: heroNight, word: S.appRunsButton)
            }
            if let d = runsData, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen {
                ShellMeetFlagLayer(data: d, flags: MeetFlags.pick(flagInputs, now: date, known: ShellMeetFlags.known(flagInputs.map(\.station), data: d)),
                                   stage: swapper.stage) { f in
                    Fx.shared.tick(0.3)
                    if let path = GroupService.meetPath(station: f.station, at: f.at) { model.go(.meet(station: path)) }
                }
                // the stage answers toScreen in full-screen points (see WnRouteLayer, I-W7): drawn from the safe area's top, every
                // flag sat one top inset low
                .ignoresSafeArea()
            }
            // group live location (GL5, GL7, GL11): the members who share with me, as their circles with first names
            if live.hasPill, !shell.food, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen, !dayPage {
                LiveMembersLayer(live: live, stage: swapper.stage, screen: screen, topClear: max(pillBottomGlobal + 8, 100), bottomClear: 120,
                                 chosen: shell.liveChosen,
                                 onChoose: { p in shell.liveChosen = p.id; live.modeGroup = p.group; shell.sheet = .liveMode },
                                 onStack: { shell.liveChosen = nil; shell.sheet = .liveMode })
                    .ignoresSafeArea()
                    .accessibilitySortPriority(1)
            }
            if swapper.kind == .picture, shell.temp == nil, !shell.food, runsData == nil || (shell.run == nil && !shell.shelf && shell.station == nil), !shell.menuOpen, !away {
                ShellKobiTag(stage: swapper.stage, width: screen.width) { Fx.shared.tick(0.3); shell.temp = "kobi" }
                    .accessibilitySortPriority(2)
            }
            if dayPage, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen { DayPaintLayer(stage: swapper.stage, paint: livePaint) }
            if isRecording, let rec = model.dayRecorder, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen { ShellDayLiveLayer(recorder: rec, data: runsData, onSee: { model.go(.day($0)) }, onFinish: { rec.stop() }) }
            switch shell.dayEnd {
            case .noDescent(let u)? where DaysByDate.on:
                OtherEnd(elapsed: u.elapsed, located: u.located, inResort: u.located ? u.inResort : nil, away: u.away, when: S.appEmptyWhen(time: u.endClock), later: false,
                         onBack: { shell.dayEnd = nil }, onSample: { shell.dayEnd = nil; model.go(.daySample) },
                         onDelete: {
                             if let e = (try? DayStore(dir: DayRecorder.folder))?.days().first(where: { $0.start == u.start }) { DayStore.deleteDay(e) }
                             shell.dayEnd = nil
                         })
                    // the dock stays over this screen: at large text the buttons scroll clear of it
                    .contentMargins(.bottom, dockHeight + 8, for: .scrollContent)
                    .background(.ultraThinMaterial).transition(.opacity)
                    .escapeAction { shell.dayEnd = nil }
            case .noDescent(let u)?:
                NoDescentEnd(elapsed: u.elapsed, endClock: u.endClock, located: u.located, inResort: u.inResort,
                             onBack: { shell.dayEnd = nil }, onSample: { shell.dayEnd = nil; model.go(.daySample) })
                    .background(.ultraThinMaterial).transition(.opacity)
                    .escapeAction { shell.dayEnd = nil }
            case .runDone(let r)?:
                // normal size: a scroll view anchored at the bottom (130 pt keeps clear of the pill). At large text the buttons are pinned
                // to the card bottom above the dock and only the content scrolls
                if dts.isAccessibilitySize {
                    RunDoneCard(runName: r.name, kmh: r.kmh, minutes: r.minutes, km: r.km, avgKmh: r.avgKmh, dropM: r.dropM, why: r.why, gapMinutes: r.gapMinutes,
                                onAgain: { shell.dayEnd = nil; if let rec = model.dayRecorder { recStart.begin(rec, oneDescent: true) } },
                                onFilm: { shell.dayEnd = nil; model.go(.replay(r.start)) },
                                onShare: { shell.dayEnd = nil; model.go(.story(r.start)) }, pinned: true)
                        .padding(.horizontal, 8).padding(.bottom, dockHeight + 8)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .padding(.top, max(pillBottom + 8, 130)).transition(.opacity)
                        .escapeAction { shell.dayEnd = nil }
                } else {
                ScrollView {
                    RunDoneCard(runName: r.name, kmh: r.kmh, minutes: r.minutes, km: r.km, avgKmh: r.avgKmh, dropM: r.dropM, why: r.why, gapMinutes: r.gapMinutes,
                                onAgain: { shell.dayEnd = nil; if let rec = model.dayRecorder { recStart.begin(rec, oneDescent: true) } },
                                onFilm: { shell.dayEnd = nil; model.go(.replay(r.start)) },
                                onShare: { shell.dayEnd = nil; model.go(.story(r.start)) })
                        .padding(.horizontal, 8).padding(.bottom, 80)
                }
                .defaultScrollAnchor(.bottom).scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
                .padding(.top, max(pillBottom + 8, 130)).transition(.opacity)
                .escapeAction { shell.dayEnd = nil }
                // swipe down on the card leaves it, like the run card (no look change)
                .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 80 && abs(v.translation.width) < 60 { shell.dayEnd = nil } })
                }
            case nil: EmptyView()
            }
            foodOverlay
            if let d = runsData, let st = shell.station { ShellStationRing(data: d, liftName: st, stage: swapper.stage) }
            if !shell.menuOpen, !shell.food, shell.sheet != .skipass {
                if !dayEndUp, !dayPage {
                MapColumn(locateOn: where_?.on == true, onLocate: { where_?.toggle(); Fx.shared.tick() },
                          away: away, north: north, onHome: {
                              Fx.shared.tick(0.3)
                              // I-31: home from the Kobi side of a live moment goes straight back to the picture; turning the live model
                              // home first and swapping 0.4 s later showed the live mountain for about a second
                              if shell.temp == "kobi", swapper.kind == .live { shell.temp = nil } else { swapper.stage?.home() }
                          },
                          photo: canLive && swapper.kind != nil ? !liveChosen : nil, onPhoto: choosePhoto,
                          kobiBack: swapper.kind == .picture && onKobi, onKobiBack: { Fx.shared.tick(0.3); swapper.stage?.backToFront() })
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 12).padding(.bottom, (runLayerUp ? 0 : dockHeight) + 12)
                    .opacity(runLayerUp ? 0 : 1).allowsHitTesting(!runLayerUp)
                    .accessibilityElement(children: .contain)
                    .accessibilitySortPriority(4)
                }
                if !runLayerUp, shell.sheet != .skipass, !dayPage {
                Dock(runsCount: namedRuns, recording: isRecording,
                     onMenu: openMenu, onRuns: openShelf, onRecord: { recordTap() }, recordView: recordButton, runsView: runsButton,
                     menuCount: PushCenter.shared.total)
                    .padding(.horizontal, 12).padding(.bottom, 8)
                    .background(GeometryReader { geo in Color.clear.onChange(of: geo.size.height, initial: true) { _, h in dockHeight = h } })
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .transition(.opacity)
                    .accessibilitySortPriority(3)
                }
            }

            // first-run hints, once, when the mountain is quiet
            HintOverlay(key: HintRules.mountainKey, steps: hintSteps, frames: (runSpot.map { frames.merging(["run": $0]) { $1 } } ?? frames).mapValues(drawn),
                        ready: hintsAllowed && HintRules.ready(drawn: drawn, quietView: swapper.stage != nil && !away,
                                                               sheetOpen: shell.menuOpen || langSheet || shell.sheet != nil || runLayerUp, recording: isRecording, fromLink: false),
                        again: shell.again)
                .accessibilitySortPriority(6)
        }
    }

    private func sheetsAndAsks(_ v: some View) -> some View {
        v
        .coordinateSpace(name: "shell")
        .background(GeometryReader { geo in Color.clear.onChange(of: geo.frame(in: .global).origin, initial: true) { _, o in shellOrigin = o } }.ignoresSafeArea())
        .background(GeometryReader { geo in Color.clear.onChange(of: geo.size, initial: true) { _, sz in screen = sz } }.ignoresSafeArea())
        .onPreferenceChange(HintFramesKey.self) { rawFrames = $0 }
        .onPreferenceChange(FlightPanelKey.self) { if let r = $0 { shell.flight.panel = r.offsetBy(dx: -shellOrigin.x, dy: -shellOrigin.y) } }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $shell.menuOpen) {
            MenuSheet(info: menuInfo, onTrip: { shell.menuOpen = false; shell.sheet = .trip }, onTile: tile,
                      onAccount: { shell.menuOpen = false; shell.sheet = .me },
                      onSettings: { shell.menuOpen = false; shell.sheet = .settings },
                      onLang: { langSheet = true },
                      onMeet: { shell.menuOpen = false; model.go(.meet(station: nil)) },
                      onNew: WnRules.count(model.whatsNew) > 0 ? { shell.menuOpen = false; shell.wnLens = .new; openShelf() } : nil,
                      onFood: { shell.menuOpen = false; shell.svc = 0; shell.food = true },
                      onUseful: { shell.menuOpen = false; shell.svc = 1; shell.food = true },
                      onCams: { shell.menuOpen = false; shell.svc = 2; shell.food = true },
                      newCount: WnRules.count(model.whatsNew), newSum: wnSumLine(model.whatsNew))
                // a sheet is hosted apart: hand it the size the app follows (the shots pin one), or its text stays at the system's
                .environment(\.dynamicTypeSize, dts)
                .escapeAction { shell.menuOpen = false }
                .presentationDetents([.fraction(0.68), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(g.surf)
                .presentationBackgroundInteraction(.disabled)
                .task { daysLine = await DaysByDate.menuLine(model) }
                .sheet(isPresented: $langSheet) { LangSheet(onPick: { onLang($0); langSheet = false }) }
        }
        // new this season (WN2, WN7): the one-time discovery card over the quiet mountain, and the before-you-go card over a veil
        .overlay(alignment: .bottom) { wnChrome }
        .task(id: wnBare) { await wnDiscoverMaybe() }
        .task(id: cardMayOpen) { await openCardMaybe() }
        // the ski pass is not a sheet: the pass hangs over the live mountain and its own panel rises from the bottom (I-15)
        .overlay {
            if shell.sheet == .skipass {
                LiveSkipassView(prices: model.prices, trip: model.trip, today: model.seasonToday(date), onBack: { shell.sheet = nil })
                    .environment(\.dynamicTypeSize, dts)
                    .background(g.paper.opacity(0.28).ignoresSafeArea())
                    .transition(.opacity)
            }
        }
        .sheet(item: Binding(get: { shell.sheet == .skipass ? nil : shell.sheet }, set: { new in
            // the sheet closing because `.skipass` replaced it (the pass is an overlay, not a sheet) must not clear `.skipass` (I-29)
            if new == nil && shell.sheet == .skipass { return }
            shell.sheet = new
        })) { sh in
            ShellSheetContent(sheet: sh, model: model, shell: shell, date: date, onLang: { langSheet = true })
                .environment(\.dynamicTypeSize, dts)
                // a presented sheet does not inherit the app's right-to-left from GudiApp: carry it (Hebrew sheets laid out LTR)
                .environment(\.layoutDirection, layoutDir)
                .escapeAction { shell.sheet = nil }
                .environment(model)
                .sheet(isPresented: $langSheet) { LangSheet(onPick: { onLang($0); langSheet = false }) }
        }
        .onChange(of: where_?.state) { _, st in
            // outside the model: no dot, no camera move, only how far and which way (NM1); anything else clears the card
            if case let .fixed(fix, x, y, _, _, _)? = st, fix == .outside {
                let p = FarRules.latLon(x: x, y: y)
                shell.far = ShellState.FarSeen(lat: p.lat, lon: p.lon, at: Date())
            } else { shell.far = nil }
        }
        .sheet(isPresented: Binding(get: { where_?.asking == true || qaRec == "where" }, set: { if !$0 { where_?.asking = false; if qaRec == "where" { qaRec = nil } } })) {
            AskSheet(onGo: { where_?.ask() }, onLater: { where_?.asking = false }).frame(maxHeight: .infinity, alignment: .top).background(ski.colors.redesignSheet)
                .escapeAction { where_?.asking = false }
                .environment(\.dynamicTypeSize, dts).presentationDetents([.medium]).presentationDragIndicator(.hidden).presentationBackground(ski.colors.redesignSheet)
        }
        .sheet(isPresented: Binding(get: { recCard != nil || recordStateSheet || ["blocked", "cut"].contains(qaRec) }, set: { on in
            guard !on else { return }
            // closing the card starts nothing
            if recCard != nil { recStart.close(); qaRec = nil; return }
            if model.dayRecorder?.isCut != true { model.dayRecorder?.dismissState() }
        })) {
            Group {
                if let card = recCard ?? (recordStateSheet || qaRec != nil ? nil : recStart.shown) {
                    RecordCardSheet(card: card, single: recStart.single,
                                    onAnswer: { accept, one in recStart.answer(accept: accept, oneDescent: one, model.dayRecorder); qaRec = nil },
                                    onClose: { recStart.close(); qaRec = nil })
                } else {
                Group {
                switch qaRec ?? "" {
                case "blocked": DayBlockedSheet(precise: false) {}
                case "cut": DayCutSheet(onResume: {}, onClose: { qaRec = nil })
                default:
                switch model.dayRecorder?.state {
                case .interrupted?:
                    DayCutSheet(onResume: { if let rec = model.dayRecorder { recStart.resume(rec) } }, onClose: { model.dayRecorder?.dismissInterrupted() })
                default:
                    DayBlockedSheet(precise: model.dayRecorder?.state == .approximate) {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                }
                }
                }
                .presentationDetents([.medium, .large])
                }
            }
            .environment(\.layoutDirection, layoutDir)
            .environment(\.dynamicTypeSize, dts).presentationDragIndicator(.hidden).presentationBackground(g.surf)
        }
        // "record anyway" goes on only when this sheet is down: the card may come next
        .sheet(item: $farRec, onDismiss: {
            guard farAnyway else { return }
            farAnyway = false
            if let rec = model.dayRecorder { recStart.begin(rec) }
        }) { far in
            DayFarSheet(lat: far.lat, lon: far.lon,
                        onSample: { farRec = nil; model.go(.daySample) },
                        onAnyway: { farAnyway = true; farRec = nil })
                .environment(\.dynamicTypeSize, dts).presentationDetents([.medium]).presentationDragIndicator(.hidden).presentationBackground(g.surf)
        }
        .sheet(isPresented: $shell.finishSheet) {
            ShellFinishSheet(onFinish: { model.dayRecorder?.stop(); shell.finishSheet = false })
                .escapeAction { shell.finishSheet = false }
                .environment(\.dynamicTypeSize, dts).presentationDetents([.height(140)]).presentationBackground(g.surf)
        }
        .sheet(isPresented: Binding(get: { askMeetup != nil }, set: { if !$0 { askMeetup = nil } })) {
            NotifAskSheet(onGo: { answerAsk(go: true) }, onLater: { answerAsk(go: false) })
                .environment(\.dynamicTypeSize, dts).presentationDetents([.medium]).presentationBackground(g.surf)
        }
        .task(id: dayPage) {
            // the painted day: read again every five seconds while the recording page is up, and the view follows the dot
            guard dayPage, let rec = model.dayRecorder else { return }
            while !Task.isCancelled {
                await livePaint.refresh(recorder: rec, skiing: rec.feed.act == "ski")
                if let q = livePaint.last { swapper.stage?.center(x: Double(q.x), y: Double(q.y), edge: 80) }
                try? await Task.sleep(for: .seconds(5))
            }
        }
        .onChange(of: isRecording) { was, now in
            // a day ended (the button or the auto stop): a day with no real descent is kept, and its end sheet says no skiing was recorded
            let one = model.dayRecorder?.runMode == "run"
            if was && !now && model.path.isEmpty { let auto = model.dayRecorder?.lastAutoReason
                Task { shell.dayEnd = await ShellDayEnd.settle(oneDescent: one, autoReason: auto) } }
        }
    }

    /// Push (M-16): a tapped alert opens its group on Members with the box's ring (PU5); the count is read again when the menu
    /// opens and when a sheet closes (a decision, or another admin's, on the next refresh).
    private func pushEffects(_ v: some View) -> some View {
        v
        .onChange(of: PushCenter.shared.openGroup, initial: true) { _, id in
            guard let id else { return }
            PushCenter.shared.openGroup = nil
            shell.menuOpen = false; model.path = []; shell.sheet = .group(id)
        }
        .onChange(of: shell.sheet) { _, s in if s == nil { Task { await PushCenter.shared.refreshPending() } } }
        .onChange(of: shell.menuOpen) { _, open in if open { Task { await PushCenter.shared.refreshPending() } } }
    }

    private func stageEffects(_ v: some View) -> some View {
        v
        .onChange(of: model.path.isEmpty) { _, quiet in if quiet { Task { await checkAsk() } } }
        .onChange(of: shell.sheet) { _, s in if s == nil { Task { await checkAsk() } } }
        .onReceive(NotificationCenter.default.publisher(for: .hintsAgain)) { _ in shell.again += 1 }
        .onChange(of: model.pendingInvite, initial: true) { _, code in
            if let code { shell.menuOpen = false; shell.sheet = .invitation(code); model.pendingInvite = nil }
        }
        .onChange(of: shell.menuOpen) { _, open in
            if open { Task {
                groups = await GroupService.shared.myGroups().byStart()
                if let id = groups?.first?.id, groups?.count == 1 { firstGroupMembers = await GroupService.shared.memberCount(id) } else { firstGroupMembers = nil }
            } }
        }
        .onChange(of: drawn) { _, d in if d { runSpot = hintRunSpot() } }
        .task(id: StageKey(shows: shows, ready: stageReady)) {
            guard stageReady else { return }
            await swapper.show(shows, reducedMotion: reduceMotion)
        }
        .task(id: stageReady) { if stageReady { await pollStage() } }
        .onChange(of: runsData != nil) { _, _ in bindStage() }
        // I-25: the display mode changed in Settings: both stages and the dock's picture take the new light
        .onChange(of: mode) { _, m in
            swapper.picture?.setMode(m)
            swapper.live?.setTime(Self.liveEpoch(m))
            Task { await loadHeroCrop() }
        }
        // I-W7: while the "new" lens is up (the tour) the stage's own runs and lifts step back so the new items stand out, as on
        // Android; everything else leaves them at full strength
        .onChange(of: shell.shelf && shell.wnLens == .new, initial: true) { _, on in swapper.stage?.setQuiet(on ? ShellView.wnQuiet : 1, runs: on ? ShellView.wnQuiet : 1) }
        .onChange(of: swapper.kind) { _, k in
            swapper.stage?.setQuiet(shell.shelf && shell.wnLens == .new ? ShellView.wnQuiet : 1, runs: shell.shelf && shell.wnLens == .new ? ShellView.wnQuiet : 1)
            bindStage()
            if k == .live, shell.temp == "kobi" {
                // L-2, L-3: the picture handed a run or a lift beyond the ridge over; the live model turns to it inside the move
                if let h = shell.handOver { shell.handOver = nil; handOver(h) } else { swapper.live?.toKobi() }
            }
        }
        // L-3: a lift's sheet chooses the lift on the mountain and frames its whole line above the sheet; leaving it clears it
        .onChange(of: liftSheetId) { _, id in
            if let id { swapper.stage?.chooseLift(id); swapper.stage?.frameLift(id: id, free: LiftFocus.free) }
            else {
                swapper.stage?.chooseLift(nil)
                if case .lift = shell.handOver { shell.handOver = nil }
            }
        }
        // A-121: the opening flight runs on its own clock (the render that shows the shelf has the clock at 0, so every part has a start)
        .onChange(of: shell.shelf) { _, on in
            if on { shell.flight.open(reduce: reduceMotion) }
            else { shell.flight.close(reduce: reduceMotion, snap: shell.run != nil || shell.station != nil) }
        }
        // the shelf and a station's sheet remember the view; closing them with no run picked flies back to it (a pick frames its run instead)
        .onChange(of: shell.shelf || shell.station != nil) { _, on in
            swapper.stage?.setShift(on ? ShellView.raiseUnderSheet : 0)
            if on { if shell.layerFrom == nil { shell.layerFrom = swapper.stage?.viewNow() } }
            else {
                let b = shell.layerFrom; shell.layerFrom = nil
                // I-7: closing with no pick clears the run the shelf was showing, then flies back to the view from before it opened
                // (a WN card picked in the shelf is a pick too: its own framing stays, and its card stays up)
                if shell.run == nil && shell.wnCard == nil {
                    swapper.stage?.choose(nil); if let b { swapper.stage?.backTo(b) }
                    if case .run = shell.handOver { shell.handOver = nil }
                    // a Kobi-side run handed to the live model, then a front card: closing goes home, and the picture comes back
                    // (on the Kobi side it stays there, as KB3)
                    if shell.temp == "kobi", swapper.kind == .live, swapper.stage?.onKobiSide() == false { swapper.stage?.home() }
                }
            }
        }
        // S07 (Android): the full sheet takes the screen from 236 down, so the chosen run is framed above it; back to low, framed as at the choice
        .onChange(of: shell.runFull) { _, full in
            guard let k = shell.run, shell.temp == nil, !shell.film.active else { return }
            swapper.stage?.frameRunAbove(k, free: full ? min(max(236 / max(Double(screen.height), 400), 0.2), 0.5) : nil)
        }
        .task { await load() }
        .task(id: stageReady) { if stageReady { await loadHeroCrop() } }
        .task {
            while !Task.isCancelled {
                if !GroupService.shared.fake { flagInputs = GroupService.shared.flagInputs + qaFlags }
                try? await Task.sleep(for: .seconds(30))
            }
        }
        .task { await qaStart() }
        .modifier(LiveLocLife(live: live, phase: scenePhase))
    }

    // MARK: new this season, the chrome (WN2, WN7)

    @ViewBuilder private var wnChrome: some View {
        if shell.wnDiscover, let wn = model.whatsNew, wnBare || !wnAuto {
            WnDiscoveryCard(d: wn, onTour: { shell.wnDiscover = false; shell.wnTourAuto = true; shell.wnLens = .new; openShelf() },
                            onLater: { shell.wnDiscover = false })
                .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 40 { shell.wnDiscover = false } })
                .escapeAction { shell.wnDiscover = false }
                .environment(\.dynamicTypeSize, dts)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    /// The mountain with nothing over it and nothing asking (Android's `mountainBare`): the discovery card waits for it.
    private var wnBare: Bool {
        runsData != nil && !runLayerUp && shell.wnCard == nil && !shell.menuOpen && !langSheet && shell.sheet == nil && !shell.food
            && !shell.film.active && !isRecording
    }

    /// The discovery card comes on its own only outside the screenshots (it would cover the other parts' pictures); `shell:wndiscover`
    /// shows it on purpose.
    private var wnAuto: Bool {
        #if DEBUG
        return QARoute.qa.name.isEmpty
        #else
        return true
        #endif
    }

    private static let wnSeenRev = "wn.seen_rev"

    /// Once per phone per data revision, when something is announced, the mountain is bare and the first-run hints are over; the
    /// mountain settles first (a sheet opened meanwhile cancels it: the task's id changes).
    private func wnDiscoverMaybe() async {
        guard wnAuto, wnBare, !shell.wnDiscover, let wn = model.whatsNew else { return }
        let firstRunDone = ShellState.next(HintRules.mountainKey) == HintRules.finished
        guard WnRules.showDiscovery(seenRev: UserDefaults.standard.integer(forKey: Self.wnSeenRev), rev: wn.rev, count: WnRules.count(wn),
                                    mountainBare: true, firstRunDone: firstRunDone) else { return }
        try? await Task.sleep(for: .milliseconds(1200))
        guard !Task.isCancelled, wnBare else { return }
        UserDefaults.standard.set(wn.rev, forKey: Self.wnSeenRev)
        withAnimation(.easeOut(duration: 0.25)) { shell.wnDiscover = true }
    }

    // MARK: pieces

    /// The screenshots keep the hints out of every shot but `shell:hint`; a real run always allows them.
    private var hintsAllowed: Bool {
        #if DEBUG
        let q = QARoute.qa
        return q.name != "shell" || q.arg == "hint" || q.arg.hasPrefix("hint:")
        #else
        return true
        #endif
    }

    /// The mountain's hint steps; the screenshots can show one step alone (`shell:hint:<id>+hint=hold`).
    private var hintSteps: [String] {
        #if DEBUG
        let q = QARoute.qa
        if q.name == "shell", q.arg.hasPrefix("hint:") { return [String(q.arg.dropFirst(5))] }
        #endif
        return HintRules.mountain
    }

    /// Hint 1 (A-068): a named blue run near the centre of the screen; none on the screen: the step is skipped.
    private func hintRunSpot() -> CGRect? {
        guard let st = swapper.stage, screen.width > 0 else { return nil }
        let c = CGPoint(x: screen.width / 2, y: screen.height / 2)
        let near = (model.runs?.pistes ?? []).filter { $0.color == "blue" && $0.named }.compactMap { p -> (CGPoint, Double)? in
            guard let pt = st.spotOf(key: p.key), pt.x > 40, pt.x < screen.width - 40, pt.y > 140, pt.y < screen.height - 160 else { return nil }
            return (pt, hypot(pt.x - c.x, pt.y - c.y))
        }.min { $0.1 < $1.1 }
        return near.map { CGRect(x: $0.0.x - 22, y: $0.0.y - 22, width: 44, height: 44) }
    }

    private struct StageKey: Hashable { let shows: StageSwap.Kind, ready: Bool }

    /// The lift whose sheet is up (the data's id), nil otherwise.
    private var liftSheetId: String? {
        guard case .lift(let name) = shell.sheet else { return nil }
        return model.runs?.lifts.first { $0.name == name }?.id
    }

    /// The live model is up for what the picture could not do: light and frame the run (if the shelf still shows it), or choose and
    /// frame the lift (if its sheet is still up).
    private func handOver(_ h: StageHandOver) {
        guard let live = swapper.live else { return }
        switch h {
        case .run(let key):
            guard shell.shelf || shell.run == key else { return }
            let ins = ShellRunLayer.shelfInsets(Double(screen.height))
            live.showRun(key, top: ins.top, bottom: ins.bottom, shift: 0)
        case .lift(let id):
            guard liftSheetId == id else { return }
            live.chooseLift(id); live.frameLift(id: id, free: LiftFocus.free)
        }
    }

    /// The live model can run here (Metal); without it the picture is the only stage and the switch is not drawn.
    private var canLive: Bool { MTLCreateSystemDefaultDevice() != nil }

    /// The stage under the layers: the user's choice, or the live model for a moment (the Kobi side).
    private var shows: StageSwap.Kind { StageSwap.shows(chosenLive: liveChosen, temp: shell.temp != nil, metal: canLive) }

    /// The switch: a cell is the user's choice, kept on the phone; a moment of the live model is over.
    private func choosePhoto(_ photo: Bool) {
        Fx.shared.tick(0.3)
        shell.temp = nil
        liveChosen = !photo
        rotateHint = false
    }

    /// What the layers above ask of the stage and the stage cannot say by itself: the compass, the first drawing, the Kobi side. The
    /// end of a moment of the live model (Android: 400 ms after the Kobi side is left with no run chosen).
    private func pollStage() async {
        var leftAt: Date?
        while !Task.isCancelled {
            if let st = swapper.stage {
                if st.onChoose == nil { bindStage() }
                let a = st.awayFromHome()
                if a != away { away = a }
                if a { let n = st.northDeg(); if abs(n - north) > 0.5 { north = n } }
                let d = st.drawn
                if d != drawn { drawn = d }
                let k = st.onKobiSide()
                if k != onKobi { onKobi = k }
                if shell.temp == "kobi", swapper.kind == .live, d, !k, !a {
                    if leftAt == nil { leftAt = Date() }
                    if Date().timeIntervalSince(leftAt!) > 0.4 { shell.temp = nil; leftAt = nil }
                } else { leftAt = nil }
            } else if drawn { drawn = false }
            try? await Task.sleep(for: .milliseconds(120))
        }
    }

    /// Something of the runs part is up (the shelf, a run's card, a station): the dock and the button column give way.
    // a WN card (an approximate run or a new lift) is a run layer too: the dock and the map buttons give way to it
    private var runLayerUp: Bool { runsData != nil && (shell.run != nil || shell.wnCard != nil || shell.shelf || shell.station != nil) }

    private func openShelf() {
        Fx.shared.tick(0.3)
        shell.run = nil; shell.station = nil
        if let f = frames["find"] { shell.flight.button = f }  // already in the shell's space
        // the bar's buttons fade and sink 10 in the first 140 ms; the shelf's own parts and the surface follow the flight clock
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .easeIn(duration: 0.14)) { shell.shelf = true }
    }

    /// A run chosen on the mountain (a tap on it) opens its card; a tap on the empty mountain closes the card.
    /// A-176 (Android `shiftPx120`): the shelf and a station's sheet raise the mountain this many points; the picture scales and rises (300 ms).
    static let raiseUnderSheet = 120.0
    /// the stage's own lines while the tour's lens is up (I-W7)
    static let wnQuiet = 0.4

    private func bindStage() {
        guard let st = swapper.stage else { return }
        // I-67: a live stage whose GPU keeps failing is built again
        swapper.live?.onLost = { [weak swapper] in Task { @MainActor in await swapper?.rebuildLive() } }
        st.setShift(shell.shelf || shell.station != nil ? ShellView.raiseUnderSheet : 0)
        // L-2, L-3: the picture has no Kobi face: a Kobi-side run or a lift beyond the ridge brings the live model up for a moment
        swapper.picture?.onNeedLive = { h in
            // QA `wnpictour<n>`: the picture fallback stands for a phone without the live model, so nothing is handed over
            guard canLive, !ShellRunLayer.qaPictureOnly else { return false }
            shell.handOver = h
            if shell.temp == nil { shell.temp = "kobi" }
            return true
        }
        // a tap on an upper station with runs going down opens its low sheet, only on the bare mountain
        st.onPreTap = { [weak st] p in
            // a tap on the Kobi line itself (the band just under its tag) turns to the Kobi side like the tag does (A-047)
            if let st, swapper.kind == .picture, shell.temp == nil, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen, shell.sheet == nil,
               let a = st.kobiTag(), p.y >= a.y - 8, p.y <= a.y + 44 {
                Fx.shared.tick(0.3); shell.temp = "kobi"
                return true
            }
            guard let st, let d = runsData, shell.run == nil, !shell.shelf, shell.station == nil, !shell.menuOpen, shell.sheet == nil else { return false }
            let station = ShellStationTap.hit(p, data: d, stage: st)
            // WN (decision 110): an approximate line opens its card only when it is strictly nearer than the real run the stage would
            // choose and the station (Tatra 3 runs between Tatra 1 and 2: the real runs must stay choosable)
            if let wn = model.whatsNew, let hit = wnTapHit(WnLines(wn, runs: d), stage: st, at: p),
               WnRules.approxWins(approx: hit.d, run: st.runDistance(p), station: station.map { Double($0.d) }) {
                Fx.shared.tick(0.4)
                shell.wnCard = hit.item
                WnFrame.start(st, wn, hit.item, top: LiftFocus.topInset, bottom: Double(screen.height) * 0.5)
                return true
            }
            guard let name = station?.name else { return false }
            Fx.shared.tick(0.4)
            shell.wnCard = nil
            shell.station = name
            return true
        }
        swapper.picture?.onRotateTry = {
            guard canLive, !UserDefaults.standard.bool(forKey: "hint.stage_rotate") else { return }
            UserDefaults.standard.set(true, forKey: "hint.stage_rotate")
            rotateHint = true
        }
        st.onChoose = { key in
            Task { @MainActor in
                guard runsData != nil else { return }
                if let key {
                    shell.shelf = false; shell.station = nil; shell.wnCard = nil; shell.run = key
                    // I-16: a tap on the live mountain flies to the run and marks it, like Android (the picture stage did it already)
                    if let live = swapper.stage as? LiveStageModel, live.chosen != key { live.choose(key) }
                } else {
                    if shell.run != nil { shell.run = nil; shell.runFull = false }
                    shell.wnCard = nil
                    // I-30: a tap aside on the live mountain must also clear the stage's own choice, or the other runs stay dimmed
                    // (the live model has no onChoose call inside choose(nil), so this does not loop)
                    if let live = swapper.stage as? LiveStageModel, live.chosen != nil { live.choose(nil) }
                }
            }
        }
    }

    /// Back on the mountain with a meetup that would remind and the phone not asked yet: our question comes first.
    private func checkAsk() async {
        guard shell.sheet == nil, model.path.isEmpty, askMeetup == nil else { return }
        askMeetup = await ReminderPermission.next(meetups: GroupService.shared.dueReminderIds())
    }

    private func answerAsk(go: Bool) {
        if let id = askMeetup { ReminderPermission.markOffered(id) }
        askMeetup = nil
        guard go else { return }
        Task { await ReminderPermission.ask(); GroupService.shared.remindersChanged() }
    }

    /// The dock's record: finish when a day records, otherwise start it here (Android's `record`); the permission and blocked states are sheets below.
    private func recordTap() {
        guard let rec = model.dayRecorder else { return }
        if rec.recording { shell.finishSheet = true; return }
        Task {
            // Android asks for notifications once, before the first start; far from the mountain the sheet comes before the service
            if !UserDefaults.standard.bool(forKey: "recNotifAsked") {
                UserDefaults.standard.set(true, forKey: "recNotifAsked")
                if await ReminderPermission.status() == .notDetermined { await ReminderPermission.ask() }
            }
            if let far = shell.far, Date().timeIntervalSince(far.at) < 120 { farRec = far; return }
            recStart.begin(rec)
        }
    }

    private var recCard: Disclosure.Card? {
        switch qaRec {
        case "start": .start
        case "saved": .open
        case "again": .again
        default: recStart.card
        }
    }

    /// Nothing over the mountain and nothing asking: the updated app's card (DD80 to DD83) may come.
    private var cardMayOpen: Bool {
        wnBare && drawn && !shell.wnDiscover && model.path.isEmpty && model.pendingInvite == nil && shell.dayEnd == nil && !shell.finishSheet
            && askMeetup == nil && farRec == nil && where_?.asking != true && recCard == nil && !recordStateSheet && scenePhase == .active
    }

    /// Once after an update, for whoever had allowed location before the line was there; it waits its turn after the hints and
    /// the discovery card. Never on its own in the screenshots.
    private func openCardMaybe() async {
        guard wnAuto, cardMayOpen, model.dayRecorder != nil, RecordStart.store.dueAtOpen() else { return }
        try? await Task.sleep(for: .milliseconds(2500))
        while !Task.isCancelled, ShellState.next(HintRules.mountainKey) != HintRules.finished { try? await Task.sleep(for: .seconds(1)) }
        guard !Task.isCancelled, cardMayOpen else { return }
        recStart.opened()
    }

    private var recordStateSheet: Bool {
        // a cut day found at the launch first gets its chance to go on by itself
        if model.dayRecorder?.deciding == true { return false }
        return switch model.dayRecorder?.state { case .denied?, .approximate?, .interrupted?: true; default: false }
    }

    private var recordButton: AnyView? {
        AnyView(ShellDockRecord(since: (ShellRecord.since(model.dayRecorder) ?? shell.recQA)) { recordTap() })
    }

    /// The dock's runs button with the hero-picture window (A-118 to A-120).
    private var runsButton: AnyView {
        AnyView(RunsButton(count: namedRuns, image: nil, heroWidth: max(screen.width, 1), night: heroNight, hidden: false, cropped: heroCrop, action: openShelf))
    }

    /// Cuts the window out of the hero picture of the light now, then lets the picture go.
    private func loadHeroCrop() async {
        guard let c = contract, let v = c.view("front") else { return }
        let lights = PeakLight.lights(v)
        guard !lights.isEmpty else { return }
        let l = PeakLight.pick(lights, epochMs: Int64(date.timeIntervalSince1970 * 1000), mode: mode)
        let rtl = UIApplication.shared.userInterfaceLayoutDirection == .rightToLeft
        heroNight = l.night
        // the packaged thumb of the light first (20 KB, no hero picture in memory); the cut from the hero picture is the fallback
        if let t = await RunsThumb.packaged(light: l.name, endOnLeft: rtl) { heroCrop = t; return }
        guard let f = v.images.first(where: { $0.light == l.name })?.file, let hero = await heroPictures.get(f) else { return }
        heroCrop = RunsThumb.crop(hero: hero, heroWidth: max(screen.width, 1), endOnLeft: rtl)
        heroPictures.release()
    }

    /// The shots' made-up meetup: one flag at the first lift's bottom station, an hour from now (DEBUG only).
    private var qaFlags: [MeetFlags.In] { shell.flagQA }

    private func openMenu() { Fx.shared.tick(0.3); shell.menuOpen = true }

    private func tile(_ t: MenuSheet.Tile) {
        shell.menuOpen = false
        switch t {
        case .skipass: shell.sheet = .skipass
        case .group:
            // a group with requests waiting opens first (on Members, PushRules.openingTab)
            if let id = PushCenter.shared.firstPendingGroup ?? groups?.first?.id { shell.sheet = .group(id) } else { shell.sheet = .gate }
        case .games: model.go(.games)
        case .days: model.go(.days)
        case .lifts: shell.sheet = .lifts
        }
    }

    /// The recording is a page of its own once the first fix is in (Android's LiveDay): no top pill, no "me", no dock, no map controls.
    private var dayPage: Bool { (isRecording && model.dayRecorder?.last != nil && shell.sheet == nil) || qaRec == "page" }

    private var isRecording: Bool {
        model.dayRecorder?.recording == true
    }

    /// The end of a day (the no-descent sheet or the run-done card) is up: the mountain's buttons give way to it.
    private var dayEndUp: Bool {
        shell.dayEnd != nil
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
        // w.local is "2027-01-12T11:25": the hour sits after the T (prefix(2) read the century and made every hour night)
        let hour = w.local.split(separator: "T").last.flatMap { Int($0.prefix(2)) } ?? 12
        let pre = lifts.kind == .count || lifts.kind == .late || lifts.kind == .noData && model.season != nil
        // an answer without the WMO code reads as clear by day (TopPill.cond)
        return TopPill.weather(temp: n.temp, gust: n.gust, snow24: n.snow24, code: f.code("village", at: w.local), hour: hour, preSeason: pre, snowAhead: nil)
    }

    private var compactWeather: Bool { TopPill.compactWeather(fontScale: dts.isAccessibilitySize ? 1.4 : 1, liftsChars: TopPill.liftsChars(lifts)) }

    /// The trip tile's line: the flight and the ski days, or nothing (then the tile asks to add the flight).
    private var tripLine: String? {
        guard let t = model.trip else { return nil }
        let dates = shortDateText(t.out.date, lang) + (t.ret.map { " – " + shortDateText($0.date, lang) } ?? "")
        return model.skiDays.map { S.appVillTripDates(count: $0, dates: dates) } ?? dates
    }

    /// The group tile's line: for an admin, requests waiting come before today's line (PU6, PU13); a meetup now would come
    /// first, but this tile has no such line yet.
    private var groupLine: String {
        switch PushRules.tileLine(meetNow: nil, pending: PushCenter.shared.total, rest: groupRest) {
        case .meetNow(let s), .rest(let s): return s
        case .requests(let n): return S.appPushTileN(count: n)
        }
    }

    private var groupRest: String {
        guard let g = groups else { return "" }
        // group live location (GL1): who is on the mountain now, when anyone of my groups is
        let on = Set(g.flatMap { live.onMap($0.id).map(\.userId) })
        if !on.isEmpty { return S.appLocMenuSub(count: on.count) }
        switch g.count {
        case 0: return S.appMenuGrpNone
        case 1: return firstGroupMembers.map { S.appMenuGrpNoMeet(count: $0) } ?? g[0].name
        default: return S.appVillGrpN(count: g.count)
        }
    }

    /// The food screen (I7) over the mountain; the live model is forced while it is up.
    @ViewBuilder private var foodOverlay: some View {
        if shell.food, shell.svc == 1, let svc = model.services {
            UsefulLayer(items: UsefulRules.withStationPlaces(svc.items, model.places), fetched: svc.fetched, stageNow: { swapper.stage },
                        needLive: foodNeedLive, onBack: { shell.food = false; shell.svc = 0 }, onNorth: { swapper.stage?.home() },
                        night: villageLight.night, you: usefulYou, locate: { where_?.toggle(); Fx.shared.tick() },
                        qaChip: UsefulChip.qa(UserDefaults.standard.string(forKey: "qa.chip")), qaSel: usefulQASel(svc),
                        qaHalf: UserDefaults.standard.string(forKey: "qa.half") == "1")
                .accessibilitySortPriority(3)
        } else if shell.food, shell.svc == 2, let svc = model.services, let runs = model.runs {
            CamsLayer(cams: UsefulRules.cams(svc.shownCams, lifts: runs.lifts, places: model.places), url: svc.camsURL, state: camsState,
                      stageNow: { swapper.stage }, needLive: foodNeedLive, terrainURL: model.terrainURL, night: villageLight.night,
                      qaSel: UserDefaults.standard.string(forKey: "qa.cam"), qaPlay: UserDefaults.standard.string(forKey: "qa.play") == "1", onBack: { shell.food = false; shell.svc = 0 })
                .accessibilitySortPriority(3)
        } else if shell.food, shell.svc == 0, let d = runsData, let places = model.places {
            FoodLayer(data: d, places: places, frame: model.villageFrame, stageNow: { swapper.stage },
                      needLive: foodNeedLive, onBack: { shell.food = false }, onNorth: { swapper.stage?.home() },
                      light: villageLight, you: foodYou,
                      locate: { where_?.toggle(); Fx.shared.tick() },
                      qaChip: FoodChip.qa(UserDefaults.standard.string(forKey: "qa.tab")), qaSel: foodQASel(d, places),
                      qaHalf: UserDefaults.standard.string(forKey: "qa.half") == "1")
                .accessibilitySortPriority(3)
        }
    }

    /// The village picture's light now (the hero's rule: the sun, or the chosen mode) and whether it is a night one.
    private var villageLight: (name: String, night: Bool) {
        guard let v = contract?.view("front") else { return (mode == .night ? "night" : "noon", mode == .night) }
        let lights = PeakLight.lights(v)
        guard !lights.isEmpty else { return ("noon", false) }
        let l = PeakLight.pick(lights, epochMs: Int64(date.timeIntervalSince1970 * 1000), mode: mode)
        return (l.name, l.night)
    }

    /// Me on the mountain in metres, when "where am I" has a place on it.
    private var foodYou: CGPoint? {
        if let w = where_, case let .fixed(fix, x, y, _, _, _) = w.state, fix != .outside { return CGPoint(x: x, y: y) }
        return nil
    }

    /// Me for the useful places (the food screen's), or (DEBUG shots only, `qa.you=1`) a made-up fix by the village hub.
    private var usefulYou: CGPoint? {
        if let y = foodYou { return y }
        #if DEBUG
        if UserDefaults.standard.string(forKey: "qa.you") == "1" { return CGPoint(x: Geo.x(lon: UsefulRules.hubLon) + 80, y: Geo.y(lat: UsefulRules.hubLat) + 60) }
        #endif
        return nil
    }

    /// The cameras' state: no server reading of MTA's page exists, so always "no reading"; the shots alone show the other two
    /// (`cams=none`, `cams=some`).
    private var camsState: CamsState {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "qa.cams") {
        case "none": return .noneLive
        case "some": return .someLive(["kudebi"])
        default: break
        }
        #endif
        return .noReading
    }

    /// QA: `card=1` opens the places screen on a toilet by a lift (a card with the station line), `card=help` on the first help place.
    private func usefulQASel(_ svc: Services) -> String? {
        switch UserDefaults.standard.string(forKey: "qa.card") {
        case "1": return svc.items.first { $0.kind == "wc" && $0.lift != nil }?.id
        case "help": return svc.items.first { $0.help }?.id
        default: return nil
        }
    }

    /// The useful places tile's line: the nearest toilets from me, or what the screen has.
    private var usefulLine: String {
        if let svc = model.services, let me = foodYou, let w = UsefulRules.nearest(svc.items, kind: "wc", x: Double(me.x), y: Double(me.y)) {
            return S.appMenuUsefulNear(kind: S.placesKindWc, dist: usefulDist(UsefulRules.dist(w, x: Double(me.x), y: Double(me.y))))
        }
        return S.appMenuUsefulNone
    }

    private func foodNeedLive(_ on: Bool) {
        if on { if shell.temp == nil { shell.temp = "food" } } else if shell.temp == "food" { shell.temp = nil }
    }

    /// The places the food screen lists (the menu tile's count); nil where the feature is off or the data is not ready.
    private var foodCount: Int? {
        guard let d = runsData, let places = model.places else { return nil }
        return FoodRules.items(places, liftName: { id in d.runs.lifts.first { $0.id == id }?.name },
                               inVillage: { model.villageFrame?.contains(lat: $0.lat, lon: $0.lon) ?? false }, height: { _ in 0 }).count
    }

    /// QA: `sel=first` opens the food screen on its first place.
    private func foodQASel(_ d: RunsData, _ places: Places) -> String? {
        guard UserDefaults.standard.string(forKey: "qa.sel") == "first" else { return nil }
        let chip = FoodChip.qa(UserDefaults.standard.string(forKey: "qa.tab"))
        let all = FoodRules.items(places, liftName: { id in d.runs.lifts.first { $0.id == id }?.name },
                                  inVillage: { model.villageFrame?.contains(lat: $0.lat, lon: $0.lon) ?? false }, height: { _ in 0 })
        return all.first { chip.focuses(inVillage: $0.inVillage) }?.place.id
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
        return MenuSheet.Info(tripLine: tripLine, groupLine: groupLine, groupPending: PushCenter.shared.total, skipassLine: skipass, liftsLine: liftsLine, showSkipass: entry != nil,
                              showDays: model.dayRecorder != nil, daysLine: daysLine ?? S.appMenuDaysNone, signedIn: false, langName: lang.name,
                              showFood: foodCount != nil, foodLine: foodCount.map { S.appMenuFoodN(count: $0) } ?? "", showMeetPill: !(groups ?? []).isEmpty || Self.qaGroup,
                              showUseful: model.services != nil, usefulLine: usefulLine,
                              showCams: !(model.services?.shownCams.isEmpty ?? true), camsLine: S.appMenuCamsSub(n: String(model.services?.shownCams.count ?? 0)))
    }

    // MARK: stage and QA

    private func load() async {
        if where_ == nil, let runs = model.runs, let url = model.terrainURL {
            let t = await Task.detached { (try? Data(contentsOf: url)).flatMap { try? Terrain.parse($0) } }.value
            if let t {
                let w = WhereAmI(runs: runs, terrain: t)
                where_ = w; runsData = RunsData(runs: runs, terrain: t)
                LiveText.stations = model.places?.stations ?? []
                LiveLoc.shared.attach(w)
            }
            if let u = Bundle.main.url(forResource: "videos-seed", withExtension: "json", subdirectory: "Data"), let d = try? Data(contentsOf: u) { videos = Video.parse(d) }
        }
        guard !stageReady, let url = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
              let c = (try? Data(contentsOf: url)).flatMap({ try? PeakContract.parse($0) }) else { return }
        contract = c
        let meta = Dictionary(uniqueKeysWithValues: (model.runs?.pistes ?? []).map { ($0.key, $0) })
        let light = UserDefaults.standard.string(forKey: "qa.light")
        // the stage is made later than this call and the choice can change meanwhile: read it when it is made (I-25)
        let mode: () -> DayNight.Mode = { DayNight.Mode(rawValue: UserDefaults.standard.string(forKey: "dayNight") ?? "") ?? .auto }
        let terrain = runsData?.terrain
        let lifts = model.runs?.lifts ?? []
        swapper.makePicture = {
            let m = PictureStageModel(contract: c, meta: meta, mode: mode(), forcedLight: light)
            m?.liftData = lifts
            // places on the screen (the dot, the station ring and tap, the flags) need the height model
            if let terrain { m?.setTerrain(terrain) }
            return m
        }
        let app = model
        swapper.makeLive = {
            guard let m = LiveStageModel.make() else { return nil }
            m.pal = StagePalette.read(c.pal)
            await m.load(terrainURL: app.terrainURL, runs: app.runs)
            // the screenshots pin the light (a noon in January); a real run follows the clock
            m.setTime(Self.liveEpoch(mode()))
            return m
        }
        swapper.takeSnapshot = { [weak swapper] in swapper.flatMap { StageSnapshot.take($0, size: screen) } }
        #if DEBUG
        // the shots start from the picture (a choice kept from an earlier shot must not leak into the next)
        if QARoute.qa.name == "shell" { liveChosen = Self.qaLive }
        #endif
        stageReady = true
    }

    /// QA: `group=1` shows the group tile's pill without a server answer.
    private static var qaGroup: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "qa.group") == "1"
        #else
        false
        #endif
    }

    /// The live model's clock. The screenshots pin it by the shot's day/night flag (noon or 22:00 in Gudauri, 12 January 2027: a run at
    /// 05:36 lit the day shots as night, review FD1); a real build follows the clock.
    private static func liveEpoch(_ mode: DayNight.Mode) -> Int64 {
        #if DEBUG
        if mode == .day { return 1_799_740_800_000 }     // 2027-01-12 08:00 UTC = 12:00 Gudauri
        if mode == .night { return 1_799_776_800_000 }   // 2027-01-12 18:00 UTC = 22:00 Gudauri
        if qaLive { return 1_799_733_600_000 }
        #endif
        return DayNight.lightTime(Int64(Date().timeIntervalSince1970 * 1000), mode)   // I-25: night/day pin the light, auto follows the clock
    }

    private static var qaLive: Bool {
        #if DEBUG
        QARoute.qa.arg == "live" || QARoute.qa.arg.hasPrefix("wnlive")
        #else
        false
        #endif
    }

    /// The screenshots' states (DEBUG only): `shell:menu`, `shell:far`, `shell:hint`, `shell:away` (the view moved: the compass),
    /// `shell:live` (the live model chosen), `shell:temp` (the live model for a moment, on the Kobi side).
    private func qaStart() async {
        #if DEBUG
        // the food shots open at once: the screen shot is taken at a fixed time, and the live model it forces takes a while to come up
        if !["food", "useful", "cams"].contains(QARoute.qa.arg) { try? await Task.sleep(for: .milliseconds(600)) }
        switch QARoute.qa.arg {
        case "menu": shell.menuOpen = true
        // new this season (WN): the shelf on a lens, a card of an approximate run or a new lift, on the picture or the live model
        case "wn", "wnnight", "wnsnow", "wnlive":
            for _ in 0..<50 where runsData == nil || model.whatsNew == nil { try? await Task.sleep(for: .milliseconds(100)) }
            if QARoute.qa.arg == "wnlive" { try? await Task.sleep(for: .milliseconds(1500)) }
            shell.wnLens = QARoute.qa.arg == "wnnight" ? .night : QARoute.qa.arg == "wnsnow" ? .snow : .new
            shell.shelf = true
        case "wnrun", "wnlift", "wnlivekobi", "wnliverun":
            for _ in 0..<50 where runsData == nil || model.whatsNew == nil { try? await Task.sleep(for: .milliseconds(100)) }
            if QARoute.qa.arg.hasPrefix("wnlive") { try? await Task.sleep(for: .milliseconds(1500)) }
            let id = QARoute.qa.arg == "wnlift" ? "tbars" : QARoute.qa.arg == "wnlivekobi" ? "kobi-3" : "tatra-3"
            shell.wnCard = id
            if let wn = model.whatsNew, let st = swapper.stage { WnFrame.start(st, wn, id, top: LiftFocus.topInset, bottom: Double(screen.height) * 0.5) }
        // WN tap rule (decision 110): a tap in the band where Tatra 3's approximate line and a real run are both within reach.
        // `wntapreal`: the tap nearest the approximate line that the real run still wins (its card opens); `wntapnew`: the tap
        // nearest a real run that the approximate line wins (strictly nearer: the WN card opens). The ring marks the finger.
        case "wntapreal", "wntapnew":
            for _ in 0..<100 where runsData == nil || model.whatsNew == nil || swapper.picture?.drawn != true { try? await Task.sleep(for: .milliseconds(100)) }
            try? await Task.sleep(for: .milliseconds(600))
            guard let d = runsData, let wn = model.whatsNew, let st = swapper.stage else { break }
            let lines = WnLines(wn, runs: d)
            guard let t3 = lines.lines.first(where: { $0.item == "tatra-3" }) else { break }
            let xy = t3.m.flatMap { [Float($0.x), Float($0.y)] }
            let wantNew = QARoute.qa.arg == "wntapnew"
            var best: (p: CGPoint, a: Double, r: Double)?
            for i in 6...14 {
                guard let a = WnRules.along(xy, Float(i) / 20), let c = st.toScreen(x: Double(a.0), y: Double(a.1), up: 0) else { continue }
                for dx in stride(from: -27.0, through: 27.0, by: 1.0) {
                    let p = CGPoint(x: c.x + dx, y: c.y)
                    guard let h = wnTapHit(lines, stage: st, at: p), h.item == "tatra-3", let r = st.runDistance(p) else { continue }
                    let wins = WnRules.approxWins(approx: h.d, run: r, station: ShellStationTap.hit(p, data: d, stage: st).map { Double($0.d) })
                    guard wins == wantNew else { continue }
                    // the hardest case: real wins with the finger nearest the approximate line; new wins with a real run nearest
                    let score = wantNew ? r : h.d
                    if score < (best.map { wantNew ? $0.r : $0.a } ?? .infinity) { best = (p, h.d, r) }
                }
            }
            guard let b = best else { break }
            shell.qaTap = b.p
            if let pic = st as? PictureStageModel { pic.tap(b.p) } else if let live = st as? LiveStageModel { live.tap(b.p) }
        // round 5 tour: `wntour<1-6>` plays from that stop and holds on it, `wntourend` the end, `wntourkobi` Kobi 3 by hand (paused on
        // the Kobi side: the compass above the head), `wnc1` the C-1 case (Kobi 3, then a quick swipe to the T-bars while the turn runs)
        // I-W4: `wnlivetour<1-6>` and `wnlivetourkobi` are the same with the live model chosen (C-1 on the live camera, as Android's QA)
        // I-W7: `wnpictour<1-6>` is the picture fallback (no Metal or the live model never drew): the tour stays on the picture
        case let a0 where a0.hasPrefix("wntour") || a0 == "wnc1" || a0.hasPrefix("wnlivetour") || a0.hasPrefix("wnpictour"):
            ShellRunLayer.qaPictureOnly = a0.hasPrefix("wnpictour")
            // I-W7: a `probe` suffix (`wnlivetour3probe`) also draws the real Tatra 1 in red through the WN layer's space
            let b0 = a0.hasSuffix("probe") ? String(a0.dropLast("probe".count)) : a0
            let a = b0.hasPrefix("wnlivetour") ? "wntour" + b0.dropFirst("wnlivetour".count)
                : b0.hasPrefix("wnpictour") ? "wntour" + b0.dropFirst("wnpictour".count) : b0
            for _ in 0..<100 where runsData == nil || model.whatsNew == nil || swapper.stage?.drawn != true { try? await Task.sleep(for: .milliseconds(100)) }
            shell.wnLens = .new
            shell.shelf = true
            // tour parity 2 (item 6: some default-path shots were taken before the live hand-over ended): the lens brings the live
            // model up (`tourStage`); the stop starts as soon as it has drawn, not after a fixed 1.8 s, so the 6 s shot sees it settled
            if ShellRunLayer.qaPictureOnly {
                try? await Task.sleep(for: .milliseconds(a == "wntourkobi" ? 1000 : 1800))
            } else {
                let t0 = Date()
                for _ in 0..<80 where (swapper.stage as? LiveStageModel)?.drawn != true { try? await Task.sleep(for: .milliseconds(50)) }
                try? await Task.sleep(for: .milliseconds(300))
                shell.qaPace = String(format: "live %.1fs", Date().timeIntervalSince(t0))
            }
            switch a {
            case "wntourend": shell.wnTourGo = .init(stop: 7)
            case "wntourkobi": shell.wnTourGo = .init(stop: 6)
            case "wnc1":
                shell.wnTourGo = .init(stop: 6)
                try? await Task.sleep(for: .milliseconds(2600))
                shell.wnTourGo = .init(stop: 2)
                try? await Task.sleep(for: .milliseconds(450))
                shell.wnTourGo = .init(stop: 1)
                try? await Task.sleep(for: .milliseconds(150))
                shell.wnTourGo = .init(stop: 2)
            default:
                if let n = Int(a.dropFirst("wntour".count)) { shell.wnTourGo = .init(stop: n, play: true, hold: true) }
            }
        case "wndiscover":
            for _ in 0..<50 where runsData == nil || model.whatsNew == nil { try? await Task.sleep(for: .milliseconds(100)) }
            shell.wnDiscover = true
        case "food":
            for _ in 0..<160 where runsData == nil || model.places == nil { try? await Task.sleep(for: .milliseconds(50)) }
            shell.food = true
        case "useful", "cams":
            for _ in 0..<160 where runsData == nil { try? await Task.sleep(for: .milliseconds(50)) }
            shell.svc = QARoute.qa.arg == "cams" ? 2 : 1
            shell.food = true
        case "far": shell.far = ShellState.FarSeen(lat: 32.0853, lon: 34.7818, at: Date())
        case "away":
            for _ in 0..<100 where swapper.picture?.drawn != true { try? await Task.sleep(for: .milliseconds(100)) }
            if let p = swapper.picture { p.pinch(1.6, at: CGPoint(x: screen.width / 2, y: screen.height / 2)); p.endPinch() }
        case "temp": shell.temp = "kobi"
        case "rotate": rotateHint = true
        case "shelf": for _ in 0..<50 where runsData == nil { try? await Task.sleep(for: .milliseconds(100)) }; shell.shelf = true
        case "shelffly", "shelffly2":
            // a frame of the opening held in the air: 90 ms of 550, the surface mid-flight (`shelffly2`: 250, the cards rising)
            for _ in 0..<50 where runsData == nil || frames["find"] == nil { try? await Task.sleep(for: .milliseconds(100)) }
            shell.flight.hold = QARoute.qa.arg == "shelffly2" ? 250 : 90
            openShelf()
        case "run":
            for _ in 0..<50 where runsData == nil { try? await Task.sleep(for: .milliseconds(100)) }
            shell.run = runsData?.shelfRuns.first?.key
        case "me": shell.sheet = .me
        case "settings": shell.sheet = .settings
        case "about", "licenses": shell.sheet = .about
        case "film", "film2":
            // the live camera on a run's line, the dot at 20 percent (`film2`: 70 percent) (the strip itself is the card's; its shots are `runs`)
            for _ in 0..<50 where runsData == nil { try? await Task.sleep(for: .milliseconds(100)) }
            guard let d = runsData, let k = d.shelfRuns.first?.key, d.filmLine(k) != nil else { break }
            // the card opens riding (its strip replaces it, like a real tap on the ride button) and the camera loop follows the dot
            shell.qaRide = QARoute.qa.arg == "film2" ? 0.7 : 0.2
            shell.run = k
        case "gate": shell.sheet = .gate
        // group live location (`+live=<words>`, see QALiveServer): the card, the group on the mountain, the group sheet's box
        case "livecard":
            // the round 3 card over every pretend group the stand-in leaves due (`+live=card`, `card2`, `cardfail`, ...)
            await live.qaPrime()
            let due = live.cardGroups()
            shell.sheet = .liveCard(due.isEmpty ? ["g1"] : due, asked: nil, next: nil)
        case "liveshares": await live.qaPrime(); shell.sheet = .liveShares
        case "livemode": await live.qaPrime(); shell.sheet = .liveMode
        case "liveperson": await live.qaPrime(); shell.liveChosen = "u2"; shell.sheet = .liveMode
        case "livegroup": await live.qaPrime(); shell.sheet = .group("g1")
        case "skipass": shell.sheet = .skipass
        case "season": shell.sheet = .season
        case "trip": shell.sheet = .trip
        case "tripform": shell.sheet = .tripForm
        case "newgroup": shell.sheet = .newGroup
        case "lifts": for _ in 0..<50 where model.runs == nil { try? await Task.sleep(for: .milliseconds(100)) }; shell.sheet = .lifts
        case "weather": for _ in 0..<50 where model.runs == nil { try? await Task.sleep(for: .milliseconds(100)) }; shell.sheet = .weather
        case "lift":
            for _ in 0..<50 where model.runs == nil { try? await Task.sleep(for: .milliseconds(100)) }
            if let n = LiftRules.board(model.runs?.lifts ?? []).first?.name { shell.sheet = .lift(n) }
        case "station":
            for _ in 0..<50 where runsData == nil || swapper.picture?.drawn != true { try? await Task.sleep(for: .milliseconds(100)) }
            if let d = runsData, let st = swapper.stage {
                // a station with runs whose top is on the screen above the sheet
                shell.station = d.runs.lifts.first { l in
                    guard !d.fromStation(topOf: [l.name]).isEmpty, let t = d.top(of: l), let p = st.toScreen(x: Double(t.x), y: Double(t.y), up: 0) else { return false }
                    return p.x > 40 && p.x < screen.width - 40 && p.y > 160 && p.y < screen.height * 0.55
                }?.name
            }
        case "flag":
            for _ in 0..<50 where runsData == nil || swapper.picture?.drawn != true { try? await Task.sleep(for: .milliseconds(100)) }
            if let d = runsData, let st = swapper.stage {
                let lift = d.runs.lifts.first { l in
                    guard let m = ShellMeetFlags.place(l.id + "b", data: d), let p = st.toScreen(x: Double(m.x), y: Double(m.y), up: 4) else { return false }
                    return p.x > 60 && p.x < screen.width - 120 && p.y > 220 && p.y < screen.height - 260
                }
                if let lift {
                    shell.flagQA = [MeetFlags.In(id: "qa", group: "qa", station: lift.id + "b", at: date.addingTimeInterval(3600))]
                    flagInputs = shell.flagQA
                }
            }
        case "rec-start": qaRec = "start"
        case "rec-saved": qaRec = "saved"
        case "rec-again": qaRec = "again"
        case "rec-blocked": qaRec = "blocked"
        case "rec-cut": qaRec = "cut"
        case "rec-far": farRec = ShellState.FarSeen(lat: 32.0853, lon: 34.7818, at: Date())
        case "rec-where": qaRec = "where"
        case "rec-search": qaRec = "search"
        case "rec-page": qaRec = "page"
        case "ask": askMeetup = "qa"
        case "rec": shell.recQA = Date().addingTimeInterval(-754)
        case "finish": shell.recQA = Date().addingTimeInterval(-754); shell.finishSheet = true
        case "noride": shell.dayEnd = .noDescent(.init(elapsed: "0:42", endClock: "10:42", located: true, inResort: false))
        case "noride-in": shell.dayEnd = .noDescent(.init(elapsed: "12:04", endClock: "08:53", located: true, inResort: true))
        case "noride-none": shell.dayEnd = .noDescent(.init(elapsed: "7:12", endClock: "08:53", located: false, inResort: false))
        case "noride-away": shell.dayEnd = .noDescent(.init(elapsed: "3:05", endClock: "13:20", located: true, inResort: false, away: .init(descents: 6, dropM: 1840)))
        case "rundone-gap": shell.dayEnd = .runDone(.init(start: 0, name: "", kmh: 0, minutes: 6, km: 0, avgKmh: 0, dropM: 410, why: nil, gapMinutes: 6))
        case "rundone": shell.dayEnd = .runDone(.init(start: 0, name: "Tatra 2", kmh: 68, minutes: 3, km: 1.9, avgKmh: 41, dropM: 410, why: .lift("Tatra")))
        default: break
        }
        #endif
    }
}

/// QA builds: a view's global top into `y` (the WN layer against the stage it draws over, I-W7).
private struct QAOrigin: ViewModifier {
    @Binding var y: Double
    func body(content: Content) -> some View {
        #if DEBUG
        content.background(GeometryReader { g in
            Color.clear.onChange(of: g.frame(in: .global).minY, initial: true) { _, v in
                y = Double(v)
                print(String(format: "WN-SPACE top %.1f", v))
            }
        })
        #else
        content
        #endif
    }
}
