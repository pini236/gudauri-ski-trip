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
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        VStack(alignment: .leading, spacing: 8) {
            Capsule().fill(g.line).frame(width: 36, height: 4).frame(maxWidth: .infinity).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(S.appStationTitle(lift: "\u{2066}\(liftName)\u{2069}"), 21, 700).foregroundStyle(g.ink)
                GudiText(S.appStationSub(count: runs.count, m: String(height)), 13.5, 400).foregroundStyle(g.ink2)
            }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(runs, id: \.key) { r in
                        Button { Fx.shared.tick(0.4); onPick(r.key) } label: {
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 3).fill(runPlate(r.color)).frame(width: 6, height: 22)
                                GudiText("\u{2066}\(r.title)\u{2069}", 15, 700).foregroundStyle(g.ink).lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                GudiText(end(r), 13, 400).foregroundStyle(g.ink2).lineLimit(1).frame(width: 190, alignment: .trailing)
                            }
                            .frame(minHeight: 46).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(r.title), \(end(r))")
                        .accessibilityAddTraits(.isButton)
                        Rectangle().fill(g.line).frame(height: 1)
                    }
                }
            }
            .frame(height: min(CGFloat(runs.count) * 47, 46 * 5 + 8))
            if let onMeet {
                Button { Fx.shared.tick(0.4); onMeet() } label: { GudiText(S.appLiftMeetHere, 16, 700).frame(maxWidth: .infinity, minHeight: 44) }
                    .buttonStyle(GudiButtonStyle(kind: .primary))
            }
        }
        .padding(.init(top: 8, leading: 18, bottom: 14, trailing: 18))
        .background(shape.fill(g.paper))
        .overlay(shape.stroke(g.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 10, y: 2)
        .padding(.horizontal, 12)
        .gesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 50 { onClose() } })
        .accessibilityElement(children: .contain)
    }
}
