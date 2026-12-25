import SwiftUI
import GudiData
import GudiDomain

/// Your records (P05, P06, boards RS1 to RS3): the top speed big on a window of the mountain with its descent and its point,
/// the number over the picture; under it four tiles, each with its own drawing (the longest descent, the biggest day, the
/// most descents, the steepest). A tap opens that day. Against yourself only, on the phone. Without records: four ghosts and
/// "record a ski day". Android's `RecordsScreen.kt`. Entry view for the shell: `RecordsLoader`.
struct RecordTileData: @unchecked Sendable {
    var win: WinData?
    var bars: [Float] = []
    var profile: [Float] = []
}

struct RecordsData: @unchecked Sendable {
    var rows: [Records.Row] = []
    var tiles: [String: RecordTileData] = [:]
    var mountain: PaintedMountain?

    /// One saved day for the records' matching: its analysis (numbers), its descents and its moments, from the phone only.
    static func saved(_ e: DayStore.Entry, _ r: DayRec.Analysis, dir: URL) -> Records.SavedDay {
        var stats: [String: Double] = [:]
        if let s = r.stats { stats = ["drop_m": s.dropM, "ski_dist_m": s.skiDistM, "descents": Double(s.descents)]; if let m = s.maxKmh { stats["max_kmh"] = m } }
        let descents = r.segments.filter { $0.type == "descent" }.map { s in
            Records.Descent(t0: s.t0, t1: s.t1, distM: s.distM ?? 0, runs: (s.legs ?? []).filter { $0.kind == "run" }.flatMap(\.runs), gap: s.gap == true)
        }
        var items: [Records.Item] = []
        if let d = try? Data(contentsOf: MomentsStore.momentsURL(dir, e.start)), let m = try? JSONDecoder().decode(DayRec.Moments.self, from: d) {
            items = m.items.map { it in
                var what: String?, ever = false, deg = 0, run: String?
                if case .str(let s)? = it.p["what"] { what = s }
                if case .bool(let b)? = it.p["ever"] { ever = b }
                if case .num(let n)? = it.p["deg"] { deg = Int(n) }
                if case .str(let s)? = it.p["run"] { run = s }
                return Records.Item(key: it.key, what: what, ever: ever, deg: deg, run: run)
            }
        }
        return Records.SavedDay(id: String(e.start), start: e.start, isDay: r.mode == "day", stats: stats,
                                maxAt: r.stats?.maxAt.map { (t: $0.t, lat: $0.lat, lon: $0.lon) }, descents: descents, items: items)
    }

    /// The rows, and for each the window, bars or profile its tile draws. The example day never counts.
    static func make(night: Bool, terrainURL: URL?, running: Int64? = nil) async -> RecordsData {
        let on = DaysByDate.on
        // the recordings' folder; the screenshots' own one when they ask for the list by date
        let dir = await DaysByDate.source()
        let entries = (try? DayStore(dir: dir))?.days() ?? []
        var days: [Records.SavedDay] = [], analyses: [String: (URL, DayRec.Analysis)] = [:], recs: [DaysByDate.Rec] = []
        for e in entries {
            guard let r = await DayEngine.shared.final(e, dir: dir) else { continue }
            days.append(saved(e, r, dir: dir)); analyses[String(e.start)] = (e.url, r)
            if on { recs.append(DaysByDate.light(e, r, running: e.start == running)) }
        }
        let best = MomentsStore.history(dir)?.best ?? [:]
        let rows = on ? Records.byDate(best: best, recs: recs, days: days) : Records.rows(best: best, days: days)
        let m = await PaintedMountain.load(night: night, terrainURL: terrainURL)
        let terrain = terrainURL.flatMap { try? Data(contentsOf: $0) }.flatMap { try? Terrain.parse($0) }
        var tiles: [String: RecordTileData] = [:]
        for r in rows {
            guard let day = r.day, let one = analyses[day.id] else { continue }
            // a date (D9): the lines and the descents of all its recordings
            let ofDate = r.date?.recs.compactMap { analyses[$0.id] } ?? []
            let parts = ofDate.isEmpty ? [one] : ofDate
            var lines: [DayPaint.Line] = []
            for (url, an) in parts { lines += await Task.detached { WinData.paint(journal: url, segments: an.segments) }.value.lines }
            // the lines the drawing is about: the descent of the record, or the whole day
            var about = lines
            if (r.what == "max_kmh" || r.what == "longest_m"), let t = r.atT,
               let hit = lines.first(where: { l in l.t.first.map { t >= $0 - 1000 } == true && l.t.last.map { t <= $0 + 1000 } == true }) { about = [hit] }
            var tile = RecordTileData()
            if let m {
                var pin: (x: Float, y: Float)?
                if let a = r.at { pin = (Float(Geo.x(a.lon)), Float(Geo.y(a.lat))) }
                tile.win = WinData.make(m, day: DayPaint.Day(lines: about, lifts: []), pin: pin)
            }
            if r.what == "descents" { tile.bars = MyDaysRules.descentBars(parts.flatMap { $0.1.segments }.filter { $0.type == "descent" }.map { $0.dropM ?? 0 }) }
            // one recording's ground, the biggest of the date: two are never drawn as one line
            if r.what == "drop_m", let terrain, let big = parts.max(by: { ($0.1.stats?.dropM ?? 0) < ($1.1.stats?.dropM ?? 0) }),
               let j = (try? Data(contentsOf: big.0)).flatMap(DayJournal.read) {
                let pts = j.points, step = max(pts.count / 64, 1)
                tile.profile = (0..<min(64, pts.count / step)).map { i in
                    let p = pts[i * step]; return Float(terrain.elev(Geo.x(p.lon), Geo.y(p.lat)))
                }
            }
            tiles[r.what] = tile
        }
        return RecordsData(rows: rows, tiles: tiles, mountain: m)
    }
}

