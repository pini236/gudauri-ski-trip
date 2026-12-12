import SwiftUI
import GudiData
import GudiDomain

/// The lifts in the redesign look (Q01 to Q03 and K06 of design/handoff/2026-11-21-redesign-around), as sheets over the
/// mountain: the lifts' sheet, one lift's panel and the "from the top of X" station sheet. The report and its rules are
/// today's (`LiftStatus`: stale after half an hour; a run is open only with a lift up to it); only how they show is new.
/// Without a report: the facts of each lift, never "closed" and never "no report" on every row. Inputs are plain values
/// so the shell owner can feed them from the map model; nothing here is wired to the shell yet (QA routes `people-lifts`,
/// `people-lift`, `people-station`). The places near a station (I7) go in the `places` slot of the lift panel.
func liftKindWord(_ k: String) -> String {
    switch k {
    case "chair_lift": S.liftKindChairLift; case "gondola": S.liftKindGondola; case "platter": S.liftKindPlatter
    case "magic_carpet": S.liftKindMagicCarpet; case "drag_lift": S.liftKindDragLift; case "t_bar": S.liftKindTBar
    default: k
    }
}

func liftReasonWord(_ r: String?) -> String? {
    switch r { case "wind": S.statusReasonWind; case "weather": S.statusReasonWeather; case "maintenance": S.statusReasonMaintenance; case "season": S.statusReasonSeason; default: nil }
}

/// The state dot: open green, closed red, without a report an empty ring.
struct StateDot: View {
    let open: Bool?
    @Environment(\.gudi) private var g
    var body: some View {
        Group {
            switch open {
            case true?: Circle().fill(g.good)
            case false?: Circle().fill(g.red)
            default: Circle().stroke(g.ink2, lineWidth: 1.5)
            }
        }
        .frame(width: 9, height: 9).accessibilityHidden(true)
    }
}

// MARK: - Q01 and Q02: the lifts' sheet

struct LiftsSheetView: View {
    let lifts: [Lift]
    let status: LiftStatus?
    /// A lift's rise in metres from the height model (nil: unknown).
    let rise: (Lift) -> Int?
    @Binding var forMe: Bool
    var onLift: (Lift) -> Void = { _ in }
    /// Before the season: the planned opening as the first row (text, the count) and what a tap does.
    var opening: (String, String)? = nil
    var onOpening: () -> Void = {}

    @Environment(\.gudi) private var g

