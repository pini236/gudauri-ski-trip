import SwiftUI
import GudiData
import GudiDomain

/// What the mountain shows for the shelf's chip and middle card: the shelf reports it, the stage paints it.
struct ShelfMode: Equatable {
    let sort: ShelfSort
    let lit: Set<String>
    let lifts: Set<String>
    let lens: LensKind?
    let ranks: [String]
}

/// K07, the shelf v2 (design/handoff/2026-11-27-redesign-shelf-layers): the strip panel, six chips and the cards in one
/// row, the middle one lit on the mountain. Android's `LiveShelf.kt`, with the rules from `GudiDomain/Shelf`.
/// Entry view for the shell owner (named in the I4 report).
struct RunShelfView: View {
    let data: RunsData
    var sunShares: [String: Double]? = nil
    var runOpen: ((String) -> Bool?)? = nil
    var snowCm: ((String) -> Double?)? = nil
    var last: String? = nil
    var hereRun: String? = nil
    var hereLift: String? = nil
    var openHint: String = ""
    var onCenter: (ShelfRun) -> Void = { _ in }
    var onPick: (String) -> Void = { _ in }
    var onClose: () -> Void = {}
    var onMode: (ShelfMode) -> Void = { _ in }
    /// A-121: the opening flight's clock in ms (`ShellFlight.ms`); nil keeps the plain fade-in.
    var flightMs: Double? = nil
    /// New this season (WN3 to WN7): the list and the lens the shelf shows (nil: the ordinary sorts). The lens chips lead the chips
    /// until the season start (`WnRules.newFirst`); a WN card's middle and pick go to `onWnCenter` and `onWnPick` (item ids).
    var wn: WhatsNew.Data? = nil
    var wnLens: WnLens? = nil
    var onWnLens: (WnLens?) -> Void = { _ in }
    var onWnCenter: (String) -> Void = { _ in }
    var onWnPick: (String) -> Void = { _ in }
    /// Round 5: the tour of the "new" lens (its clock and stop), play or pause or replay, and the Kobi side (the head's quiet chip).
    var tour: WnTourState? = nil
    var onTourPlay: () -> Void = {}
    var onTourPause: () -> Void = {}
    var kobiSide = false

    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var stripScale: CGFloat = 1
    @State private var chosen = ShelfSort.initial(UserDefaults.standard.string(forKey: "shelf_sort"))
    @State private var midKey: String?
    @State private var keep: String?
    @State private var notice: String?
    @State private var appeared = false
    @State private var wnMid: String?

    private var snowAny: Bool {
        guard let f = snowCm else { return false }
        return ShelfAnswers.anySnow(data.shelfRuns) { f($0.key) }
    }
    /// The sun down: "in the sun now" is off; no lift report: "open" is off; both fall back to by difficulty.
    private var sort: ShelfSort {
        if chosen == .sun && sunShares == nil { return .easy }
        if chosen == .open && runOpen == nil { return .easy }
        return chosen
    }
    private var groups: [ShelfGroup] {
        let sun: ((String) -> Float)? = sunShares.map { m in { (k: String) -> Float in Float(m[k] ?? 0) } }
        let snow: ((String) -> Double)? = snowAny ? { (k: String) -> Double in snowCm?(k) ?? 0 } : nil
        let open: ((String) -> Bool?)? = runOpen
        return Shelf.groups(sort, runs: data.shelfRuns, bottom: { data.bottoms[$0] }, sunShare: sun, runOpen: open, snowCm: snow)
    }
    private var flat: [ShelfFlat] { Shelf.flat(groups) }
    private var midIndex: Int { flat.firstIndex { $0.key == midKey } ?? 0 }

