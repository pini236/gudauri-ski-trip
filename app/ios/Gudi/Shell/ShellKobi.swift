import SwiftUI
import GudiDomain

/// A-047 (KB1): the glass tag "Kobi side", 36 high in a 44 touch area, just above where the Kobi line peeks at the top of the front
/// picture, following the picture and never above the pill row. A tap brings the live model up for a moment on the Kobi side
/// (the picture has no Kobi face on the phone; Z05). Picture only: the live model has the compass instead.
struct ShellKobiTag: View {
    let stage: MountainStage?
    let width: CGFloat
    /// The bottom of the pills over the mountain (the recording, the sharing), in this view's space: the tag stays under them.
    var clear: CGFloat = 0
    let onTap: () -> Void
    private let g = GudiColors.chrome
    @State private var tw: CGFloat = 80

    var body: some View {
        if let stage {
            TimelineView(.animation) { _ in
                let a0 = stage.kobiTag()
                let c0 = a0.map { a in CGPoint(x: min(max(a.x, tw / 2 + 8), max(width - tw / 2 - 8, tw / 2 + 8)), y: max(a.y - 26, 112, clear + 24)) }
                // WN round 4: a "new" mark keeps clear of the pill
                let _ = WnBlockers.set("kobi", c0.map { MapLabels.Box(x: Double($0.x - tw / 2), y: Double($0.y) - 18, w: Double(tw), h: 36) })
                if let a = a0 {
                    Button(action: onTap) {
                        HStack(spacing: 6) {
                            Image(systemName: "mountain.2").font(.system(size: 13, weight: .semibold))
                            GudiText(S.mapKobiSide, 14.5, 700).lineLimit(1)
                        }
                        .foregroundStyle(g.ink)
                        .padding(.horizontal, 12).frame(height: 36)
                        .glassSurface(radius: 11)
                        .background(GeometryReader { geo in Color.clear.onAppear { tw = geo.size.width } })
                        .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(S.mapKobiSideAria)
                    .position(c0 ?? a)
                }
            }
            .onDisappear { WnBlockers.set("kobi", nil) }
        }
    }
}
