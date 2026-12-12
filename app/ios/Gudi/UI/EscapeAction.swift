import SwiftUI

extension View {
    /// An invisible way out for Switch Control, Voice Control, AssistiveTouch and VoiceOver's scrub: the system "escape" action.
    /// No look change; a visible close control is a design decision (ledger I-1 part 2).
    func escapeAction(_ close: @escaping () -> Void) -> some View {
        accessibilityAction(.escape) { close() }
    }
}
