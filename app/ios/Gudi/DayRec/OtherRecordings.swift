import SwiftUI
import GudiDomain

/// "Other recordings" (part A2 of design/handoff/2026-12-24-days-by-date, boards DD13, DD14, DD16, DD22, DD29): the recordings that
/// are not a ski day in Gudauri, behind one entry of the list by date. Which ones they are is decided in `DaysByDate.hidden`;
/// nothing here deletes a recording by itself. Android's `OtherRecordings.kt`.
struct OtherMark: View {
    /// nil: the entry's own icon.
    var place: DaysByDate.Where?
    var size: CGFloat = 22
    var weight: CGFloat = 1.8
    let color: Color

    var body: some View {
        Canvas { ctx, sz in
            ctx.scaleBy(x: sz.width / 24, y: sz.height / 24)
            func draw(_ d: String, dash: [CGFloat] = []) {
                ctx.stroke(SVGPath.parse(d), with: .color(color), style: StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round, dash: dash))
            }
            switch place {
            case nil:
                draw("M7 8h10a3 3 0 0 1 3 3v6a3 3 0 0 1 -3 3H7a3 3 0 0 1 -3 -3v-6a3 3 0 0 1 3 -3z"); draw("M7 5h10")
            case .in?:
                for d in LineIcon.pin { draw(d) }
            case .out?:
                draw(LineIcon.pin[0], dash: [2.6, 3.4]); draw(LineIcon.circle(12, 9.8, 1))
            case DaysByDate.Where.none?:
                draw("M8 4.6a6.5 6.5 0 0 1 10.5 5.2c0 1.8 -0.9 3.8 -2.1 5.6"); draw("M14.3 18.4C13 20 12 21 12 21s-6.5 -6.4 -6.5 -11.2c0 -0.8 0.1 -1.5 0.4 -2.2")
                draw("M3.5 3.5l17 17")
            }
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// An icon in its round: lit for Gudauri and for the entry, quiet for the rest.
private struct RoundMark: View {
    var place: DaysByDate.Where?
    @Environment(\.ski) private var ski
    var body: some View {
        let quiet = place == .out || place == DaysByDate.Where.none
        OtherMark(place: place, color: quiet ? ski.colors.muted : ski.colors.accent)
            .frame(width: 40, height: 40).background(quiet ? ski.colors.rule : ski.colors.accent.opacity(0.14), in: Circle())
    }
}

/// The entry at the end of the dates: its name, what is in it, and how many.
struct OthersEntry: View {
    let count: Int
    let action: () -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        Button(action: action) {
            HStack(spacing: 12) {
                RoundMark()
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appMdOther, 16, 700).foregroundStyle(c.ink)
                    GudiText(S.appMdOtherSub, 12).foregroundStyle(c.muted)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                GudiText(String(count), 13, 700).foregroundStyle(c.accent).padding(.horizontal, 8).padding(.vertical, 4)
                    .frame(minWidth: 28, minHeight: 28).background(c.accent.opacity(0.14), in: Capsule())
                Image(systemName: "chevron.forward").foregroundStyle(c.muted)
            }
            .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 64)
            .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([S.appMdOther, S.appMdOtherSub, S.appMdRecs(count: count)].joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
    }
}

/// The screen behind the entry: flat, the newest first. A row opens the recording, where it can be deleted.
struct OtherRecordingsScreen: View {
    @Environment(AppModel.self) private var model
    @State private var list: [DaysByDate.Other] = []

    var body: some View {
        Screen(title: S.appMdOther) {
            ScrollView {
                VStack(spacing: 12) { ForEach(list) { o in OtherRow(o: o) { model.go(.day(o.start)) } } }
                    .padding(16).frame(maxWidth: 520)
            }
        }
        .task {
            let found = await DatesShown.load(await DaysByDate.source(), running: DaysByDate.running(model), drawing: false).others
            guard !Task.isCancelled else { return }
            list = found
            // the last one was deleted: there is no entry any more, and nothing to show here
            if found.isEmpty, model.path.last == .others { model.back() }
        }
    }
}

private struct OtherRow: View {
    let o: DaysByDate.Other
    let action: () -> Void
    @Environment(\.ski) private var ski

    private var place: String {
        switch o.place {
        case .in:
            let none = S.appMdRecNone
            return S.appEmptyWhereIn + " \u{00B7} " + String(none.prefix(1)).lowercased(with: Strings.shared.lang.locale) + String(none.dropFirst())
        case .out: return S.appEmptyWhereOut + (o.descents > 0 ? " \u{00B7} " + S.appMdRuns(count: o.descents) : "")
        case .none: return S.appMdLocNone
        }
    }
    private var length: String? {
        o.minutes.map { $0 < 60 ? S.appRecMinutes(min: String($0)) : S.appMdDurH(h: String($0 / 60), mm: String(format: "%02d", $0 % 60)) }
    }

    var body: some View {
        let c = ski.colors
        Button(action: action) {
            HStack(spacing: 12) {
                RoundMark(place: o.place)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(DatesText.day(o.date, Strings.shared.lang), 16, 700).foregroundStyle(c.ink)
                    GudiText(place, 13).foregroundStyle(c.ink)
                    GudiText([DatesText.span(o.from, o.to, o.toDate), length].compactMap { $0 }.joined(separator: " \u{00B7} "), 12).foregroundStyle(c.muted)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").foregroundStyle(c.muted)
            }
            .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 64)
            .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// A recording opened from a list: its day page, or, for one behind "Other recordings", its own end (DD22, DD29), because our
/// mountain has nothing to show for it. Whatever could not be analysed goes to the day page, which says so as before.
struct DayOrOther<Page: View>: View {
    let start: Int64
    @ViewBuilder let page: () -> Page
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var found: Found?

    private enum Found { case day, other(DaysByDate.Rec, DayStore.Entry) }

    var body: some View {
        switch found {
        case .day?: page()
        case .other(let r, let e)?:
            Screen(title: "") {
                OtherEnd(elapsed: DaysByDate.length(r), located: r.first != nil, inResort: r.first == nil ? nil : r.inside,
                         away: r.descents > 0 ? OtherEnd.Away(descents: r.descents, dropM: r.dropM) : nil, when: DatesText.when(DaysByDate.other(r)), later: true,
                         onBack: { model.back() }, onSample: {}, onDelete: { delete(e) })
            }
        case nil:
            ZStack { ski.colors.snow.ignoresSafeArea(); ProgressView(S.appDayLoading) }.task { found = await find() }
        }
    }

    private func delete(_ e: DayStore.Entry) {
        DayStore.deleteDay(e)
        // the question about a cut day goes with it
        if let rec = model.dayRecorder, rec.isCut, (try? DayStore(dir: DayRecorder.folder))?.interrupted() == nil { rec.dismissState() }
        model.back()
    }

    private func find() async -> Found {
        let dir = await DaysByDate.source(), now = DaysByDate.running(model)
        guard start != now, let e = (try? DayStore(dir: dir))?.days().first(where: { $0.start == start }) else { return .day }
        let result = await DayEngine.shared.final(e, dir: dir)
        let r = await Task.detached { DaysByDate.rec(e, (try? Data(contentsOf: e.url)).flatMap(DayJournal.read), result, running: false) }.value
        return DaysByDate.hidden(r) ? .other(r, e) : .day
    }
}

extension DaysByDate {
    /// How long a recording was, from its first reading to its last (with none: from its start to its closing line).
    static func length(_ r: Rec) -> String {
        let a = r.first ?? r.start
        return DayRec.LiveNumbers.elapsed(ms: max(0, (r.end ?? r.stopAt ?? a) - a))
    }
}
