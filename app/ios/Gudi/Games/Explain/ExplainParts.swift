import SwiftUI
import UIKit
import GudiDomain

// The games' design language (decision 96, design/games-explain/DESIGN-LANGUAGE.md; Android `game/explain/ExplainParts.kt`): the
// family's printed cloth, paper, ink, and the family's seat colours and shapes for the teams (never red: red is Assaf's).
enum ExplainInk {
    static let cloth = YanivStyle.cloth, deep = YanivStyle.clothDeep, night = YanivStyle.night
    static let paper = YanivStyle.paper, shaded = YanivStyle.paper2, cream = YanivStyle.cream
    static let ink = YanivStyle.ink, amber = YanivStyle.amber, muted = Color(rgb: 0x5E5A52)
    static let club = Color(rgb: 0x17824F)

    /// Rubik as a UIKit font (the word's measuring font, the same face the card draws).
    static func rubikUI(_ size: CGFloat, _ weight: CGFloat) -> UIFont {
        let attrs: [UIFontDescriptor.AttributeName: Any] = [
            .name: "Rubik-Regular",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [NSNumber(value: 0x7767_6874): weight],
        ]
        return UIFont(descriptor: UIFontDescriptor(fontAttributes: attrs), size: size)
    }
}

extension ExplainTeamLook {
    /// The Yaniv seat whose colour and shape the team wears: orange circle 0, blue square 2, green pentagon 4, violet diamond 3.
    var seat: Int {
        switch shape { case .circle: 0; case .square: 2; case .pentagon: 4; case .diamond: 3 }
    }
}

/// A team's mark: the family's seat shape in its colour.
struct TeamGlyph: View {
    let look: ExplainTeamLook
    var size: CGFloat = 22

    var body: some View {
        SeatShape(seat: look.seat).fill(look.color).frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// The score: Yaniv's number wheels, two wheels in a 3 pt frame of the team's colour (decision 104). It only shows the number it is
/// given (the engine's score); the model steps the number a point at a time and each step turns a wheel a numeral.
struct ScoreWheel: View {
    let value: Int
    let team: ExplainTeamLook
    var numeral: CGFloat = 30

    var body: some View {
        NumberWheels(value: Double(value), wheels: 2, numeral: numeral)
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 10).fill(team.color))
            .animation(.easeOut(duration: 0.3), value: value)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(S.gameExplainCdWheel(team: team.name, n: String(value)))
    }
}

/// A box per word up to the target, in rows of one third of the target that fill from the start side, so the last box of each row
/// is a station (dashed ink with a ring) or the summit (an ink triangle). Boxes have radius 4 and an ink edge; a won word fills the
/// next box in the team's colour with an ink check. The box size comes from the fixture rule (`ExplainGame.boxes`).
struct StampBoxes: View {
    let target: Int
    let filled: Int
    let team: ExplainTeamLook
    @State private var width: CGFloat = 220
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        let b = ExplainGame.boxes(target: target, width: Double(width))
        let size = CGFloat(max(8, b.size)), gap: CGFloat = 3
        let st = ExplainGame.stations(target)
        let rtl = dir == .rightToLeft
        Canvas { c, canvas in
            let ink = ExplainInk.ink
            for i in 0 ..< target {
                let row = i / b.perRow, col = i % b.perRow
                let x = rtl ? canvas.width - CGFloat(col + 1) * (size + gap) + gap : CGFloat(col) * (size + gap)
                let r = CGRect(x: x, y: CGFloat(row) * (size + gap), width: size, height: size)
                let box = Path(roundedRect: r, cornerRadius: 4)
                let done = i < filled
                let summit = i == target - 1
                let station = !summit && st.contains(i + 1)
                if done { c.fill(box, with: .color(team.color)) }
                if station && !done {
                    c.stroke(box, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, dash: [3.5, 2.5]))
                    c.stroke(Path(ellipseIn: CGRect(x: r.midX - size * 0.16, y: r.midY - size * 0.16, width: size * 0.32, height: size * 0.32)), with: .color(ink), lineWidth: 1.3)
                } else {
                    c.stroke(box, with: .color(ink.opacity(done ? 0.9 : 0.55)), lineWidth: 1.2)
                }
                if done && size >= 12 {
                    var ck = Path()
                    ck.move(to: CGPoint(x: r.minX + size * 0.25, y: r.minY + size * 0.52)); ck.addLine(to: CGPoint(x: r.minX + size * 0.43, y: r.minY + size * 0.7))
                    ck.addLine(to: CGPoint(x: r.minX + size * 0.76, y: r.minY + size * 0.3))
                    c.stroke(ck, with: .color(ink), lineWidth: 2)
                }
                if summit && !done {
                    var tri = Path()
                    tri.move(to: CGPoint(x: r.midX, y: r.minY + size * 0.2)); tri.addLine(to: CGPoint(x: r.minX + size * 0.82, y: r.minY + size * 0.76))
                    tri.addLine(to: CGPoint(x: r.minX + size * 0.18, y: r.minY + size * 0.76)); tri.closeSubpath()
                    c.fill(tri, with: .color(ink))
                }
            }
        }
        .frame(height: CGFloat(b.rows) * (size + gap))
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = max(60, $0) }
        .accessibilityHidden(true)
    }
}

