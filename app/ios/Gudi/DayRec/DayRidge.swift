import SwiftUI
import GudiData
import GudiDomain

/// What the ridge page draws from: the day as light (the thinned track), the height under each track point, the day's
/// chapters and the analysis' segments. Built off the main thread from a day's journal and its analysis (never sent anywhere).
struct RidgeData: @unchecked Sendable {
    var paint: DayPaint.Day
    var elev: [Float]
    var day: DayRec.DayModel.Day
    var segs: [DayRec.Segment]

    static func make(journal: URL, analysis r: DayRec.Analysis, terrainURL: URL?) -> RidgeData {
        let paint = WinData.paint(journal: journal, segments: r.segments)
        let t = terrainURL.flatMap { try? Data(contentsOf: $0) }.flatMap { try? Terrain.parse($0) }
        let tr = paint.track
        let elev: [Float] = tr.t.indices.map { i in t.map { Float($0.elev(Double(tr.x[i]), Double(tr.y[i]))) } ?? 0 }
        return RidgeData(paint: paint, elev: elev, day: DayRec.DayModel.build(r, zone: tbilisi), segs: r.segments)
    }
}

/// The ridge of the day and its timeline (board L07): the height through the day against the time, the descents in the speed
/// light and the rides dotted, the top speed's bubble and the long breaks named; under it the day as a timeline. The chart
/// is left to right in every language. Entry view for the shell: `DayRidgePage` (values) or `DayRidgeLoader` (a stored day).
struct DayRidgePage: View {
    let data: RidgeData
    let sample: Bool
    var places: [(kind: String, name: String?, lat: Double, lon: Double)] = []
    var runs: RunsAndLifts?
    var onShare: () -> Void = {}
    var onOpenDescent: (DayRec.DayModel.Descent) -> Void = { _ in }
    /// QA only: scroll to this percent of the rows when the page opens (the scrolled strip's shot); 101: to the end, 102: to the
    /// first head with a date.
    var qaScrollTo: Int?
    /// By date (`DayOfDate`): the page ends with a line that deletes the recording (board DD23).
    var onDelete: (() -> Void)?
    /// The mountain picture (`DayMountainPicture`) opens the film of the day.
    var onFilm: (() -> Void)?
    let onBack: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    @Environment(\.dynamicTypeSize) private var dts
    @State private var visible: Set<Int64> = []
    @State private var heroGone = false
    @State private var mountain = DayPictureState()

    private enum Entry: Identifiable {
        /// `date`: of the rows after midnight, by date only.
        case head(part: Int, date: String?, descents: Int)
        case row(index: Int, TL.Row)
        var id: String {
            switch self { case .head(let p, let d, _): return "h\(d ?? String(p))"; case .row(let i, _): return "r\(i)" }
        }
    }

    private func at(_ t: Int64) -> String { clock(t) }

    private var ramp: [UInt32] { ski.colors.dark ? DayPaint.night : DayPaint.day }

    private var rows: [TL.Row] {
        TL.rows(day: data.day, segs: data.segs, paint: data.paint, runs: runs, places: places, topAt: data.day.summary.maxAt)
    }

    /// The rows by the chapter of the day (before 12:00, from 12:00), each chapter with its head.
    private func entries(_ rows: [TL.Row]) -> [Entry] {
        var out: [Entry] = []
        // by date: what came after midnight is last, under its date (DECISIONS 18, DD62); off, as before, by the hour alone. A recording
        // that does not cross midnight has the same heads both ways (`DateDayTests`)
        if DaysByDate.on {
            var i = 0
            for h in DayScreen.heads(rows, day: DayUploadSummary.day(start: data.day.summary.start, tz: tbilisi.identifier), t: { $0.t0 }, tz: { _ in tbilisi.identifier }) {
                out.append(.head(part: h.part, date: h.date, descents: h.rows.filter { if case .descent = $0 { return true }; return false }.count))
                for r in h.rows { out.append(.row(index: i, r)); i += 1 }
            }
            return out
        }
        var part = -1
        for (i, r) in rows.enumerated() {
            let p = Self.part(r.t0)
            if p != part {
                part = p
                let n = rows.filter { Self.part($0.t0) == p }.filter { if case .descent = $0 { return true }; return false }.count
                out.append(.head(part: p, date: nil, descents: n))
            }
            out.append(.row(index: i, r))
        }
        return out
    }

