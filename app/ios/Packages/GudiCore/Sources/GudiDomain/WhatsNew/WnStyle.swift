import Foundation

/// The ONE place for the look of "new this season" on the map (decision 110, the designer's round 4 spec,
/// design/handoff/2026-12-13-whats-new-2/README.md "Round 4"): the approximate run line, the approximate lift cable and
/// the "new" mark. A port of Android's `WhatsNewStyle.kt` with the same names and numbers; colours are 0xAARRGGBB, sizes
/// in points (the boards' dp).
///
/// Runs: a hollow line, the same path drawn three times (casing, difficulty colour, a thin core in the casing colour);
/// round caps, no dash, no fade, no glow, never slope colours, never beads or arrows.
/// Lifts: a hollow cable (wire and core), tower ticks on the picture only (none on the carpet), real stations.
/// Mark: a four-point star centred ON the line, no stem: a far disc, or a capsule with the word when near or selected.
public enum WnStyle {
    // ---- runs (hollow line)
    /// the picture stage: casing, colour, core (measured runs there are 4.6 / 2.7)
    public static let runPicCasing: Float = 6.2
    public static let runPicColour: Float = 4.8
    public static let runPicCore: Float = 2.0
    /// the live model: casing, colour, core (measured 3.6 / 2.2)
    public static let runLiveCasing: Float = 5.2
    public static let runLiveColour: Float = 4.0
    public static let runLiveCore: Float = 1.6
    /// chosen (the shelf's middle card, the open card)
    public static let runSelCasing: Float = 8.0
    public static let runSelColour: Float = 6.4
    public static let runSelCore: Float = 2.6
    /// close up the chosen widths grow by this, on top of the stage's own line scale
    public static let runSelNear: Float = 1.35

    public static let blueDay: UInt32 = 0xFF1B6FDB
    public static let blueNight: UInt32 = 0xFF6CB4FF
    public static let casingDay: UInt32 = 0xFFFFFFFF
    public static let casingNight: UInt32 = 0xFF081020
    /// casing alpha as the measured runs have it
    public static let casingAPic: Float = 0.92
    public static let casingALiveDay: Float = 0.95
    public static let casingALiveNight: Float = 0.70
    /// a route that is not lit while the shelf shows another lens
    public static let quietA: Float = 0.40

    // ---- lifts (hollow cable)
    public static let liftPicWire: Float = 2.8
    public static let liftPicCore: Float = 1.1
    public static let liftLiveWire: Float = 3.0
    public static let liftLiveCore: Float = 1.2
    public static let liftLiveA: Float = 0.85
    /// tower ticks on the picture: width, height, the bar across, one every sixth of the length (none on the carpet)
    public static let tickW: Float = 1.15
    public static let tickH: Float = 5
    public static let tickBar: Float = 3.2
    public static let tickEvery: Float = 1.0 / 6.0
    /// stations: a rounded rectangle
    public static let stationW: Float = 6.8
    public static let stationH: Float = 5
    public static let stationR: Float = 1.4
    public static let wireDay: UInt32 = 0xFF22303F
    public static let wireNight: UInt32 = 0xFFC9D5E2
    public static let coreDay: UInt32 = 0xFFFFFFFF
    public static let coreNight: UInt32 = 0xFF081020

    // ---- the "new" mark
    public static let accentDay: UInt32 = 0xFF6B3FD4
    public static let accentNight: UInt32 = 0xFFB79CFF
    public static let onAccentDay: UInt32 = 0xFFFFFFFF
    public static let onAccentNight: UInt32 = 0xFF0F1828
    /// the far disc's 1 pt hairline (the sheets' `line`)
    public static let lineDay: UInt32 = 0x240E2233
    public static let lineNight: UInt32 = 0x2EEAF1F8
    public static let markHairline: Float = 1
    /// far view: a casing-colour disc with an accent star
    public static let markDisc: Float = 16
    public static let markStar: Float = 10
    /// near view and selected: a capsule with the star and the word (app.wn_mark)
    public static let markCapsuleH: Float = 22
    public static let markCapsuleR: Float = 11
    public static let markCapsuleText: Float = 11.5
    public static let markCapsuleRing: Float = 2
    /// the capsule's half width for the blocker rule (star, word and padding; the same 26 as Android's tests)
    public static let markCapsuleHalfW: Float = 26
    /// the picture's pinch from which every mark is the capsule
    public static let markNearZoom: Float = 1.6
    /// the live model: the capsule once the camera is closer than its opening (hero) framing, with a 5 % margin
    public static let markNearZoomLive: Float = 1.05
    /// anchor: a station blocks a mark within this (centre to centre)
    public static let markStation: Float = 14
    /// every other blocker keeps this margin round its own box
    public static let markMargin: Float = 6
    /// far view: marks closer than this become one (the first in shelf order stays)
    public static let markMerge: Float = 44
    /// the anchor's slide along the line: 5 % steps, alternating, up to 25 % from the middle
    public static let markSlides: [Float] = [0.5, 0.55, 0.45, 0.6, 0.4, 0.65, 0.35, 0.7, 0.3, 0.75, 0.25]

    // ---- the map tag of the chosen route
    public static let tagR: Float = 9
    public static let tagName: Float = 12.5
    public static let tagSub: Float = 10.5

    public static func runColour(_ color: String?, night: Bool) -> UInt32 {
        switch color {
        case "green": return 0xFF178A4A
        case "red": return 0xFFD8362C
        case "black": return night ? 0xFFEAF1F8 : 0xFF14171B
        default: return night ? blueNight : blueDay
        }
    }
    public static func casing(_ night: Bool) -> UInt32 { night ? casingNight : casingDay }
    public static func casingA(picture: Bool, night: Bool) -> Float { picture ? casingAPic : night ? casingALiveNight : casingALiveDay }
    public static func accent(_ night: Bool) -> UInt32 { night ? accentNight : accentDay }
    public static func onAccent(_ night: Bool) -> UInt32 { night ? onAccentNight : onAccentDay }
    public static func wire(_ night: Bool) -> UInt32 { night ? wireNight : wireDay }
    public static func core(_ night: Bool) -> UInt32 { night ? coreNight : coreDay }
    public static func line(_ night: Bool) -> UInt32 { night ? lineNight : lineDay }

    /// The four-point star of the mark: eight points (x, y) round centre (cx, cy), outer radius r, inner .38 r.
    public static func star(cx: Float, cy: Float, r: Float) -> [(Float, Float)] {
        let i = r * 0.38
        return [(cx, cy - r), (cx + i, cy - i), (cx + r, cy), (cx + i, cy + i), (cx, cy + r), (cx - i, cy + i), (cx - r, cy), (cx - i, cy - i)]
    }
}
