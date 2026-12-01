import Foundation

/// Which face draws which letter (A-441): one chain by character, not by language. Heebo for Hebrew and Latin, the
/// system font for Cyrillic, Noto Sans Georgian for Georgian. Digits and punctuation follow the run before them.
public enum FontScript: Sendable, Equatable {
    case heebo, system, georgian

    public static func of(_ u: Unicode.Scalar) -> FontScript? {
        switch u.value {
        case 0x0400...0x052F, 0x1C80...0x1C8F, 0x2DE0...0x2DFF, 0xA640...0xA69F: return .system
        case 0x10A0...0x10FF, 0x1C90...0x1CBF, 0x2D00...0x2D2F: return .georgian
        case 0x0590...0x05FF, 0xFB1D...0xFB4F, 0x0041...0x005A, 0x0061...0x007A, 0x00C0...0x024F: return .heebo
        default: return nil // digits, spaces, punctuation: neutral
        }
    }

    /// A string cut into runs, each in its own face: "Tatra 2 · מסלול" is one Heebo run, "Тетра · ტატრა" three.
    public static func runs(_ s: String) -> [(text: String, script: FontScript)] {
        var out: [(text: String, script: FontScript)] = []
        var pending = "" // neutral characters before the first letter
        for ch in s {
            let sc = ch.unicodeScalars.lazy.compactMap { FontScript.of($0) }.first
            if let sc {
                if let last = out.last, last.script == sc { out[out.count - 1].text += pending + String(ch) }
                else if out.isEmpty { out.append((pending + String(ch), sc)) }
                else { out[out.count - 1].text += pending; out.append((String(ch), sc)) }
                pending = ""
            } else if out.isEmpty { pending.append(ch) }
            else { pending.append(ch) }
        }
        if out.isEmpty { return pending.isEmpty ? [] : [(pending, .heebo)] }
        // trailing neutrals stay with the last run
        out[out.count - 1].text += pending
        return out
    }
}

/// Dynamic Type rules of the redesign, with the numbers shared with Android (tools/fixtures/text-scale.json).
public enum TypeScale {
    public static let hugeFrom: Double = 40
    public static let hugeMax: Double = 1.3
    public static let bigFrom: Double = 1.3

    /// The size shown for a base size when the system would scale it to `scaled`: numbers of 40 and up stop at 130 percent.
    public static func shown(base: Double, scaled: Double) -> Double {
        base < hugeFrom ? scaled : min(scaled, base * hugeMax)
    }

    /// From this text scale the layouts switch (two rows of numbers, stacked buttons).
    public static func isBig(scale: Double) -> Bool { scale >= bigFrom }

    /// The text style an Android sp size maps to (SwiftUI's names), for `Font.custom(_:size:relativeTo:)`.
    public enum Style: String, Sendable, CaseIterable {
        case caption2, caption, footnote, subheadline, callout, body, title3, title2, title, largeTitle
    }

    public static func style(forSize s: Double) -> Style {
        switch s {
        case ..<12: .caption2
        case ..<13: .caption
        case ..<15: .footnote
        case ..<16: .subheadline
        case ..<17: .callout
        case ..<20: .body
        case ..<22: .title3
        case ..<28: .title2
        case ..<34: .title
        default: .largeTitle
        }
    }
}