struct RecordsPage: View {
    let data: RecordsData
    var loading = false
    let onOpenDay: (String) -> Void
    let onRecord: () -> Void
    let onBack: () -> Void
    @Environment(\.ski) private var ski
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dts

    private func shown(_ key: String) -> String {
        "\u{2066}" + (model.runs?.pistes.first { $0.key == key }.map(runName(_:)) ?? key) + "\u{2069}"
    }

    private func dateOf(_ r: Records.Row) -> String? {
        guard let d = r.day else { return nil }
        let f = DateFormatter(); f.timeZone = tbilisi; f.locale = Locale(identifier: Strings.shared.lang.rawValue)
        var cal = Calendar(identifier: .gregorian); cal.timeZone = tbilisi
        let same = cal.component(.year, from: Date(timeIntervalSince1970: Double(d.start) / 1000)) == cal.component(.year, from: Date())
        f.setLocalizedDateFormatFromTemplate(same ? "d MMM" : "d MMM yyyy")
        return f.string(from: Date(timeIntervalSince1970: Double(d.start) / 1000))
    }

    private var top: Records.Row? { data.rows.first { $0.what == "max_kmh" } }
    private var empty: Bool { !loading && data.rows.allSatisfy { $0.value == nil } }

    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                headline.padding(.top, 10)
                if !loading {
                    if empty {
                        GudiText(S.appRecordsEmptyTitle, 21, 700).foregroundStyle(c.ink).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).padding(.top, 22)
                        GudiText(S.appRecordsEmptyText, 14.5).foregroundStyle(c.muted).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    }
                    let order = ["longest_m", "drop_m", "descents", "steep_deg"]
                    let tile = { (what: String) -> RecordTile in
                        let r = data.rows.first { $0.what == what } ?? Records.Row(what: what)
                        return RecordTile(r: r, t: data.tiles[what], mountain: data.mountain, ghost: empty || r.value == nil,
                                          runName: shown, date: dateOf(r)) {
                            guard let d = r.day else { return }
                            Fx.shared.tick(0.3)
                            if let c = r.date { DaysByDate.open(c) { onOpenDay($0.id) } } else { onOpenDay(d.id) }
                        }
                    }
                    // large text: one tile per row, so a name and its unit are never cut
                    VStack(spacing: 10) {
                        if dts.isAccessibilitySize {
                            ForEach(order, id: \.self) { tile($0) }
                        } else {
                            ForEach(0..<2, id: \.self) { i in
                                HStack(alignment: .top, spacing: 10) {
                                    ForEach(order[(i * 2)..<(i * 2 + 2)], id: \.self) { tile($0) }
                                }
                            }
                        }
                    }
                    .padding(.top, 14)
                    Spacer().frame(height: 20)
                    if empty {
                        GudiText(S.appRecordsSampleNote, 13.5).foregroundStyle(c.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                        Button(action: onRecord) {
                            GudiText(S.appMdRecord, 16, 700).foregroundStyle(Color(rgb: 0xFFFFFF)).frame(maxWidth: .infinity, minHeight: 52)
                                .background(c.accent, in: Capsule())
                        }
                        .buttonStyle(.plain).padding(.top, 12)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.fill").font(.system(size: 12)).foregroundStyle(c.muted).accessibilityHidden(true)
                            GudiText(S.appMdPrivate, 12.5).foregroundStyle(c.muted)
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24).frame(maxWidth: 560, alignment: .leading)
        }
        .frame(maxWidth: .infinity).background(c.snow)
        .dayBar(title: S.appDayRecords)
    }

    /// The headline: the top speed on a window of the mountain, the number over the picture (RS1).
    private var headline: some View {
        let c = ski.colors
        let row = top
        let value = row?.value
        let said: String = {
            guard let v = value else { return S.appRecordsEmptyTitle }
            return [S.appMdRtSpeed, String(format: "%.1f", v) + " " + S.appMdUnitKmh, row?.runs.first.map(shown), row.flatMap(dateOf), S.appRunEstimate,
                    row?.fresh == true ? S.appRecordsNew : nil].compactMap { $0 }.joined(separator: ", ")
        }()
        return Button { if let d = row?.day { Fx.shared.tick(0.3); onOpenDay(d.id) } } label: {
            MountainWindow(mountain: data.mountain, win: empty ? nil : data.tiles["max_kmh"]?.win, night: c.dark, line: 3.6) { p, _ in
                if let v = value, !empty { FlewPin(label: S.appFilmTopSpeed(kmh: DayRec.LiveNumbers.maxKmh(v))).position(x: p.x, y: p.y - 16) }
            }
            .frame(maxWidth: .infinity).frame(height: dts.isAccessibilitySize ? 380 : 260)
            .overlay(alignment: .bottomLeading) {
                if let v = value, !empty {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                            GudiNumber(String(format: "%.1f", v), 52).foregroundStyle(.white)
                            GudiText(S.appMdUnitKmh, 14).foregroundStyle(.white.opacity(0.9))
                            if row?.fresh == true { NewTag() }
                        }
                        GudiText([row?.runs.first.map(shown), row.flatMap(dateOf), S.appRunEstimate].compactMap { $0 }.joined(separator: " \u{00B7} "), 13)
                            .foregroundStyle(.white.opacity(0.9)).lineLimit(2)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.clear, Color(rgb: 0x080E1C).opacity(0.8)], startPoint: .top, endPoint: .bottom))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).opacity(empty ? 0.55 : 1)
        }
        .buttonStyle(.plain).disabled(row?.day == nil)
        .accessibilityElement(children: .ignore).accessibilityLabel(said)
        .accessibilityAddTraits(row?.day != nil ? .isButton : [])
    }
}

