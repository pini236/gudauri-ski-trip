import SwiftUI
import GudiDomain

// The family's table colours (design/games-explain/DESIGN-LANGUAGE.md): cloth, paper, cream, ink, and amber for the lamp.
enum ExplainInk {
    static let cloth = Color(rgb: 0x1A2A6C), deep = Color(rgb: 0x0F1A49), night = Color(rgb: 0x050818)
    static let paper = Color(rgb: 0xFBF5E6), shaded = Color(rgb: 0xEFE5CC), cream = Color(rgb: 0xF7EFD9)
    static let ink = Color(rgb: 0x1A1B25), amber = Color(rgb: 0xFFC27A)
}

/// A team's shape: circle, square, pentagon, diamond (always colour, shape and name).
struct TeamGlyph: View {
    let look: ExplainTeamLook
    var size: CGFloat = 22

    var body: some View {
        GlyphShape(glyph: look.shape).fill(look.color)
            .overlay(GlyphShape(glyph: look.shape).stroke(look.inkColor, lineWidth: 1.5))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct GlyphShape: Shape {
    let glyph: ExplainTeamLook.Glyph
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), R = min(r.width, r.height) / 2
        switch glyph {
        case .circle: return Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R))
        case .square: return Path(roundedRect: CGRect(x: c.x - R * 0.9, y: c.y - R * 0.9, width: R * 1.8, height: R * 1.8), cornerRadius: R * 0.15)
        case .pentagon:
            var p = Path()
            for i in 0 ..< 5 {
                let a = -Double.pi / 2 + Double(i) * 2 * Double.pi / 5
                let pt = CGPoint(x: c.x + R * CGFloat(cos(a)), y: c.y + R * CGFloat(sin(a)))
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath(); return p
        case .diamond:
            var p = Path()
            p.move(to: CGPoint(x: c.x, y: c.y - R)); p.addLine(to: CGPoint(x: c.x + R, y: c.y))
            p.addLine(to: CGPoint(x: c.x, y: c.y + R)); p.addLine(to: CGPoint(x: c.x - R, y: c.y)); p.closeSubpath(); return p
        }
    }
}

/// The paper drum of two wheels: one numeral per wheel, a pale zero in the empty tens wheel. It only shows the number it is given
/// (the engine's score); the model steps the number one point at a time, and each step turns the wheel a numeral.
struct NumberWheel: View {
    let value: Int
    let team: ExplainTeamLook
    var height: CGFloat = 36
    @Environment(\.ski) private var ski

    var body: some View {
        let v = min(99, max(0, value))
        HStack(spacing: 2) {
            Drum(digit: v / 10, pale: v < 10, h: height, fontSize: height * 0.8)
            Drum(digit: v % 10, pale: false, h: height, fontSize: height * 0.8)
        }
        .padding(.horizontal, 5)
        .background(RoundedRectangle(cornerRadius: 6).fill(ExplainInk.paper))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(team.color, lineWidth: 3))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.explainWheelA11y(team: team.name, n: String(value)))
    }
}

private struct Drum: View {
    let digit: Int
    let pale: Bool
    let h: CGFloat
    let fontSize: CGFloat
    @Environment(\.ski) private var ski

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0 ..< 10, id: \.self) { d in
                Text(String(d)).font(ski.type.text(fontSize, .heavy)).foregroundStyle(ExplainInk.ink).frame(width: h * 0.62, height: h)
            }
        }
        .frame(height: h, alignment: .top)
        .offset(y: -CGFloat(digit) * h)
        .frame(height: h, alignment: .top)
        .clipped()
        .opacity(pale ? 0.25 : 1)
        .animation(.easeOut(duration: 0.12), value: digit)
    }
}