    var body: some View {
        let flat = self.flat
        let mid = min(midIndex, max(flat.count - 1, 0))
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let wn, let lens = wnLens {
                let keys = wnKeys(wn, lens)
                if lens == .new, let tour { WnTourHead(d: wn, tour: tour, kobiSide: kobiSide || tour.kobi, onPlay: onTourPlay, onPause: onTourPause) }
                else { wnStrip(wn, lens, keys: keys) }
                // round 5: the chip row is hidden while the tour plays (the mountain gains 56) and comes back on pause
                if !(lens == .new && tour?.playing == true) {
                    Spacer().frame(height: 8)
                    chips
                }
                Spacer().frame(height: 10)
                wnCards(wn, keys: keys)
            } else {
                strip(flat: flat, mid: mid)
                Spacer().frame(height: 8)
                chips
                Spacer().frame(height: 10)
                cards(flat: flat)
                sourceLine
            }
        }
        .padding(.bottom, 22)
        .opacity(flightMs != nil || appeared ? 1 : 0)
        .offset(y: flightMs != nil || appeared || reduceMotion ? 0 : 24)
        .onAppear {
            if midKey == nil { midKey = flat.indices.contains(Shelf.start(flat, last: last, hereRun: hereRun, hereLift: hereLift)) ? flat[Shelf.start(flat, last: last, hereRun: hereRun, hereLift: hereLift)].key : nil }
            if flightMs == nil { withAnimation(.easeOut(duration: reduceMotion ? 0.15 : 0.45)) { appeared = true } }
            report(flat: flat, mid: mid)
        }
        .onChange(of: midKey) { _, k in
            guard let k else { return }
            keep = k
            if let r = data.byKey[k] { onCenter(r) }
            Fx.shared.tick(0.2)
            report(flat: self.flat, mid: self.midIndex)
        }
        .onChange(of: sort) { _, _ in
            // a new order keeps the middle card the same run (section 2)
            let f = self.flat
            if let k = keep { withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.4)) { midKey = f.indices.contains(Shelf.keep(f, key: k)) ? f[Shelf.keep(f, key: k)].key : f.first?.key } }
            report(flat: f, mid: self.midIndex)
        }
        .task(id: notice) {
            guard notice != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            notice = nil
        }
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 40 && abs(v.translation.width) < 60 { onClose() } })
        .accessibilityElement(children: .contain)
    }

    private func report(flat: [ShelfFlat], mid: Int) {
        let group = flat.indices.contains(mid) ? flat[mid].group : nil
        let lens: LensKind? = sort == .snow ? (snowAny ? .snow : nil) : sort.lens
        onMode(ShelfMode(sort: sort, lit: Shelf.lit(sort, group: group, flat: flat),
                         lifts: Set([group?.lift].compactMap { $0 }), lens: lens, ranks: Shelf.ranks(sort, flat: flat)))
    }

    // MARK: strip panel

    private func groupTitle(_ gp: ShelfGroup?) -> String? {
        guard let gp else { return nil }
        let n = gp.keys.count
        if let l = gp.lift { return S.appShelfGroupLift(count: n, lift: l) }
        if let c = gp.color { return S.appShelfGroupColor(count: n, color: colourName(c)) }
        if gp.sun == true { return S.appShelfGroupSun(n: String(n)) }
        if gp.sun == false { return S.appShelfGroupShade(n: String(n)) }
        if gp.open == true { return S.statusLiftOpen + " · " + String(n) }
        if gp.open == false { return S.appLensClosedLeg + " · " + String(n) }
        if sort == .long || sort == .snow { return nil }
        return S.appShelfGroupRest(count: n)
    }
    private func colourName(_ c: String) -> String {
        switch c { case "green": return S.appShelfColorsGreen; case "blue": return S.appShelfColorsBlue; case "red": return S.appShelfColorsRed; default: return S.appShelfColorsBlack }
    }
    private func sortLabel(_ s: ShelfSort) -> String {
        switch s {
        case .lift: return S.appShelfByLift; case .easy: return S.appShelfByDiff; case .long: return S.appShelfLongest
        case .sun: return S.appShelfSun; case .open: return S.appShelfOpen; case .snow: return S.appShelfSnowChip
        }
    }

    private func strip(flat: [ShelfFlat], mid: Int) -> some View {
        let gp = flat.indices.contains(mid) ? flat[mid].group : nil
        let noSnow = sort == .snow && !snowAny
        let head = notice ?? (noSnow ? S.appShelfSnowNone : (Shelf.groupTitleLeads(gp) ? (groupTitle(gp) ?? sortLabel(sort)) : sortLabel(sort) + (groupTitle(gp).map { " · " + $0 } ?? "")))
        let pos = flat.isEmpty ? "" : S.appShelfPos(i: String(mid + 1), n: String(flat.count))
        let specs = ShelfAnswers.ticks(sort, flat: flat, by: data.byKey,
                                       sunShare: { k in sunShares.map { Float($0[k] ?? 0) } },
                                       open: { runOpen?($0) }, snowCm: { snowCm?($0) })
        let name = flat.indices.contains(mid) ? (data.byKey[flat[mid].key]?.title ?? "") : ""
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                GudiText(head, 16.5, 700).foregroundStyle(Color.white).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                    .animation(.easeInOut(duration: 0.15), value: head)
                GudiText(pos, 13.5, 500).foregroundStyle(Enamel.sub).lineLimit(1)
            }
            RunStrip(specs: specs, selected: mid, rtl: dir == .rightToLeft, colour: { data.byKey[$0].map { runPlate($0.color) } ?? .gray },
                     a11y: S.appShelfTickA11y(run: name, i: String(mid + 1), n: String(flat.count))) { i in
                guard i != mid, flat.indices.contains(i) else { return }
                Fx.shared.tick(0.2)
                withAnimation(.easeOut(duration: 0.2)) { midKey = flat[i].key }
            }
        }
        // the first row, the ticks and their panel come in together under the travelling surface, never an empty box
        .flightRise(flightMs, delay: 120, dur: 240, reduce: reduceMotion)
        .padding(.init(top: 10, leading: 14, bottom: 11, trailing: 14))
        .background {
            Color.clear.enamel(radius: 12)
                .flightRise(flightMs, delay: 120, dur: 240, reduce: reduceMotion)
        }
        .background(GeometryReader { geo in Color.clear.preference(key: FlightPanelKey.self, value: geo.frame(in: .global)) })
        .padding(.horizontal, 12)
    }

    // MARK: chips

    /// One WN lens chip (new, night or snow), lit when that lens shows.
    @ViewBuilder private func wnChip(_ l: WnLens) -> some View {
        if wn != nil {
            WnShelfChip(text: l == .new ? S.appWnTitle : l == .night ? S.appWnNight : S.appWnSnow, on: wnLens == l, star: l == .new) {
                Fx.shared.tick(0.3)
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { onWnLens(l) }
            }.id("wn:" + l.rawValue)
        }
    }
    private var wnFirst: Bool { WnRules.newFirst(Self.isoToday()) }
    static func isoToday() -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone(identifier: "Asia/Tbilisi")
        return f.string(from: Date())
    }

    private var chips: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    // I-W7 (Pini 15.12, Android's order, LiveShelf.kt): only "new this season" leads, while `newFirst`; night and
                    // snowmaking come after the sorts; "new" goes last once the season start is over
                    if wnFirst { wnChip(.new) }
                    ForEach(ShelfSort.chips, id: \.self) { s in
                        let enabled: Bool = s == .sun ? sunShares != nil : (s == .open ? runOpen != nil : true)
                        ShelfChip(text: sortLabel(s), on: wnLens == nil && sort == s, enabled: enabled, a11y: S.appShelfSortA11y(sort: sortLabel(s))) {
                            if s == .sun && sunShares == nil { notice = S.appLensNoSun; return }
                            if s == .open && runOpen == nil { notice = openHint; return }
                            Fx.shared.tick(0.3)
                            if wnLens != nil { onWnLens(nil) }
                            // I-8: the cards and ticks glide to their new places (Android animates the re-arrangement)
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.4)) { chosen = s }
                            UserDefaults.standard.set(s.rawValue, forKey: "shelf_sort")
                        }.id(s)
                    }
                    wnChip(.night); wnChip(.snow)
                    if !wnFirst { wnChip(.new) }
                }
                .padding(.horizontal, 12)
                #if DEBUG
                .onAppear { if wn != nil { print("SHELF-CHIPS " + ((wnFirst ? ["new"] : []) + ShelfSort.chips.map(\.rawValue) + ["night", "snow"] + (wnFirst ? [] : ["new"])).joined(separator: " ")) } }
                #endif
            }
            .flightRise(flightMs, delay: 140, dur: 330, dist: 14, reduce: reduceMotion)
            .onChange(of: sort) { _, s in withAnimation { proxy.scrollTo(s, anchor: .center) } }
            // a saved choice opens with its chip whole in view (Android's ChipScroll.target), once the row has its size
            .task { try? await Task.sleep(for: .milliseconds(60)); proxy.scrollTo(sort, anchor: .center) }
        }
    }

    // MARK: new this season (WN3 to WN7)

    private func wnKeys(_ d: WhatsNew.Data, _ lens: WnLens) -> [String] {
        WnRules.lensKeys(d, lens, pistes: Set(data.byKey.keys)).filter {
            $0 == WnTour.coverKey || (WnRules.isWn($0) ? d.item(WnRules.itemId($0)) != nil : data.byKey[$0] != nil)
        }
    }

    /// The panel's head for a WN lens: the lens title and its count (only MTA-announced items count, WN00).
    private func wnStrip(_ d: WhatsNew.Data, _ lens: WnLens, keys: [String]) -> some View {
        let head: String = {
            switch lens {
            case .new: return S.appWnTitle
            case .night: return S.appWnNight
            case .snow: return S.appWnSnow
            }
        }()
        let mid = keys.firstIndex(of: wnMid ?? "") ?? 0
        return HStack(alignment: .center, spacing: 8) {
            if lens == .new { EnamelPin(.new, 24, shadow: false) }
            GudiText(head, 16.5, 700).foregroundStyle(Color.white).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
            GudiText(keys.isEmpty ? "" : S.appShelfPos(i: String(mid + 1), n: String(keys.count)), 13.5, 500).foregroundStyle(Enamel.sub).lineLimit(1)
        }
        .padding(.init(top: 10, leading: 14, bottom: 11, trailing: 14))
        .enamel(radius: 12)
        .padding(.horizontal, 12)
        .accessibilityElement(children: .combine)
    }

    private func wnCards(_ d: WhatsNew.Data, keys: [String]) -> some View {
        let w = UIScreen.main.bounds.width
        let side = max((w - 232) / 2, 12)
        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 19) {
                ForEach(Array(keys.enumerated()), id: \.element) { i, k in
                    let isMid = k == (wnMid ?? keys.first)
                    Group {
                        if k == WnTour.coverKey {
                            // the cover (and the end): a tap plays, or replays from stop 1
                            WnShelfCard(d: d, item: nil, tour: tour) {
                                if isMid { Fx.shared.tick(0.5); onTourPlay() } else { withAnimation(.easeOut(duration: 0.25)) { wnMid = k } }
                            }
                        } else if WnRules.isWn(k), let item = d.item(WnRules.itemId(k)) {
                            WnShelfCard(d: d, item: item, tour: tour) {
                                if isMid { Fx.shared.tick(0.5); if item.kind == .run || item.kind == .lift { onWnPick(item.id) } }
                                else { withAnimation(.easeOut(duration: 0.25)) { wnMid = k } }
                            }
                        } else if let r = data.byKey[k] {
                            ShelfCard(data: data, r: r, closed: runOpen?(k) == false, sort: sort,
                                      ans: ShelfAnswers.answer(sort, r, rank: i + 1, n: keys.count, sunShare: nil, open: runOpen?(k), snowCm: snowCm?(k))) {
                                if isMid { Fx.shared.tick(0.5); onPick(k) } else { withAnimation(.easeOut(duration: 0.25)) { wnMid = k } }
                            }
                        }
                    }
                    .opacity(isMid ? 1 : 0.72)
                    .id(k)
                }
            }
            .scrollTargetLayout()
        }
        .frame(height: 28 + 172 * min(stripScale, 1.9))
        .contentMargins(.horizontal, side, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $wnMid, anchor: .center)
        // 12a (Pini 14.12: the tour must always start on the cover, never on the second card): the "new" lens opens on its first
        // card every time, whatever card was in the middle when the shelf last closed
        .onAppear {
            if wnLens == .new || wnMid == nil || !keys.contains(wnMid!) { wnMid = keys.first }
            #if DEBUG
            if wnLens == .new { print("WN-TOUR shelf opens on \(wnMid ?? "none") (first \(keys.first ?? "none"))") }
            #endif
        }
        .onChange(of: wnLens) { _, _ in wnMid = keys.first }
        // the tour moves the shelf: its stop's card comes to the middle with the shelf's own scroll (0.45 s)
        .onChange(of: tour?.key) { _, k in
            guard let k, wnLens == .new, keys.contains(k), wnMid != k else { return }
            // the cards the scroll passes on its way are not a hand swipe
            tour?.scrolling = Date().addingTimeInterval(0.7)
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) { wnMid = k }
        }
        .onChange(of: wnMid) { _, k in
            guard let k else { return }
            Fx.shared.tick(0.2)
            if k == WnTour.coverKey || WnRules.isWn(k) { onWnCenter(WnRules.itemId(k)) } else if let r = data.byKey[k] { onCenter(r) }
        }
    }

    // MARK: cards

    private func cards(flat: [ShelfFlat]) -> some View {
        let w = UIScreen.main.bounds.width
        let side = max((w - 232) / 2, 12)
        let rank = Dictionary(uniqueKeysWithValues: flat.enumerated().map { ($1.key, $0 + 1) })
        let mi = midIndex
        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 19) {
                ForEach(flat, id: \.key) { f in
                    if let r = data.byKey[f.key] {
                        let ans = ShelfAnswers.answer(sort, r, rank: rank[f.key] ?? 1, n: flat.count,
                                                      sunShare: sunShares.map { Float($0[f.key] ?? 0) }, open: runOpen?(f.key), snowCm: snowCm?(f.key))
                        let isMid = f.key == midKey
                        ShelfCard(data: data, r: r, closed: runOpen?(f.key) == false, sort: sort, ans: ans) {
                            if isMid { Fx.shared.tick(0.5); onPick(f.key) }
                            else { withAnimation(.easeOut(duration: 0.25)) { midKey = f.key } }
                        }
                        .opacity(isMid ? 1 : 0.72)
                        // cards rise 46 and fade in, the middle one first, 45 ms apart (Android `LiveShelf`)
                        .flightRise(flightMs, delay: 160 + 45 * Double(min(abs((rank[f.key] ?? 1) - 1 - mi), 3)), dur: 390, dist: 46, reduce: reduceMotion)
                        .id(f.key)
                    }
                }
            }
            .scrollTargetLayout()
        }
        .frame(height: 28 + 172 * min(stripScale, 1.9))
        .contentMargins(.horizontal, side, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $midKey, anchor: .center)
    }

    @ViewBuilder private var sourceLine: some View {
        let t: String? = sort == .sun ? S.appLensSunNote : (sort == .snow && snowAny ? S.appLensSnowNote + " Open-Meteo" : nil)
        if let t {
            GudiText(t, 11.5, 400).foregroundStyle(g.ink2).shadow(color: g.halo, radius: 4)
                .padding(.init(top: 8, leading: 16, bottom: 0, trailing: 16)).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: pieces

/// A chip: 40 high (44 to touch), an enamel piece on the mountain; chosen it is petrol with a wire.
struct ShelfChip: View {
    let text: String
    let on: Bool
    var enabled = true
    var a11y: String? = nil
    let action: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        Button(action: action) {
            GudiText(text, 15, 600).foregroundStyle(on ? Color.white : g.ink).lineLimit(1)
                .padding(.horizontal, 14).frame(minHeight: 40)
                .enamelChip(on)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .opacity(enabled ? 1 : 0.55)
        .accessibilityLabel(a11y ?? text)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The strip: one tick per run, its height and tone from the rules, the middle one full, a touch or drag picks one.
struct RunStrip: View {
    let specs: [TickSpec]
    let selected: Int
    let rtl: Bool
    let colour: (String) -> Color
    let a11y: String
    let onPick: (Int) -> Void
    private let g = GudiColors.chrome

    private func tone(_ t: Tone, _ key: String) -> Color {
        switch t {
        case .run: return colour(key)
        case .sun: return Enamel.saffron
        case .shade: return g.ink2.opacity(0.45)
        case .open: return g.good
        case .closed: return g.red
        case .unknown: return g.line
        case .snowHi: return Color.white
        case .snowLo: return Color.white.opacity(0.5)
        case .none: return g.line
        }
    }

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(specs.enumerated()), id: \.element.key) { i, t in
                    RoundedRectangle(cornerRadius: 3, style: .continuous).fill(tone(t.tone, t.key))
                        .overlay(RoundedRectangle(cornerRadius: 3, style: .continuous).strokeBorder(Color.white.opacity(i == selected ? 1 : 0.45), lineWidth: i == selected ? 2 : 1))
                        .frame(height: CGFloat(t.h) + (i == selected ? 4 : 0))
                        .padding(.leading, t.groupStart ? 5 : 0)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: specs.map(\.key))
            .frame(width: geo.size.width, height: 34, alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                onPick(Shelf.tickAt(x: Float(v.location.x), width: Float(geo.size.width), n: specs.count, rtl: rtl))
            })
        }
        .frame(height: 34)
        .accessibilityElement()
        .accessibilityLabel(a11y)
        .accessibilityAdjustableAction { d in
            switch d {
            case .increment: onPick(min(selected + 1, specs.count - 1))
            case .decrement: onPick(max(selected - 1, 0))
            @unknown default: break
            }
        }
    }
}

