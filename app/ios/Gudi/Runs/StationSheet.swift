import SwiftUI
import GudiDomain

/// K06's low sheet, "from the top of <lift>" (design/handoff/2026-11-24-redesign-village-shelf-lenses, section 3): its height and
/// how many runs go down from it, then a row for each run, the longest first (up to five, then it scrolls): the sign, the name,
/// and its length and the way back at the end. Android's `FromStationSheet`. Entry view for the shell owner.
struct StationSheet: View {
    /// The first lift that ends at this station (or the station's name).
    let liftName: String
    /// The station's height in metres.
    let height: Int
    let runs: [ShelfRun]
    var onPick: (String) -> Void = { _ in }
    var onClose: () -> Void = {}
    /// "Meet here" (Android's station sheet): opens the meeting flow at this station; nil hides the row.
    var onMeet: (() -> Void)? = nil
    @Environment(\.gudi) private var g

    private func lengthShown(_ r: ShelfRun) -> String {
        let (t, km) = Shelf.length(r.len)
        if km { return t.replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".") + " " + S.appShelfKmCap }
        return t + " " + S.appShelfMCap
    }
    private func end(_ r: ShelfRun) -> String {
        lengthShown(r) + " · " + (r.kind == "beginner-area" ? S.appShelfBeginner : RunWords.back(r))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appStationTitle(lift: "\u{2066}\(liftName)\u{2069}"), 24, 700).foregroundStyle(Color.white).lineLimit(2).minimumScaleFactor(0.7)
                    GudiText(S.appStationSub(count: runs.count, m: String(height)), 13.5, 400).foregroundStyle(Color.white.opacity(0.88))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                EnamelPin(.lifts, 74)
            }
            .padding(.leading, 18).padding(.trailing, 12).padding(.top, 14).padding(.bottom, 8)
            .background(EnamelFace(color: Enamel.Section.lifts.color, shape: Rectangle(), wire: 0))
            .overlay(alignment: .top) { Capsule().fill(Color.white.opacity(0.55)).frame(width: 40, height: 4).padding(.top, 8) }
            .overlay(alignment: .bottom) { Rectangle().fill(Enamel.wire).frame(height: 2.5) }
            VStack(alignment: .leading, spacing: 8) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(runs, id: \.key) { r in
                        Button { Fx.shared.tick(0.4); onPick(r.key) } label: {
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(runPlate(r.color)).frame(width: 20, height: 20)
                                GudiText("\u{2066}\(r.title)\u{2069}", 17, 700).foregroundStyle(g.ink).lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                GudiText(end(r), 13, 400).foregroundStyle(g.ink2).lineLimit(1).frame(width: 190, alignment: .trailing)
                            }
                            .frame(minHeight: 46).contentShape(Rectangle())
                        }
                        .buttonStyle(.press)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(r.title), \(end(r))")
                        .accessibilityAddTraits(.isButton)
                        Rectangle().fill(g.line).frame(height: 1.5)
                    }
                }
            }
            .frame(height: min(CGFloat(runs.count) * 47, 46 * 5 + 8))
            if let onMeet {
                Button { Fx.shared.tick(0.4); onMeet() } label: { GudiText(S.appLiftMeetHere, 16, 700).frame(maxWidth: .infinity, minHeight: 44) }
                    .buttonStyle(GudiButtonStyle(kind: .primary))
            }
            }
            .padding(.init(top: 6, leading: 18, bottom: 16, trailing: 18))
        }
        .background(shape.fill(g.surf))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Enamel.wire, lineWidth: 2.5).allowsHitTesting(false))
        .shadow(color: Color(rgb: 0x07272D, opacity: 0.35), radius: 14, y: 10)
        .padding(.horizontal, 12)
        .gesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 50 { onClose() } })
        .accessibilityElement(children: .contain)
    }
}
