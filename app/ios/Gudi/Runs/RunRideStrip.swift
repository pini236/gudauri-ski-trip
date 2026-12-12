import SwiftUI
import GudiDomain

/// The flight strip (RK6, design/handoff/2026-11-27-redesign-run-card "During the flight"): the card becomes a strip 76 high with the
/// run's sign and name, a progress bar that fills from the start side with a dot at the camera's place (a finger on it moves
/// the film), and a round stop button 52 wide. Android's `RideFilm`. The clock and the camera live with the owner of the
/// stage: this view only draws and reports (`onScrub`, `onStop`).
struct RunRideStrip: View {
    let title: String
    let ref: String?
    let color: String
    let line: FilmLine
    let d: Float
    let onScrub: (Float) -> Void
    let onStop: () -> Void

    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        let km = { (m: Float) in String(format: "%.1f", Double(m) / 1000) }
        HStack(spacing: 12) {
            sign
            VStack(alignment: .leading, spacing: 6) {
                GudiText(title, 17, 700).foregroundStyle(g.ink).lineLimit(1).environment(\.layoutDirection, .leftToRight)
                bar
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(S.appRideRailA11y(a: km(d), b: km(line.length)))
                    .accessibilityValue("\(line.altAt(d)) \(S.appRideAltCap), \(line.slopeAt(d))° \(S.appRideSlopeCap)")
                    .accessibilityAdjustableAction { dir in
                        let step = FilmRules.stepM
                        onScrub(min(max(((d / step).rounded() + (dir == .increment ? 1 : -1)) * step, 0), line.length))
                    }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { Fx.shared.tick(0.3); onStop() } label: {
                ZStack {
                    Circle().fill(g.ink).frame(width: 52, height: 52)
                    RoundedRectangle(cornerRadius: 3).fill(g.paper).frame(width: 16, height: 16)
                }
                .frame(width: 52, height: 52)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(S.appRunFilmStop)
        }
        .padding(.leading, 14).padding(.trailing, 12)
        .frame(height: 76)
        .background(shape.fill(g.paper))
        .overlay(shape.stroke(g.line, lineWidth: 1))
        .clipShape(shape)
        .shadow(color: .black.opacity(0.16), radius: 8, y: 2)
        .padding(.horizontal, 18)
    }

    @ViewBuilder private var sign: some View {
        if let ref, !ref.isEmpty {
            GudiText(ref, 17, 700).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 7).frame(minWidth: 40, minHeight: 30)
                .background(RoundedRectangle(cornerRadius: 7).fill(runPlate(color)))
        } else {
            RoundedRectangle(cornerRadius: 3).fill(runPlate(color)).frame(width: 14, height: 14)
        }
    }

    /// The bar: a track 6 high, filled from the start side up to a dot 14 wide with a white centre.
    private var bar: some View {
        let rtl = dir == .rightToLeft
        let f = CGFloat(FilmClock.fraction(d: d, length: line.length))
        return GeometryReader { geo in
            let w = geo.size.width, r: CGFloat = 7
            let x0 = rtl ? w - r : r, x1 = rtl ? r : w - r
            let px = x0 + (x1 - x0) * f
            ZStack(alignment: .topLeading) {
                Capsule().fill(g.line).frame(width: w, height: 6).offset(y: 9)
                Capsule().fill(g.acc).frame(width: rtl ? w - (px - r) : px + r, height: 6)
                    .offset(x: rtl ? px - r : 0, y: 9)
                Circle().fill(g.acc).frame(width: 14, height: 14).offset(x: px - r, y: 5)
                Circle().fill(.white).frame(width: 8, height: 8).offset(x: px - 4, y: 8)
            }
            // drawn in absolute coordinates: the start side is chosen by `rtl`, never by the layout
            .environment(\.layoutDirection, .leftToRight)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                onScrub(FilmClock.touch(x: Float(v.location.x), width: Float(w), rtl: rtl) * line.length)
            })
        }
        .frame(height: 24)
    }
}
