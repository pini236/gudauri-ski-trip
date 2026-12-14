import SwiftUI
import GudiData
import GudiDomain

/// Useful places (canvas page `svc`, round 3, `SC2` to `SC6`; Android: `redesign/LiveUseful.kt`): the food screen's pattern. One movable
/// map on the live model, the low sheet (peek, half, the place card), back at the start corner, the compass at the end, where-am-I riding
/// the sheet. Chips with counts ("all" first, then help in red with no count, then the kinds), the chip's places as pins and the rest as
/// quiet dots, counted clusters only when far (the food map's 30 point rule, `FoodLabels`). Help opens with the 112 row that only opens
/// the dialler. The card: directions, share, only what OSM tags, one more of the kind, the OSM line. Positions only from OSM; the
/// attribution stays on this screen. The pins follow every redraw of the stage (the food map's L-6 rule).
struct UsefulLayer: View {
    let items: [Service]
    /// the file's fetch date: the card's "updated" when OSM gave the object none
    let fetched: String
    let stageNow: () -> MountainStage?
    private var stage: MountainStage? { stageNow() }
    var needLive: (Bool) -> Void = { _ in }
    var onBack: () -> Void
    var onNorth: () -> Void = {}
    var night = false
    /// me on the mountain in metres, when "where am I" has a place
    var you: CGPoint?
    var locate: (() -> Void)?
    var qaChip: UsefulChip = .all
    var qaSel: String?
    var qaHalf = false

    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var chip: UsefulChip = .all
    @State private var sel: String?
    @State private var base = FoodMap.peak
    @State private var drag: Double?
    @State private var started = false
    @State private var tick = 0
    @State private var labels = FoodLabels.Result.empty
    @State private var labelsDirty = true

    static let card = 330.0
    static let marksSpace = "usefulMarks"

