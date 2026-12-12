/// The redesign's colours, day and night, as 0xAARRGGBB: Android's `SheetInk` (redesign/LiveSheets.kt) and the
/// design's page backgrounds. `RedesignTokensTests` reads the Kotlin file, so a colour changed there fails here.
public struct RedesignTokens: Sendable {
    public let ink, ink2, line, surf, good, acc, onAcc, veil, halo, red, onRed, bg, paper, lineStrong: UInt32
    public let night: Bool

    public static let day = RedesignTokens(
        ink: 0xFF0E2233, ink2: 0xFF40556A, line: 0x240E2233, surf: 0xEBF7FAFD, good: 0xFF198549, acc: 0xFF6B3FD4,
        onAcc: 0xFFFFFFFF, veil: 0x705C7294, halo: 0xF2FFFFFF, red: 0xFFE5352B, onRed: 0xFFFFFFFF,
        bg: 0xFFF2F5F9, paper: 0xFFFFFDF7, lineStrong: 0x660E2233, night: false)
    public static let night = RedesignTokens(
        ink: 0xFFEAF1F8, ink2: 0xFFA9B9CC, line: 0x2EEAF1F8, surf: 0xEB0F1828, good: 0xFF46D08A, acc: 0xFFB79CFF,
        onAcc: 0xFF0F1828, veil: 0x94060B16, halo: 0xF2060B16, red: 0xFFE5352B, onRed: 0xFF1B0705,
        bg: 0xFF0A1322, paper: 0xFF1B2638, lineStrong: 0x66EAF1F8, night: true)

    /// The name pill's text: the background's colour on the ink (B10).
    public var onInk: UInt32 { night ? 0xFF0F1828 : 0xFFFFFFFF }
}
