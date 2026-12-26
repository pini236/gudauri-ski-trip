import SwiftUI
import GudiData
import GudiDomain

/// The day of a recording's date (step B, boards DD52 to DD67), only with the list by date (`DaysByDate.on`). One recording in the
/// day: today's page of it (`DayRidgeLoader`), with the delete line it gets (DD23). Several: `DateRidgePage`. A day never stays
/// open without a recording. Everything is read again when it opens; a delete puts the day together again from the recordings
/// that are left. Android's `DayOfDate`.
struct DayOfDate: View {
    let start: Int64
    /// The screenshots' own folder; nil: the days'.
    var folder: URL?
    /// The story and the share of one recording, and of a date with several (its date).
    var onShare: (Int64) -> Void = { _ in }
    var onShareDate: (String) -> Void = { _ in }
    /// The film, the same way (the mountain picture, `DayMountainPicture`).
    var onFilm: (Int64) -> Void = { _ in }
    var onFilmDate: (String) -> Void = { _ in }
    #if DEBUG
    var qa = DateDayQA.Ask()
    #endif
    let onBack: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var state = DayOfDateState()

    var body: some View {
        Group {
            switch state.shown {
            case .reading:
                ZStack { ski.colors.snow.ignoresSafeArea(); ProgressView(S.appDayLoading) }
            case .one(let s):
                DayRidgeLoader(start: s, folder: state.dir, onShare: { onShare(s) }, qaScrollTo: qaEnd,
                               onDelete: s == DaysByDate.running(model) ? nil : { delete(s) }, onFilm: { onFilm(s) }, onBack: onBack).id(s) // never the one being recorded
            case .merged(let d):
                page(d).task(id: d.ready ? d.recs.map(\.id) : []) { await state.tell(d, tries: 20) }
            }
        }
        .task(id: state.again) { await state.load(start, folder: folder, model: model, hold: hold) }
        // the one that was being recorded is read once it ends
        .onChange(of: model.dayRecorder?.recording == true) { was, now in if was, !now { state.again += 1 } }
    }

    /// Nil, so no button, while a recording of the date is read or made, and when its story cannot be told.
    private func share(_ d: DateDay) -> (() -> Void)? {
        guard d.ready, state.told else { return nil }
        return { onShareDate(d.date) }
    }

    private func delete(_ s: Int64) { if !state.delete(s, model: model) { onBack() } }

    #if DEBUG
    private var qaEnd: Int? { qa.at == "end" ? 101 : qa.at == "midnight" ? 102 : nil }
    private var hold: Bool { qa.hold }
    private func page(_ d: DateDay) -> some View {
        DateRidgePage(d: d, groups: d.rows(runs: model.runs, places: places), runs: model.runs, qaAt: qa.at, qaArmed: qa.armed, onShare: share(d), onFilm: { onFilmDate(d.date) }, onDelete: delete)
            .task(id: d.parts.count) {
                // the delete's shot: the middle one goes, through the same delete
                if let k = qa.delete, d.parts.count == k { try? await Task.sleep(for: .seconds(1)); delete(d.parts[k / 2].entry.start) }
            }
    }
    #else
    private var qaEnd: Int? { nil }
    private var hold: Bool { false }
    private func page(_ d: DateDay) -> some View { DateRidgePage(d: d, groups: d.rows(runs: model.runs, places: places), runs: model.runs, onShare: share(d), onFilm: { onFilmDate(d.date) }, onDelete: delete) }
    #endif

    private var places: [(kind: String, name: String?, lat: Double, lon: Double)] {
        model.places?.places.map { (kind: $0.kind, name: $0.name, lat: $0.lat, lon: $0.lon) } ?? []
    }
}

/// What the day of a date shows now, and the reading behind it.
@MainActor
@Observable
final class DayOfDateState {
    enum Shown {
        case reading
        /// One recording: its own page, as it always was.
        case one(Int64)
        case merged(DateDay)
    }
    private(set) var shown = Shown.reading
    private(set) var dir: URL?
    /// The date has a story to open (`DateMedia`).
    private(set) var told = false
    /// Counts the readings: a change reads the date again.
    var again = 0
    @ObservationIgnored private var date: String?
    @ObservationIgnored private var loading = false