    var body: some View {
        let fresh = status?.fresh == true
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                GudiText(S.appLiftsTitle, 21, 700).foregroundStyle(g.ink)
                GudiText(fresh ? S.appLiftsCount(open: "\(status!.open)", total: "\(lifts.count)") : "\(lifts.count)", 23, 300).foregroundStyle(g.ink)
                Spacer(minLength: 0)
                if fresh {
                    Button { Fx.shared.select(); forMe.toggle() } label: {
                        GudiText(S.statusOnlyOpenForMe, 13, 500).foregroundStyle(forMe ? g.onAcc : g.ink).padding(.horizontal, 13).frame(minHeight: 36)
                            .background(Capsule().fill(forMe ? g.acc : Color.clear)).overlay(Capsule().stroke(forMe ? g.acc : g.line, lineWidth: 1))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(.isToggle).accessibilityValue(forMe ? S.appOn : S.appOff)
                } else { GudiText(S.statusNoReport, 13.5, 400).foregroundStyle(g.ink2) }
            }
            if let opening {
                Button(action: onOpening) {
                    HStack(spacing: 10) {
                        GudiText(opening.0, 15, 700).foregroundStyle(g.ink).lineLimit(2)
                        Spacer(minLength: 0)
                        GudiText(opening.1, 15, 700).foregroundStyle(g.acc)
                    }
                    .frame(minHeight: 52).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(lifts.enumerated()), id: \.element.id) { i, l in
                        if i > 0 { PeopleDivider() }
                        row(l, fresh: fresh)
                    }
                }
            }
            .frame(maxHeight: 380)
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 8)
    }

    private func row(_ l: Lift, fresh: Bool) -> some View {
        let open = status?.isOpen(l.name)
        let kind = liftKindWord(l.kind)
        let kt = l.dur.map { S.appLiftKindTime(kind: kind, min: $0) } ?? kind
        let end: String? = {
            if fresh, open == true { return S.statusLiftOpen }
            if fresh, open == false { return liftReasonWord(status?.reason(l.name)).map { S.appLiftClosedWhy(reason: $0) } ?? S.statusLiftClosed }
            if fresh { return nil }
            return rise(l).map { S.appLiftRiseUp(n: $0.formatted()) }
        }()
        return Button { Fx.shared.tick(0.25); onLift(l) } label: {
            HStack(spacing: 10) {
                if fresh { StateDot(open: open) }
                VStack(alignment: .leading, spacing: 2) {
                    GudiText("\u{2066}\(l.name)\u{2069}", 15.5, 700).foregroundStyle(g.ink).lineLimit(1)
                    GudiText(kt, 12.5, 400).foregroundStyle(g.ink2).lineLimit(2)
                }
                Spacer(minLength: 0)
                if let end { GudiText(end, 13.5, 500).foregroundStyle(!fresh ? g.ink2 : open == false ? g.red : g.good) }
            }
            .frame(minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appLiftA11yRow(lift: l.name, kind: kind, min: l.dur ?? "", state: end ?? ""))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Q03: one lift

/// A run that starts at the lift's top, as the panel shows it.
struct LiftRunItem: Identifiable { let key: String; let title: String; let color: Color; var id: String { key } }

struct LiftPanelView<Places: View>: View {
    let l: Lift
    let status: LiftStatus?
    /// Heights of the two ends (bottom, top), and the rise from the model, when the line allows.
    let heights: (bottom: Int, top: Int)?
    let rise: Int?
    let runs: [LiftRunItem]
    var onRun: (String) -> Void = { _ in }
    /// nil: no "meet here" (a guest with no group still sees it on Android; the shell decides).
    var onMeet: (() -> Void)? = nil
    var onRuns: () -> Void = {}
    @ViewBuilder var places: () -> Places

    @Environment(\.gudi) private var g

    var body: some View {
        let fresh = status?.fresh == true
        let open = status?.isOpen(l.name)
        VStack(alignment: .leading, spacing: 14) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.up.right").font(.system(size: 18, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                            .background(Circle().fill(g.line)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            GudiText("\u{2066}\(l.name.isEmpty ? S.liftUnnamed : l.name)\u{2069}", 25, 700).foregroundStyle(g.ink).lineLimit(1)
                            GudiText([liftKindWord(l.kind), l.year.map { S.appLiftBuiltIn(year: $0) }].compactMap { $0 }.joined(separator: " · "), 12.5, 400).foregroundStyle(g.ink2)
                        }
                        Spacer(minLength: 0)
                        if fresh, let open {
                            HStack(spacing: 6) {
                                StateDot(open: open)
                                GudiText(open ? S.statusLiftOpen : (liftReasonWord(status?.reason(l.name)).map { S.appLiftClosedWhy(reason: $0) } ?? S.statusLiftClosed), 14.5, 700)
                                    .foregroundStyle(open ? g.good : g.red)
                            }
                        } else if !fresh { GudiText(S.statusNoReport, 14.5, 400).foregroundStyle(g.ink2) }
                    }
                    // three numbers, those in the data only
                    HStack(alignment: .top, spacing: 24) {
                        if let d = l.dur { number(d, S.appLiftCapMin) }
                        if let rise { number(rise.formatted(), S.appLiftCapRise) }
                        if l.len > 0 { number(String(format: "%.1f", l.len / 1000), S.appLiftCapKm) }
                    }
                    if let h = heights {
                        HStack {
                            GudiText(S.liftStationsLabel, 13.5, 400).foregroundStyle(g.ink2)
                            Spacer()
                            GudiText(S.liftStationsValue(bot: h.bottom.formatted(), top: h.top.formatted()), 13.5, 500).foregroundStyle(g.ink)
                        }
                    }
                    if !runs.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            GudiText(S.liftRunsFromTopHeading, 13.5, 700).foregroundStyle(g.ink)
                            Flow(spacing: 14) {
                                ForEach(runs) { r in
                                    Button { Fx.shared.tick(0.3); onRun(r.key) } label: {
                                        HStack(spacing: 6) {
                                            RoundedRectangle(cornerRadius: 3).fill(r.color).frame(width: 11, height: 11)
                                            GudiText("\u{2066}\(r.title)\u{2069}", 13.5, 500).foregroundStyle(g.ink)
                                        }
                                        .frame(minHeight: 44)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    places()
                }
            }
            HStack(spacing: 8) {
                if let onMeet {
                    Button { Fx.shared.tick(0.4); onMeet() } label: { GudiText(S.appLiftMeetHere, 16, 700).frame(maxWidth: .infinity) }
                        .buttonStyle(GudiButtonStyle(kind: .primary))
                }
                Button { Fx.shared.tick(0.3); onRuns() } label: { GudiText(S.appLiftRunsBtn, 16, 600).frame(maxWidth: onMeet == nil ? .infinity : nil) }
                    .buttonStyle(GudiButtonStyle(kind: .secondary))
            }
        }
        .padding(16)
    }

    private func number(_ v: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GudiNumber(v, 34).foregroundStyle(g.ink)
            GudiText(caption, 12.5, 400).foregroundStyle(g.ink2)
        }
    }
}

