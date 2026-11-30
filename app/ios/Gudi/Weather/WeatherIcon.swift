import SwiftUI
import GudiDomain

/// The condition's picture for the top pill and the weather sheet (A-141), drawn from lines so it takes the pill's ink by day and
/// by night (Android's `TopPill.kt` `condIcon`, same shapes). Which picture is `TopPill.cond` (WMO code, gusts over 50 km/h make it
/// wind): nothing is decided here. The picture is 18 pt wide at `size` 18 and scales with it.
struct WeatherIcon: View {
    let cond: TopPill.Cond
    var size: CGFloat = 18
    @Environment(\.gudi) private var g

    /// By the forecast's own numbers: the WMO `code`, the gusts in km/h and whether it is night there.
    init(code: Int?, gust: Int? = nil, night: Bool = false, size: CGFloat = 18) {
        self.cond = TopPill.cond(code: code, gust: gust, night: night)
        self.size = size
    }

    init(cond: TopPill.Cond, size: CGFloat = 18) {
        self.cond = cond
        self.size = size
    }

    var body: some View {
        Canvas { ctx, sz in
            let u = sz.width / 18
            let ctr = CGPoint(x: sz.width / 2, y: sz.height / 2)
            Self.draw(cond, in: &ctx, ctr: ctr, u: u, ink: g.ink)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// An arc as Android's `drawArc`: degrees from the +x axis, growing clockwise on the screen; points are sampled so the
    /// direction cannot be mixed up with SwiftUI's own flipped `clockwise`.
    static func arc(center: CGPoint, rx: CGFloat, ry: CGFloat, start: Double, sweep: Double) -> Path {
        var p = Path()
        let steps = max(8, Int(abs(sweep) / 10))
        for i in 0...steps {
            let a = (start + sweep * Double(i) / Double(steps)) * .pi / 180
            let pt = CGPoint(x: center.x + rx * CGFloat(cos(a)), y: center.y + ry * CGFloat(sin(a)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        return p
    }

    static func draw(_ cond: TopPill.Cond, in ctx: inout GraphicsContext, ctr: CGPoint, u: CGFloat, ink: Color) {
        let w = 1.7 * u
        let style = StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round)
        func line(_ a: CGPoint, _ b: CGPoint) {
            var p = Path(); p.move(to: a); p.addLine(to: b)
            ctx.stroke(p, with: .color(ink), style: style)
        }
        func ray(_ angle: Double, _ r0: CGFloat, _ r1: CGFloat) {
            line(CGPoint(x: ctr.x + r0 * CGFloat(cos(angle)), y: ctr.y + r0 * CGFloat(sin(angle))),
                 CGPoint(x: ctr.x + r1 * CGFloat(cos(angle)), y: ctr.y + r1 * CGFloat(sin(angle))))
        }
        func round(_ r: CGRect, _ radius: CGFloat) {
            ctx.stroke(Path(roundedRect: r, cornerRadius: radius), with: .color(ink), style: style)
        }
        switch cond {
        case .sun, .clear:
            ctx.stroke(Path(ellipseIn: CGRect(x: ctr.x - 3.6 * u, y: ctr.y - 3.6 * u, width: 7.2 * u, height: 7.2 * u)), with: .color(ink), style: style)
            let n = cond == .sun ? 8 : 4
            for i in 0..<n { ray(Double(i) * 2 * .pi / Double(n), 6 * u, 8.2 * u) }
        case .moon:
            ctx.stroke(arc(center: ctr, rx: 6 * u, ry: 6 * u, start: 60, sweep: 220), with: .color(ink), style: style)
        case .snow:
            for i in 0..<3 { ray(Double(i) * .pi / 3, -7.5 * u, 7.5 * u) }
        case .wind:
            for (dy, len) in [(-4.0, 8.0), (0.0, 10.0), (4.0, 6.0)] as [(CGFloat, CGFloat)] {
                line(CGPoint(x: ctr.x - len * u, y: ctr.y + dy * u), CGPoint(x: ctr.x + len * u, y: ctr.y + dy * u))
            }
        case .cloud:
            round(CGRect(x: ctr.x - 8 * u, y: ctr.y - 2 * u, width: 16 * u, height: 8 * u), 4 * u)
            ctx.stroke(arc(center: CGPoint(x: ctr.x, y: ctr.y - 2 * u), rx: 4 * u, ry: 5 * u, start: 180, sweep: 180), with: .color(ink), style: style)
        case .fog:
            for dy in [-4.0, 0.0, 4.0] as [CGFloat] { line(CGPoint(x: ctr.x - 8 * u, y: ctr.y + dy * u), CGPoint(x: ctr.x + 8 * u, y: ctr.y + dy * u)) }
        case .rain:
            round(CGRect(x: ctr.x - 8 * u, y: ctr.y - 6 * u, width: 16 * u, height: 7 * u), 3.5 * u)
            for dx in [-4.0, 0.0, 4.0] as [CGFloat] { line(CGPoint(x: ctr.x + dx * u, y: ctr.y + 3 * u), CGPoint(x: ctr.x + (dx - 1.5) * u, y: ctr.y + 7 * u)) }
        }
    }
}
