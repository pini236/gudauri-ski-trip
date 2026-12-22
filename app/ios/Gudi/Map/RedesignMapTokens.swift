import SwiftUI

/// The Enamel palette (`design/enamel/README.md`) for the map page.
/// Kept local to the map until the remaining iPhone screens move to the redesigned palette.
extension SkiColors {
    var redesignInk: Color { Color(rgb: dark ? 0xF1F6F5 : 0x0A1F26) }
    var redesignInk2: Color { Color(rgb: dark ? 0xB9CFCF : 0x3F5A61) }
    var redesignAccent: Color { Color(rgb: dark ? 0xFFC02E : 0x0B3840) }
    var redesignOnAccent: Color { Color(rgb: dark ? 0x0A1F26 : 0xFFFFFF) }
    var redesignSheet: Color { Color(rgb: dark ? 0x0B2C33 : 0xFFFFFF) }
    var redesignIconSurface: Color { Color(rgb: dark ? 0x174650 : 0xE6EEEC) }
}