extension LiftPanelView where Places == EmptyView {
    init(l: Lift, status: LiftStatus?, heights: (bottom: Int, top: Int)?, rise: Int?, runs: [LiftRunItem],
         onRun: @escaping (String) -> Void = { _ in }, onMeet: (() -> Void)? = nil, onRuns: @escaping () -> Void = {}) {
        self.init(l: l, status: status, heights: heights, rise: rise, runs: runs, onRun: onRun, onMeet: onMeet, onRuns: onRuns) { EmptyView() }
    }
}

// MARK: - K06: from the top of a station

struct StationRunRow: Identifiable { let key: String; let title: String; let color: Color; let detail: String; var id: String { key } }

/// "From the top of Goodaura": its height and how many runs go down, then a row for each run, the longest first (the
/// caller orders and words them: `detail` is the length and the way back). Up to five rows, then it scrolls.
struct StationSheetView: View {
    let lift: String
    let height: Int
    let runs: [StationRunRow]
    var onPick: (String) -> Void = { _ in }

    @Environment(\.gudi) private var g

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                GudiText(S.appStationTitle(lift: "\u{2066}\(lift)\u{2069}"), 21, 700).foregroundStyle(g.ink)
                GudiText(S.appStationSub(count: runs.count, m: height.formatted()), 13.5, 400).foregroundStyle(g.ink2)
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(runs) { r in
                        Button { Fx.shared.tick(0.4); onPick(r.key) } label: {
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 3).fill(r.color).frame(width: 6, height: 22)
                                GudiText("\u{2066}\(r.title)\u{2069}", 15, 700).foregroundStyle(g.ink).lineLimit(1)
                                Spacer(minLength: 8)
                                GudiText(r.detail, 13, 400).foregroundStyle(g.ink2).lineLimit(1)
                            }
                            .frame(minHeight: 46).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(r.title), \(r.detail)").accessibilityAddTraits(.isButton)
                        PeopleDivider()
                    }
                }
            }
            .frame(maxHeight: 46 * 5 + 8)
        }
        .padding(16)
    }
}