/// "New" on a record set on the last recorded day.
struct NewTag: View {
    @Environment(\.ski) private var ski
    var body: some View {
        GudiText(S.appRecordsNew, 10.5, 700).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 2)
            .background(ski.colors.accent, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// "Here you flew" (board L06): the pin on the snow and, above it, its label on a navy pill.
struct FlewPin: View {
    let label: String
    var body: some View {
        VStack(spacing: 0) {
            GudiText(label, 12, 700).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color(rgb: 0x0E2233), in: Capsule())
            Rectangle().fill(Color(rgb: 0x0E2233)).frame(width: 1.5, height: 8)
            Circle().fill(.white).frame(width: 11, height: 11).overlay(Circle().stroke(Color(rgb: 0xE0246E), lineWidth: 2.2))
        }
        .fixedSize()
    }
}

/// One record tile (RS1): its name, the number, what it says about, and its own drawing; a tap opens the day.
private struct RecordTile: View {
    let r: Records.Row
    let t: RecordTileData?
    let mountain: PaintedMountain?
    let ghost: Bool
    let runName: (String) -> String
    let date: String?
    let onTap: () -> Void
    @Environment(\.ski) private var ski

    private var title: String {
        switch r.what { case "longest_m": S.appMdRtLongest; case "drop_m": S.appMdRtBigday; case "descents": S.appMdRtMost; default: S.appMdSteepest }
    }
    private var symbol: String {
        switch r.what { case "longest_m": "ruler"; case "drop_m": "arrow.down.right"; case "descents": "mountain.2"; default: "triangle" }
    }
    private var value: Double? { ghost ? nil : r.value }
    private var number: (String, String) {
        guard let v = value else { return ("\u{2014}", "") }
        switch r.what {
        case "longest_m": return (String(format: "%.1f", v / 1000), S.appRunKm)
        case "drop_m": return (DayRec.LiveNumbers.metres(v), S.appRecMDown)
        case "steep_deg": return ("\(Int(v))\u{00B0}", "")
        default: return (String(Int(v)), "")
        }
    }
    private var detail: String? {
        guard value != nil else { return nil }
        switch r.what {
        case "longest_m":
            if r.runs.count >= 2 { return S.appRecordsFromTo(from: runName(r.runs[0]), to: runName(r.runs[r.runs.count - 1])) }
            if r.runs.count == 1 { return runName(r.runs[0]) }
            return date
        case "steep_deg": return r.runs.first.map(runName) ?? S.appMdSteepSeg
        case "drop_m": return [S.appMdRdDrop, date].compactMap { $0 }.joined(separator: " \u{00B7} ")
        case "descents": return [S.appMdRdOneday, date].compactMap { $0 }.joined(separator: " \u{00B7} ")
        default: return date
        }
    }

