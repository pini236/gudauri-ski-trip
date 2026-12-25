import SwiftUI
import GudiDomain

/// The end of a recording with no real descent (NS1 to NS3, replaces the old EM sheet) and the record button's states
/// (RX3). Pure views of the values they get. The day is kept (never deleted by the app); the end screen has no delete and no top row of its own:
/// the day bar above it stays (lesson X6/X7 of the Android pre-store fixes).
struct NoDescentEnd: View {
    @MainActor fileprivate static func sampleNumbers() async -> String? {
        guard let e = SampleDay.entry(), let a = await DayEngine.shared.final(e, dir: SampleDay.folder) else { return nil }
        let ds = a.segments.filter { $0.type == "descent" }
        guard !ds.isEmpty else { return nil }
        let kmh = Int((ds.compactMap(\.maxKmh).max() ?? 0).rounded())
        let m = Int((ds.reduce(0.0) { $0 + ($1.dropM ?? 0) } / 10).rounded()) * 10
        let nf = NumberFormatter(); nf.numberStyle = .decimal
        return S.appEmptySampleLine(count: ds.count, kmh: String(kmh), m: nf.string(from: NSNumber(value: m)) ?? String(m))
    }

    let elapsed: String
    let endClock: String
    let located: Bool
    /// in the resort's box; nil when unknown
    let inResort: Bool?
    let onBack: () -> Void
    let onSample: () -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "figure.skiing.downhill").font(.system(size: 40, weight: .light))
                    .foregroundStyle(c.muted).padding(.top, 24).accessibilityHidden(true)
                GudiText(S.appMdNorideTitle, 24, 700).foregroundStyle(c.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                GudiText(S.appEmptyWhen(time: endClock), 15).foregroundStyle(c.muted).multilineTextAlignment(.center)
                Facts(elapsed: elapsed, located: located, inResort: inResort)
                SampleCard(action: onSample)
                Button(action: onBack) {
                    GudiText(S.appVillBack, 16, 700).foregroundStyle(c.snow)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(c.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.bottom, 24).frame(maxWidth: 520)
        }
    }

    /// The example day under the facts; a tap opens it.
    fileprivate struct SampleCard: View {
        let action: () -> Void
        @Environment(\.ski) private var ski
        /// The example's numbers under its title (Android `EmptyRules`: speed to the unit, metres to ten), worked out from the example day.
        @State private var sampleLine: String?
        var body: some View {
            let c = ski.colors
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        GudiText(S.appEmptySampleTitle, 16, 700).foregroundStyle(c.ink)
                        Spacer(minLength: 8)
                        GudiText(S.appDaySample, 12, 700).foregroundStyle(c.accent)
                    }
                    if let sampleLine { GudiText(sampleLine, 13.5).foregroundStyle(c.muted) }
                }
                .padding(14).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(c.paper.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain).accessibilityLabel(S.appEmptySampleA11y)
            .task { sampleLine = await NoDescentEnd.sampleNumbers() }
        }
    }

    /// Three cells: how long, was a location found, and where. "Outside Gudauri" may wrap to a second line (never smaller).
    fileprivate struct Facts: View {
        let elapsed: String, located: Bool, inResort: Bool?
        /// Outside Gudauri with descents (DD29): their number and the metres down, in place of the location.
        var away: OtherEnd.Away? = nil
        @Environment(\.ski) private var ski
        @Environment(\.dynamicTypeSize) private var dts
        var body: some View {
            let c = ski.colors
            let where_: String = inResort == nil ? "\u{2014}" : (inResort! ? S.appEmptyWhereIn : S.appEmptyWhereOut)
            let length = ("\u{2066}" + elapsed + "\u{2069}", S.appEmptyRec, c.ink)
            let place: [(String, String, Color)] = [(located ? S.appEmptyLocFound : S.appEmptyLocNone, S.appEmptyLoc, located ? c.ink : c.red), (where_, S.appEmptyWhere, c.ink)]
            let numbers: [(String, String, Color)]? = away.map { [(String($0.descents), S.appDaySumDescentsN(count: $0.descents), c.ink), (DayRec.LiveNumbers.metres($0.dropM), S.appRecMDown, c.ink)] }
            let cells = [length] + (numbers ?? place)
            let row = ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 2) {
                    GudiText(cells[i].0, 16, 700).foregroundStyle(cells[i].2).multilineTextAlignment(.center)
                    GudiText(cells[i].1, 12).foregroundStyle(c.muted).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
            if dts.isAccessibilitySize { VStack(spacing: 12) { row } } else { HStack(alignment: .top, spacing: 8) { row } }
        }
    }
}