/// One card, a ski pin of the run: its colour as enamel with a white wire, the run's own line in white, the number of the map on a white
/// tile, the name at the bottom, and the chip's answer as the big number with its unit and what it means.
struct ShelfCard: View {
    let data: RunsData
    let r: ShelfRun
    let closed: Bool
    let sort: ShelfSort
    let ans: ShelfAnswer
    let action: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var unit: String {
        switch ans.unit {
        case .min: return S.appShelfUnitMin; case .deg: return ""; case .km: return S.appShelfKmCap; case .m: return S.appShelfMCap
        case .pct: return ""; case .cm: return S.appShelfUnitCm; default: return ""
        }
    }
    private var big: String {
        switch ans.unit { case .wordOpen: return S.appShelfWordOpen; case .wordClosed: return S.appShelfWordClosed
        case .deg: return "\u{2066}\(ans.num)°\u{2069}"; case .pct: return "\u{2066}\(ans.num)%\u{2069}"; default: return ans.num }
    }
    private var caption: String {
        switch ans.cap {
        case .back: return S.appShelfCapBack(lift: ans.a); case .steep: return S.appShelfCapSteep
        case .rank: return S.appShelfCapRank(i: ans.a, n: ans.b); case .sun: return S.appShelfCapSun
        case .open: return S.appShelfCapOpen(lift: ans.a); case .closed: return S.appShelfCapClosed(lift: ans.a)
        case .snow: return S.appShelfCapSnow; case .none: return ""
        }
    }
    private var lenShown: String {
        let (t, km) = Shelf.length(r.len)
        if km { return t.replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".") + " " + S.appShelfKmCap }
        return t + " " + S.appShelfMCap
    }
    private var foot: String {
        let drop = String(r.drop) + " " + S.appShelfDropCap
        let steep = S.appShelfFootSteep(deg: String(r.steep))
        let col = RunWords.colour(r.color)
        return (sort == .long ? [drop, steep, col] : [lenShown, drop, col]).joined(separator: " · ")
    }

    /// The card follows the text size (R3, as Android X3): 232 by 172 at the standard size, up to 1.9 times taller and 1.3 wider.
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    private var cardH: CGFloat { 172 * min(scale, 1.9) }
    private var cardW: CGFloat { 232 * min(scale, 1.3) }

    private static let sub = Color.white.opacity(0.88)

    var body: some View {
        let ref = data.piste(r.key)?.refs.first ?? ""
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    RunShapePanel(lines: data.shape(r.key, w: 74, h: 78, m: 6), colour: .white)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 6) {
                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                GudiNumber(big, 36, weight: 700).foregroundStyle(Color.white).minimumScaleFactor(0.6)
                                if !unit.isEmpty { GudiText(unit, 14, 600).foregroundStyle(Self.sub).lineLimit(1).fixedSize() }
                            }
                            .id(big + unit)
                            .transition(reduceMotion ? .opacity : .asymmetric(insertion: .opacity.combined(with: .offset(y: 12)), removal: .opacity))
                            Spacer(minLength: 0)
                            if !ref.isEmpty { RefTile(ref: ref, size: 16) }
                        }
                        if !caption.isEmpty { GudiText(caption, 12.5, 500).foregroundStyle(Self.sub).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer(minLength: 0)
                HStack(spacing: 7) {
                    GudiText(r.title, 24, 700).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.6)
                        .environment(\.layoutDirection, .leftToRight).layoutPriority(0)
                    if closed {
                        GudiText(S.appLensClosedLeg, 12, 700).foregroundStyle(Enamel.ink).lineLimit(1).fixedSize().layoutPriority(1)
                            .padding(.horizontal, 8).padding(.vertical, 2).background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(.white))
                    }
                }
                GudiText(foot, 12.5, 400).foregroundStyle(Self.sub).lineLimit(2).minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 11)
            .frame(width: cardW, height: cardH, alignment: .topLeading)
            .background(EnamelFace(color: runPlate(r.color), shape: RoundedRectangle(cornerRadius: 22, style: .continuous), wire: 3))
            .shadow(color: Color(rgb: 0x07272D, opacity: 0.35), radius: 10, y: 7)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.press)
        .animation(.easeOut(duration: 0.2), value: big + unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appShelfCardA11y(run: r.title, color: RunWords.colour(r.color),
                                               level: r.kind == "run" ? RunWords.level(r.color) : RunWords.kind(r),
                                               len: lenShown, drop: String(r.drop), back: RunWords.back(r)))
        .accessibilityAddTraits(.isButton)
    }
}