    /// The resort's hour (a fixed UTC+4) of a time.
    static func part(_ t: Int64) -> Int { Int(((t + 4 * 3_600_000) / 3_600_000) % 24) < TL.middayStartHour ? 0 : 1 }

    var body: some View {
        let c = ski.colors
        let rows = self.rows
        let entries = self.entries(rows)
        let times = rows.map(\.t0)
        ZStack(alignment: .top) {
            c.snow.ignoresSafeArea()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if DayMountainPicture.on, let p = picture { DayPictureCard(picture: p, state: mountain, onFilm: DayMountainPicture.film ? onFilm : nil) }
                        hero.onAppear { heroGone = false }.onDisappear { heroGone = true }
                        whereBar
                        ForEach(entries) { e in entry(e) }
                        if let onDelete { DeleteOne(onDelete: onDelete).id("end") }
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 40).frame(maxWidth: 560)
                }
                .task {
                    guard let q = qaScrollTo else { return }
                    let dated = entries.first { if case .head(_, .some, _) = $0 { return true }; return false }?.id
                    let to: (String, UnitPoint) = q == 102 ? (dated ?? "end", .center) : q > 100 ? ("end", .bottom) : ("r\(max(rows.count * q / 100, 0))", .top)
                    await QaScroll.go(proxy, to.0, to.1)
                }
                .overlay(alignment: .top) {
                    if heroGone, !mountain.seen { // the numbers also leave at the bottom, under the picture
                        RidgeStrip(paint: data.paint, elev: data.elev, ramp: ramp,
                                   window: TL.window(visible: Array(visible), next: next(times), t0: data.paint.t0, t1: data.paint.t1)) { t in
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
        .dayBar(title: S.appRidgeTitle + " \u{00B7} " + date, sample: sample, share: onlyHoles ? nil : onShare)
    }

    private var picture: DayPicture? {
        DayPicture([.init(id: "", day: data.day, paint: data.paint)], topId: "", name: { k in runs?.pistes.first { $0.key == k }?.name })
    }

    /// Every descent was in a hole of the recording (board DD64): no kilometres, and nothing to share.
    private var onlyHoles: Bool { DayRec.DayModel.onlyHoles(data.segs) }

    /// The time of the first row after the last one on screen (the strip's window ends there).
    private func next(_ times: [Int64]) -> Int64? {
        guard let m = visible.max() else { return nil }
        return times.first { $0 > m }
    }

    @ViewBuilder private func entry(_ e: Entry) -> some View {
        switch e {
        case .head(let p, let date, let n):
            if let date { DateHead(date: date, descents: n) } else { ChapterHead(title: p == 0 ? S.appDayMorning : S.appDayNoon, descents: n) }
        case .row(let i, let r):
            row(r).id("r\(i)").onAppear { visible.insert(r.t0) }.onDisappear { visible.remove(r.t0) }
        }
    }

    @ViewBuilder private func row(_ r: TL.Row) -> some View {
        switch r {
        case .lift(let t0, let name, _, let min, let rise, let q): LiftRowView(name: name, minutes: min, riseM: rise, queueMin: q, at: at(t0))
        case .queue(let t0, let m): QueueRowView(minutes: m, at: at(t0))
        case .walk(let t0, let d): WalkRowView(distM: d, at: at(t0))
        case .rest(let t0, let m, let kind): BreakRowView(minutes: m, kind: kind, from: at(t0), to: at(t0 + Int64(m) * 60_000))
        case .descent(let d, _, _, _) where d.gap: GapDescentRowView(d: d, at: at(d.t0))
        case .descent(let d, let stops, let top, let gap):
            let tr = data.paint.track
            let strip = TL.strip(t: tr.t, band: tr.band, t0: d.t0, t1: d.t1, bins: 32)
            let topBin: Int = d.maxAt.map { m in d.t1 > d.t0 ? min(max(Int((m - d.t0) * 32 / (d.t1 - d.t0)), 0), 31) : -1 } ?? -1
            DescentRowView(d: d, stops: stops, top: top, at: at(d.t0), gapAt: gap.map(at), strip: strip, topBin: topBin, ramp: ramp,
                           name: { k in runs?.pistes.first { $0.key == k }.map(runName(_:)) ?? k },
                           signColor: { k in runs?.pistes.first { $0.key == k }.map { ski.colors.run($0.color) } ?? ski.colors.muted },
                           topRun: d.runs.first?.components(separatedBy: " \u{00B7} ").first.map { k in runs?.pistes.first { $0.key == k }.map(runName(_:)) ?? k } ?? "",
                           onOpen: { Fx.shared.tick(0.3); onOpenDescent(d) })
        }
    }

    // MARK: the card on top: four numbers, the ridge, its legend

    private var hero: some View {
        let c = ski.colors
        let sm = data.day.summary
        return VStack(alignment: .leading, spacing: 0) {
            if sample && dts.isAccessibilitySize {
                GudiText(S.appDaySample, 12).foregroundStyle(c.ink).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Color(rgb: 0xA98BEE).opacity(0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous)).padding(.bottom, 8)
            }
            FourNumbers(descents: sm.descents, distM: onlyHoles ? nil : sm.distM, dropM: sm.dropM, hours: TL.hours(startMs: sm.start, endMs: sm.end))
            RidgeChart(data: data, ramp: ramp, breaks: breakBands)
            RidgeLegend(breaks: !breakBands.isEmpty)
        }
    }

    private var breakBands: [(t0: Int64, minutes: Int)] {
        data.day.chapters.flatMap(\.items).compactMap { if case .rest(let t, let m, true) = $0 { return (t0: t, minutes: m) }; return nil }
    }

    private var whereBar: some View {
        let sm = data.day.summary
        let total = Double(sm.end - sm.start) / 1000
        let ds = data.day.chapters.flatMap(\.items).compactMap { it -> DayRec.DayModel.Descent? in if case .descent(let d) = it { return d }; return nil }
        func sec(_ type: String, _ kind: String?) -> Double {
            data.segs.filter { $0.type == type && (kind == nil || $0.kind == kind) }.reduce(0) { $0 + Double($1.t1 - $1.t0) / 1000 }
        }
        let skiS = ds.filter { !$0.gap }.reduce(0.0) { $0 + ($1.movingS > 0 ? $1.movingS : Double($1.t1 - $1.t0) / 1000) }
        return WhereBar(w: TL.where(totalS: total, skiS: skiS, liftS: sec("lift", nil), queueS: sec("stop", "queue")), ramp: ramp)
    }

    private var date: String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = tbilisi
        let d = Date(timeIntervalSince1970: Double(data.day.summary.start) / 1000)
        let p = cal.dateComponents([.day, .month, .year], from: d)
        return "\(p.day ?? 0).\(p.month ?? 0).\(p.year ?? 0)"
    }
}