    var body: some View {
        let shown = UsefulRules.list(items, chip, x: you.map { Double($0.x) }, y: you.map { Double($0.y) })
        let chosen = items.first { $0.id == sel }
        let sheetH = chosen != nil ? Self.card : (drag ?? base)
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                if let live = stage as? LiveStageModel {
                    UsefulLiveFollow(live: live) { marks(size: geo.size, sheetH: sheetH) }
                } else {
                    UsefulPoseFollow { marks(size: geo.size, sheetH: sheetH) }
                }
                topButtons
                if let locate { whereButton(locate, sheetH: sheetH) }
                osmChip(sheetH: sheetH)
                sheet(shown: shown, chosen: chosen, sheetH: sheetH)
            }
            .onAppear {
                guard !started else { return }
                started = true; chip = qaChip; sel = qaSel; if qaHalf { base = FoodMap.half }
                needLive(true)
            }
            .onDisappear { needLive(false) }
            .task { await follow(geo.size) }
            .onChange(of: chip) { labelsDirty = true; frame(UsefulRules.list(items, chip, x: nil, y: nil), sheet: sheetNow, floor: FoodMap.manyPlacesM) }
            .onChange(of: you != nil) { _, found in if found { open() } }
            .onChange(of: sel) { labelsDirty = true; if let c = items.first(where: { $0.id == sel }) { frame([c], sheet: Self.card, floor: FoodMap.onePlaceM) } }
            .onChange(of: base) { labelsDirty = true }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
    }

    private static var insets: UIEdgeInsets {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow)?.safeAreaInsets ?? .zero
    }
    private var sheetNow: Double { sel != nil ? Self.card : max(base, FoodMap.peak) }

    // MARK: following the camera

    /// The food screen's loop: notices every move, opens once the stage can, recomputes the labels when the camera rested 150 ms.
    private func follow(_ size: CGSize) async {
        var lastRev = -1, lastSig: [Double] = [], movedAt = Date(), labelsAt = Date.distantPast
        var stageId: ObjectIdentifier?, stageSince = Date(), opened = false, again: Date?
        while !Task.isCancelled {
            let st = stage
            let id = st.map { ObjectIdentifier($0) }
            if id != stageId { stageId = id; stageSince = Date(); opened = false; again = nil }
            let r = st?.rev ?? 0, sig = signature(st)
            if r != lastRev || sig != lastSig { lastRev = r; lastSig = sig; tick &+= 1; movedAt = Date() }
            if !opened, let st, (st is LiveStageModel ? r > 0 : Date().timeIntervalSince(stageSince) > 0.8) {
                opened = true; open(); again = Date().addingTimeInterval(0.9)
            }
            if let t = again, Date() > t { again = nil; open() }
            if labelsDirty || (movedAt > labelsAt && Date().timeIntervalSince(movedAt) > 0.15) {
                labelsDirty = false; labelsAt = Date(); labels = computeLabels(size)
            }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    private static let hubX = Geo.x(lon: UsefulRules.hubLon), hubY = Geo.y(lat: UsefulRules.hubLat)

    private func signature(_ st: MountainStage?) -> [Double] {
        guard let st, let a = st.toScreen(x: Self.hubX, y: Self.hubY, up: 0),
              let b = st.toScreen(x: Self.hubX + 500, y: Self.hubY - 300, up: 0) else { return [] }
        return [Double(a.x), Double(a.y), Double(b.x), Double(b.y)]
    }

    private func computeLabels(_ size: CGSize) -> FoodLabels.Result {
        guard let st = stage else { return .empty }
        let sheetH = sel != nil ? Self.card : base
        let v = FoodLabels.Box(x0: 0, y0: Self.insets.top + FoodMap.top, x1: Double(size.width), y1: Double(size.height) - sheetH - FoodMap.pinGap)
        let pins = items.compactMap { s -> FoodLabels.Pin? in
            guard let p = st.toScreen(x: s.x, y: s.y, up: 0), p.x.isFinite, p.y.isFinite else { return nil }
            return FoodLabels.Pin(id: s.id, x: Double(p.x), y: Double(p.y), area: chip.has(s.kind) ? "in" : "out")
        }
        let sc = FoodLabels.scale(x: Self.hubX, y: Self.hubY) { x, y in st.toScreen(x: x, y: y, up: 0).map { (Double($0.x), Double($0.y)) } }
        return FoodLabels.place(pins, chip: chip == .all ? FoodChip.all.rawValue : "in", centre: ((v.x0 + v.x1) / 2, (v.y0 + v.y1) / 2), view: v, scale: sc)
    }

    // MARK: camera

    private func metres(_ s: Service) -> CGPoint { CGPoint(x: s.x, y: s.y) }

    private func frame(_ list: [Service], sheet: Double, floor: Double, me: Bool = false) {
        guard let stage else { return }
        var pts = list.map(metres)
        if me, let you { pts.insert(you, at: 0) }
        guard !pts.isEmpty else { return }
        _ = stage.framePoints(pts, top: FoodMap.top, bottom: sheet + FoodMap.pinGap + 20, zoomFloor: floor)
    }

    /// The opening (`SC2`): a chosen place; another chip its places; "all" with a location me and my three nearest; without, the village.
    private func open() {
        if let c = items.first(where: { $0.id == sel }) { frame([c], sheet: Self.card, floor: FoodMap.onePlaceM); return }
        if chip != .all { frame(UsefulRules.list(items, chip, x: nil, y: nil), sheet: sheetNow, floor: FoodMap.manyPlacesM) }
        else if let you { frame(Array(UsefulRules.list(items, .all, x: Double(you.x), y: Double(you.y)).prefix(3)), sheet: sheetNow, floor: FoodMap.manyPlacesM, me: true) }
        else { frame(UsefulRules.village(items), sheet: sheetNow, floor: FoodMap.manyPlacesM) }
    }

    // MARK: pins, quiet dots and clusters

    private func marks(size: CGSize, sheetH: Double) -> some View {
        let _ = tick
        let st = stage
        var pos: [String: CGPoint] = [:]
        for s in items { if let p = st?.toScreen(x: s.x, y: s.y, up: 0), p.x.isFinite, p.y.isFinite { pos[s.id] = p } }
        let byId = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let named = chip == .all ? Set<String>() : Set(labels.named)
        let topLimit = Self.insets.top + FoodMap.top, sheetTop = size.height - sheetH
        func on(_ p: CGPoint, _ r: Double) -> Bool {
            FoodMap.pinShown(x: p.x, y: p.y, width: size.width, topLimit: topLimit, sheetTop: sheetTop, gap: FoodMap.pinGap, radius: r)
        }
        let plain = (labels.plain + labels.off).filter { $0 != sel }
        let shownPins = plain.compactMap { id in pos[id].flatMap { on($0, 13) ? (id, $0) : nil } }
        func nearest(_ t: CGPoint) -> String? { shownPins.min { hypot($0.1.x - t.x, $0.1.y - t.y) < hypot($1.1.x - t.x, $1.1.y - t.y) }?.0 }
        let quiet = labels.quiet.filter { $0 != sel }
        let clusters = labels.clusters.compactMap { c -> UsefulCluster? in
            let ps = c.ids.compactMap { pos[$0] }
            guard !ps.isEmpty else { return nil }
            let p = CGPoint(x: ps.map(\.x).reduce(0, +) / CGFloat(ps.count), y: ps.map(\.y).reduce(0, +) / CGFloat(ps.count))
            return on(p, 20) ? UsefulCluster(ids: c.ids, n: c.n, p: p) : nil
        }
        return ZStack {
            ForEach(quiet, id: \.self) { id in
                if let s = byId[id], let p = pos[id], on(p, 5) {
                    UsefulQuietDot(label: usefulTitle(s), night: night) { Fx.shared.tick(0.3); sel = id }.position(p)
                }
            }
            ForEach(plain, id: \.self) { id in
                if let s = byId[id], let p = pos[id], on(p, 13) {
                    UsefulPin(kind: s.kind, on: false, night: night, a11y: usefulTitle(s), name: named.contains(id) ? s.name : nil,
                              tapAt: { Fx.shared.tick(0.3); sel = nearest($0) ?? id }) { Fx.shared.tick(0.3); sel = id }
                        .position(p)
                }
            }
            ForEach(clusters) { k in
                UsefulClusterMark(n: k.n) {
                    Fx.shared.tick(0.3)
                    frame(items.filter { k.ids.contains($0.id) }, sheet: sheetNow, floor: FoodMap.onePlaceM)
                }
                .position(k.p)
            }
            if let s = sel, let c = byId[s], let p = pos[s] {
                UsefulPin(kind: c.kind, on: true, night: night, a11y: usefulTitle(c), tag: usefulTitle(c)) { }.position(p)
            }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(.named(Self.marksSpace))
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: the buttons

    private var topButtons: some View {
        VStack {
            HStack(alignment: .top) {
                Button { Fx.shared.tick(0.3); if sel != nil { sel = nil } else { onBack() } } label: {
                    Image(systemName: "chevron.backward").font(.system(size: 18, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                        .background(Circle().fill(g.surf)).overlay(Circle().stroke(g.line, lineWidth: 1))
                }
                .accessibilityLabel(S.appVillBack)
                Spacer(minLength: 0)
                Button { Fx.shared.tick(0.3); onNorth() } label: {
                    CompassMark(ink: g.ink).rotationEffect(.degrees(-(tick >= 0 ? stage?.northDeg() ?? 0 : 0)))
                        .frame(width: 44, height: 44).background(Circle().fill(g.surf)).overlay(Circle().stroke(g.line, lineWidth: 1))
                }
                .accessibilityLabel(S.appMapNorthA11y)
            }
            .padding(.horizontal, 12).padding(.top, Self.insets.top + 8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func whereButton(_ locate: @escaping () -> Void, sheetH: Double) -> some View {
        VStack { Spacer(minLength: 0)
            HStack { Spacer(minLength: 0)
                Button { locate() } label: {
                    Image(systemName: "location").font(.system(size: 18)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                        .background(Circle().fill(g.surf)).overlay(Circle().stroke(g.line, lineWidth: 1))
                }
                .accessibilityLabel(S.locButton)
            }
            .padding(.trailing, 12).padding(.bottom, sheetH + 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// OSM's attribution on the map (ODbL), this screen only: a small chip at the start corner riding the sheet.
    private func osmChip(sheetH: Double) -> some View {
        VStack { Spacer(minLength: 0)
            HStack {
                GudiText("© OpenStreetMap", 11.5, 400).foregroundStyle(g.ink2).lineLimit(1).padding(.horizontal, 8).frame(height: 24)
                    .background(Capsule().fill(g.surf)).overlay(Capsule().stroke(g.line, lineWidth: 1))
                    .accessibilityLabel("© OpenStreetMap contributors")
                Spacer(minLength: 0)
            }
            .padding(.leading, 12).padding(.bottom, sheetH + 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: the sheet

    private func sheet(shown: [Service], chosen: Service?, sheetH: Double) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule().fill(g.line).frame(width: 38, height: 5).padding(.top, 10)
                if chosen == nil {
                    GudiText(S.appMenuUseful, 21, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)
                    chipRow.padding(.top, 8).padding(.bottom, 4)
                }
            }
            .padding(.horizontal, chosen == nil ? 18 : 0).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 4).onChanged { v in
                drag = min(max(base - v.translation.height, FoodMap.peak), FoodMap.half)
            }.onEnded { v in
                let h = drag ?? base
                let vUp = -(v.predictedEndLocation.y - v.location.y) / 0.25
                base = FoodMap.settle(h, vUp: vUp); drag = nil
            }, including: chosen == nil ? .all : .subviews)
            if let c = chosen {
                ScrollView {
                    UsefulCard(s: c, all: items, meters: you.map { UsefulRules.dist(c, x: Double($0.x), y: Double($0.y)) }, fetched: fetched, night: night,
                               onAnother: { Fx.shared.tick(0.3); sel = $0.id }) { sel = nil; base = FoodMap.peak }
                        .padding(.horizontal, 18).padding(.bottom, 10)
                }
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        if chip == .help { EmergencyRow() }
                        if shown.isEmpty { GudiText(S.placesNone, 13.5, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 14) }
                        ForEach(shown, id: \.id) { s in
                            UsefulRow(s: s, meters: you.map { UsefulRules.dist(s, x: Double($0.x), y: Double($0.y)) }, night: night) { Fx.shared.tick(0.3); sel = s.id }
                        }
                        GudiText("© OpenStreetMap", 11.5, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                    }
                    .padding(.horizontal, 18).padding(.bottom, 10)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.bottom, Self.insets.bottom).frame(maxWidth: .infinity).frame(height: sheetH, alignment: .top)
        .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28).fill(g.surf).ignoresSafeArea(edges: .bottom))
        .overlay(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28).stroke(g.line, lineWidth: 1))
        .animation(drag != nil || reduceMotion ? nil : .easeOut(duration: 0.25), value: sheetH)
        .accessibilityElement(children: .contain)
    }

    /// One row of chips scrolling sideways inside the sheet (`SC2`): "all" first, help second in red (no count), then the kinds with counts.
    private var chipRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(UsefulRules.chips(items), id: \.self) { c in
                    UsefulChipCell(text: chipText(c), on: chip == c, red: c == .help) { Fx.shared.tick(0.3); sel = nil; chip = c }
                }
            }
        }
    }

    private func chipText(_ c: UsefulChip) -> String {
        switch c {
        case .all: return S.appFoodAll(n: String(items.count))
        case .help: return S.appUsefulChipHelp
        default: return S.appUsefulChipN(kind: usefulChipName(c), n: String(UsefulRules.count(items, c)))
        }
    }
}

// MARK: shared by the places screen and the cameras mode

/// The record red of help (round 3: rescue, pharmacy, police; the 112 row) and of a live camera.
let usefulRed = Color(rgb: 0xE5352B)
/// The pins' border and the glyph on an ink pin at night (the ink is light then).
let usefulNightInk = Color(rgb: 0x0F1828)

func usefulKindName(_ kind: String) -> String {
    switch kind {
    case "wc": S.placesKindWc
    case "atm": S.placesKindAtm
    case "parking": S.placesKindParking
    case "fuel": S.placesKindFuel
    case "rental": S.placesKindRental
    case "tickets": S.placesKindTickets
    case "kids": S.placesKindKids
    case "view": S.placesKindView
    case "rescue": S.placesKindAid
    case "pharmacy": S.placesKindPharmacy
    default: S.placesKindPolice
    }
}

func usefulChipName(_ c: UsefulChip) -> String {
    switch c {
    case .all, .help: S.appUsefulChipHelp
    case .wc: S.appUsefulChipWc
    case .atm: S.appUsefulChipAtm
    case .parking: S.appUsefulChipParking
    case .rental: S.appUsefulChipRental
    case .tickets: S.appUsefulChipTickets
    case .kids: S.appUsefulChipKids
    case .view: S.appUsefulChipView
    }
}

/// A kind's glyph (SF Symbols; the canvas has no approved set of its own).
func usefulGlyph(_ kind: String) -> String {
    switch kind {
    case "wc": "toilet.fill"
    case "atm": "banknote.fill"
    case "parking": "parkingsign"
    case "fuel": "fuelpump.fill"
    case "rental": "figure.skiing.downhill"
    case "tickets": "ticket.fill"
    case "kids": "figure.and.child.holdinghands"
    case "view": "binoculars.fill"
    case "rescue": "cross.case.fill"
    case "pharmacy": "pills.fill"
    case "camera": "video.fill"
    default: "shield.fill"
    }
}

/// A place's title: its OSM name, else its kind.
func usefulTitle(_ s: Service) -> String { s.name.map { "\u{2066}\($0)\u{2069}" } ?? usefulKindName(s.kind) }

/// Where a place is: by the top or bottom station of its lift (the food map's strings), else nothing.
func usefulWhere(_ s: Service) -> String {
    guard let l = s.lift else { return "" }
    return s.end == "top" ? S.appFoodNearTop(lift: l) : S.appFoodNearBottom(lift: l)
}

/// A distance as the app writes it ("350 מ׳", "1.2 ק״מ").
func usefulDist(_ m: Double) -> String {
    let (n, km) = UsefulRules.distText(m)
    return km ? S.commonUnitKm(n: n) : S.commonUnitM(n: n)
}

/// A pin's fill: ordinary kinds in the ink (the ticket office pin's), help (and a live camera) in the record red.
func usefulFill(help: Bool, _ g: GudiColors) -> Color { help ? usefulRed : g.ink }
func usefulTint(help: Bool, night: Bool, _ g: GudiColors) -> Color { help ? g.onRed : (night ? usefulNightInk : .white) }

/// The food map's pin (round 3): a 26 circle with a 2 border, the glyph 14; chosen 40 with the 3 accent ring and its name 38 above
/// in an ink tag. A name the collision rule gives (`name`) sits under the pin. A 44 touch.
struct UsefulPin: View {
    let kind: String
    let on: Bool
    let night: Bool
    let a11y: String
    var name: String? = nil
    var tag: String? = nil
    /// a camera pin: the camera glyph, red when live
    var live = false
    var tapAt: ((CGPoint) -> Void)? = nil
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let d: CGFloat = on ? 40 : 26
        let red = Services.help.contains(kind) || live
        Image(systemName: usefulGlyph(kind)).font(.system(size: on ? 19 : 13, weight: .bold)).foregroundStyle(usefulTint(help: red, night: night, g))
            .frame(width: d, height: d).background(Circle().fill(usefulFill(help: red, g)))
            .overlay(Circle().stroke(night ? usefulNightInk : .white, lineWidth: 2))
            .overlay(Circle().stroke(on ? g.acc : .clear, lineWidth: 3).padding(-3))
            .frame(minWidth: 44, minHeight: 44).contentShape(Circle())
            .gesture(SpatialTapGesture(coordinateSpace: .named(UsefulLayer.marksSpace)).onEnded { v in
                if let tapAt { tapAt(v.location) } else { tap() }
            })
            .overlay(alignment: .top) {
                if on, let tag {
                    GudiText(tag, 12.5, 700).foregroundStyle(night ? usefulNightInk : .white).lineLimit(1).padding(.horizontal, 10).frame(height: 26)
                        .background(Capsule().fill(g.ink)).fixedSize().offset(y: -38 - 8).allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottom) {
                if let name, !on {
                    GudiText("\u{2066}\(name)\u{2069}", 11, 700).foregroundStyle(g.ink).lineLimit(1).truncationMode(.tail)
                        .padding(.horizontal, 6).frame(maxWidth: 78).frame(height: 18)
                        .background(Capsule().fill(g.surf.opacity(0.92))).fixedSize(horizontal: false, vertical: true)
                        .offset(y: 16).allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(a11y)
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { tap() }
    }
}

/// A place outside the chip: the food map's quiet dot, never named, still tappable.
private struct UsefulQuietDot: View {
    let label: String
    let night: Bool
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            Circle().fill(g.ink.opacity(0.5)).frame(width: 10, height: 10)
                .overlay(Circle().stroke(night ? usefulNightInk : .white, lineWidth: 1.5))
                .frame(width: 44, height: 44).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label).accessibilityAddTraits(.isButton)
    }
}

private struct UsefulCluster: Identifiable {
    let ids: [String], n: Int, p: CGPoint
    var id: String { ids.joined(separator: ",") }
}

/// The food map's counted cluster: a 40 accent circle, a surface ring and a halo; a tap frames its places.
private struct UsefulClusterMark: View {
    let n: Int
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            GudiText("\(n)", 16, 700).foregroundStyle(g.onAcc).monospacedDigit()
                .frame(width: 40, height: 40).background(Circle().fill(g.acc))
                .background(Circle().fill(g.surf).padding(-3))
                .background(Circle().fill(g.acc.opacity(0.30)).padding(-8))
                .frame(width: 56, height: 56).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(S.appFoodClusterA11y(count: n)).accessibilityAddTraits(.isButton)
    }
}

/// A chip of the sheet (the food map's chip): 44 high; help in red (a red line, red when on).
private struct UsefulChipCell: View {
    let text: String, on: Bool, red: Bool, tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let col = red ? usefulRed : g.acc
        Button(action: tap) {
            GudiText(text, 15, 600).foregroundStyle(on ? (red ? g.onRed : g.onAcc) : (red ? usefulRed : g.ink)).lineLimit(1).fixedSize()
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(Capsule().fill(on ? col : .clear)).overlay(Capsule().stroke(on ? .clear : (red ? usefulRed : g.line), lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The 112 row (`SC4`): a red 36 circle, `112`, its line, and a red 46 `חיוג` pill. It opens the phone's dialler with the number
/// (iOS asks before calling); nothing calls on its own.
private struct EmergencyRow: View {
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    var body: some View {
        VStack(spacing: 0) {
            Button { Fx.shared.tick(0.4); if let u = URL(string: "tel:112") { openURL(u) } } label: {
                HStack(spacing: 12) {
                    Image(systemName: "phone.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(g.onRed)
                        .frame(width: 36, height: 36).background(Circle().fill(usefulRed))
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText("112", 19, 700).foregroundStyle(usefulRed).lineLimit(1)
                        GudiText(S.appUseful112Sub, 12.5, 400).foregroundStyle(g.ink2).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    GudiText(S.appUsefulCall, 15, 700).foregroundStyle(g.onRed).padding(.horizontal, 18).frame(height: 46).background(Capsule().fill(usefulRed))
                }
                .frame(minHeight: 62).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore).accessibilityLabel(S.appUseful112A11y).accessibilityAddTraits(.isButton)
            Rectangle().fill(g.line).frame(height: 1)
        }
    }
}

/// A row (the food map's row): the kind's 36 circle, the title, kind and where, the distance at the end.
private struct UsefulRow: View {
    let s: Service, meters: Double?, night: Bool, tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let sub = [s.name != nil ? usefulKindName(s.kind) : "", usefulWhere(s)].filter { !$0.isEmpty }.joined(separator: " · ")
        Button(action: tap) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(systemName: usefulGlyph(s.kind)).font(.system(size: 16, weight: .bold)).foregroundStyle(usefulTint(help: s.help, night: night, g))
                        .frame(width: 36, height: 36).background(Circle().fill(usefulFill(help: s.help, g)))
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText(usefulTitle(s), 15.5, 700).foregroundStyle(g.ink).lineLimit(1)
                        if !sub.isEmpty { GudiText(sub, 12.5, 400).foregroundStyle(g.ink2).lineLimit(1) }
                    }
                    Spacer(minLength: 0)
                    if let meters { GudiText(usefulDist(meters), 13.5, 600).foregroundStyle(g.ink2).lineLimit(1).fixedSize() }
                }
                .frame(minHeight: 58)
                Rectangle().fill(g.line).frame(height: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([usefulTitle(s), sub, meters.map(usefulDist) ?? ""].filter { !$0.isEmpty }.joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
    }
}

/// The place card (`SC5`, `SC6`): the head, `ניווט` and `שיתוף`, the number row (only what OSM tags), one more of the kind, the OSM line.
private struct UsefulCard: View {
    let s: Service, all: [Service], meters: Double?, fetched: String, night: Bool
    let onAnother: (Service) -> Void
    let close: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL

    private var mapsURL: URL? {
        var c = URLComponents(string: "https://maps.apple.com/")!
        c.queryItems = [URLQueryItem(name: "ll", value: "\(s.lat),\(s.lon)"), URLQueryItem(name: "q", value: s.name ?? usefulKindName(s.kind))]
        return c.url
    }
    private var dateText: String? {
        let raw = s.date ?? (fetched.isEmpty ? nil : fetched)
        guard let p = raw?.split(separator: "-").compactMap({ Int($0) }), p.count == 3 else { return nil }
        return "\(p[2]).\(p[1]).\(p[0])"
    }

    var body: some View {
        let sub = [s.name != nil ? usefulKindName(s.kind) : nil, usefulWhere(s).isEmpty ? nil : usefulWhere(s), s.operator.map { "\u{2066}\($0)\u{2069}" }]
            .compactMap { $0 }.joined(separator: " · ")
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: usefulGlyph(s.kind)).font(.system(size: 20, weight: .bold)).foregroundStyle(usefulTint(help: s.help, night: night, g))
                    .frame(width: 44, height: 44).background(Circle().fill(usefulFill(help: s.help, g)))
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(usefulTitle(s), 21, 700).foregroundStyle(g.ink).lineLimit(2)
                    if !sub.isEmpty { GudiText(sub, 12.5, 400).foregroundStyle(g.ink2).lineLimit(2) }
                }
                Spacer(minLength: 0)
                Button(action: close) { Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44) }
                    .accessibilityLabel(S.appVillBack)
            }
            .padding(.top, 8)
            HStack(spacing: 10) {
                Button { Fx.shared.tick(0.3); if let u = mapsURL { openURL(u) } } label: {
                    HStack(spacing: 6) { Image(systemName: "arrow.triangle.turn.up.right.diamond"); GudiText(S.appFoodNavigate, 15, 700) }
                        .foregroundStyle(g.onAcc).frame(maxWidth: .infinity, minHeight: 46).background(Capsule().fill(g.acc))
                }
                .buttonStyle(.plain)
                if let u = mapsURL {
                    ShareLink(item: u, message: Text(s.name ?? usefulKindName(s.kind))) {
                        HStack(spacing: 6) { Image(systemName: "square.and.arrow.up"); GudiText(S.appFoodShare, 15, 700) }
                            .foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 46).overlay(Capsule().stroke(g.line, lineWidth: 1))
                    }
                }
            }
            .padding(.top, 10)
            // the lift panel's number row: the distance, the hours and the fee, only what OSM tags
            HStack(alignment: .top, spacing: 22) {
                if let meters { fact(usefulDist(meters), S.appUsefulFromYou) }
                if let h = s.hours {
                    if UsefulRules.alwaysOpen(h) { fact("24/7", S.appUsefulAlwaysOpen) } else { fact("\u{2066}\(h)\u{2069}", S.appUsefulHours, small: true) }
                }
                if let f = s.fee { fact(f ? S.appUsefulPaid : S.appUsefulFree, S.appUsefulEntry, small: true) }
                Spacer(minLength: 0)
            }
            .padding(.top, 14)
            if let o = UsefulRules.another(all, s) {
                Button { onAnother(o) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: usefulGlyph(o.kind)).font(.system(size: 12, weight: .bold)).foregroundStyle(usefulTint(help: o.help, night: night, g))
                            .frame(width: 28, height: 28).background(Circle().fill(usefulFill(help: o.help, g)))
                        GudiText(S.appUsefulMoreKind(kind: usefulKindName(o.kind)), 14, 600).foregroundStyle(g.ink).lineLimit(1)
                        Spacer(minLength: 0)
                        GudiText(usefulDist(UsefulRules.dist(o, x: s.x, y: s.y)), 13, 400).foregroundStyle(g.ink2).fixedSize()
                        Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(g.ink2)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.top, 12)
            }
            GudiText("© OpenStreetMap" + (dateText.map { " · " + S.appUsefulUpdated(date: $0) } ?? ""), 11.5, 400).foregroundStyle(g.ink2).padding(.top, 12)
        }
    }

    private func fact(_ value: String, _ label: String, small: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GudiText(value, small ? 19 : 26, 300).foregroundStyle(g.ink).lineLimit(1)
            GudiText(label, 11.5, 700).foregroundStyle(g.ink2).lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The food map's L-6 rule: re-renders with every redraw of the live model, so the pins use the camera of that draw.
struct UsefulLiveFollow<Content: View>: View {
    @ObservedObject var live: LiveStageModel
    @ViewBuilder let content: () -> Content
    var body: some View {
        let _ = live.rev
        content()
    }
}

/// The picture's pins in a body of their own: the picture's @Observable pose read in `content` re-renders them with its pan.
struct UsefulPoseFollow<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { content() }
}