    func load(_ start: Int64, folder: URL?, model: AppModel, hold: Bool = false) async {
        loading = true
        let dir: URL
        if let folder { dir = folder } else { dir = await DaysByDate.source() }
        self.dir = dir
        let known = date
        let found = await Task.detached { () -> (date: String, all: [DayStore.Entry])? in
            guard let d = known ?? ((try? DayStore(dir: dir))?.days().first { $0.start == start }).map(MomentsBook.date) else { return nil }
            return (d, DateDay.entries(dir, date: d))
        }.value
        guard !Task.isCancelled else { return }
        guard let found, found.all.count > 1 else {
            shown = .one(found?.all.first?.start ?? start); loading = false
            return
        }
        date = found.date
        let day = await Self.read(found.date, found.all, dir: dir, model: model, hold: hold, soon: { [weak self] d in await self?.soon(d) })
        // left, or read again meanwhile
        guard !Task.isCancelled else { return }
        loading = false
        if again == 0, !day.parts.contains(where: { $0.entry.start == start }) {
            // opened by a recording that is not of the day (no descents): its own page, as before
            shown = .one(start)
        } else {
            show(day, else: start)
        }
    }

    private static func read(_ date: String, _ all: [DayStore.Entry], dir: URL, model: AppModel, hold: Bool = false,
                             soon: @escaping @Sendable (DateDay) async -> Void = { _ in }) async -> DateDay {
        let url = model.terrainURL
        let ground = await Task.detached { url.flatMap { try? Data(contentsOf: $0) }.flatMap { try? Terrain.parse($0) } }.value
        let first = all.first?.start
        return await DateDay.load(date, all, running: DaysByDate.running(model), slowMs: hold ? 0 : 1500, result: { e in
            if hold, e.start != first { try? await Task.sleep(for: .seconds(600)) } // the shot of DD65
            return await DayEngine.shared.final(e, dir: dir)
        }, elev: { x, y in ground?.elev(x, y) ?? 0 }, soon: soon)
    }

    /// A date for its film and its story: nil when it is not a day of several recordings any more, or cannot be shown yet.
    static func read(_ date: String, dir: URL, model: AppModel) async -> DateDay? {
        let d = await read(date, await Task.detached { DateDay.entries(dir, date: date) }.value, dir: dir, model: model)
        return !Task.isCancelled && d.page == .merged && d.ready ? d : nil
    }

    /// Whether the date has a story. A recording that has just ended gets its moments from the app a little later (`DayCounter`, never
    /// from here), so it is asked again, once a second, up to `tries` times.
    func tell(_ d: DateDay, tries: Int = 1) async {
        guard d.ready, let dir else { told = false; return }
        for i in 0..<tries {
            if i > 0 { try? await Task.sleep(for: .seconds(1)) }
            let t = await DayEngine.shared.media(d, dir: dir)?.story != nil
            if Task.isCancelled { return }
            told = t
            if t { return }
        }
    }

    /// What is slow is shown as it comes (DD65).
    private func soon(_ d: DateDay) { if !Task.isCancelled, d.page == .merged, d.numbers != nil { shown = .merged(d) } }

    private func show(_ d: DateDay, else start: Int64) {
        shown = d.page == .merged ? .merged(d) : .one(d.parts.first?.entry.start ?? start)
    }

    /// Deletes one recording and shows what is left. False when nothing is: the day closes.
    func delete(_ start: Int64, model: AppModel) -> Bool {
        guard let dir, let e = (try? DayStore(dir: dir))?.days().first(where: { $0.start == start }) else { return false }
        DayStore.deleteDay(e)
        // the question about a cut day goes with it
        if let rec = model.dayRecorder, rec.isCut, (try? DayStore(dir: DayRecorder.folder))?.interrupted() == nil { rec.dismissState() }
        guard case .merged(let d) = shown else { return false }
        let left = d.without(String(start))
        if left.page == .closed { return false }
        show(left, else: start)
        // the reading that is still going on knows the one that was deleted: read again
        if loading { again += 1 }
        return true
    }
}

// MARK: the words

enum DateWords {
    /// Hours read left to right in every language.
    static func ltr(_ s: String) -> String { "\u{2066}" + s + "\u{2069}" }

    /// "13.1"
    static func short(_ iso: String) -> String { let p = iso.split(separator: "-").compactMap { Int($0) }; return p.count == 3 ? "\(p[2]).\(p[1])" : iso }
    static func long(_ iso: String) -> String { let p = iso.split(separator: "-").compactMap { Int($0) }; return p.count == 3 ? "\(p[2]).\(p[1]).\(p[0])" : iso }

    /// The hours of a recording, "09:30–12:58", with the date of its end when it is another one.
    static func hours(_ r: DaysByDate.Rec, of date: String) -> String {
        let s = DayScreen.span(r), from = DaysByDate.hm(s.from, r.tz)
        if r.state == .running || r.end == nil { return ltr(from) }
        let end = DayUploadSummary.day(start: s.to, tz: r.tz)
        return ltr(from + "\u{2013}" + DaysByDate.hm(s.to, r.tz)) + (end == date ? "" : " (" + ltr(short(end)) + ")")
    }
}

