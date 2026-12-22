import SwiftUI
import UIKit
import GudiDomain

/// The look of Yaniv: "ink on cloth and paper" (`design/games-yaniv/DESIGN-LANGUAGE.md`): a blue printed cloth, paper cards, ink
/// stamps; its own language, not the app's (decision 96). Rubik for the text and the numerals, Suez One for the shouts.
enum YanivStyle {
    static let cloth = Color(rgb: 0x203A9A), clothDeep = Color(rgb: 0x12235F), night = Color(rgb: 0x061226)
    static let saffron = Color(rgb: 0xFFC02E), saffronFoot = Color(rgb: 0xC98A00)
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
            .name: "Rubik-Light", // the file's PostScript name (its default instance is wght 300); "Rubik-Regular" matched nothing and fell back to the system face (design review IE1, IE2)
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

