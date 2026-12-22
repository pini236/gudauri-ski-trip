import SwiftUI

/// The top strip's last cell: "me" (account and settings), a plum enamel disc with a wire.
struct MeButton: View {
    let signedIn: Bool
    let action: () -> Void

    var body: some View {
        Image(systemName: "person.fill")
            .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(EnamelFace(color: Enamel.Section.games.color, shape: Circle(), wire: 2, rim: 4))
            .frame(width: 56).frame(minHeight: 58, maxHeight: .infinity)
            .contentShape(Rectangle())
            .nameHold(S.appMeTitle, above: false, action: action)
            .accessibilityLabel(S.appMeButtonA11y)
    }
}
