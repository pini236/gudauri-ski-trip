import SwiftUI
import GudiDomain

/// The dock's runs cell: a mark, the word and the count of named runs in saffron. It opens the run shelf.
struct RunsButton: View {
    let count: Int
    var tall: CGFloat = 64
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                // the big sizes keep the mark and the count (the label is the button's name for a screen reader)
                if dts.isAccessibilitySize { Image(systemName: "figure.skiing.downhill").font(.system(size: 22, weight: .semibold)) }
                else { GudiText(S.appRunsButton, 19, 700).lineLimit(1).minimumScaleFactor(0.65) }
                if count > 0 { GudiNumber(String(count), 19, weight: 700).foregroundStyle(Enamel.saffron).layoutPriority(1) }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: tall)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(S.appSrDockFind)
        .accessibilityValue(String(count))
    }
}
