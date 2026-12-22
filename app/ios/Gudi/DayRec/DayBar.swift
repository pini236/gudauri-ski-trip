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
    @Environment(\.dynamicTypeSize) private var dts

    func body(content: Content) -> some View {
        content
            // the head's colour reaches up behind the bar: the clock stays on it and the glass buttons are dark by day too
            .background(Enamel.Section.days.color.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Enamel.Section.days.color, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .lightStatus()
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        GudiText(title, 18, 700).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.7)
                            .accessibilityAddTraits(.isHeader)
                        if sample && !dts.isAccessibilitySize {
                            GudiText(S.appDaySample, 10.5).foregroundStyle(Enamel.sub).lineLimit(1)
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let share {
                        Button(action: share) {
                            if dts.isAccessibilitySize {
                                Image(systemName: "square.and.arrow.up").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.white)
                            } else {
                                GudiText(S.appDayShare, 14, 700).foregroundStyle(Color.white).frame(minHeight: 44)
                            }
                        }
                        .accessibilityLabel(S.appDayShare)
                    }
                }
            }
    }
}
