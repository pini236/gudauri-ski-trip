import SwiftUI

/// The one place the stage's names get their font (I1b replaces the body with the app's type; the system font for now).
enum StageType {
    static func label(size: CGFloat, weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight) }
}
