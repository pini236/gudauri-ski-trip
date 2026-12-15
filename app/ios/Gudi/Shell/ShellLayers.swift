import SwiftUI
import Metal
import GudiData
import GudiDomain

/// The floating layers of the runs part over the mountain (I3 session 3): the shelf, a chosen run's card, a station's low sheet. They sit
/// at the bottom with no veil (the mountain stays touchable); only one is up at a time, and the dock gives way to them.
struct ShellRunLayer: View {
    let data: RunsData
    @Bindable var shell: ShellState
    let videos: [Video]
    let topTemp: Int?
    let stage: MountainStage?
    /// The stage as it is now (it swaps for the film), the forecast for the card's conditions block, and the screen's height.
    var stageNow: () -> MountainStage? = { nil }
    var weather: WeatherNow? = nil
    var screenH: CGFloat = 844
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var phase
    /// L-2: the shelf's camera call waits for the cards to settle (no camera work per drag frame).
    @State private var settle: Task<Void, Never>?
    @Environment(\.gudi) private var g
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let id = shell.wnCard, let wn = model.whatsNew, let item = wn.item(id) {
                WnItemCard(d: wn, item: item, onClose: closeWn)
                    .escapeAction { closeWn() }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let key = shell.run {
                RunCardView(data: data, key: key, order: RunFacts.order(data.runs.pistes), videos: videos, full: $shell.runFull, topTemp: topTemp, weather: weather,
                            onPick: pick, onClose: closeRun,
                            onRideStart: { startFilm($0, key) }, onRideMove: { shell.film.moved($0) }, onRideEnd: { _ in endFilm(key) },
                            remote: shell.film, qaRideAt: shell.qaRide)
                    .onDisappear { endFilm(key) }
                    .escapeAction { closeRun() }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let st = shell.station, let lift = data.runs.lifts.first(where: { $0.name == st }) {
                StationSheet(liftName: lift.name, height: data.top(of: lift).map { Int(data.terrain.elev(Double($0.x), Double($0.y))) } ?? 0,
                             runs: data.fromStation(topOf: [lift.name]), onPick: pick, onClose: { shell.station = nil },
                             onMeet: { shell.station = nil; model.go(.meet(station: lift.id + "t")) })
                    .escapeAction { shell.station = nil }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if shell.shelf || shell.flight.ms > 0 {
                // A-121: the shelf's parts enter with the opening flight (`ShellFlight`), so the layer itself has no transition;
                // after a close it stays until the flight is back (the clock reaches 0)
                RunShelfView(data: data, snowCm: shelfSnow, onCenter: { preview($0.key) }, onPick: pick, onClose: { shell.shelf = false; shell.wnLens = nil },
                             flightMs: shell.flight.ms,
                             wn: model.whatsNew, wnLens: shell.wnLens, onWnLens: { shell.wnLens = $0 },
                             onWnCenter: wnPreview, onWnPick: openWn,
                             tour: shell.wnTour, onTourPlay: tourPlay, onTourPause: { shell.wnTour.pause() },
                             kobiSide: (stageNow() ?? stage)?.onKobiSide() == true)
                    .allowsHitTesting(shell.shelf)
                    .escapeAction { shell.shelf = false }
            }
        }
        // round 5: the tour starts on its cover when the "new" lens opens, and stops when the lens, the shelf or the app is left
        .onChange(of: shell.wnLens, initial: true) { _, l in tourReset(open: l == .new && shell.shelf) }
        .onChange(of: shell.shelf) { _, up in if !up { tourReset(open: false) } }
        .onChange(of: shell.wnCard) { _, c in if c != nil { shell.wnTour.pause() } }
        .onChange(of: phase) { _, p in if p != .active, shell.wnLens == .new { tourReset(open: shell.shelf) } }
        .onChange(of: shell.wnTourGo) { _, go in if let go { shell.wnTourGo = nil; tourGo(go) } }
        .animation(.easeInOut(duration: 0.22), value: shell.run)
        .animation(.easeInOut(duration: 0.22), value: shell.wnCard)
        .animation(.easeInOut(duration: 0.22), value: shell.shelf)
        .accessibilityElement(children: .contain)
    }

    /// I-22 (Android `shelfSnow`): the forecast's 24 h snow at each point's height, read at the run's top; nil without a usable forecast.
    private var shelfSnow: ((String) -> Double?)? {
        let pts = (weather?.usable?.points ?? []).compactMap { p in p.snow24.map { (Float(p.elevation), $0) } }
        guard !pts.isEmpty else { return nil }
        return { key in data.byKey[key].map { LensRules.snowAt(alt: Float($0.top), points: pts) } }
    }

    /// A run chosen in the shelf, the card's neighbours or the station: the card shows it and the stage plays its moment.
    private func pick(_ key: String) {
        shell.shelf = false; shell.station = nil; shell.wnCard = nil
        shell.run = key
        if let live = stage as? LiveStageModel { if live.chosen != key { live.choose(key) } } else { stage?.pickKey(key) }
    }

    /// The shelf's middle card (L-2): the mountain lights and frames the run wherever it is (`showRun`: the other side turns, the picture
    /// hands a Kobi-side run to the live model), between the top pill and the shelf, without opening its card.
    /// While dragging, the name pill follows the card nearest the middle at once (`shell.shelfMid`); the stage lights and flies only once
    /// the middle card has stayed put for `settleMs` (the scroll position changes on every card passed).
    private func preview(_ key: String) {
        shell.shelfMid = key
        settle?.cancel()
        let ins = Self.shelfInsets(Double(screenH))
        settle = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Self.settleMs))
            guard !Task.isCancelled, shell.shelf, shell.shelfMid == key else { return }
            stage?.showRun(key, top: ins.top, bottom: ins.bottom, shift: 0)
        }
    }
    static let settleMs = 160

    /// The free band a shelf's run is framed in: under the top pill (100) and over the shelf (its top at 574 of 844, design L-2).
    static func shelfInsets(_ screenH: Double) -> (top: Double, bottom: Double) { (LiftFocus.topInset, max(screenH, 400) * 270 / 844) }

    /// A WN item in the shelf's middle (WN3): the mountain frames it once the cards settle (`WnFrame.show`), its line lit and named.
    /// In the tour the driver moves the camera itself; a card that comes to the middle by hand pauses the tour (manual mode) and draws
    /// its line once the camera has settled (round 5).
    private func wnPreview(_ id: String) {
        let key = id == WnRules.itemId(WnTour.coverKey) ? WnTour.coverKey : WnRules.key(id)
        shell.shelfMid = key
        let t = shell.wnTour
        if shell.wnLens == .new && (key == t.driving || Date() < t.scrolling) { return }
        if shell.wnLens == .new {
            t.pause()
            t.manual = true
            t.stop = key == WnTour.coverKey ? 0 : (t.ids.firstIndex(of: id).map { $0 + 1 } ?? 0)
            t.t0 = nil
            t.driving = key
        }
        settle?.cancel()
        let ins = Self.shelfInsets(Double(screenH))
        settle = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Self.settleMs))
            guard !Task.isCancelled, shell.shelf, shell.shelfMid == key, let wn = model.whatsNew, let st = stageNow() ?? stage else { return }
            let ok: Bool
            if key == WnTour.coverKey { ok = await frameCover(st, wn) } else { ok = await frameStop(st, wn, id) }
            if ok, shell.shelfMid == key, shell.wnLens == .new { t.t0 = Date() }
        }
    }

    // MARK: the tour (round 5)

    private var lines: WnLines? { model.whatsNew.map { WnLines($0, runs: data) } }

    /// One stop's camera, awaited (the C-1 fix lives in `WnFrame.show`): night chooses the real New Goodaura lift, every other stop
    /// clears a chosen lift.
    private func frameStop(_ st: MountainStage, _ wn: WhatsNew.Data, _ id: String) async -> Bool {
        let ins = Self.shelfInsets(Double(screenH))
        guard let item = wn.item(id) else { return false }
        var refs: [CGPoint] = []
        var lift: String?
        if item.kind == .night || item.kind == .snow, let l = lines {
            refs = l.stopLines(item).flatMap { $0.map { CGPoint(x: $0.x, y: $0.y) } }
            if item.kind == .night { lift = l.nightLift }
        } else { st.chooseLift(nil) }
        let ok = await WnFrame.show(st, wn, id, top: ins.top, bottom: ins.bottom, refs: refs, lift: lift,
                                    stageNow: stageNow, handedOver: { shell.temp == "kobi" })
        // I-W5: the live model came up and settled but its choice kept the front (at least half the run was seen from there): the Kobi
        // stop still belongs on the Kobi face, so turn it (existing `toKobi`) and frame the run from there; the chip and compass follow
        if ok, item.side == "kobi", let live = stageNow() as? LiveStageModel, !live.onKobiSide(), shell.wnTour.current == id || shell.shelfMid == WnRules.key(id) {
            live.toKobi()
            for _ in 0..<40 where !live.onKobiSide() { try? await Task.sleep(for: .milliseconds(50)) }
            try? await Task.sleep(for: .milliseconds(1100))
            live.showRun(WnRules.kobiRun, top: ins.top, bottom: ins.bottom, shift: 0)
            try? await Task.sleep(for: .milliseconds(1000))
            print("WN-KOBI turned to the Kobi face after the hand-over kept the front: kobiSide \(live.onKobiSide() ? 1 : 0)")
        }
        let now = stageNow() ?? st
        shell.wnTour.kobi = now.onKobiSide()
        if ok { qaMeasure(now, wn, item: item, top: ins.top, bottom: ins.bottom) }
        return ok
    }

    /// C-1 by numbers (QA builds only): where the stop's item sits on the settled frame, in the band it was framed into. The
    /// readout is drawn for the screenshot and printed to the log (`WN-FRAME ...`).
    private func qaMeasure(_ st: MountainStage, _ wn: WhatsNew.Data, item: WhatsNew.Item?, top: Double, bottom: Double) {
        #if DEBUG
        guard QARoute.qa.name == "shell" else { return }
        var m: [(x: Double, y: Double)] = []
        if let item {
            if item.kind == .night || item.kind == .snow { m = (lines?.stopLines(item) ?? []).flatMap { $0 } }
            else { m = WnFrame.points(wn, item).map { (x: Double($0.x), y: Double($0.y)) } }
        } else {
            m = WnTour.coverItems.compactMap { wn.item($0) }.flatMap { WnFrame.points(wn, $0) }.map { (x: Double($0.x), y: Double($0.y)) }
        }
        let scr = m.compactMap { st.toScreen(x: $0.x, y: $0.y, up: 0) }.map { (x: Double($0.x), y: Double($0.y)) }
        let kind = st is PictureStageModel ? "picture" : "live"
        let atMax = st is PictureStageModel && st.zoomNow() >= StageGeo.zoomMax - 0.01
        let r = WnFrameCheck.measure(scr, width: Double(UIScreen.main.bounds.width), top: top, bottom: Double(screenH) - bottom, atMaxZoom: atMax)
        var line = WnFrameCheck.line(stop: shell.wnTour.stop, id: item?.id ?? "cover", stage: kind, r)
            + String(format: " z %.2f", st.zoomNow()) + " kobiSide \(st.onKobiSide() ? 1 : 0) tourKobi \(shell.wnTour.kobi ? 1 : 0)"
        // I-W7, the shape: the item's anchors (each line's start, middle and end) and the four nearest lift ends, through the stage's
        // own `toScreen`, against the data (affine fit: rotation, scale and the camera's squash free). FAIL over `shapeSlack`.
        if let item {
            typealias XY = (x: Double, y: Double)
            var ls: [[XY]] = []
            if item.kind == .night || item.kind == .snow {
                ls = lines?.stopLines(item) ?? []
            } else {
                for r in WnRules.drawnRoutes(wn, item) {
                    var l: [XY] = []
                    for q in r.g { l.append((x: Double(Geo.x(q[1])), y: Double(Geo.y(q[0])))) }
                    ls.append(l)
                }
            }
            var a: [XY] = []
            for l in ls { a += WnFrameCheck.anchors(l) }
            if !a.isEmpty {
                var sx = 0.0, sy = 0.0
                for p in a { sx += p.x; sy += p.y }
                let cx = sx / Double(a.count), cy = sy / Double(a.count)
                var ends: [XY] = []
                for lift in data.runs.lifts {
                    guard let e = RunsData.ends(lift, data.terrain) else { continue }
                    ends.append((x: Double(e.0.x), y: Double(e.0.y))); ends.append((x: Double(e.1.x), y: Double(e.1.y)))
                }
                ends.sort { (p: XY, q: XY) -> Bool in hypot(p.x - cx, p.y - cy) < hypot(q.x - cx, q.y - cy) }
                a += ends.prefix(4)
                var sc: [XY?] = []
                for p in a {
                    if let q = st.toScreen(x: p.x, y: p.y, up: 0) { sc.append((x: Double(q.x), y: Double(q.y))) } else { sc.append(nil) }
                }
                // the neighbours: for each of the item's own anchors, the nearest real run or lift within 1.5 km in metres must
                // also be the nearest on the screen (Pini: "Tatra 3 is not where it is"; Tatra 3 must sit by Tatra 1 and 2)
                var feats: [(name: String, p: XY)] = []
                for pi in data.runs.pistes {
                    for sg in pi.segs where !sg.area {
                        for (i, q) in sg.g.enumerated() where i % 3 == 0 || i == sg.g.count - 1 {
                            let m: XY = (x: Double(Geo.x(q[1])), y: Double(Geo.y(q[0])))
                            if hypot(m.x - cx, m.y - cy) < 1500 { feats.append((pi.key, m)) }
                        }
                    }
                }
                for lift in data.runs.lifts {
                    guard let e = RunsData.ends(lift, data.terrain) else { continue }
                    for q in [e.0, e.1] {
                        let m: XY = (x: Double(q.x), y: Double(q.y))
                        if hypot(m.x - cx, m.y - cy) < 1500 { feats.append(("lift " + lift.name, m)) }
                    }
                }
                var fs: [(name: String, p: XY, s: XY)] = []
                for f in feats { if let q = st.toScreen(x: f.p.x, y: f.p.y, up: 0) { fs.append((f.name, f.p, (x: Double(q.x), y: Double(q.y)))) } }
                var same = 0, asked = 0
                var miss: [String] = []
                let own = a.count - min(4, ends.count)
                for (k, p) in a.prefix(own).enumerated() {
                    guard let q = sc[k], !fs.isEmpty else { continue }
                    asked += 1
                    var bd = Double.infinity, bs = Double.infinity, nd = "", ns = ""
                    for f in fs {
                        let dm = hypot(f.p.x - p.x, f.p.y - p.y), ds = hypot(f.s.x - q.x, f.s.y - q.y)
                        if dm < bd { bd = dm; nd = f.name }
                        if ds < bs { bs = ds; ns = f.name }
                    }
                    if nd == ns { same += 1 } else { miss.append("\(nd)>\(ns)") }
                }
                line += " nbr \(same)/\(asked)" + (miss.isEmpty ? "" : " [" + miss.prefix(4).joined(separator: ",") + "]")
                if let e = WnFrameCheck.shape(data: a, screen: sc) {
                    line += String(format: " shape %.3f %@", e, e <= WnFrameCheck.shapeSlack ? "OK" : "FAIL")
                } else { line += " shape none" }
            }
        }
        print("WN-FRAME " + line)
        shell.qaFrame = line
        #endif
    }

    /// The cover and the end: the whole front with the new front lines (README "Order of the stops", stop 0 and end).
    private func frameCover(_ st: MountainStage, _ wn: WhatsNew.Data) async -> Bool {
        let ins = Self.shelfInsets(Double(screenH))
        st.chooseLift(nil)
        var pts = WnTour.coverItems.compactMap { wn.item($0) }.flatMap { WnFrame.points(wn, $0) }
        if let l = lines { pts += l.tagLines.values.flatMap { $0.map { CGPoint(x: $0.x, y: $0.y) } } }
        let ok = await WnFrame.show(points: pts, st, top: ins.top, bottom: ins.bottom)
        shell.wnTour.kobi = false
        if ok { qaMeasure(stageNow() ?? st, wn, item: nil, top: ins.top, bottom: ins.bottom) }
        return ok
    }

    /// QA scenes: a stop by hand (as a swipe brings it), or play from it, or the end.
    private func tourGo(_ go: ShellState.WnTourGo) {
        let t = shell.wnTour
        guard let wn = model.whatsNew else { return }
        t.hold = go.hold
        if go.play { t.pause(); t.stop = go.stop; tourPlay(); return }
        t.pause()
        t.manual = go.stop >= 1 && go.stop <= t.n
        t.stop = go.stop; t.t0 = nil; t.driving = t.key
        Task { @MainActor in
            guard let st = await tourStage() else { return }
            if let id = t.current { guard await frameStop(st, wn, id) else { return } } else { _ = await frameCover(st, wn) }
            t.t0 = Date()
        }
    }

    /// Back to the cover: the lens opened (`open`), or the tour was left.
    private func tourReset(open: Bool) {
        let t = shell.wnTour
        WnFrame.cancel()
        guard open, let wn = model.whatsNew else {
            t.reset([], still: true)
            // I-W7: the tour's moment of the live model ends with the tour (a WN card picked from it keeps it until the card closes)
            if shell.temp == "tour", shell.wnCard == nil { shell.temp = nil }
            return
        }
        t.reset(WnTour.stops(wn), still: reduceMotion || voiceOver)
        #if DEBUG
        print("WN-TOUR enter stop \(t.stop) (0 is the cover)")
        #endif
        let auto = shell.wnTourAuto
        shell.wnTourAuto = false
        Task { @MainActor in
            guard let st = await tourStage() else { return }
            _ = await frameCover(st, wn)
            t.t0 = Date()
            // opened from the discovery card's tour button: it plays at once (never with Reduce Motion or a screen reader)
            if auto && !t.still { tourPlay() }
        }
    }

    /// I-W7 (Pini 15.12: the iPhone tour put Tatra 3, the night and the snow elsewhere than Android, and Kobi 3 swapped stages in the
    /// middle of its stop): the tour runs on the live model like Android's, which is how Android users see it. When the picture is
    /// the stage and the live model can run (Metal), the live model comes up for the tour as a moment (`temp = "tour"`, the same swap as
    /// the Kobi side), and the tour waits for its first frame (at most `liveWaitS`). Without Metal, or when it never draws (memory),
    /// the tour runs on the picture: every front item still framed there, and no Kobi line is drawn on the picture.
    private func tourStage() async -> MountainStage? {
        guard let st = stageNow() ?? stage else { return nil }
        guard st is PictureStageModel, MTLCreateSystemDefaultDevice() != nil, !Self.qaPictureOnly, shell.temp == nil || shell.temp == "tour" else { return st }
        shell.temp = "tour"
        let t0 = Date()
        while Date().timeIntervalSince(t0) < Self.liveWaitS {
            if let l = stageNow() as? LiveStageModel, l.drawn {
                #if DEBUG
                print(String(format: "WN-PACE live up after %.0f ms", Date().timeIntervalSince(t0) * 1000))
                #endif
                return l
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        print("WN-PACE live model did not draw in time: the tour runs on the picture")
        if shell.temp == "tour" { shell.temp = nil }
        try? await Task.sleep(for: .milliseconds(Int(StageSwap.pictureDrawWaitMs)))
        return stageNow() ?? stage
    }
    static let liveWaitS = 5.0
    /// QA only (`shell:wnpictour<n>`): the picture fallback, the tour never asks for the live model.
    nonisolated(unsafe) static var qaPictureOnly = false

    /// Play from the current stop (the cover or the end replays from stop 1). Each stop: the card to the middle, the camera, the settle,
    /// the draw-in, the star, the count, the hold; then the next. Nothing autoplays with Reduce Motion or a screen reader.
    private func tourPlay() {
        let t = shell.wnTour
        guard let wn = model.whatsNew, !t.ids.isEmpty else { return }
        if t.still {
            // no autoplay: the button steps to the next card, everything drawn whole
            let next = t.atEnd ? 1 : t.stop + 1
            t.stop = next; t.driving = t.key
            if !t.atEnd, let st = stageNow() ?? stage, let id = t.current { Task { @MainActor in _ = await frameStop(st, wn, id) } }
            return
        }
        t.task?.cancel()
        t.playing = true
        t.manual = false
        let from = (t.stop == 0 || t.atEnd) ? 1 : t.stop
        t.task = Task { @MainActor in
            var i = from
            while i <= t.n {
                guard !Task.isCancelled, t.playing else { return }
                t.stop = i; t.t0 = nil; t.driving = t.key
                let w0 = Date()
                guard let st = await tourStage() else { return }
                guard await frameStop(st, wn, t.ids[i - 1]), !Task.isCancelled, t.playing else { return }
                #if DEBUG
                print(String(format: "WN-PACE stop %d %@ camera %.0f ms on %@", i, t.ids[i - 1], Date().timeIntervalSince(w0) * 1000,
                             (stageNow() ?? st) is PictureStageModel ? "picture" : "live"))
                #endif
                t.t0 = Date()
                var ticked = false
                while true {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled, t.playing else { return }
                    let e = t.elapsed(Date())
                    if !ticked && e >= WnTour.starAt { Fx.shared.tick(0.3); ticked = true }
                    if e >= WnTour.stopS && !t.hold { break }
                }
                i += 1
            }
            // the end: the only turn back, the whole front, the cover card again with replay
            t.stop = t.n + 1; t.t0 = nil; t.driving = WnTour.coverKey
            if let st = stageNow() ?? stage { _ = await frameCover(st, wn) }
            t.playing = false
            t.t0 = Date()
        }
    }

    /// A WN run or lift picked in the shelf: its card (WN8, WN18), framed above the card.
    private func openWn(_ id: String) {
        shell.shelf = false; shell.station = nil; shell.run = nil
        shell.wnCard = id
        if let wn = model.whatsNew, let st = stage { WnFrame.start(st, wn, id, top: LiftFocus.topInset, bottom: Double(screenH) * 0.5) }
    }

    private func closeWn() {
        shell.wnCard = nil
        if shell.temp == "tour", !(shell.shelf && shell.wnLens == .new) { shell.temp = nil }
        stage?.choose(nil)
    }

    /// The film needs the live model: from the picture it comes up for the film and the picture is back after (Z05, Android's `temp = "ride"`).
    private func startFilm(_ f: FilmLine, _ key: String) {
        // the sheet below is 104 high with its margins (Android: 144), the rest is the camera's
        let free = min(max((Double(screenH) - 144) / Double(max(screenH, 1)), 0.3), 0.8)
        if stage is PictureStageModel, shell.temp == nil { shell.temp = "film" }
        shell.film.start(line: f, key: key, stageNow: stageNow, free: free, reduceMotion: reduceMotion)
    }

    private func endFilm(_ key: String) {
        guard shell.film.active else { return }
        shell.film.stop()
        stageNow()?.frameRunAbove(key, free: nil)
        if shell.temp == "film" { shell.temp = nil }
    }

    private func closeRun() {
        shell.run = nil; shell.runFull = false
        stage?.choose(nil)
    }
}