/// A team's stamp card on paper (radius 24, a soft lower edge; Android `StampCard`): at the start side the team's mark and name over
/// its number wheels, then the boxes. The playing team's card has a 3 pt frame in its colour. The cards never re-sort.
struct StampCard: View {
    let team: ExplainTeamLook
    let shown: Int
    let target: Int
    var active = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(spacing: 6) {
                HStack(spacing: 5) {
                    TeamGlyph(look: team, size: 15)
                    Text(team.name).font(YanivStyle.rubik(14, 800)).foregroundStyle(ExplainInk.ink).lineLimit(1).frame(maxWidth: 96)
                }
                ScoreWheel(value: shown, team: team)
            }
            .fixedSize()
            StampBoxes(target: target, filled: shown, team: team)
        }
        .padding(14)
        .paperCard()
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(active ? team.color : .clear, lineWidth: 3))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.gameExplainCdWheel(team: team.name, n: String(shown)))
    }
}

extension View {
    /// The games' paper card (the `paper` style of g.css): radius 24, a soft darker edge under it on the cloth.
    func paperCard() -> some View {
        background(RoundedRectangle(cornerRadius: 24).fill(ExplainInk.paper))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .background(RoundedRectangle(cornerRadius: 24).fill(ExplainInk.night.opacity(0.35)).offset(y: 5))
    }
}

/// The snowball clock (K1, K4; Android `SnowClock`): no number on screen, the ball's place on the slope is the clock. Three trees
/// stand as gates on the course, the part already rolled is a solid packed line and the rest a dashed trail; the ball grows as it
/// rolls; the last five seconds turn amber.
struct SnowballClock: View {
    let seconds: Int
    let progress: Double

