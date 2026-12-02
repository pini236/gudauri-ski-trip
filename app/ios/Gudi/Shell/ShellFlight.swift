import SwiftUI

/// A-121: the shelf's opening choreography (design/handoff/2026-11-27-redesign-run-button-v4, "The opening"). One clock, `ms`,
/// runs 0 to 550 (shut to open) and is animated linearly; every part reads its own window of it (Android `RunsFlight`, `LiveShelf.rise`).
/// The close is the same flight run back in 280 ms (what Android does today; the ticks falling back into the button were never built).
@MainActor
@Observable
final class ShellFlight {
    /// The opening's timeline in ms (reduced motion: 0 to 150, a plain cross-fade).
    var ms: Double = 0
    /// The button's and the strip panel's rectangles in the shell's space, for the travelling surface.
    var button: CGRect?
    var panel: CGRect?
    /// QA only: hold the clock here and do not animate (a mid-flight shot).
    var hold: Double?

    nonisolated static let total: Double = 550
    nonisolated static let surface: Double = 420
    nonisolated static let reducedTotal: Double = 150

    func open(reduce: Bool) {
        if let hold { ms = hold; return }
        let end = reduce ? Self.reducedTotal : Self.total
        withAnimation(.linear(duration: max(end - ms, 1) / 1000)) { ms = end }
    }

    /// Closing: flown back in 280 ms (150 reduced); `snap` when a run or a station took over, nothing to fly back to.
    func close(reduce: Bool, snap: Bool) {
        if hold != nil || snap || ms <= 0 { ms = 0; return }
        withAnimation(.linear(duration: reduce ? 0.15 : 0.28)) { ms = 0 }
    }
}

/// `cubic-bezier(x1, y1, x2, y2)` as in CSS; `.open` is the table's `(.2, .8, .2, 1)`.
struct FlightCurve {
    let x1: Double, y1: Double, x2: Double, y2: Double
    static let open = FlightCurve(x1: 0.2, y1: 0.8, x2: 0.2, y2: 1)

    func at(_ x: Double) -> Double {
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        // solve bezier-x(t) = x by bisection (the curve is monotone), then read y
        var lo = 0.0, hi = 1.0, t = x
        for _ in 0..<24 {
            let bx = Self.b(t, x1, x2)
            if abs(bx - x) < 0.0005 { break }
            if bx < x { lo = t } else { hi = t }
            t = (lo + hi) / 2
        }
        return Self.b(t, y1, y2)
    }
    private static func b(_ t: Double, _ p1: Double, _ p2: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t
    }
}

/// One part of the shelf rising into place: `delay` and `dur` in ms of the opening clock, `dist` points of rise, fading in.
/// Animatable, so the part itself is not rebuilt per frame (only this modifier is).
struct FlightRise: ViewModifier, @preconcurrency Animatable {
    var ms: Double
    var delay: Double
    var dur: Double
    var dist: CGFloat = 0
    var reduce = false
    var animatableData: Double { get { ms } set { ms = newValue } }

    func body(content: Content) -> some View {
        let e = reduce ? min(max(ms / ShellFlight.reducedTotal, 0), 1) : FlightCurve.open.at((ms - delay) / dur)
        content.opacity(e).offset(y: reduce ? 0 : (1 - e) * dist)
    }
}

extension View {
    /// Part of the shelf that enters with the flight; `ms` nil means no flight (the shelf as it was).
    @ViewBuilder func flightRise(_ ms: Double?, delay: Double, dur: Double, dist: CGFloat = 0, reduce: Bool = false) -> some View {
        if let ms { modifier(FlightRise(ms: ms, delay: delay, dur: dur, dist: dist, reduce: reduce)) } else { self }
    }
}

/// The travelling surface: the button's own surface moves and grows into the strip panel (button rect to panel rect, radius 24 to 22),
/// its picture zooming 2.1 around the peak and fading, its word fading, glass fading in; the last quarter hands over to the panel.
/// Drawn over the screen from the button's rectangle, so it is the only copy of the button while it flies.
struct FlightGhost: View, @preconcurrency Animatable {
    var ms: Double
    let from: CGRect
    let to: CGRect
    let crop: CGImage?
    let night: Bool
    let word: String
    var animatableData: Double { get { ms } set { ms = newValue } }
    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        let p = FlightCurve.open.at(ms / ShellFlight.surface)
        let gone = min(max((p - 0.75) / 0.25, 0), 1)
        let cover = min(max(p / 0.6, 0), 1)
        let r = 24 + (22 - 24) * p
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        let rect = CGRect(x: from.minX + (to.minX - from.minX) * p, y: from.minY + (to.minY - from.minY) * p,
                          width: from.width + (to.width - from.width) * p, height: from.height + (to.height - from.height) * p)
        let rtl = dir == .rightToLeft
        ZStack(alignment: .trailing) {
            shape.fill(LinearGradient(colors: night ? [Color(red: 0.11, green: 0.17, blue: 0.28), Color(red: 0.07, green: 0.11, blue: 0.19)]
                                                     : [.white, Color(red: 0.93, green: 0.96, blue: 0.98)], startPoint: .top, endPoint: .bottom))
                .opacity(1 - cover)
            shape.fill(g.paper).overlay(shape.stroke(g.line, lineWidth: 1)).opacity(cover)
            if let crop {
                Image(decorative: crop, scale: 1).resizable().scaledToFill()
                    .frame(width: 132).clipped()
                    .scaleEffect(1 + 1.1 * p)
                    .brightness(night ? 0.2 : 0)
                    // the same fade toward the word as the button's window
                    .mask(LinearGradient(stops: rtl
                        ? [.init(color: .black, location: 0), .init(color: .black, location: 0.46), .init(color: .clear, location: 0.96), .init(color: .clear, location: 1)]
                        : [.init(color: .clear, location: 0), .init(color: .clear, location: 0.04), .init(color: .black, location: 0.54), .init(color: .black, location: 1)],
                                         startPoint: .leading, endPoint: .trailing))
                    .opacity(1 - cover)
                    .environment(\.layoutDirection, .leftToRight)
            }
            HStack { GudiText(word, 17, 700).foregroundStyle(g.ink).lineLimit(1); Spacer(minLength: 0) }
                .padding(.leading, 18).opacity(1 - cover)
        }
        .frame(width: max(rect.width, 1), height: max(rect.height, 1))
        .clipShape(shape)
        .opacity(1 - gone)
        // physical placement (`position`), so a right-to-left layout does not move the surface
        .position(x: rect.midX, y: rect.midY)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Where the strip panel is, reported by the shelf.
struct FlightPanelKey: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = nextValue() ?? value }
}