// MARK: the page

/// The ridge of a date and its timeline, over all its recordings (boards DD54, DD57, DD58, DD60B, DD62, DD65, DD67). The page of one recording
/// is `DayRidgePage`; the pieces are the same.
struct DateRidgePage: View {
    let d: DateDay
    /// The timeline (`DateDay.rows`), worked out once and not on every move of the scroll.
    let groups: [DayScreen.Group]
    var runs: RunsAndLifts?
    /// QA only: where the page opens (`seam`, `midnight`, `end`), and the first recording's delete already pressed once.
    var qaAt: String?
    var qaArmed = false
    /// The story and the share of the whole date; nil: not offered.
    var onShare: (() -> Void)?
    /// The mountain picture (`DayMountainPicture`) opens the film of the date, once it is ready.
    var onFilm: (() -> Void)?
    let onDelete: (Int64) -> Void
    @Environment(\.ski) private var ski
    @State private var visible: Set<Int64> = []
    @State private var heroGone = false
    @State private var endSeen = false
    @State private var mountain = DayPictureState()

    private enum Entry: Identifiable {
        case head(Int, DayScreen.Group)
        /// The last: no line leads from it to the next row (`DayScreen.ends`).
        case row(Int, DayScreen.Row, ends: Bool)
        var id: String { switch self { case .head(let i, _): return "h\(i)"; case .row(let i, _, _): return "r\(i)" } }
    }

    private var ramp: [UInt32] { ski.colors.dark ? DayPaint.night : DayPaint.day }