    var body: some View {
        Canvas { c, size in
            let ch = 110.0
            let k = size.width / 342
            func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: CGFloat(x) * k, y: CGFloat(y) * k) }
            let a = pt(330, 18), m = pt(128, (ch * 0.44).rounded(.down)), z = pt(20, ch - 8)
            let ball = ExplainGame.snowball(seconds: Double(seconds), band: ch, p: progress)
            let left = Double(seconds) * (1 - progress)
            let late = left > 0 && left <= 5
            let line = late ? ExplainInk.amber : ExplainInk.cream
            var course = Path(); course.move(to: a); course.addLine(to: m); course.addLine(to: z)
            c.stroke(course, with: .color(line.opacity(0.35)), style: StrokeStyle(lineWidth: 2, dash: [8, 7]))
            let centre = pt(ball.cx, ball.cy), r = CGFloat(ball.r) * k
            var rolled = Path(); rolled.move(to: a); if centre.x < m.x { rolled.addLine(to: m) }; rolled.addLine(to: centre)
            c.stroke(rolled, with: .color(line.opacity(0.9)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            for f in [0.25, 0.5, 0.75] {
                let p = f < 0.5 ? CGPoint(x: a.x + (m.x - a.x) * f / 0.5, y: a.y + (m.y - a.y) * f / 0.5)
                    : CGPoint(x: m.x + (z.x - m.x) * (f - 0.5) / 0.5, y: m.y + (z.y - m.y) * (f - 0.5) / 0.5)
                let tx = p.x, ty = p.y - 6, th: CGFloat = 16
                var tree = Path(); tree.move(to: CGPoint(x: tx, y: ty - th)); tree.addLine(to: CGPoint(x: tx + th * 0.42, y: ty)); tree.addLine(to: CGPoint(x: tx - th * 0.42, y: ty)); tree.closeSubpath()
                c.fill(tree, with: .color(ExplainInk.club.opacity(progress >= f ? 0.55 : 1)))
                var trunk = Path(); trunk.move(to: CGPoint(x: tx, y: ty)); trunk.addLine(to: CGPoint(x: tx, y: ty + 4))
                c.stroke(trunk, with: .color(ExplainInk.cream.opacity(0.6)), lineWidth: 2)
            }
            c.fill(Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r + 3, width: 2 * r, height: 2 * r)), with: .color(.black.opacity(0.27)))
            c.fill(Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r)), with: .color(.white))
            let rot = Angle.degrees(ball.rot)
            var a1 = Path(); a1.addArc(center: centre, radius: r * 0.62, startAngle: rot + .degrees(20), endAngle: rot + .degrees(90), clockwise: false)
            var a2 = Path(); a2.addArc(center: centre, radius: r * 0.38, startAngle: rot + .degrees(200), endAngle: rot + .degrees(260), clockwise: false)
            c.stroke(a1, with: .color(ExplainInk.shaded), lineWidth: r * 0.08)
            c.stroke(a2, with: .color(ExplainInk.shaded), lineWidth: r * 0.07)
            if late { c.stroke(Path(ellipseIn: CGRect(x: centre.x - r - 3, y: centre.y - r - 3, width: 2 * r + 6, height: 2 * r + 6)), with: .color(ExplainInk.amber), lineWidth: 2) }
        }
        .frame(height: 99)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// A big button: a raised block of `fill` with the printed edge under it, which closes when it is pressed (Android `Button`).
struct BlockButton: View {
    let title: String
    let fill: Color
    let onFace: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(YanivStyle.rubik(18, 800)).foregroundStyle(onFace).multilineTextAlignment(.center).lineLimit(2)
                .padding(.horizontal, 20).frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(EdgeBlockStyle(fill: fill, edge: fill == YanivStyle.cream ? GK.edge : ExplainInk.night.opacity(0.45), radius: 14, depth: 4))
        .accessibilityLabel(title)
    }
}

/// A chip: the family's segment. Chosen is cream, weight 800 and the printed edge under it; never a fill alone.
struct ExplainChip: View {
    let title: String
    let on: Bool
    var glyph: ExplainTeamLook?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let glyph { TeamGlyph(look: glyph, size: 18) }
                Text(title).font(YanivStyle.rubik(15, on ? 800 : 700)).lineLimit(1)
            }
            .foregroundStyle(on ? ExplainInk.ink : ExplainInk.cream)
            .padding(.horizontal, 14).frame(minWidth: 46, minHeight: 46)
            .background {
                if on { RoundedRectangle(cornerRadius: 12).fill(GK.edge).offset(y: 3) }
                RoundedRectangle(cornerRadius: 12).fill(on ? ExplainInk.cream : GK.veil)
            }
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? ExplainInk.cream : GK.hair, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The word on a tilted paper card (K5): Rubik 900, the largest size between 22 and 84 (forehead: 40 to 150) that fits in up to
/// two lines, an inner hairline frame and a soft lower edge.
struct WordCard: View {
    let text: String
    var forehead = false
    var tilt = true