/// The run's own line, white and round, with a ring where it starts.
struct RunShapePanel: View {
    let lines: [[CGPoint]]
    let colour: Color
    var width: CGFloat = 74
    var height: CGFloat = 78

    var body: some View {
        Canvas { ctx, _ in
            for l in lines where l.count >= 2 {
                var p = Path(); p.move(to: l[0]); for pt in l.dropFirst() { p.addLine(to: pt) }
                ctx.stroke(p, with: .color(.black.opacity(0.2)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
            }
            for l in lines where l.count >= 2 {
                var p = Path(); p.move(to: l[0]); for pt in l.dropFirst() { p.addLine(to: pt) }
                ctx.stroke(p, with: .color(colour), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
            if let o = lines.first?.first {
                ctx.fill(Path(ellipseIn: CGRect(x: o.x - 5, y: o.y - 5, width: 10, height: 10)), with: .color(colour))
                ctx.fill(Path(ellipseIn: CGRect(x: o.x - 2.4, y: o.y - 2.4, width: 4.8, height: 4.8)), with: .color(Enamel.ink))
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

/// The run's number on the official map: dark on a white tile.
struct RefTile: View {
    let ref: String
    var size: CGFloat = 16
    var body: some View {
        GudiText(ref, size, 700).foregroundStyle(Enamel.ink).lineLimit(1).fixedSize()
            .padding(.horizontal, size * 0.45).frame(minWidth: size * 2, minHeight: size * 1.65)
            .background(RoundedRectangle(cornerRadius: size * 0.42, style: .continuous).fill(LinearGradient(colors: [.white, Color(rgb: 0xE4EEEC)], startPoint: .top, endPoint: .bottom)))
    }
}
