import SwiftUI
import UIKit
import CoreText
import GudiDomain

/// The new design's type (part I1b, A-441): one chain by character, not by language. Heebo for Hebrew and Latin, the
/// system font for Cyrillic (Android uses its system Roboto: a platform difference, nothing packed), Noto Sans
/// Georgian for Georgian. Weights (300 to 900) go on the variable font's `wght` axis. Sizes are Android's sp sizes and
/// follow Dynamic Type through the nearest text style; numbers of 40 and up stop at 130 percent (TypeScale).
enum GudiFace {
    /// The `wght` axis of a variable font (`kCTFontVariationAttribute`, axis 0x77676874).
    static let wght: NSNumber = 0x7767_6874

    static func uiFont(_ script: FontScript, size: CGFloat, weight: CGFloat, tabular: Bool = false) -> UIFont {
        switch script {
        case .system:
            return .systemFont(ofSize: size, weight: systemWeight(weight))
        case .heebo:
            return variable("Heebo-Regular", size, weight, tabular: tabular)
        case .georgian:
            return variable("NotoSansGeorgian-Regular", size, weight, tabular: tabular)
        }
    }

    static func systemWeight(_ w: CGFloat) -> UIFont.Weight {
        switch w {
        case ..<350: .light
        case ..<450: .regular
        case ..<550: .medium
        case ..<650: .semibold
        case ..<800: .bold
        default: .black
        }
    }

    private static func variable(_ name: String, _ size: CGFloat, _ weight: CGFloat, tabular: Bool) -> UIFont {
        var attrs: [UIFontDescriptor.AttributeName: Any] = [
            .name: name,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight],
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

/// Text of the new design: each run of a mixed string in its own face ("Tatra 2 · מסלול" is Heebo, "Тетра · ტატრა" is
/// the system font and Noto Sans Georgian), at an Android sp size, following Dynamic Type.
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

/// A big number: weight 300, tabular, always Heebo; from 40 up it grows to 130 percent at most.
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
