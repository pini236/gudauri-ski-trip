import SwiftUI

/// A screen's frame, iPhone style: the system's navigation bar with its back button and edge swipe, the title in the
/// display face on petrol enamel, and the page's snow behind.
struct Screen<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.ski) private var ski

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ski.colors.snow)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(ski.type.display(26)).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .toolbarBackground(Enamel.petrol, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .lightStatus()
    }
}

/// A screen not built yet on iPhone (removed as each part lands).
struct Soon: View {
    let title: String
    @Environment(\.ski) private var ski
    var body: some View {
        Screen(title: title) {
            Text(title).font(ski.type.display(44)).foregroundStyle(ski.colors.muted)
        }
    }
}
