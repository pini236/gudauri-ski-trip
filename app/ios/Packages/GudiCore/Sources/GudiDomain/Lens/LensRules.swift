import Foundation

/// K08, the lenses (design/handoff/2026-11-24-redesign-village-shelf-lenses, section 4): one at a time, each colouring every
/// run by one question. A port of Android's redesign/LensRules.kt; the shared cases are in tools/fixtures/lens.json.
public enum LensKind: String, Sendable, CaseIterable {
    case sun, open, slope, snow

    public static func of(_ id: String?) -> LensKind? { id.flatMap { LensKind(rawValue: $0) } }
}

public enum LensRules {
    /// What a lens counts: the named runs of kind "run" (not the beginner areas or the ski ways).
    public static func counted(named: Bool, kind: String) -> Bool { named && kind == "run" }

    /// In the sun now: how many counted runs are at least half in the sun, and how many more are in the shade.
    public static func sun(shares: [String: Float], counted: [String]) -> (sun: Int, shade: Int) {
        let n = counted.filter { (shares[$0] ?? 0) >= 0.5 }.count
        return (n, counted.count - n)
    }

    /// A run under the "open" lens: open, closed, or with no lift in the data (shown faint and not counted).
    public enum Open: Sendable, Equatable { case open, closed, unknown }

    public static func open(_ runOpen: Bool?) -> Open {
        switch runOpen {
        case .some(true): return .open
        case .some(false): return .closed
        case .none: return .unknown
        }
    }

    /// Open: how many counted runs are open, and how many are closed (the unknown ones are in neither).
    public static func openCount(state: (String) -> Bool?, counted: [String]) -> (open: Int, closed: Int) {
        let s = counted.map { open(state($0)) }
        return (s.filter { $0 == .open }.count, s.filter { $0 == .closed }.count)
    }

    /// New snow at an altitude: the last 24 hours' snow of the forecast's points (elevation, cm), linear between the
    /// points above and below, the nearest one outside them.
    public static func snowAt(alt: Float, points: [(Float, Double)]) -> Double {
        let ps = points.sorted { $0.0 < $1.0 }
        guard let first = ps.first, let last = ps.last else { return 0 }
        if alt <= first.0 { return first.1 }
        if alt >= last.0 { return last.1 }
        for i in 0..<(ps.count - 1) {
            let (ea, a) = ps[i], (eb, b) = ps[i + 1]
            if alt >= ea && alt <= eb { return a + Double(alt - ea) / Double(max(eb - ea, 0)) * (b - a) }
        }
        return last.1
    }

    /// The snow lens's three classes: 2 for 10 cm and over, 1 for 1 to 9, 0 for none (whole cm, half up).
    public static func snowClass(_ cm: Double) -> Int {
        let r = Int((cm + 0.5).rounded(.down))
        return r >= 10 ? 2 : (r >= 1 ? 1 : 0)
    }

    /// Which lens a choice leaves on: a tap on the lit chip turns it off; another chip moves to it.
    public static func tap(on: LensKind?, tapped: LensKind) -> LensKind? { on == tapped ? nil : tapped }
}

/// Limits on what the chosen run draws over the model in a frame (Android's ChosenRules, GUDI-ANDROID-B).
public enum ChosenRules {
    public static let maxLights = 400
    /// A piece longer than this many screens (width plus height) is a line seen from on it: no lights there.
    public static let maxSeg: Float = 3

    /// Whether the piece from (x0, y0) to (x1, y1) can cross the screen, `pad` round it (its box against the screen's).
    public static func onScreen(_ x0: Float, _ y0: Float, _ x1: Float, _ y1: Float, _ w: Float, _ h: Float, pad: Float) -> Bool {
        return max(x0, x1) >= -pad && min(x0, x1) <= w + pad && max(y0, y1) >= -pad && min(y0, y1) <= h + pad
            && x0.isFinite && y0.isFinite && x1.isFinite && y1.isFinite
    }
}
