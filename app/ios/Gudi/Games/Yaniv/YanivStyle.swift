import SwiftUI
import UIKit
import GudiDomain

/// The look of Yaniv: "ink on cloth and paper" (`design/games-yaniv/DESIGN-LANGUAGE.md`): a blue printed cloth, paper cards, ink
/// stamps; its own language, not the app's (decision 96). Rubik for the text and the numerals, Suez One for the shouts.
enum YanivStyle {
    static let cloth = Color(rgb: 0x1A2A6C), clothDeep = Color(rgb: 0x0F1A49), night = Color(rgb: 0x050818)
    static let paper = Color(rgb: 0xFBF5E6), paper2 = Color(rgb: 0xEFE5CC), cream = Color(rgb: 0xF7EFD9), ink = Color(rgb: 0x1A1B25)
    static let red = Color(rgb: 0xE2472F), redDeep = Color(rgb: 0xB32C1B), amber = Color(rgb: 0xFFC27A)
    static let grey = Color(rgb: 0x8B8B93)

    /// A seat is always a colour and a shape: circle, triangle, square, diamond, pentagon, hexagon.
    static let seatColors: [Color] = ([0xFF9A3D, 0xFF6B57, 0x62B5FF, 0xC9A8FF, 0x55D694, 0x35D0C8] as [UInt32]).map { Color(rgb: $0) }

    static func suitColor(_ s: Character?) -> Color {
        switch s {
        case "H": Color(rgb: 0xD63A2B)
        case "D": Color(rgb: 0x2456C9)
        case "C": Color(rgb: 0x17824F)
        default: ink
        }
    }
    static func suitGlyph(_ s: Character?) -> String {
        switch s { case "S": "♠"; case "H": "♥"; case "D": "♦"; case "C": "♣"; default: "★" }
    }
    static func rankText(_ c: String) -> String {
        if Yaniv.isJoker(c) { return "J★" }
        let r = String(c.first ?? "?")
        return r == "T" ? "10" : r
    }

    private static let wght: NSNumber = 0x7767_6874
    /// Rubik is a variable font: the `wght` axis sets the weight (as the app's Heebo).
    static func rubik(_ size: CGFloat, _ weight: CGFloat = 700) -> Font {
        let attrs: [UIFontDescriptor.AttributeName: Any] = [
            .name: "Rubik-Regular",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight],
        ]
        return Font(UIFont(descriptor: UIFontDescriptor(fontAttributes: attrs), size: size))
    }
    /// The shouts: Suez One has Hebrew and Latin only; Russian shouts are Rubik 900, Georgian is the app's Georgian face.
    static func shout(_ size: CGFloat, _ lang: Lang) -> Font {
        switch lang {
        case .he, .en: Font(UIFont(name: "SuezOne-Regular", size: size) ?? .systemFont(ofSize: size, weight: .black))
        case .ru: rubik(size, 900)
        case .ka: Font(UIFont(name: "NotoSansGeorgian-Regular", size: size) ?? .systemFont(ofSize: size, weight: .black))
        }
    }
}

/// A regular polygon (or a circle) for a seat's shape.
struct SeatShape: Shape {
    let seat: Int
    func path(in r: CGRect) -> Path {
        let sides = [0, 3, 4, 4, 5, 6][min(max(seat, 0), 5)]
        if sides == 0 { return Path(ellipseIn: r) }
        let c = CGPoint(x: r.midX, y: r.midY), rad = min(r.width, r.height) / 2
        var p = Path()
        let turn = seat == 3 ? 0.0 : (seat == 2 ? .pi / 4 : 0)      // the diamond is the square standing on its corner
        for i in 0..<sides {
            let a = -Double.pi / 2 + turn + Double(i) * 2 * .pi / Double(sides)
            let pt = CGPoint(x: c.x + rad * CGFloat(cos(a)), y: c.y + rad * CGFloat(sin(a)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// A card: paper with a rank and a suit (a glyph and a colour, never colour alone), or its red back.
struct YanivCard: View {
    let code: String?          // nil: the back
    var width: CGFloat = 52
    var selected = false
    var glow = false           // a card the player may take

    var body: some View {
        let h = width * 1.42
        ZStack {
            if let code {
                let suit = Yaniv.suit(code)
                RoundedRectangle(cornerRadius: width * 0.12).fill(YanivStyle.paper)
                VStack(spacing: 0) {
                    Text(YanivStyle.rankText(code)).font(YanivStyle.rubik(width * 0.48, 800))
                    Text(YanivStyle.suitGlyph(suit)).font(.system(size: width * 0.5, weight: .bold))
                }
                .foregroundStyle(Yaniv.isJoker(code) ? Color(rgb: 0xB8770B) : YanivStyle.suitColor(suit))
                .minimumScaleFactor(0.6).lineLimit(1)
            } else {
                RoundedRectangle(cornerRadius: width * 0.12).fill(YanivStyle.red)
                RoundedRectangle(cornerRadius: width * 0.08).stroke(YanivStyle.cream.opacity(0.7), lineWidth: 1.5).padding(width * 0.08)
                RoundedRectangle(cornerRadius: width * 0.04).stroke(YanivStyle.cream.opacity(0.35), lineWidth: 1).padding(width * 0.2)
            }
        }
        .frame(width: width, height: h)
        .overlay(RoundedRectangle(cornerRadius: width * 0.12).stroke(glow ? YanivStyle.amber : YanivStyle.ink.opacity(0.35), lineWidth: glow || selected ? 3 : 1))
        .offset(y: selected ? -h * 0.18 : 0)
        .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(code.map { "\(YanivStyle.rankText($0)) \(YanivStyle.suitGlyph(Yaniv.suit($0)))" } ?? S.yanivDeck)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