/// QA only: scrolls to a row of a lazy page. The rows on the way get their heights only when they are drawn, so one jump can stop short:
/// it is said again until it has settled.
enum QaScroll {
    @MainActor static func go(_ proxy: ScrollViewProxy, _ id: String, _ at: UnitPoint, until seen: () -> Bool = { true }) async {
        var settled = 0
        for _ in 0..<24 where settled < 3 {
            try? await Task.sleep(for: .milliseconds(300))
            if Task.isCancelled { return }
            proxy.scrollTo(id, anchor: at)
            if seen() { settled += 1 }
        }
    }
}

/// Under the chart: the speed scale, the rides, and the long breaks when there are some.
struct RidgeLegend: View {
    let breaks: Bool
    @Environment(\.ski) private var ski
    var body: some View {
        Flow(spacing: 14) {
            LightScale(night: ski.colors.dark, lift: true)
            if breaks {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 3).fill(Color(rgb: 0xF2C13D).opacity(0.18)).frame(width: 18, height: 10)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color(rgb: 0xE2B13C).opacity(0.4), lineWidth: 1))
                    GudiText(S.appRecBreak, 11).foregroundStyle(ski.colors.muted)
                }
            }
        }
        .padding(.top, 4).padding(.bottom, 12)
    }
}

/// The speed scale's legend: slow, the ramp, fast, and the dotted piece for the rides (Android's `LightScale`).
struct LightScale: View {
    let night: Bool
    var width: CGFloat = 120
    var lift = false
    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    var body: some View {
        let c = ski.colors
        let ramp = (night ? DayPaint.night : DayPaint.day).map { Color(rgb: $0) }
        HStack(spacing: 6) {
            GudiText(S.appSpeedSlow, 11).foregroundStyle(c.muted)
            LinearGradient(colors: dir == .rightToLeft ? Array(ramp.reversed()) : ramp, startPoint: .leading, endPoint: .trailing)
                .environment(\.layoutDirection, .leftToRight).frame(width: width, height: 5).clipShape(Capsule())
            GudiText(S.appSpeedFast, 11).foregroundStyle(c.muted)
            if lift {
                Canvas { ctx, size in
                    var p = Path(); p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                    ctx.stroke(p, with: .color(Color(rgb: night ? DayPaint.liftNight : DayPaint.liftDay)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [1.5, 3.5]))
                }
                .frame(width: 22, height: 6).padding(.leading, 4)
                GudiText(S.appRidgeLegendLift, 11).foregroundStyle(c.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The chart (L07): ground faint, descents in the light, rides dotted, the altitude grid, long breaks as bands, the hours
/// under it and the top speed's bubble. Left to right in every language.
struct RidgeChart: View {
    let data: RidgeData
    let ramp: [UInt32]
    let breaks: [(t0: Int64, minutes: Int)]
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        let sm = data.day.summary
        let bubble: String? = sm.maxAt.map { S.appRidgeBubble(time: clock($0), kmh: DayRec.LiveNumbers.maxKmh(sm.maxKmh)) }
        Canvas { ctx, size in draw(ctx, size, c, sm, bubble) }
            .frame(maxWidth: .infinity).frame(height: 176)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore).accessibilityLabel(bubble ?? S.appRecRidgeA11y)
    }

    private func label(_ s: String, _ c: Color, bold: Bool = false) -> Text {
        Text(s).font(ski.type.text(11, bold ? .bold : .regular)).foregroundColor(c)
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ c: SkiColors, _ sm: DayRec.DayModel.Summary, _ bubble: String?) {
        let paint = data.paint, tr = paint.track, elev = data.elev
        guard tr.t.count >= 2, elev.count == tr.t.count else { return }
        let lo = elev.min() ?? 0, hi = elev.max() ?? 1
        let span = Float(max(paint.t1 - paint.t0, 1))
        let top: CGFloat = 34, bottom = size.height - 18
        func px(_ t: Int64) -> CGFloat { CGFloat(Float(t - paint.t0) / span) * size.width }
        func py(_ e: Float) -> CGFloat { bottom - CGFloat((e - lo) / max(hi - lo, 1)) * (bottom - top) }
        let night = c.dark

        // the altitude grid, its labels on a little page-coloured plate
        for g in TL.gridLines(lo: lo, hi: hi) {
            let y = py(Float(g))
            var p = Path(); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
            ctx.stroke(p, with: .color(c.rule), lineWidth: 1)
        }
        // the long breaks as bands with a bench and the minutes on top
        for b in breaks {
            let x0 = min(max(px(b.t0), 0), size.width), x1 = min(max(px(b.t0 + Int64(b.minutes) * 60_000), x0 + 2), size.width)
            ctx.fill(Path(CGRect(x: x0, y: 0, width: x1 - x0, height: bottom)), with: .color(Color(rgb: 0xF2C13D).opacity(0.18)))
            let t = ctx.resolve(label(S.appRecMinutes(min: String(b.minutes)), c.muted))
            let m = t.measure(in: CGSize(width: 300, height: 40))
            let cx = min(max((x0 + x1) / 2, m.width / 2), max(size.width - m.width / 2, m.width / 2))
            let bench = ctx.resolve(Image(systemName: "chair.lounge"))
            ctx.draw(bench, in: CGRect(x: cx - 7, y: 2, width: 14, height: 14))
            ctx.draw(t, at: CGPoint(x: cx - m.width / 2, y: 18), anchor: .topLeading)
        }
        var area = Path(); area.move(to: CGPoint(x: px(tr.t[0]), y: bottom))
        for i in tr.t.indices { area.addLine(to: CGPoint(x: px(tr.t[i]), y: py(elev[i]))) }
        area.addLine(to: CGPoint(x: px(tr.t[tr.t.count - 1]), y: bottom)); area.closeSubpath()
        ctx.fill(area, with: .color(Color(rgb: ramp[0]).opacity(0.30)))
        let caseC = night ? Color(rgb: DayPaint.caseNight) : Color.white
        let liftC = Color(rgb: night ? DayPaint.liftNight : DayPaint.liftDay).opacity(0.75)
        for i in 0..<(tr.t.count - 1) {
            var p = Path(); p.move(to: CGPoint(x: px(tr.t[i]), y: py(elev[i]))); p.addLine(to: CGPoint(x: px(tr.t[i + 1]), y: py(elev[i + 1])))
            if tr.down[i] {
                ctx.stroke(p, with: .color(caseC), style: StrokeStyle(lineWidth: 4.6, lineCap: .round))
                ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(tr.band[i], 0), ramp.count - 1)])), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            } else {
                ctx.stroke(p, with: .color(liftC), style: StrokeStyle(lineWidth: 1.2, dash: [1.5, 3.5]))
            }
        }
        // the grid's labels on a little page-coloured plate, over the data
        for g in TL.gridLines(lo: lo, hi: hi) {
            let y = py(Float(g))
            let t = ctx.resolve(label(String(g), c.muted))
            let m = t.measure(in: CGSize(width: 200, height: 40))
            ctx.fill(Path(CGRect(x: 0, y: y - m.height - 1, width: m.width + 6, height: m.height)), with: .color(c.snow.opacity(0.85)))
            ctx.draw(t, at: CGPoint(x: 3, y: y - m.height - 1), anchor: .topLeading)
        }
        // the hours (the resort's clock is a fixed UTC+4)
        let off: Int64 = 4 * 3_600_000, hour: Int64 = 3_600_000
        var h = ((paint.t0 + off) / hour + 1) * hour - off
        while h < paint.t1 {
            let x = px(h)
            var p = Path(); p.move(to: CGPoint(x: x, y: bottom)); p.addLine(to: CGPoint(x: x, y: bottom + 3))
            ctx.stroke(p, with: .color(c.rule), lineWidth: 1)
            let t = ctx.resolve(label(clock(h), c.muted)), m = t.measure(in: CGSize(width: 200, height: 40))
            ctx.draw(t, at: CGPoint(x: x - m.width / 2, y: bottom + 4), anchor: .topLeading)
            h += hour
        }
        // the top speed's bubble
        if let bubble, let mt = sm.maxAt {
            var k = tr.t.firstIndex { $0 >= mt } ?? (tr.t.count - 1)
            k = min(k, elev.count - 1)
            let p = CGPoint(x: px(mt), y: py(elev[k]))
            let t = ctx.resolve(label(bubble, .white, bold: true)), m = t.measure(in: CGSize(width: 400, height: 40))
            let w = m.width + 16, bh = m.height + 6
            let left = min(max(p.x - w / 2, 0), max(size.width - w, 0)), y = max(p.y - 10 - bh, 0)
            let dark = Color(rgb: 0x0E2233)
            var stem = Path(); stem.move(to: p); stem.addLine(to: CGPoint(x: p.x, y: y + bh))
            ctx.stroke(stem, with: .color(dark), lineWidth: 1.2)
            ctx.fill(Path(roundedRect: CGRect(x: left, y: y, width: w, height: bh), cornerRadius: bh / 2), with: .color(dark))
            ctx.draw(t, at: CGPoint(x: left + 8, y: y + 3), anchor: .topLeading)
            let dot = Path(ellipseIn: CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7))
            ctx.fill(dot, with: .color(.white)); ctx.stroke(dot, with: .color(Color(rgb: ramp[ramp.count - 1])), lineWidth: 1.6)
        }
    }
}