/// A box per word up to the target, in rows of one station's length (so every row ends at a station or at the summit); the
/// station boxes are dashed with a small ring, the summit box carries a triangle; a won word fills the next box in the team's
/// colour with a check. The box size comes from the fixture rule (`ExplainGame.boxes`).
struct StampBoxes: View {
    let target: Int
    let filled: Int
    let team: ExplainTeamLook
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        GeometryReader { g in
            let b = ExplainGame.boxes(target: target, width: Double(g.size.width))
            let size = CGFloat(max(8, b.size)), gap: CGFloat = 3
            let st = ExplainGame.stations(target)
            Canvas { c, canvas in
                for i in 0 ..< target {
                    let row = i / b.perRow, col = i % b.perRow
                    let x0 = CGFloat(col) * (size + gap)
                    let x = dir == .rightToLeft ? canvas.width - x0 - size : x0
                    let r = CGRect(x: x, y: CGFloat(row) * (size + gap), width: size, height: size)
                    let box = Path(roundedRect: r, cornerRadius: min(4, size * 0.15))
                    let isStation = st.contains(i + 1) && i + 1 < target
                    if i < filled {
                        c.fill(box, with: .color(team.color))
                        c.stroke(box, with: .color(team.inkColor), lineWidth: 1)
                        var ck = Path()
                        ck.move(to: CGPoint(x: r.minX + size * 0.25, y: r.midY)); ck.addLine(to: CGPoint(x: r.minX + size * 0.43, y: r.minY + size * 0.7))
                        ck.addLine(to: CGPoint(x: r.minX + size * 0.76, y: r.minY + size * 0.3))
                        c.stroke(ck, with: .color(team.inkColor), style: StrokeStyle(lineWidth: max(1.5, size * 0.1), lineCap: .round, lineJoin: .round))
                    } else {
                        c.fill(box, with: .color(Color.white.opacity(0.08)))
                        c.stroke(box, with: .color(ExplainInk.cream.opacity(isStation ? 0.7 : 0.3)), style: StrokeStyle(lineWidth: 1, dash: isStation ? [3, 2] : []))
                    }
                    if isStation && i >= filled {
                        c.stroke(Path(ellipseIn: r.insetBy(dx: size * 0.3, dy: size * 0.3)), with: .color(ExplainInk.amber), lineWidth: 1.2)
                    }
                    if i == target - 1 && i >= filled {
                        var tri = Path()
                        tri.move(to: CGPoint(x: r.midX, y: r.minY + size * 0.22)); tri.addLine(to: CGPoint(x: r.minX + size * 0.78, y: r.maxY - size * 0.22))
                        tri.addLine(to: CGPoint(x: r.minX + size * 0.22, y: r.maxY - size * 0.22)); tri.closeSubpath()
                        c.fill(tri, with: .color(ExplainInk.amber))
                    }
                }
            }
        }
        .frame(height: CGFloat(ExplainGame.boxes(target: target, width: 250).rows) * (CGFloat(max(8, ExplainGame.boxes(target: target, width: 250).size)) + 3))
        .accessibilityHidden(true)
    }
}

/// A paper card per team, in team order: the shape and name, the wheel, and the boxes.
struct StampCard: View {
    let team: ExplainTeamLook
    let shown: Int
    let target: Int
    var lifted = false
    @Environment(\.ski) private var ski

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                TeamGlyph(look: team, size: 20)
                Text(team.name).font(ski.type.text(16, .bold)).foregroundStyle(ExplainInk.ink).lineLimit(1)
                Spacer(minLength: 6)
                NumberWheel(value: shown, team: team)
            }
            StampBoxes(target: target, filled: shown, team: team)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(ExplainInk.paper))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(team.inkColor.opacity(0.4), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 0, x: 0, y: 4)
        .scaleEffect(lifted ? 1.025 : 1)
        .animation(.easeOut(duration: 0.2), value: lifted)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.explainCardA11y(team: team.name, n: String(shown), total: String(target)))
    }
}

/// The snowball clock: a line of two straight stretches, and a ball that rolls down it growing. The last five seconds are the
/// second stretch; amber only there. Cream line work on the cloth, no numbers.
struct SnowballClock: View {
    let seconds: Int
    let progress: Double

