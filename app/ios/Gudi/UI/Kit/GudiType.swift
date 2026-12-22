import SwiftUI
import UIKit
import CoreText
import GudiDomain

/// The Enamel type (design/enamel/README.md): one chain by character, not by language. Fredoka (wdth 88, wght 600) for every
/// title, name, number, button and tab in Hebrew and Latin; Rubik for reading text (400, 500) and for Cyrillic at every weight;
/// Noto Sans Georgian for Georgian. The callers keep the weights of their role: 300, 600, 700 and 900 are the title voice.
/// Sizes are Android's sp sizes and follow Dynamic Type through the nearest text style; numbers of 40 and up stop at 130
/// percent (TypeScale).
enum GudiFace {
    /// The axes of a variable font (`kCTFontVariationAttribute`).
    static let wght: NSNumber = 0x7767_6874, wdth: NSNumber = 0x7764_7468

    /// Reading text (400, 500) or the title voice.
    static func reads(_ weight: CGFloat) -> Bool { weight > 350 && weight < 550 }

    static func uiFont(_ script: FontScript, size: CGFloat, weight: CGFloat, tabular: Bool = false) -> UIFont {
        switch script {
        case .system:
            // Cyrillic: the light big numbers are gone, so 300 is a title too
            return variable("Rubik-Light", size, [wght: reads(weight) ? weight : 600], tabular: tabular)
        case .heebo:
            return reads(weight) ? variable("Rubik-Light", size, [wght: weight], tabular: tabular) : fredoka(size)
        case .georgian:
            return variable("NotoSansGeorgian-Regular", size, [wght: reads(weight) ? weight : 700], tabular: tabular)
        }
    }

    /// Fredoka at the design's one cut.
    static func fredoka(_ size: CGFloat) -> UIFont { variable("Fredoka-Light", size, [wght: 600, wdth: 88], tabular: false) }

    static func rubik(_ size: CGFloat, _ weight: CGFloat) -> UIFont { variable("Rubik-Light", size, [wght: weight], tabular: false) }

    private static func variable(_ name: String, _ size: CGFloat, _ axes: [NSNumber: CGFloat], tabular: Bool) -> UIFont {
        var attrs: [UIFontDescriptor.AttributeName: Any] = [
            .name: name,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): axes,
        ]
        if tabular {
            attrs[.featureSettings] = [[
                UIFontDescriptor.FeatureKey.type: kNumberSpacingType,
                UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector,
            ]]
        }
        return UIFont(descriptor: UIFontDescriptor(fontAttributes: attrs), size: size)
    }

    /// Dynamic Type's scale for a base size, by the text style the size maps to.
    static func scaled(_ base: CGFloat, _ dts: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: dts.contentSizeCategory)
        let style = UIFont.TextStyle(TypeScale.style(forSize: Double(base)))
        let s = UIFontMetrics(forTextStyle: style).scaledValue(for: base, compatibleWith: traits)
        return CGFloat(TypeScale.shown(base: Double(base), scaled: Double(s)))
    }
}

extension UIFont.TextStyle {
    init(_ s: TypeScale.Style) {
        switch s {
        case .caption2: self = .caption2
        case .caption: self = .caption1
        case .footnote: self = .footnote
        case .subheadline: self = .subheadline
        case .callout: self = .callout
        case .body: self = .body
        case .title3: self = .title3
        case .title2: self = .title2
        case .title: self = .title1
        case .largeTitle: self = .largeTitle
        }
    }
}

extension DynamicTypeSize {
    var contentSizeCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
}

/// Text of the design: each run of a mixed string in its own face ("Tatra 2 · מסלול" is Fredoka or Rubik, "Тетра · ტატრა" is
/// Rubik and Noto Sans Georgian), at an Android sp size, following Dynamic Type.
struct GudiText: View {
    let text: String
    let size: CGFloat
    var weight: CGFloat = 400
    @Environment(\.dynamicTypeSize) private var dts

    init(_ text: String, _ size: CGFloat, _ weight: CGFloat = 400) { self.text = text; self.size = size; self.weight = weight }

    var body: some View {
        let px = GudiFace.scaled(size, dts)
        let runs = FontScript.runs(text)
        if runs.isEmpty { Text("") } else {
            runs.dropFirst().reduce(piece(runs[0], px)) { $0 + piece($1, px) }
        }
    }

    private func piece(_ r: (text: String, script: FontScript), _ px: CGFloat) -> Text {
        Text(r.text).font(Font(GudiFace.uiFont(r.script, size: px, weight: weight)))
    }
}

/// A big number in the title voice (Fredoka); from 40 up it grows to 130 percent at most.
struct GudiNumber: View {
    let text: String
    let size: CGFloat
    var weight: CGFloat = 300
    @Environment(\.dynamicTypeSize) private var dts

    init(_ text: String, _ size: CGFloat, weight: CGFloat = 300) { self.text = text; self.size = size; self.weight = weight }

    var body: some View {
        Text(text).font(Font(GudiFace.uiFont(.heebo, size: GudiFace.scaled(size, dts), weight: weight, tabular: true)))
            .lineLimit(1).minimumScaleFactor(0.5)
    }
}
