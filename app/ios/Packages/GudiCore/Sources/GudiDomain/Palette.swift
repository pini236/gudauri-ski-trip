/// The app's colours are the site's tokens (site/css/site.css, :root and :root[data-theme="dark"]), as hex RGB.
/// A colour changed on the site fails `TokensTests` until it is carried over, as on Android (`ui/Tokens.kt`).
public struct Palette: Sendable {
    public let snow, paper, ink, muted, rule, glacier, grid, lift, casing, green, blue, red, black, onBoard, accent, onAccent, dash, sky1, sky2, water, road, contour, peak, waterEdge, roadMain, village, contourI, lsDark, sn1, sn2, sn3, bpPaper, bpPaper2, bpInk, bpMuted, bpStrip, bpOnStrip, bpAccent: UInt32
    /// The snow's outline: light by day, none at night (transparent on the site).
    public let snEdge: UInt32?
    public let dark: Bool

    /// Each colour with the name of its CSS token, for the test.
    public var byToken: [String: UInt32] { [
        "snow": snow,
        "paper": paper,
        "ink": ink,
        "muted": muted,
        "rule": rule,
        "glacier": glacier,
        "grid": grid,
        "lift": lift,
        "casing": casing,
        "p-green": green,
        "p-blue": blue,
        "p-red": red,
        "p-black": black,
        "on-board": onBoard,
        "accent": accent,
        "on-accent": onAccent,
        "dash": dash,
        "sky1": sky1,
        "sky2": sky2,
        "water": water,
        "road": road,
        "contour": contour,
        "peak": peak,
        "water-edge": waterEdge,
        "road-main": roadMain,
        "vill": village,
        "contour-i": contourI,
        "ls-dark": lsDark,
        "sn1": sn1,
        "sn2": sn2,
        "sn3": sn3,
        "bp-paper": bpPaper,
        "bp-paper2": bpPaper2,
        "bp-ink": bpInk,
        "bp-muted": bpMuted,
        "bp-strip": bpStrip,
        "bp-on-strip": bpOnStrip,
        "bp-acc": bpAccent,
    ] }

    public static let day = Palette(snow: 0xF1F6F5, paper: 0xFFFFFF, ink: 0x0A1F26, muted: 0x3F5A61, rule: 0xC5D4D2, glacier: 0x0A7A73, grid: 0xDCE8E6, lift: 0x2B444B, casing: 0xFFFFFF, green: 0x148046, blue: 0x1B5FC9, red: 0xC92A23, black: 0x0A1F26, onBoard: 0xFFFFFF, accent: 0x0A7A73, onAccent: 0xFFFFFF, dash: 0x6A8387, sky1: 0xCFE6EA, sky2: 0xF1F6F5, water: 0x7FC4D6, road: 0xA39C90, contour: 0x7F9A9C, peak: 0x2F474E, waterEdge: 0x4C9DB4, roadMain: 0x877E70, village: 0xE6DCC8, contourI: 0x5C7A7E, lsDark: 0x0B3840, sn1: 0xFFFFFF, sn2: 0xEEF5F4, sn3: 0xCBDCDB, bpPaper: 0xF1F6F5, bpPaper2: 0xFFFFFF, bpInk: 0x0A1F26, bpMuted: 0x3F5A61, bpStrip: 0x2440A8, bpOnStrip: 0xFFFFFF, bpAccent: 0x2440A8, snEdge: 0xB9CBCB, dark: false)
    public static let night = Palette(snow: 0x07222A, paper: 0x0E3039, ink: 0xEAF5F3, muted: 0xA3C0C2, rule: 0x2B535B, glacier: 0x63E0D2, grid: 0x0F303A, lift: 0xC6DADB, casing: 0x07222A, green: 0x4FD893, blue: 0x6CB4FF, red: 0xFF776A, black: 0xEAF5F3, onBoard: 0x07222A, accent: 0xFFC02E, onAccent: 0x0A1F26, dash: 0x6E979C, sky1: 0x051A21, sky2: 0x0E3039, water: 0x1F6478, road: 0x6C675E, contour: 0x4C7078, peak: 0xC6DADB, waterEdge: 0x4796AC, roadMain: 0x8D8576, village: 0x37352E, contourI: 0x7198A0, lsDark: 0x0B3840, sn1: 0xE6F1F0, sn2: 0xC5D8D8, sn3: 0x96B2B5, bpPaper: 0x0E3039, bpPaper2: 0x123A44, bpInk: 0xEAF5F3, bpMuted: 0xA3C0C2, bpStrip: 0x3A55C4, bpOnStrip: 0xFFFFFF, bpAccent: 0x9FB2FF, snEdge: nil, dark: true)
}