    var body: some View {
        Canvas { c, size in
            let ch = 110.0
            let s = min(size.width / 342, size.height / ch)
            let ox = (size.width - 342 * s) / 2, oy = (size.height - ch * s) / 2
            func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + CGFloat(x) * s, y: oy + CGFloat(y) * s) }
            let a = pt(330, 18), b = pt(128, (ch * 0.44).rounded()), e = pt(20, ch - 8)
            let ball = ExplainGame.snowball(seconds: Double(seconds), band: ch, p: progress)
            let last = ball.segment == 2
            var l1 = Path(); l1.move(to: a); l1.addLine(to: b)
            var l2 = Path(); l2.move(to: b); l2.addLine(to: e)
            c.stroke(l1, with: .color(ExplainInk.cream.opacity(0.55)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 4]))
            c.stroke(l2, with: .color((last ? ExplainInk.amber : ExplainInk.cream).opacity(last ? 0.95 : 0.55)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 4]))
            let centre = pt(ball.cx, ball.cy), r = CGFloat(ball.r) * s
            let circle = Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r))
            c.fill(circle, with: .color(ExplainInk.paper))
            c.stroke(circle, with: .color(last ? ExplainInk.amber : ExplainInk.cream), lineWidth: last ? 2.5 : 1.5)
            // the turn of the ball: two arcs that rotate with it
            let rot = Angle.degrees(ball.rot)
            for k in 0 ..< 2 {
                var arc = Path()
                arc.addArc(center: centre, radius: r * 0.6, startAngle: rot + .degrees(Double(k) * 180), endAngle: rot + .degrees(Double(k) * 180 + 70), clockwise: false)
                c.stroke(arc, with: .color(ExplainInk.shaded), style: StrokeStyle(lineWidth: max(1, r * 0.1), lineCap: .round))
            }
        }
        .aspectRatio(342.0 / 110.0, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// A cream button with a shadow that closes when pressed (the family's button).
struct CreamButton: View {
    let title: String
    var fill: Color = ExplainInk.cream
    var ink: Color = ExplainInk.ink
    var big = false
    let action: () -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        Button(action: action) {
            Text(title).font(ski.type.text(big ? 24 : 18, .heavy)).foregroundStyle(ink)
                .frame(maxWidth: .infinity, minHeight: big ? 110 : 52)
                .background(RoundedRectangle(cornerRadius: 12).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(ink.opacity(0.35), lineWidth: 1).padding(4))
        }
        .buttonStyle(PressedShadow())
        .accessibilityLabel(title)
    }
}

struct PressedShadow: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .shadow(color: .black.opacity(0.4), radius: 0, x: 0, y: configuration.isPressed ? 0 : 5)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// A choice chip of the setup: cream when on, a dark outline when off. At least 44 high.
struct ExplainChip: View {
    let title: String
    let on: Bool
    var glyph: ExplainTeamLook?
    let action: () -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let glyph { TeamGlyph(look: glyph, size: 18) }
                Text(title).font(ski.type.text(15, .bold)).lineLimit(1)
            }
            .foregroundStyle(on ? ExplainInk.ink : ExplainInk.cream)
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 10).fill(on ? ExplainInk.cream : Color.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(ExplainInk.cream.opacity(on ? 0 : 0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The word on its card: fitted with the real font between 22 and 84 (forehead: 40 to 150), a hairline frame inside.
struct WordCard: View {
    let text: String
    var forehead = false
    var rotated = false

    var body: some View {
        GeometryReader { g in
            let w = g.size.width - (forehead ? 110 : 39), h = g.size.height - (forehead ? 250 : 52)
            let size = ExplainModel.fitSize(text, width: max(40, w), height: max(40, h), hi: forehead ? 150 : 84, lo: forehead ? 40 : 22)
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(ExplainInk.paper).shadow(color: ExplainInk.shaded, radius: 0, x: 0, y: 5)
                RoundedRectangle(cornerRadius: 10).stroke(ExplainInk.ink.opacity(0.25), lineWidth: 1).padding(7)
                Text(text).font(WordFont.heavy(size)).foregroundStyle(ExplainInk.ink)
                    .multilineTextAlignment(.center).lineSpacing(0).lineLimit(nil).minimumScaleFactor(0.5)
                    .frame(width: max(40, w), height: max(40, h))
            }
        }
    }
}

enum WordFont {
    static func heavy(_ size: CGFloat) -> Font { .custom("IBMPlexSansHebrew-Bold", size: size) }
}