    var body: some View {
        let c = ski.colors
        let rows = groups.flatMap(\.rows), times = rows.map(\.t)
        ZStack(alignment: .top) {
            c.snow.ignoresSafeArea()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if DayMountainPicture.on, let p = picture { DayPictureCard(picture: p, state: mountain, onFilm: d.ready && DayMountainPicture.film ? onFilm : nil) }
                        hero.onAppear { heroGone = false }.onDisappear { heroGone = true }
                        if let n = d.numbers { WhereBar(w: n.spent, ramp: ramp) }
                        ForEach(entries) { e in entry(e) }
                        RecordingsOfDay(d: d, armed: qaArmed, onDelete: onDelete).id("end").onAppear { endSeen = true }
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 40).frame(maxWidth: 560)
                }
                .task { await qaScroll(rows, proxy) }
                .overlay(alignment: .top) {
                    if heroGone, !mountain.seen, !d.pieces.isEmpty {
                        DateStrip(d: d, ramp: ramp, window: TL.window(visible: Array(visible), next: next(times), t0: d.paint.t0, t1: d.paint.t1)) { t in
                            if let i = TL.scrollTarget(times: times.map { Optional($0) }, t: t) {
                                Fx.shared.tick(0.2)
                                withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo("r\(i)", anchor: .top) }
                            }
                        }
                        .padding(.horizontal, 16).padding(.top, 8).transition(.opacity)
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: heroGone)
        .onDisappear { mountain.drop() }
        .foregroundStyle(c.ink)
        .dayBar(title: S.appRidgeTitle + " \u{00B7} " + DateWords.long(d.date), share: onShare)
    }

    private var picture: DayPicture? {
        DayPicture(d.parts.compactMap { p in p.day.map { DayPicture.Part(id: p.rec.id, day: $0, paint: p.paint) } }, topId: d.numbers?.maxId,
                   name: { k in runs?.pistes.first { $0.key == k }?.name })
    }

    private var entries: [Entry] {
        let all = groups.flatMap(\.rows)
        var out: [Entry] = [], i = 0
        for (g, x) in groups.enumerated() {
            out.append(.head(g, x))
            for r in x.rows { out.append(.row(i, r, ends: DayScreen.ends(all, i))); i += 1 }
        }
        return out
    }

    private func qaScroll(_ rows: [DayScreen.Row], _ proxy: ScrollViewProxy) async {
        let to: (String, UnitPoint)?
        switch qaAt {
        case "seam": to = rows.indices.first { DayScreen.ends(rows, $0) }.map { ("r\($0)", .center) }
        case "midnight": to = groups.firstIndex { $0.date != nil }.map { ("h\($0)", .center) }
        case "end": to = ("end", .bottom)
        default: to = nil
        }
        if let to { await QaScroll.go(proxy, to.0, to.1, until: { qaAt != "end" || endSeen }) }
    }

    /// The time of the first row after the last one on screen (the strip's window ends there).
    private func next(_ times: [Int64]) -> Int64? { visible.max().flatMap { m in times.first { $0 > m } } }

    @ViewBuilder private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let n = d.numbers { FourNumbers(descents: n.descents, distM: n.holeOnly ? nil : n.distM, dropM: n.dropM, hours: n.hours) }
            if !d.pieces.isEmpty {
                DateChart(d: d, ramp: ramp)
                RidgeLegend(breaks: d.read.contains { !$0.breaks.isEmpty })
            }
        }
        .frame(maxWidth: .infinity, minHeight: 1, alignment: .leading)
    }

    @ViewBuilder private func entry(_ e: Entry) -> some View {
        switch e {
        case .head(_, let g):
            if let date = g.date { DateHead(date: date, descents: g.descents) } else { ChapterHead(title: g.part == 0 ? S.appDayMorning : S.appDayNoon, descents: g.descents) }
        case .row(_, let r, let ends):
            row(r).environment(\.tlLine, !ends).padding(.bottom, ends ? 12 : 0).onAppear { visible.insert(r.t) }.onDisappear { visible.remove(r.t) }
        }
    }

    @ViewBuilder private func row(_ r: DayScreen.Row) -> some View {
        switch r {
        case .cut(let c): CutRowView(r: c)
        case .blank(let b): BlankRowView(r: b)
        case .unread(let u): UnreadRowView(u: u)
        case .own(let rec, let x): own(rec, x, r.at)
        }
    }

    /// A recording's own row, in its own hours.
    @ViewBuilder private func own(_ rec: DaysByDate.Rec, _ r: TL.Row, _ at: String) -> some View {
        switch r {
        case .lift(_, let name, _, let min, let rise, let q): LiftRowView(name: name, minutes: min, riseM: rise, queueMin: q, at: at)
        case .queue(_, let m): QueueRowView(minutes: m, at: at)
        case .walk(_, let m): WalkRowView(distM: m, at: at)
        case .rest(let t0, let m, let kind): BreakRowView(minutes: m, kind: kind, from: at, to: DaysByDate.hm(t0 + Int64(m) * 60_000, rec.tz))
        case .descent(let x, _, _, _) where x.gap: GapDescentRowView(d: x, at: at)
        case .descent(let x, let stops, let top, let gap):
            let tr = d.part(rec.id)?.paint.track ?? DayPaint.Track()
            let bin = x.maxAt.map { m in x.t1 > x.t0 ? min(max(Int((m - x.t0) * 32 / (x.t1 - x.t0)), 0), 31) : -1 } ?? -1
            DescentRowView(d: x, stops: stops, top: top, at: at, gapAt: gap.map { DaysByDate.hm($0, rec.tz) },
                           strip: TL.strip(t: tr.t, band: tr.band, t0: x.t0, t1: x.t1, bins: 32), topBin: bin, ramp: ramp, name: title,
                           signColor: { k in runs?.pistes.first { $0.key == k }.map { ski.colors.run($0.color) } ?? ski.colors.muted },
                           topRun: x.runs.first?.components(separatedBy: " \u{00B7} ").first.map(title) ?? "", onOpen: { Fx.shared.tick(0.3) })
        }
    }

    private func title(_ key: String) -> String { runs?.pistes.first { $0.key == key }.map(runName(_:)) ?? key }
}

extension DateDay.Part {
    /// The long breaks, as bands on the chart.
    var breaks: [(t0: Int64, minutes: Int)] {
        day?.chapters.flatMap(\.items).compactMap { if case .rest(let t, let m, true) = $0 { return (t0: t, minutes: m) }; return nil } ?? []
    }
}

/// The head of the rows after midnight (DD62): their date, as the list writes it.
struct DateHead: View {
    let date: String, descents: Int
    @Environment(\.ski) private var ski
    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 8) {
            GudiText(DatesText.day(date, Strings.shared.lang), 13, 700).foregroundStyle(ski.colors.muted).accessibilityAddTraits(.isHeader)
            GudiText(S.appMdRuns(count: descents), 12).foregroundStyle(ski.colors.muted)
        }
        .padding(.top, 14).padding(.bottom, 4)
    }
}

