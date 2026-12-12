import SwiftUI

/// Finding the location (GS1, B9; Android's `SearchPulse.kt`): three rings growing from a glass circle with an aim, the
/// title in a glass pill, and after 30 seconds the hint in the same frame. No timer, no steps. Reduced motion: three fixed rings.
enum SearchRules {
    static let hintAfterMs: Int64 = 30_000
    static let periodMs: Double = 2400
    static func showHint(now: Int64, began: Int64) -> Bool { began > 0 && now - began >= hintAfterMs }
    /// Where pulse `i` of three is in its cycle (0..1) at `tMs`, started 800 ms apart.
    static func phase(_ tMs: Double, _ i: Int) -> Double {
        let m = (tMs - Double(i) * 800).truncatingRemainder(dividingBy: periodMs)
        return (m < 0 ? m + periodMs : m) / periodMs
    }
    static func scale(_ p: Double) -> Double { 0.22 + 0.78 * (1 - pow(1 - p, 3)) }
    static func alpha(_ p: Double) -> Double { p < 0.7 ? 0.95 - 0.6 * (p / 0.7) : 0.35 * (1 - (p - 0.7) / 0.3) }
}

struct SearchPulse: View {
    let began: Date
    @Environment(\.ski) private var ski
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let night = scheme == .dark
        let ring = night ? Color(red: 0.69, green: 0.81, blue: 1).opacity(0.9) : Color.white.opacity(0.95)
        let glow = night ? Color(red: 0.47, green: 0.6, blue: 1).opacity(0.45) : Color.white.opacity(0.55)
        let ink = ski.colors.ink
        let glass = night ? Color(red: 0.06, green: 0.09, blue: 0.16).opacity(0.8) : Color.white.opacity(0.9)
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduced)) { tl in
            let ms = tl.date.timeIntervalSinceReferenceDate * 1000
            let hint = SearchRules.showHint(now: Int64(tl.date.timeIntervalSince1970 * 1000), began: Int64(began.timeIntervalSince1970 * 1000))
            GeometryReader { geo in
                let c = CGPoint(x: geo.size.width / 2, y: geo.size.height * 360 / 844)
                ZStack {
                    Color.black.opacity(night ? 0.35 : 0.18)
                    Canvas { ctx, _ in
                        let pulses: [(Double, Double)] = reduced ? [(0.42, 0.85), (0.66, 0.45), (0.9, 0.2)]
                            : (0..<3).map { i in let p = SearchRules.phase(ms, i); return (SearchRules.scale(p), SearchRules.alpha(p)) }
                        for (s, a) in pulses {
                            let r = 210 * s
                            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r - 6, y: c.y - r - 6, width: 2 * (r + 6), height: 2 * (r + 6))), with: .color(glow.opacity(a)), lineWidth: 10)
                            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(ring.opacity(a)), lineWidth: 2)
                        }
                        let k = reduced ? 1.0 : 1.0 + 0.06 * (0.5 + 0.5 * sin(ms / SearchRules.periodMs * 2 * .pi * 2))
                        let gr = 46 * k
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - gr, y: c.y - gr, width: 2 * gr, height: 2 * gr)), with: .color(glass))
                        let a = ink.opacity(reduced ? 1 : 0.55 + 0.45 * (0.5 + 0.5 * sin(ms / SearchRules.periodMs * 2 * .pi * 2)))
                        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 10, y: c.y - 10, width: 20, height: 20)), with: .color(a), lineWidth: 2)
                        for (dx, dy) in [(0.0, -1.0), (0.0, 1.0), (-1.0, 0.0), (1.0, 0.0)] {
                            var p = Path()
                            p.move(to: CGPoint(x: c.x + dx * 7, y: c.y + dy * 7))
                            p.addLine(to: CGPoint(x: c.x + dx * 18, y: c.y + dy * 18))
                            ctx.stroke(p, with: .color(a), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        }
                    }
                    .accessibilityHidden(true)
                    VStack(spacing: 3) {
                        GudiText(S.appSearchTitle, 16, 700).foregroundStyle(ink)
                        if hint { GudiText(S.appSearchHint, 13.5, 400).foregroundStyle(ink.opacity(0.8)) }
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18).padding(.vertical, 10).frame(minHeight: 40).frame(maxWidth: 300)
                    .background(glass, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .position(x: c.x, y: c.y + 132 + (hint ? 20 : 0))
                    .animation(reduced ? nil : .easeInOut(duration: 0.25), value: hint)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// The page while the first location is awaited: the veil and the pulse over the mountain, and "hold to finish".
struct SearchPage: View {
    let began: Date
    let onFinish: () -> Void
    var body: some View {
        ZStack(alignment: .bottom) {
            SearchPulse(began: began)
            HoldToFinish(onFinish: onFinish).padding(.horizontal, 16).padding(.bottom, 24)
        }
        .transition(.opacity)
    }
}
