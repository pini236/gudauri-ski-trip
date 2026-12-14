import SwiftUI
import GudiData
import GudiDomain

/// The "new this season" tour's state (round 5): which stop, playing or paused or by hand, and the clock of the current stop. The map
/// layer, the shelf cards and the tour head all read the same `WnTour.frame` off `t0`, so nothing animates on its own. The driver is in
/// `ShellLayers` (it owns the stage and the shelf's insets). Android's twin is `redesign/WnTour*.kt`.
@MainActor
@Observable
final class WnTourState {
    /// 0 the cover, 1 to `n` the stops, `n + 1` the end
    var stop = 0
    var playing = false
    /// a card swiped to the middle by hand: it draws in 0.5 s, no count and no hold
    var manual = false
    /// when the current stop's camera settled (nil: still moving, or nothing to animate)
    var t0: Date?
    /// the stops in this data (tour order)
    var ids: [String] = []
    /// Reduce Motion or a screen reader: nothing plays by itself, everything is whole
    var still = false
    /// the driver's task
    @ObservationIgnored var task: Task<Void, Never>?
    /// the stop the driver set last (a change of the shelf's middle to anything else is a hand swipe)
    @ObservationIgnored var driving: String?
    /// the shelf is scrolling to the driver's card until then: the cards it passes do not pause the tour
    @ObservationIgnored var scrolling = Date.distantPast
    /// the camera is on the Kobi face (set after each settle; the head's quiet `צד Kobi` chip)
    var kobi = false
    /// QA only: the driver stays on its stop (the screenshots of one stop)
    @ObservationIgnored var hold = false

    var n: Int { ids.count }
    var atEnd: Bool { stop > n }
    /// the item of the current stop (nil on the cover and the end)
    var current: String? { stop >= 1 && stop <= n ? ids[stop - 1] : nil }
    var key: String { current.map(WnRules.key) ?? WnTour.coverKey }

    func elapsed(_ now: Date) -> Double { t0.map { now.timeIntervalSince($0) } ?? -1 }

    /// The current stop's frame now.
    func frame(_ now: Date) -> WnTour.Frame {
        if still { return WnTour.whole }
        return WnTour.frame(elapsed(now), stars: current == "tbars" ? 2 : 1, manual: manual)
    }

    /// Reset to the cover (the lens opened, came back from the background, or the tour was left).
    func reset(_ ids: [String], still: Bool) {
        task?.cancel(); task = nil
        self.ids = ids
        self.still = still
        stop = 0; playing = false; manual = false
        // the cover's cascade starts when its camera has settled (the driver sets `t0`)
        t0 = nil
        driving = WnTour.coverKey
    }

    func pause() {
        guard playing else { return }
        playing = false
        task?.cancel(); task = nil
        WnFrame.cancel()
    }

    /// What one item's line shows now: nil means drawn whole at rest (not in the tour, or the tour is still); 0 hides it.
    struct Line { var line: Double; var stations: Double; var stars: [Double] }

    func line(_ item: String, _ now: Date) -> Line? {
        if still || atEnd { return nil }
        if stop == 0 {
            guard let i = WnTour.coverItems.firstIndex(of: item) else { return Line(line: 0, stations: 0, stars: [0, 0]) }
            let t = elapsed(now)
            let l = WnTour.coverLine(t, index: i), s = WnTour.coverStar(t, index: i)
            return Line(line: l, stations: l >= 1 ? 1 : 0, stars: [s, s])
        }
        if item == current {
            let f = frame(now)
            return Line(line: f.line, stations: f.stations, stars: f.stars)
        }
        let seen = ids.firstIndex(of: item).map { $0 + 1 < stop } ?? false
        return seen || WnTour.coverItems.contains(item) ? nil : Line(line: 0, stations: 0, stars: [0, 0])
    }

    /// The night stop's veil (0 to 1) and the lamps on the newly lit slope (0 to 1).
    func night(_ now: Date) -> (veil: Double, lamps: Double) {
        guard current == "night" else { return (0, 0) }
        if still { return (1, 1) }
        let t = elapsed(now)
        guard t >= 0 else { return (0, 0) }
        return (WnTour.easeInOut(t / WnTour.veilS), min(max((t - WnTour.veilS - WnTour.lampLag) / WnTour.lampS, 0), 1))
    }

    /// The snow stop: how far the ice has risen on run `i` (0 to 1), and the glint's place along every run (0 to 1, nil: none).
    func snow(_ i: Int, _ now: Date) -> Double {
        guard current == "snow" else { return 0 }
        if still { return 1 }
        let t = elapsed(now)
        return t < 0 ? 0 : WnTour.easeOut((t - Double(i) * WnTour.snowLag) / WnTour.snowRiseS)
    }
    func glint(_ runs: Int, _ now: Date) -> Double? {
        guard current == "snow", !still else { return nil }
        let t = elapsed(now) - WnTour.snowRiseS - Double(max(runs - 1, 0)) * WnTour.snowLag
        guard t > 0 else { return nil }
        return t.truncatingRemainder(dividingBy: WnTour.glintEveryS) / WnTour.glintEveryS
    }
}
