import SwiftUI
import GudiDomain

/// The Enamel colours (design/enamel/README.md) as SwiftUI colours; the older screens read the same palette through `SkiColors`.
struct GudiColors {
    let t: RedesignTokens
    init(night: Bool) { t = night ? .night : .day }
    init(_ t: RedesignTokens) { self.t = t }
    /// On petrol enamel: white ink and wires, by day and by night.
    static let chrome = GudiColors(.chrome)
    private func c(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, opacity: Double((v >> 24) & 255) / 255)
    }
    var ink: Color { c(t.ink) }
    var ink2: Color { c(t.ink2) }
    var line: Color { c(t.line) }
    var lineStrong: Color { c(t.lineStrong) }
    var surf: Color { c(t.surf) }
    var good: Color { c(t.good) }
    var acc: Color { c(t.acc) }
    var onAcc: Color { c(t.onAcc) }
    var veil: Color { c(t.veil) }
    var halo: Color { c(t.halo) }
    var red: Color { c(t.red) }
    var onRed: Color { c(t.onRed) }
    var bg: Color { c(t.bg) }
    var paper: Color { c(t.paper) }
    var onInk: Color { c(t.onInk) }
}

private struct GudiColorsKey: EnvironmentKey { static let defaultValue: GudiColors? = nil }
extension EnvironmentValues {
    /// Where no view above set them, the day or night of the page's own palette (`ski`), so a card never keeps the day's white at night.
    var gudi: GudiColors { get { self[GudiColorsKey.self] ?? GudiColors(night: ski.colors.dark) } set { self[GudiColorsKey.self] = newValue } }
}
extension View {
    /// Day or night tokens for the new parts below this view.
    func gudiColors(night: Bool) -> some View { environment(\.gudi, GudiColors(night: night)) }
}
