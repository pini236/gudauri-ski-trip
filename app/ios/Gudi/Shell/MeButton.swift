import SwiftUI

/// The "me" button (A-094, hint 6): a 52 glass circle, the pill's height, at the end side, top row, opens the account and Settings. Long press shows its name.
struct MeButton: View {
    let signedIn: Bool
    let action: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        Image(systemName: signedIn ? "person.crop.circle.fill" : "person.crop.circle")
            .font(.system(size: 24)).foregroundStyle(g.ink)
            // I-36: as tall as the top pill, whatever its height (the row is fixed to its ideal height, so this stretches to the pill), on its centre line
            .frame(width: 52).frame(minHeight: 52, maxHeight: .infinity)
            .glassSurface(radius: 26)
            .nameHold(S.appMeTitle, above: false, action: action)
            .accessibilityLabel(S.appMeButtonA11y)
    }
}
