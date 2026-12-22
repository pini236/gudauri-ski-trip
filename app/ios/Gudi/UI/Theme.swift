import SwiftUI
import UIKit
import CoreText
import GudiDomain

/// The site's tokens as SwiftUI colours, by day or by night (GudiDomain's `Palette`, tested against site/css/site.css).
struct SkiColors {
    let p: Palette
    var dark: Bool { p.dark }
    var snow: Color { Color(rgb: p.snow) }
    var paper: Color { Color(rgb: p.paper) }
    var ink: Color { Color(rgb: p.ink) }
    var muted: Color { Color(rgb: p.muted) }
    var rule: Color { Color(rgb: p.rule) }
    var glacier: Color { Color(rgb: p.glacier) }
    var green: Color { Color(rgb: p.green) }
    var blue: Color { Color(rgb: p.blue) }
    var red: Color { Color(rgb: p.red) }
    var onBoard: Color { Color(rgb: p.onBoard) }
    var accent: Color { Color(rgb: p.accent) }
    var dash: Color { Color(rgb: p.dash) }
    var black: Color { Color(rgb: p.black) }
    var lift: Color { Color(rgb: p.lift) }
    var casing: Color { Color(rgb: p.casing) }
    var peak: Color { Color(rgb: p.peak) }
    var grid: Color { Color(rgb: p.grid) }
    var water: Color { Color(rgb: p.water) }
    var waterEdge: Color { Color(rgb: p.waterEdge) }
    var road: Color { Color(rgb: p.road) }
    var roadMain: Color { Color(rgb: p.roadMain) }
    var contour: Color { Color(rgb: p.contour) }
    var contourI: Color { Color(rgb: p.contourI) }
    var village: Color { Color(rgb: p.village) }
    /// A run's colour by its name in the data (green, blue, red, black); black for anything else.
    func run(_ c: String) -> Color {
        switch c { case "green": green; case "blue": blue; case "red": red; default: black }
    }
    // the boarding pass's own print (--bp-*)
    var bpPaper: Color { Color(rgb: p.bpPaper) }
    var bpPaper2: Color { Color(rgb: p.bpPaper2) }
    var bpInk: Color { Color(rgb: p.bpInk) }
    var bpMuted: Color { Color(rgb: p.bpMuted) }
    var bpStrip: Color { Color(rgb: p.bpStrip) }
    var bpOnStrip: Color { Color(rgb: p.bpOnStrip) }
    var bpAccent: Color { Color(rgb: p.bpAccent) }
}

/// Fonts per language for the parts that set a face by language: Hebrew and English in Fredoka for display (wdth 88, wght 600),
/// Russian in Rubik 600, Georgian in Noto Sans Georgian; text in Rubik and Noto Sans Georgian (design/enamel/README.md, "Type").
struct SkiType {
    let lang: Lang

    /// The display sizes were drawn for a very narrow face; these keep the same measure in the new ones.
    static func scale(_ lang: Lang) -> CGFloat { switch lang { case .he, .en: 0.72; case .ru: 0.64; case .ka: 0.72 } }
    var displayScale: CGFloat { SkiType.scale(lang) }
    /// The scaled size, but text that was readable stays at 12 or more.
    static func shown(_ size: CGFloat, _ k: CGFloat) -> CGFloat { max(min(size, 12), size * k) }

    func display(_ size: CGFloat) -> Font {
        let s = SkiType.shown(size, displayScale)
        switch lang {
        case .he, .en: return Font(GudiFace.fredoka(s))
        case .ru: return Font(GudiFace.rubik(s, 600))
        case .ka: return Font(GudiFace.uiFont(.georgian, size: s, weight: 700))
        }
    }

    /// Fixed size (see STATUS 1.11.2026): the older screens draw their text at the sizes the canvas gave.
    func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let bold = weight != .regular && weight != .medium
        let w: CGFloat = bold ? 700 : weight == .medium ? 500 : 400
        switch lang {
        case .he, .en: return Font(GudiFace.uiFont(.heebo, size: size, weight: w))
        case .ru: return Font(GudiFace.uiFont(.system, size: size, weight: w))
        case .ka: return Font(GudiFace.uiFont(.georgian, size: size, weight: w))
        }
    }
}

extension Font {
    /// Codes and big numbers of the older parts, always in the title face, at the narrow face's old size.
    static func display(_ size: CGFloat) -> Font { Font(GudiFace.fredoka(SkiType.shown(size, 0.72))) }
}

extension View {
    /// A part drawn as art at fixed sizes (the boarding pass, the sign post, the games, the maps and their labels):
    /// its text stays at the default size whatever the phone's text size, as the canvas drew it.
    func fixedType() -> some View { dynamicTypeSize(.large) }
}

struct Ski {
    let colors: SkiColors
    let type: SkiType
}

private struct SkiKey: EnvironmentKey {
    static let defaultValue = Ski(colors: SkiColors(p: .day), type: SkiType(lang: .he))
}

extension EnvironmentValues {
    var ski: Ski {
        get { self[SkiKey.self] }
        set { self[SkiKey.self] = newValue }
    }
}

extension Color {
    /// 0xRRGGBB
    init(rgb v: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255,
                  blue: Double(v & 255) / 255, opacity: opacity)
    }
    /// #RRGGBB
    init(hex: String) { self.init(rgb: UInt32(hex.dropFirst(), radix: 16) ?? 0) }
}