    var body: some View {
        let c = ski.colors
        let (num, unit) = number
        let isNew = r.fresh && value != nil
        let said = [title, (num + " " + unit).trimmingCharacters(in: .whitespaces), detail, isNew ? S.appRecordsNew : nil].compactMap { $0 }.joined(separator: ", ")
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(c.muted).accessibilityHidden(true)
                    GudiText(title, 13, 500).foregroundStyle(c.muted).lineLimit(1)
                    if isNew { NewTag() }
                }
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    GudiNumber(num, 30).foregroundStyle(c.ink)
                    if !unit.isEmpty { GudiText(unit, 11.5).foregroundStyle(c.muted).lineLimit(1) }
                }
                drawing.frame(maxWidth: .infinity).frame(height: 72).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                if let d = detail { GudiText(d, 12).foregroundStyle(c.muted).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(c.paper.opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(c.rule, lineWidth: 1))
            .opacity(ghost ? 0.5 : 1)
        }
        .buttonStyle(.plain).disabled(value == nil)
        .accessibilityElement(children: .ignore).accessibilityLabel(said).accessibilityAddTraits(value != nil ? .isButton : [])
    }

    private var plate: Color { ski.colors.dark ? Color(rgb: 0x0E1A2C) : Color(rgb: 0xE4EAF1) }

    @ViewBuilder private var drawing: some View {
        let c = ski.colors
        if value == nil {
            Rectangle().fill(c.rule.opacity(0.5))
        } else if r.what == "longest_m" {
            MountainWindow(mountain: mountain, win: t?.win, night: c.dark, line: 2.6)
        } else if r.what == "drop_m" {
            Canvas { ctx, size in
                let p = t?.profile ?? []
                guard p.count >= 2 else { return }
                let lo = p.min() ?? 0, hi = max(p.max() ?? 1, lo + 1)
                func pt(_ i: Int) -> CGPoint {
                    CGPoint(x: CGFloat(i) / CGFloat(p.count - 1) * size.width, y: size.height - 6 - CGFloat((p[i] - lo) / (hi - lo)) * (size.height - 14))
                }
                var area = Path(); area.move(to: CGPoint(x: 0, y: size.height))
                for i in p.indices { area.addLine(to: pt(i)) }
                area.addLine(to: CGPoint(x: size.width, y: size.height)); area.closeSubpath()
                ctx.fill(area, with: .color(c.accent.opacity(0.35)))
                var line = Path(); line.move(to: pt(0))
                for i in 1..<p.count { line.addLine(to: pt(i)) }
                ctx.stroke(line, with: .color(c.accent), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
            .background(plate).environment(\.layoutDirection, .leftToRight)
        } else if r.what == "descents" {
            Canvas { ctx, size in
                let b = t?.bars ?? []
                guard !b.isEmpty else { return }
                let gap: CGFloat = 2, w = max((size.width - gap * CGFloat(b.count + 1)) / CGFloat(b.count), 1)
                for i in b.indices {
                    let h = CGFloat(b[i]) * (size.height - 12)
                    ctx.fill(Path(CGRect(x: gap + CGFloat(i) * (w + gap), y: size.height - 6 - h, width: w, height: h)), with: .color(c.accent))
                }
            }
            .background(plate).environment(\.layoutDirection, .leftToRight)
        } else {
            Canvas { ctx, size in
                let w = MyDaysRules.wedge(deg: r.value ?? 0)
                let base = size.width * 0.5, rise = min(base * CGFloat(w[1]), size.height - 12)
                let x0 = (size.width - base) / 2, y0 = size.height - 6
                var p = Path(); p.move(to: CGPoint(x: x0, y: y0)); p.addLine(to: CGPoint(x: x0 + base, y: y0)); p.addLine(to: CGPoint(x: x0, y: y0 - rise)); p.closeSubpath()
                ctx.fill(p, with: .color(c.accent.opacity(0.3)))
                ctx.stroke(p, with: .color(c.accent), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            .background(plate).environment(\.layoutDirection, .leftToRight)
        }
    }
}

/// The records page of the days on the phone: loads the rows and the drawings, then draws `RecordsPage`.
struct RecordsLoader: View {
    let onOpenDay: (String) -> Void
    let onRecord: () -> Void
    let onBack: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var data: RecordsData?

    var body: some View {
        RecordsPage(data: data ?? RecordsData(), loading: data == nil, onOpenDay: onOpenDay, onRecord: onRecord, onBack: onBack)
            .task(id: ski.colors.dark) { data = await RecordsData.make(night: ski.colors.dark, terrainURL: model.terrainURL, running: DaysByDate.running(model)) }
    }
}
