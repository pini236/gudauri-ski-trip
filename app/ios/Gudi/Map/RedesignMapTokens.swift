import SwiftUI

/// The redesign palette from `design/handoff/2026-11-21-redesign-day-gaps` and Android's `SheetInk`.
/// Kept local to the map until the remaining iPhone screens move to the redesigned palette.
extension SkiColors {
    var redesignInk: Color { Color(rgb: dark ? 0xEAF1F8 : 0x0E2233) }
    var redesignInk2: Color { Color(rgb: dark ? 0xA9B9CC : 0x40556A) }
    var redesignAccent: Color { Color(rgb: dark ? 0xB79CFF : 0x6B3FD4) }
    var redesignOnAccent: Color { Color(rgb: dark ? 0x0F1828 : 0xFFFFFF) }
    var redesignSheet: Color { Color(rgb: dark ? 0x0F1828 : 0xF7FAFD) }
    var redesignIconSurface: Color { Color(rgb: dark ? 0x233248 : 0xE7ECF2) }
}