    var body: some View {
        GeometryReader { g in
            let w = g.size.width - 44, h = g.size.height - 44
            let size = ExplainModel.fitSize(text, width: max(40, w), height: max(40, h), hi: forehead ? 150 : 84, lo: forehead ? 40 : 22)
            Text(text).font(YanivStyle.rubik(size, 900)).foregroundStyle(ExplainInk.ink)
                .multilineTextAlignment(.center).lineSpacing(0).lineLimit(2).minimumScaleFactor(0.5)
                .frame(width: max(40, w), height: max(40, h))
                .frame(width: g.size.width, height: g.size.height)
        }
        .wordPaper(tilt: tilt)
    }
}

extension View {
    /// The word's paper: radius 14, a hairline 6 pt inside, a soft lower edge, tilted 1.5 degrees.
    func wordPaper(tilt: Bool = true) -> some View {
        background(RoundedRectangle(cornerRadius: 14).fill(ExplainInk.paper))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(ExplainInk.ink.opacity(0.16), lineWidth: 1).padding(6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .background(RoundedRectangle(cornerRadius: 14).fill(ExplainInk.night.opacity(0.4)).offset(y: 6))
            .rotationEffect(.degrees(tilt ? -1.5 : 0))
    }
}

/// The cards played this round as a small paper stack, one sheet per card up to five, each a little turned (K3).
struct CardStack: View {
    let cards: Int

    var body: some View {
        Canvas { c, size in
            let n = min(5, max(0, cards))
            let w = size.width * 0.62, h = size.height * 0.78
            if n == 0 {
                c.stroke(Path(roundedRect: CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h), cornerRadius: 3), with: .color(ExplainInk.paper.opacity(0.25)), lineWidth: 1)
                return
            }
            for i in 0 ..< n {
                let a = (Double(i) - Double(n - 1) / 2) * 5
                var g = c
                g.translateBy(x: size.width / 2, y: size.height * 0.9); g.rotate(by: .degrees(a)); g.translateBy(x: -size.width / 2, y: -size.height * 0.9)
                let tl = CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2 - CGFloat(i), width: w, height: h)
                g.fill(Path(roundedRect: tl.offsetBy(dx: 0, dy: 1.5), cornerRadius: 3), with: .color(ExplainInk.night.opacity(0.35)))
                g.fill(Path(roundedRect: tl, cornerRadius: 3), with: .color(ExplainInk.paper))
                g.stroke(Path(roundedRect: tl, cornerRadius: 3), with: .color(ExplainInk.ink.opacity(0.14)), lineWidth: 1)
            }
        }
        .frame(width: 34, height: 40)
        .accessibilityHidden(true)
    }
}

/// `נכון` (K2): one block in the team's colour, a hairline inner frame, a check and the word in Suez One; its 6 pt edge closes
/// when pressed.
struct OkBlock: View {
    let title: String
    let color: Color
    let height: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Canvas { c, s in
                    let w = s.width
                    var p = Path(); p.move(to: CGPoint(x: w * 0.12, y: w * 0.54)); p.addLine(to: CGPoint(x: w * 0.4, y: w * 0.8)); p.addLine(to: CGPoint(x: w * 0.9, y: w * 0.2))
                    c.stroke(p, with: .color(ExplainInk.ink), style: StrokeStyle(lineWidth: w * 0.14, lineCap: .round, lineJoin: .round))
                }
                .frame(width: 40, height: 40)
                .environment(\.layoutDirection, .leftToRight)
                Text(title).font(YanivStyle.shout(46, .he)).foregroundStyle(ExplainInk.ink)
            }
            .frame(maxWidth: .infinity).frame(height: height - 6)
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(ExplainInk.ink.opacity(0.3), lineWidth: 1).padding(8))
        }
        .buttonStyle(EdgeBlockStyle(fill: color, edge: ExplainInk.night.opacity(0.5), radius: 22, depth: 6))
        .accessibilityLabel(title)
    }
}
