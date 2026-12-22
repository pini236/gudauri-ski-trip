/// The colours of the Enamel design (design/enamel/README.md), day and night, as 0xAARRGGBB: Android's `SheetInk`
/// (redesign/LiveSheets.kt). `RedesignTokensTests` reads the Kotlin file, so a colour changed there fails here.
public struct RedesignTokens: Sendable {
    public let ink, ink2, line, surf, good, acc, onAcc, veil, halo, red, onRed, bg, paper, lineStrong: UInt32
    public let night: Bool

    public static let day = RedesignTokens(
        ink: 0xFF0A1F26, ink2: 0xFF3F5A61, line: 0xFFC5D4D2, surf: 0xFFF1F6F5, good: 0xFF148046, acc: 0xFF0A7A73,
        onAcc: 0xFFFFFFFF, veil: 0x8C07272D, halo: 0xF2FFFFFF, red: 0xFFC4261D, onRed: 0xFFFFFFFF,
        bg: 0xFFF1F6F5, paper: 0xFFFFFFFF, lineStrong: 0xFF7F989A, night: false)
    public static let night = RedesignTokens(
        ink: 0xFFEAF5F3, ink2: 0xFFA3C0C2, line: 0xFF2B535B, surf: 0xFF07222A, good: 0xFF4FD893, acc: 0xFF63E0D2,
        onAcc: 0xFF0A1F26, veil: 0xA6030F14, halo: 0xF2030F14, red: 0xFFFF776A, onRed: 0xFF0A1F26,
        bg: 0xFF07222A, paper: 0xFF0E3039, lineStrong: 0xFF6E979C, night: true)
    /// What stands on petrol enamel (the chrome over the mountain, a sheet's head): the same by day and by night.
    public static let chrome = RedesignTokens(
        ink: 0xFFFFFFFF, ink2: 0xFFC9DEDD, line: 0xFF5F8A8F, surf: 0xFF0B3840, good: 0xFF4FD893, acc: 0xFFFFC02E,
        onAcc: 0xFF0A1F26, veil: 0xA6030F14, halo: 0xF2030F14, red: 0xFFFF776A, onRed: 0xFF0A1F26,
        bg: 0xFF0B3840, paper: 0xFF0B3840, lineStrong: 0xFFD9E5E4, night: true)

    /// The name pill's text: the background's colour on the ink (B10).
    public var onInk: UInt32 { night ? 0xFF0A1F26 : 0xFFFFFFFF }
}
