import UIKit
import GudiDomain

/// The fonts of the words the games draw themselves (in UIKit views), by the language as the app's SkiType.
enum GameFonts {
    static func display(_ lang: Lang, _ size: CGFloat) -> UIFont {
        let s = SkiType.shown(size, SkiType.scale(lang))
        switch lang {
        case .he, .en: return GudiFace.fredoka(s)
        case .ru: return GudiFace.rubik(s, 600)
        case .ka: return GudiFace.uiFont(.georgian, size: s, weight: 700)
        }
    }

    static func text(_ lang: Lang, _ size: CGFloat, bold: Bool = false) -> UIFont {
        GudiFace.uiFont(lang == .ru ? .system : lang == .ka ? .georgian : .heebo, size: size, weight: bold ? 700 : 400)
    }
}