/// The recording before the gap was cut (DD54): its tag alone.
private struct CutRowView: View {
    let r: DayScreen.Cut
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors, cut = Color(rgb: c.dark ? 0xFFB454 : 0xB45F06) // amber, as Android's
        TimelineLine(time: r.at, node: .off, nodeColor: c.muted, spine: c.muted, dotted: false, apart: true) {
            GudiText(S.appMdCut(time: r.at), 11.5, 700).foregroundStyle(cut).padding(.horizontal, 8).padding(.vertical, 2)
                .background(cut.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous)).padding(.top, 4)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A recording in the gap with nothing to show (DD67): why, in the words of "Other recordings", and its hours. Not a button.
private struct BlankRowView: View {
    let r: DayScreen.Blank
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineLine(time: r.at, node: .off, nodeColor: c.muted, spine: c.muted, dotted: false, apart: true) {
            GudiText(r.why == .noLocation ? S.appMdLocNone : S.appMdRecNone, 15, 700).foregroundStyle(c.ink).fixedSize(horizontal: false, vertical: true)
            GudiText(DateWords.ltr(r.at + (r.to.map { "\u{2013}" + $0 } ?? "")), 13).foregroundStyle(c.muted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A recording that is not analysed (DD65, DD67): "processing", or only its hours when that failed or it is being recorded now.
private struct UnreadRowView: View {
    let u: DayScreen.Unread
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors, waits = u.rec.state == .pending, failed = u.rec.state == .failed
        let hours = DateWords.ltr(u.at + (u.to.map { "\u{2013}" + $0 } ?? ""))
        TimelineLine(time: u.at, node: failed ? .off : .wait, nodeColor: c.muted, spine: c.muted, dotted: false, apart: true) {
            if waits { GudiText(S.appDayLoading, 15, 700).foregroundStyle(c.ink).fixedSize(horizontal: false, vertical: true) }
            if failed { GudiText(hours, 15, 700).foregroundStyle(c.ink) } else {
                GudiText(hours, 13).foregroundStyle(c.muted).padding(.top, waits ? 0 : 4)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: delete

private let deleteRed = Color(rgb: 0xD1342B)

/// "Recordings of the day" (DD60, DD60B): one at a time, two taps, and the second only within three seconds.
private struct RecordingsOfDay: View {
    let d: DateDay
    var armed = false
    let onDelete: (Int64) -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @State private var sure: String?

    var body: some View {
        let c = ski.colors
        VStack(alignment: .leading, spacing: 8) {
            GudiText(S.appDayRecs, 15, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(d.parts.enumerated()), id: \.element.rec.id) { i, p in
                    if i > 0 { Rectangle().fill(c.rule).frame(height: 1) }
                    let row = dts.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
                    row {
                        words(p.rec).frame(maxWidth: .infinity, alignment: .leading)
                        if p.rec.state != .running { button(p) }
                    }
                    .padding(.leading, 14).padding(.trailing, 6).padding(.vertical, 8).frame(minHeight: 60)
                }
            }
            .background(c.paper.opacity(c.dark ? 0.92 : 0.96), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.top, 18)
        .onAppear { if armed { sure = d.parts.first?.rec.id } }
        .task(id: sure) {
            guard sure != nil, !armed else { return }
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { sure = nil }
        }
    }

    private func words(_ r: DaysByDate.Rec) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiText(DateWords.hours(r, of: d.date), 15, 700).foregroundStyle(ski.colors.ink)
            if r.state == .ok {
                GudiText(S.appMdRuns(count: r.descents) + " \u{00B7} " + DayRec.LiveNumbers.metres(r.dropM) + " " + S.appRecMDown, 13)
                    .foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func button(_ p: DateDay.Part) -> some View {
        let on = sure == p.rec.id, label = on ? S.appEmptyDeleteConfirm : S.appDaysDelete
        return Button {
            if on { sure = nil; Fx.shared.tick(0.4); onDelete(p.entry.start) } else { Fx.shared.tick(0.3); sure = p.rec.id }
        } label: {
            GudiText(label, 15, 700).foregroundStyle(on ? .white : ski.colors.red)
                .padding(.horizontal, 14).frame(minWidth: 44, minHeight: 44)
                .background(on ? deleteRed : .clear, in: Capsule()).contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label + ", " + DateWords.hours(p.rec, of: d.date))
    }
}

/// The last line of the page of one recording (DD23, DD24): two taps, the second within three seconds.
struct DeleteOne: View {
    let onDelete: () -> Void
    @Environment(\.ski) private var ski
    @State private var sure = false
    var body: some View {
        Button { if sure { Fx.shared.tick(0.4); onDelete() } else { Fx.shared.tick(0.3); sure = true } } label: {
            GudiText(sure ? S.appDaysDeleteSure : S.appMdRecDelete, 15, 700).foregroundStyle(sure ? .white : ski.colors.red)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 48)
                .background(sure ? deleteRed : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).padding(.top, 18)
        .task(id: sure) {
            guard sure else { return }
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { sure = false }
        }
    }
}
