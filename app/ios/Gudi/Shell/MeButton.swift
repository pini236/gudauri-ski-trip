import SwiftUI

/// The "me" button (A-094, hint 6): a 44 glass circle at the end side, top row, opens the account and Settings. Long press shows its name.
struct MeButton: View {
    let signedIn: Bool
    let action: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        Image(systemName: signedIn ? "person.crop.circle.fill" : "person.crop.circle")
            .font(.system(size: 22)).foregroundStyle(g.ink)
            .frame(width: 44, height: 44)
            .glassSurface(radius: 22)
            .nameHold(S.appMeTitle, above: false, action: action)
            .accessibilityLabel(S.appMeButtonA11y)
    }
}
