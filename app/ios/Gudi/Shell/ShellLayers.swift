import SwiftUI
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
                             onWnCenter: wnPreview, onWnPick: openWn)
                    .allowsHitTesting(shell.shelf)
                    .escapeAction { shell.shelf = false }
            }
        }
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
    private func wnPreview(_ id: String) {
        shell.shelfMid = WnRules.key(id)
        settle?.cancel()
        let ins = Self.shelfInsets(Double(screenH))
        settle = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Self.settleMs))
            guard !Task.isCancelled, shell.shelf, shell.shelfMid == WnRules.key(id), let wn = model.whatsNew, let st = stage else { return }
            WnFrame.show(st, wn, id, top: ins.top, bottom: ins.bottom)
        }
    }

    /// A WN run or lift picked in the shelf: its card (WN8, WN18), framed above the card.
    private func openWn(_ id: String) {
        shell.shelf = false; shell.station = nil; shell.run = nil
        shell.wnCard = id
        if let wn = model.whatsNew, let st = stage { WnFrame.show(st, wn, id, top: LiftFocus.topInset, bottom: Double(screenH) * 0.5) }
    }

    private func closeWn() {
        shell.wnCard = nil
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
