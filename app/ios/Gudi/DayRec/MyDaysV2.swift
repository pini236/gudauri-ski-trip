import SwiftUI
import GudiDomain

#if DAYREC
/// My days v2 (I8, my-days handoff): the trip card with four numbers, the records row, one card per day (date, hours, three
/// numbers, tags), the example day at the end (dimmed, never counted) and the empty state. Pure views: `MyDaysScreen` feeds
/// them from the days store, the QA routes feed them made-up values. Days stored without a real descent are not listed
/// (`DayListRules`, G0.3). The painted-mountain window of each card needs the stage's drawing: not here yet (listed for the manager).
struct DayCardValues: Identifiable, Equatable {
    var id: Int64 { start }
    var start: Int64
    var dateText: String
    var hoursText: String
    var descents: Int
    var dropM: Double
    var maxKmh: Double?
    var tag: MyDaysRules.Tag
}

struct TripCardValues: Equatable {
    var days: Int, descents: Int, dropM: Double, km: Double
}

struct MyDaysList: View {
    let trip: TripCardValues?
    let days: [DayCardValues]
    let recordsCount: Int
    let onDay: (Int64) -> Void
    let onSample: () -> Void
    let onRecords: () -> Void
    let onRecord: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if days.isEmpty { emptyState } else {
                    if let trip { TripCard(t: trip) }
                    if recordsCount > 0 {
                        Button(action: onRecords) {
                            HStack {
                                GudiText(S.appDayRecords, 16, 700).foregroundStyle(c.ink)
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.forward").foregroundStyle(c.muted)
                            }
                            .padding(14).frame(minHeight: 52).background(c.paper.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(days) { d in DayCard(d: d) { onDay(d.start) } }
                }
                sample
            }
            .padding(16).frame(maxWidth: 520)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            GudiText(S.appMdEmpty, 20, 700).foregroundStyle(ski.colors.ink).multilineTextAlignment(.center)
            Button(action: onRecord) {
                GudiText(S.appMdRecord, 16, 700).foregroundStyle(ski.colors.snow)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(ski.colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 24).frame(maxWidth: .infinity)
    }

    /// The example day: last, dimmed, and says it is not counted.
    private var sample: some View {
        Button(action: onSample) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    GudiText(S.appEmptySampleTitle, 16, 700).foregroundStyle(ski.colors.ink)
                    Spacer(minLength: 8)
                    GudiText(S.appDaySample, 12, 700).foregroundStyle(ski.colors.accent)
                }
                GudiText(S.appMdSampleNote, 13).foregroundStyle(ski.colors.muted)
            }
            .padding(14).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(ski.colors.paper.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(0.8)
        }
        .buttonStyle(.plain).accessibilityLabel(S.appEmptySampleA11y)
    }
}