/// A stored day on the ridge page: loads the day's analysis and journal, then draws `DayRidgePage`. The day of the
/// example opens from the caches like any other.
struct DayRidgeLoader: View {
    let start: Int64
    var sample = false
    /// The folder it is in; nil: the days' own (or the example's).
    var folder: URL?
    var onShare: () -> Void = {}
    var qaScrollTo: Int?
    var onDelete: (() -> Void)?
    var onFilm: (() -> Void)?
    let onBack: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var data: RidgeData?
    @State private var failed = false

    var body: some View {
        Group {
            if let data {
                DayRidgePage(data: data, sample: sample, places: model.places?.places.map { (kind: $0.kind, name: $0.name, lat: $0.lat, lon: $0.lon) } ?? [],
                             runs: model.runs, onShare: onShare, qaScrollTo: qaScrollTo, onDelete: onDelete, onFilm: onFilm, onBack: onBack)
            } else {
                ZStack {
                    ski.colors.snow.ignoresSafeArea()
                    if failed { GudiText(S.appDayEmpty, 16).foregroundStyle(ski.colors.muted) } else { ProgressView(S.appDayLoading) }
                }
            }
        }
        .task {
            let dir = folder ?? (sample ? SampleDay.folder : DayRecorder.folder)
            let entry = sample ? SampleDay.entry() : (try? DayStore(dir: dir))?.days().first { $0.start == start }
            guard let entry, let r = await DayEngine.shared.final(entry, dir: dir) else { failed = true; return }
            let url = entry.url, terrain = model.terrainURL
            data = await Task.detached { RidgeData.make(journal: url, analysis: r, terrainURL: terrain) }.value
        }
    }
}
