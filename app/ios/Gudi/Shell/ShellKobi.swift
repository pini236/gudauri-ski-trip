import SwiftUI

/// A-047 (KB1): the glass tag "Kobi side", 36 high in a 44 touch area, just above where the Kobi line peeks at the top of the front
/// picture, following the picture and never above the pill row. A tap brings the live model up for a moment on the Kobi side
/// (the picture has no Kobi face on the phone; Z05). Picture only: the live model has the compass instead.
struct ShellKobiTag: View {
    let stage: MountainStage?
    let width: CGFloat
    let onTap: () -> Void
    @Environment(\.gudi) private var g
    @State private var tw: CGFloat = 80

    var body: some View {
        if let stage {
            TimelineView(.animation) { _ in
                if let a = stage.kobiTag() {
                    Button(action: onTap) {
                        HStack(spacing: 6) {
                            Image(systemName: "mountain.2").font(.system(size: 13, weight: .semibold))
                            GudiText(S.mapKobiSide, 14, 700).lineLimit(1)
                        }
                        .foregroundStyle(g.ink)
                        .padding(.horizontal, 12).frame(height: 36)
                        .glassSurface(radius: 18)
                        .background(GeometryReader { geo in Color.clear.onAppear { tw = geo.size.width } })
                        .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(S.mapKobiSideAria)
                    .position(x: min(max(a.x, tw / 2 + 8), max(width - tw / 2 - 8, tw / 2 + 8)), y: max(a.y - 26, 112))
                }
            }
        }
    }
}