/// The same end by date (part A2): a recording that is not a ski day in Gudauri. After Stop (DD26, DD27) it says where it was kept;
/// opened later (DD22) it has its date and hours, no example and "back"; outside Gudauri with descents (DD29) it has their numbers.
/// Only the user deletes, with two taps.
struct OtherEnd: View {
    struct Away: Equatable { let descents: Int, dropM: Double }

    let elapsed: String
    let located: Bool
    let inResort: Bool?
    var away: Away?
    let when: String
    let later: Bool
    let onBack: () -> Void
    let onSample: () -> Void
    let onDelete: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @State private var sure = false

    /// The screenshots' own (`scroll=end`): the screen opens at its bottom.
    private var qaAnchor: UnitPoint? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "qa.scroll") == "end" ? .bottom : nil
        #else
        return nil
        #endif
    }

    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(spacing: 18) {
                OtherMark(place: !located ? DaysByDate.Where.none : inResort == true ? .in : .out, size: 44, weight: 1.4, color: c.muted).padding(.top, 24)
                GudiText(away == nil ? S.appEmptyTitle : S.appEmptyWhereOut, 24, 700).foregroundStyle(c.ink).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 6) {
                    GudiText(when, 15).foregroundStyle(c.muted).multilineTextAlignment(.center)
                    if !later {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).accessibilityHidden(true)
                            GudiText(S.appMdSavedOther, 13).multilineTextAlignment(.center)
                        }
                        .foregroundStyle(c.muted)
                    }
                }
                NoDescentEnd.Facts(elapsed: elapsed, located: located, inResort: inResort, away: away)
                if !later { NoDescentEnd.SampleCard(action: onSample) }
                let row = dts.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                row {
                    Button(action: onBack) {
                        GudiText(later ? S.appGBack : S.appVillBack, 16, 700).foregroundStyle(c.snow).multilineTextAlignment(.center)
                            .padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 52)
                            .background(c.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Button { if sure { onDelete() } else { sure = true } } label: {
                        GudiText(sure ? S.appEmptyDeleteConfirm : S.appDaysDelete, 16, 700).foregroundStyle(c.red).multilineTextAlignment(.center)
                            .padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 52)
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(sure ? c.red : c.rule, lineWidth: 1.5))
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
                // back to rest three seconds after the first tap
                .task(id: sure) {
                    guard sure else { return }
                    try? await Task.sleep(for: .seconds(3))
                    if !Task.isCancelled { sure = false }
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 24).frame(maxWidth: 520).frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(qaAnchor)
    }
}

/// RX3: the record button of the dock. Idle: a red filled circle in a ring. Recording: a red square and the running time
/// in a pill (the time starts at the first location reading; a square alone before). No pulse; the change is 200 ms
/// (instant with reduced motion). Never stops a recording: a tap opens the live screen.
struct RecordDockButton: View {
    /// nil: not recording. "": recording but no reading yet.
    var elapsed: String?
    let action: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        let c = ski.colors
        Button(action: action) {
            HStack(spacing: 8) {
                ZStack {
                    if elapsed == nil {
                        Circle().stroke(recordRed.opacity(0.55), lineWidth: 2).frame(width: 34, height: 34)
                        Circle().fill(recordRed).frame(width: 24, height: 24)
                    } else {
                        RoundedRectangle(cornerRadius: 4).fill(recordRed).frame(width: 20, height: 20)
                    }
                }
                .frame(width: 44, height: 44)
                if let t = elapsed, !t.isEmpty {
                    GudiNumber(t, 15, weight: 700).environment(\.layoutDirection, .leftToRight).foregroundStyle(c.ink).padding(.trailing, 6)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .background(Capsule().fill(elapsed == nil ? Color.clear : c.paper.opacity(0.85)))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: elapsed == nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(elapsed.map { S.appSrRecLive(time: $0) } ?? S.appRecSign)
    }
}
