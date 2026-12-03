import SwiftUI

extension View {
    /// The one top bar of the finished-day pages (ridge, story, records): the system bar's back button, the title, and on the
    /// trailing side the share and the example's badge, all in the one navigation bar (I-24, no second pill under it).
    func dayBar(title: String, sample: Bool = false, share: (() -> Void)? = nil) -> some View {
        modifier(DayBarModifier(title: title, sample: sample, share: share))
    }
}

private struct DayBarModifier: ViewModifier {
    let title: String
    let sample: Bool
    let share: (() -> Void)?
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts

    func body(content: Content) -> some View {
        let c = ski.colors
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(c.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    GudiText(title, 15, 700).foregroundStyle(c.ink).lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if sample && !dts.isAccessibilitySize {
                        GudiText(S.appDaySample, 12).foregroundStyle(c.ink).padding(.horizontal, 8).padding(.vertical, 2)
                            .background(Color(rgb: 0xA98BEE).opacity(0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    if let share {
                        Button(action: share) {
                            if dts.isAccessibilitySize {
                                Image(systemName: "square.and.arrow.up").font(.system(size: 18, weight: .semibold)).foregroundStyle(c.ink)
                            } else {
                                GudiText(S.appDayShare, 14, 700).foregroundStyle(c.ink).frame(minHeight: 44)
                            }
                        }
                        .accessibilityLabel(S.appDayShare)
                    }
                }
            }
    }
}