private struct TripCard: View {
    let t: TripCardValues
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let c = ski.colors
        let cells: [(String, String)] = [
            (String(t.days), S.appDaysTitle), (String(t.descents), S.appRecRuns),
            (DayRec.LiveNumbers.metres(t.dropM), S.appRecMDown), (String(format: "%.1f", t.km), S.appRecKmSki),
        ]
        VStack(alignment: .leading, spacing: 10) {
            GudiText(S.appDaysTripTitle, 18, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            if dts.isAccessibilitySize {
                VStack(spacing: 10) {
                    HStack(alignment: .top) { cell(cells[0]); cell(cells[1]) }
                    HStack(alignment: .top) { cell(cells[2]); cell(cells[3]) }
                }
            } else {
                HStack(alignment: .top, spacing: 8) { ForEach(0..<4, id: \.self) { cell(cells[$0]) } }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func cell(_ x: (String, String)) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(x.0, 28).foregroundStyle(ski.colors.ink)
            GudiText(x.1, 12).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct DayCard: View {
    let d: DayCardValues
    let action: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    GudiText(d.dateText, 17, 700).foregroundStyle(c.ink)
                    Spacer(minLength: 8)
                    switch d.tag {
                    case .record: GudiText(S.appRecordsNew, 12, 700).foregroundStyle(c.accent)
                    case .cut: GudiText(S.appDaysCut, 12, 700).foregroundStyle(c.red)
                    case .none: EmptyView()
                    }
                }
                GudiText(d.hoursText, 13).foregroundStyle(c.muted).environment(\.layoutDirection, .leftToRight)
                HStack(alignment: .top, spacing: 8) {
                    mini(String(d.descents), S.appRecRuns)
                    mini(DayRec.LiveNumbers.metres(d.dropM), S.appRecMDown)
                    mini(DayRec.LiveNumbers.maxKmh(d.maxKmh), S.appRecKmhMax)
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func mini(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(v, 22).foregroundStyle(ski.colors.ink)
            GudiText(l, 11).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "Your records": only against yourself, on the phone, never a table. The headline numbers per record, no place.
struct RecordsSheet: View {
    let rows: [DayRecord]
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                GudiText(S.appDayRecords, 24, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
                if rows.isEmpty {
                    GudiText(S.appRecordsEmptyTitle, 17, 700).foregroundStyle(c.ink)
                    GudiText(S.appRecordsEmptyText, 14).foregroundStyle(c.muted)
                } else {
                    ForEach(rows) { r in
                        HStack(alignment: .firstTextBaseline) {
                            GudiText(r.title, 15).foregroundStyle(c.ink).frame(maxWidth: .infinity, alignment: .leading)
                            GudiNumber(r.value, 18, weight: 700).foregroundStyle(c.ink)
                        }
                        .padding(14).background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
                GudiText(S.appRecordsPrivate, 13).foregroundStyle(c.muted).padding(.top, 6)
                GudiText(S.appRecordsSampleNote, 13).foregroundStyle(c.muted)
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(c.snow)
    }
}

/// The live screen: loads the days store, works each day out, lists the ones with a real descent.
struct MyDaysScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var cards: [DayCardValues] = []
    @State private var trip: TripCardValues?
    @State private var records: [DayRecord] = []
    @State private var showRecords = false

    var body: some View {
        Screen(title: S.appDaysTitle) {
            MyDaysList(trip: trip, days: cards, recordsCount: records.count,
                       onDay: { model.go(.day($0)) }, onSample: { model.go(.daySample) },
                       onRecords: { showRecords = true }, onRecord: { model.go(.record) })
                .foregroundStyle(ski.colors.ink)
        }
        .sheet(isPresented: $showRecords) { RecordsSheet(rows: records).environment(\.ski, ski).presentationDetents([.medium, .large]) }
        .onAppear(perform: load)
    }

    private func load() {
        let entries = (try? DayStore(dir: DayRecorder.folder))?.days() ?? []
        records = DaysScreen.records(MomentsStore.history(DayRecorder.folder))
        Task {
            var out: [DayCardValues] = []
            var sums: [(descents: Int, dropM: Double, skiM: Double)] = []
            for e in entries.reversed() {
                guard let r = await DayEngine.shared.final(e, dir: DayRecorder.folder), let s = r.stats else { continue }
                guard DayListRules.listed(descents: s.descents, dropM: s.dropM) else { continue }
                out.append(DayCardValues(start: e.start, dateText: Self.date(e.start), hoursText: Self.hours(e.start, r),
                                         descents: s.descents, dropM: s.dropM, maxKmh: s.maxKmh, tag: .none))
                sums.append((s.descents, s.dropM, s.skiDistM))
            }
            cards = out
            let t = MyDaysRules.sum(sums)
            trip = out.isEmpty ? nil : TripCardValues(days: t.days, descents: t.descents, dropM: t.dropM, km: t.km)
        }
    }

    private static func date(_ ms: Int64) -> String {
        let f = DateFormatter(); f.timeZone = tbilisi; f.dateStyle = .medium; f.timeStyle = .none
        f.locale = Locale(identifier: Strings.shared.lang.rawValue)
        return f.string(from: Date(timeIntervalSince1970: Double(ms) / 1000))
    }

    private static func hours(_ start: Int64, _ r: DayRec.Analysis) -> String {
        let a = r.start ?? start
        guard let b = r.end, b > a else { return clock(a) }
        return clock(a) + " \u{2013} " + clock(b)
    }
}
#endif
