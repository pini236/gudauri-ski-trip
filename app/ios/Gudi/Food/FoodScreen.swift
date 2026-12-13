import SwiftUI
import GudiData
import GudiDomain

/// The food screen: one movable map on the live model for every food and cafe place (L-1, decision 109; Android: `redesign/LiveFood.kt`).
/// The approved sheet stays (peek 214, half 452, the place card 176, no veil): above it the mountain keeps its pan, pinch and turn, and the
/// pins follow the camera. Three chips ("all" first, "in the village", "on the mountain") filter the list and frame the camera on their
/// places once; after that the map is free and the chip stays. The chip's places are full pins (names by the collision rule, counted
/// clusters); every other place is a quiet dot, still tappable. Clusters and names follow `FoodLabels` (the shared fixture
/// `tools/fixtures/food-clusters.json`), recomputed when the camera rests; the pins themselves follow every frame.
/// The village's roads and buildings (`village-layer.json`) are drawn on the live model when the camera is close; the painted village
/// picture is not on this screen any more. A phone without the live model keeps this screen on the picture stage (pins, dots,
/// clusters, chips, list, card), without the village layer (architect condition 4).
struct FoodLayer: View {
    let data: RunsData
    let places: Places
    let frame: VillageFrame?
    /// The stage as it is now: it swaps (picture to live) after this screen opens, and the tasks below must see the new one.
    let stageNow: () -> MountainStage?
    private var stage: MountainStage? { stageNow() }
    /// the live model is needed while the screen is up (every chip)
    var needLive: (Bool) -> Void = { _ in }
    var onBack: () -> Void
    /// a tap on the compass turns north up
    var onNorth: () -> Void = {}
    /// the light now (the village picture's name, unused here) and whether it is a night one: the village layer's colours
    var light: (name: String, night: Bool) = ("noon", false)
    /// me on the mountain in metres, when "where am I" has a place: the lists sort by distance from it
    var you: CGPoint?
    /// "where am I": nil hides the button
    var locate: (() -> Void)?
    /// QA only: the chip, the chosen place and the sheet's height to open on
    var qaChip: FoodChip = .all
    var qaSel: String?
    var qaHalf = false

    /// the real fix, or (DEBUG shots only, `qa.you=1`) a made-up one beside the last place of the mountain list
    private var me: CGPoint? {
        if let you { return you }
        #if DEBUG
        if UserDefaults.standard.string(forKey: "qa.you") == "1",
           let last = items.filter({ !$0.inVillage }).last {
            return CGPoint(x: Geo.x(lon: last.place.lon) + 60, y: Geo.y(lat: last.place.lat) + 40)
        }
        #endif
        return nil
    }

    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var chip: FoodChip = .all
    @State private var sel: String?
    @State private var base = FoodMap.peak
    @State private var drag: Double?
    @State private var started = false
    /// bumped when the stage has moved since the last look: pins, dots and the compass project again only then
    @State private var tick = 0
    /// the clusters, plain pins, names and quiet dots, recomputed when the camera rests (or the chip, the card or the sheet changes)
    @State private var labels = FoodLabels.Result.empty
    @State private var labelsDirty = true
    @State private var layer: VillageMetres?

    private var items: [FoodItem] {
        let names = Dictionary(data.runs.lifts.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        return FoodRules.items(places, liftName: { names[$0] }, inVillage: { p in frame?.contains(lat: p.lat, lon: p.lon) ?? false },
                               height: { data.terrain.elev(Geo.x(lon: $0.lon), Geo.y(lat: $0.lat)) })
    }

    var body: some View {
        let all = items
        let counts = FoodChip.counts(all)
        let shown = list(all, chip)
        let chosen = all.first { $0.place.id == sel }
        let sheetH = chosen != nil ? FoodMap.card : (drag ?? base)
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // L-6: on the live model the pins follow its every redraw in the same update as the model's draw and its own station
                // marks (`LiveFollow`, the stage's `.id(model.rev)`); on the picture, a view of their own whose body reads the
                // @Observable pose (`PoseFollow`), so they re-render with the picture's pan. The 16 ms poll (`tick`) only decides when
                // the labels are counted again.
                if let live = stage as? LiveStageModel {
                    LiveFollow(live: live) {
                        if let layer { villageLayer(layer, size: geo.size) }
                        marks(all, size: geo.size, sheetH: sheetH)
                    }
                } else {
                    PoseFollow { marks(all, size: geo.size, sheetH: sheetH) }
                }
                topButtons(geo)
                if let locate { whereButton(locate, sheetH: sheetH) }
                sheet(shown: shown, counts: counts, chosen: chosen, sheetH: sheetH, bottomInset: Self.insets.bottom)
            }
            .onAppear {
                guard !started else { return }
                started = true; chip = qaChip; sel = qaSel; if qaHalf { base = FoodMap.half }
                needLive(true)
            }
            .onDisappear { needLive(false) }
            .task { await follow(all, geo.size) }
            .onChange(of: chip) { labelsDirty = true; frameList(list(all, chip), geo.size) }
            .onChange(of: you != nil) { _, found in if found { frameMe(all, geo.size) } }
            .onChange(of: sel) { labelsDirty = true; if sel != nil { reframe(all, geo.size) } }
            .onChange(of: base) { labelsDirty = true }
            .task {
                guard let frame, let l = await VillageLayer.load() else { return }
                layer = VillageMetres(l, frame: frame)
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
    }

    private static var insets: UIEdgeInsets {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow)?.safeAreaInsets ?? .zero
    }

    /// The chip's list on the sheet: the village by distance as the rules give it; the mountain (and "all") nearest me first once
    /// "where am I" has found me.
    private func list(_ all: [FoodItem], _ c: FoodChip) -> [FoodItem] {
        switch c {
        case .village: return c.list(all)
        case .mountain: return nearestFirst(c.list(all))
        case .all: return me == nil ? all : nearestFirst(all)
        }
    }

    // MARK: following the camera

    /// Runs while the screen is up: notices every move of the stage (the live model's redraws, or the picture's view), frames the
    /// opening once the stage can, and recomputes the labels when the camera has rested 150 ms. Nothing here draws the stage:
    /// the live model renders on demand (architect condition 4).
    private func follow(_ all: [FoodItem], _ size: CGSize) async {
        var lastRev = -1, lastSig: [Double] = [], movedAt = Date(), labelsAt = Date.distantPast
        var stageId: ObjectIdentifier?, stageSince = Date(), opened = false, again: Date?
        while !Task.isCancelled {
            let st = stage
            let id = st.map { ObjectIdentifier($0) }
            if id != stageId { stageId = id; stageSince = Date(); opened = false; again = nil }
            let r = st?.rev ?? 0, sig = signature(st)
            if r != lastRev || sig != lastSig { lastRev = r; lastSig = sig; tick &+= 1; movedAt = Date() }
            // the live model after its first drawn frame; the picture (no live model on this phone, or until it comes up) after a moment
            if !opened, let st, (st is LiveStageModel ? r > 0 : Date().timeIntervalSince(stageSince) > 0.8) {
                opened = true; open(all, size); again = Date().addingTimeInterval(0.9)
            }
            // the live model's own opening move can cancel the first call: once more after it
            if let t = again, Date() > t { again = nil; open(all, size); qaSteps(all, size) }
            if labelsDirty || (movedAt > labelsAt && Date().timeIntervalSince(movedAt) > 0.15) {
                labelsDirty = false; labelsAt = Date(); labels = computeLabels(all, size)
            }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    /// Two ground points on the screen: they move whenever the view does, on either stage.
    private func signature(_ st: MountainStage?) -> [Double] {
        guard let st, let a = st.toScreen(x: Self.villageX, y: Self.villageY, up: 0),
              let b = st.toScreen(x: Self.villageX + 500, y: Self.villageY - 300, up: 0) else { return [] }
        return [Double(a.x), Double(a.y), Double(b.x), Double(b.y)]
    }
    /// New Gudauri, roughly (metres of the site's projection): only a reference for the view's signature.
    private static let villageX = Geo.x(lon: 44.48), villageY = Geo.y(lat: 42.461)
    /// The pins' space: their `position` is a screen point in it, and a touch is read in it.
    static let marksSpace = "foodMarks"

    private func freeView(_ size: CGSize) -> FoodLabels.Box {
        let sheetH = sel != nil ? FoodMap.card : base
        return FoodLabels.Box(x0: 0, y0: Self.insets.top + FoodMap.top, x1: Double(size.width), y1: Double(size.height) - sheetH - FoodMap.pinGap)
    }

    private func computeLabels(_ all: [FoodItem], _ size: CGSize) -> FoodLabels.Result {
        guard let st = stage else { return .empty }
        let v = freeView(size)
        let pins = all.compactMap { f -> FoodLabels.Pin? in
            guard let p = st.toScreen(x: Geo.x(lon: f.place.lon), y: Geo.y(lat: f.place.lat), up: 0), p.x.isFinite, p.y.isFinite else { return nil }
            return FoodLabels.Pin(id: f.place.id, x: Double(p.x), y: Double(p.y), area: FoodChip.area(f.inVillage))
        }
        // the scale at the village (its places' middle): clusters only when the view is really far (L-5)
        let vil = all.filter(\.inVillage).isEmpty ? all : all.filter(\.inVillage)
        let sc = vil.isEmpty ? Double.nan : FoodLabels.scale(x: vil.map { Double(Geo.x(lon: $0.place.lon)) }.reduce(0, +) / Double(vil.count),
                                                              y: vil.map { Double(Geo.y(lat: $0.place.lat)) }.reduce(0, +) / Double(vil.count)) { x, y in
            st.toScreen(x: x, y: y, up: 0).map { (Double($0.x), Double($0.y)) }
        }
        return FoodLabels.place(pins, chip: chip.rawValue, centre: ((v.x0 + v.x1) / 2, (v.y0 + v.y1) / 2), view: v, scale: sc)
    }

    // MARK: camera

    private func metres(_ f: FoodItem) -> CGPoint { CGPoint(x: Geo.x(lon: f.place.lon), y: Geo.y(lat: f.place.lat)) }
    private var sheetNow: Double { sel != nil ? FoodMap.card : max(base, FoodMap.peak) }

    /// The opening: a chosen place, or me and my nearest places, or the village (the chip stays "all").
    private func open(_ all: [FoodItem], _ size: CGSize) {
        switch FoodOpening.rule(focus: sel, hasMe: me != nil) {
        case .place: reframe(all, size)
        case .me: frameMe(all, size)
        case .village: frameList(chip == .all ? all.filter(\.inVillage) : list(all, chip), size)
        }
    }

    /// These places in the space between the buttons and the sheet.
    private func frameList(_ list: [FoodItem], _ size: CGSize) {
        guard let stage, !list.isEmpty else { return }
        _ = stage.framePoints(list.map(metres), top: FoodMap.top, bottom: sheetNow + FoodMap.pinGap + 20, zoomFloor: FoodMap.manyPlacesM)
    }

    /// The chosen place (slightly zoomed in), with the nearest station in view (review FD2), so a lift and the run it serves show.
    private func reframe(_ all: [FoodItem], _ size: CGSize) {
        guard let stage, let c = all.first(where: { $0.place.id == sel }) else { return }
        var pts = [metres(c)]
        let p = c.place
        if let st = places.stations.min(by: { hypot($0.lat - p.lat, $0.lon - p.lon) < hypot($1.lat - p.lat, $1.lon - p.lon) }) {
            pts.append(CGPoint(x: Geo.x(lon: st.lon), y: Geo.y(lat: st.lat)))
        }
        _ = stage.framePoints(pts, top: FoodMap.top, bottom: FoodMap.card + FoodMap.pinGap + 20, zoomFloor: FoodMap.onePlaceM)
    }

    /// "Where am I" found me: me and the three nearest places of the chip in the free space.
    private func frameMe(_ all: [FoodItem], _ size: CGSize) {
        guard let stage, let you = me else { return }
        let near = nearestFirst(chip.list(all)).prefix(3).map(metres)
        _ = stage.framePoints([you] + near, top: FoodMap.top, bottom: sheetNow + FoodMap.pinGap + 20, zoomFloor: FoodMap.manyPlacesM)
    }

    /// A counted cluster tapped: zoom in to fit its places; when they still sit under 30 points of one another (the frame never goes
    /// tighter than 520 m), a closer step at the cluster, up to twice.
    private func open(cluster c: FoodLabels.Cluster, at p: CGPoint, _ all: [FoodItem], _ size: CGSize) {
        guard let stage else { return }
        let members = all.filter { c.ids.contains($0.place.id) }
        let framed = stage.framePoints(members.map(metres), top: FoodMap.top, bottom: sheetNow + FoodMap.pinGap + 20, zoomFloor: 0)
        Task { @MainActor in
            for _ in 0..<2 {
                try? await Task.sleep(for: .milliseconds(framed ? 520 : 0))
                let now = computeLabels(all, size)
                guard let still = now.clusters.first(where: { Set($0.ids).isSuperset(of: Set(c.ids.prefix(2))) }) else { break }
                zoomIn(at: CGPoint(x: still.x, y: still.y))
            }
            labelsDirty = true
        }
    }
    private func zoomIn(at p: CGPoint) {
        if let live = stage as? LiveStageModel { live.pinch(2.2, at: p); live.endPinch() }
        else if let pic = stage as? PictureStageModel { pic.pinch(2.2, at: p); pic.endPinch() }
    }

    /// DEBUG shots only: `qa.you=1` frames me and the nearest places; `qa.turn=1` turns the mountain, and `qa.north=1` then taps the
    /// compass; `qa.pan=1` drags the map aside (the chip stays, the map is free).
    private func qaSteps(_ all: [FoodItem], _ size: CGSize) {
        #if DEBUG
        let d = UserDefaults.standard
        if d.string(forKey: "qa.you") == "1" { frameMe(all, size) }
        if d.string(forKey: "qa.turn") == "1", let live = stage as? LiveStageModel {
            live.rotate(0.9, at: CGPoint(x: size.width / 2, y: size.height / 3)); live.endRotate()
            if d.string(forKey: "qa.north") == "1" { Task { try? await Task.sleep(for: .milliseconds(500)); onNorth() } }
        }
        if d.string(forKey: "qa.pan") == "1", let live = stage as? LiveStageModel {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(600))
                let y = size.height / 3
                live.drag(to: CGPoint(x: size.width * 0.3, y: y)); live.drag(to: CGPoint(x: size.width * 0.7, y: y + 60)); live.endDrag()
            }
        }
        #endif
    }

    /// The list nearest first once "where am I" has found me (Android: `FoodMap.byDistance`); as it came otherwise.
    private func nearestFirst(_ list: [FoodItem]) -> [FoodItem] {
        guard let you = me else { return list }
        return FoodMap.byDistance(list, x: Double(you.x), y: Double(you.y)) { (Geo.x(lon: $0.lon), Geo.y(lat: $0.lat)) }
    }

    // MARK: the village layer on the live model

    /// The village's roads and buildings projected on the live model, fading in only close (`FoodLabels.layerAlpha`); every vertex
    /// projected again only when the stage moved (`tick`).
    private func villageLayer(_ m: VillageMetres, size: CGSize) -> some View {
        let _ = tick
        let night = light.night
        var shapes: [VillageMetres.Drawn] = []
        var alpha = 0.0
        if let st = stage, let a = st.toScreen(x: m.centre.x, y: m.centre.y, up: 0), let b = st.toScreen(x: m.centre.x + 100, y: m.centre.y, up: 0) {
            let ppm = hypot(Double(b.x - a.x), Double(b.y - a.y)) / 100
            alpha = FoodLabels.layerAlpha(pointsPerMetre: ppm)
            if alpha > 0 { shapes = m.project(night: night, ppm: ppm, size: size) { st.toScreen(x: $0.x, y: $0.y, up: 0) } }
        }
        let drawn = shapes, shown = alpha
        return Canvas { ctx, _ in
            for s in drawn {
                if s.fill {
                    if let f = s.fillC { ctx.fill(s.path, with: .color(f)) }
                    if let c = s.strokeC { ctx.stroke(s.path, with: .color(c), lineWidth: s.width) }
                } else if let c = s.strokeC {
                    ctx.stroke(s.path, with: .color(c.opacity(s.o)), style: StrokeStyle(lineWidth: s.width, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .opacity(shown).frame(width: size.width, height: size.height).accessibilityHidden(true).allowsHitTesting(false)
    }

    // MARK: pins, quiet dots and clusters (projected every frame; grouped when the camera rests)

    private func marks(_ all: [FoodItem], size: CGSize, sheetH: Double) -> some View {
        let _ = tick
        let st = stage
        var pos: [String: CGPoint] = [:]
        for f in all { if let p = st?.toScreen(x: Geo.x(lon: f.place.lon), y: Geo.y(lat: f.place.lat), up: 0), p.x.isFinite, p.y.isFinite { pos[f.place.id] = p } }
        let byId = Dictionary(all.map { ($0.place.id, $0) }, uniquingKeysWith: { a, _ in a })
        let named = Set(labels.named)
        let topLimit = Self.insets.top + FoodMap.top, sheetTop = size.height - sheetH
        func on(_ p: CGPoint, _ r: Double) -> Bool {
            FoodMap.pinShown(x: p.x, y: p.y, width: size.width, topLimit: topLimit, sheetTop: sheetTop, gap: FoodMap.pinGap, radius: r)
        }
        // in focus but not grouped (off the free area at the last rest, or a new place in view during a move): a plain pin
        let plain = labels.plain + labels.off
        // L-5: no clusters at the usual zoom, so pins can overlap; a touch on any pin takes the nearest pin shown (Android the same)
        let shownPins = plain.filter { $0 != sel }.compactMap { id in pos[id].flatMap { on($0, 13) ? (id, $0) : nil } }
        func nearest(_ t: CGPoint) -> String? {
            shownPins.min { hypot($0.1.x - t.x, $0.1.y - t.y) < hypot($1.1.x - t.x, $1.1.y - t.y) }?.0
        }
        let quiet = labels.quiet.filter { $0 != sel }
        let clusters = labels.clusters.compactMap { c -> ShownCluster? in
            let ps = c.ids.compactMap { pos[$0] }
            guard !ps.isEmpty else { return nil }
            let p = CGPoint(x: ps.map(\.x).reduce(0, +) / CGFloat(ps.count), y: ps.map(\.y).reduce(0, +) / CGFloat(ps.count))
            return on(p, 20) ? ShownCluster(c: c, p: p) : nil
        }
        return ZStack {
            // quiet dots under the pins: a pin in focus wins a tie
            ForEach(quiet, id: \.self) { id in
                if let f = byId[id], let p = pos[id], on(p, 5) { QuietDot(item: f, night: light.night) { Fx.shared.tick(0.3); sel = id }.position(p) }
            }
            ForEach(plain.filter { $0 != sel }, id: \.self) { id in
                if let f = byId[id], let p = pos[id], on(p, 13) {
                    Pin(item: f, on: false, named: named.contains(id), tapAt: { Fx.shared.tick(0.3); sel = nearest($0) ?? id }) { Fx.shared.tick(0.3); sel = id }.position(p)
                }
            }
            ForEach(clusters) { k in
                ClusterMark(n: k.c.n) { Fx.shared.tick(0.3); open(cluster: k.c, at: k.p, all, size) }.position(k.p)
            }
            if let s = sel, let f = byId[s], let p = pos[s] { Pin(item: f, on: true, named: false) { }.position(p) }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(.named(Self.marksSpace))
        // screen points run left to right whatever the language
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: the buttons

    private func topButtons(_ geo: GeometryProxy) -> some View {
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

    // MARK: the sheet

    private func sheet(shown: [FoodItem], counts: [FoodChip: Int], chosen: FoodItem?, sheetH: Double, bottomInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule().fill(g.line).frame(width: 38, height: 5).padding(.top, 10)
                if let c = chosen { PlaceHead(item: c) { sel = nil; base = FoodMap.peak } }
                else {
                    GudiText(S.appVillFood, 21, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)
                    chips(counts).padding(.top, 8).padding(.bottom, 4)
                }
            }
            .padding(.horizontal, 18).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 4).onChanged { v in
                drag = min(max(base - v.translation.height, FoodMap.peak), FoodMap.half)
            }.onEnded { v in
                let h = drag ?? base
                let vUp = -(v.predictedEndLocation.y - v.location.y) / 0.25
                base = FoodMap.settle(h, vUp: vUp); drag = nil
            }, including: chosen == nil ? .all : .subviews)
            if chosen == nil {
                ScrollView {
                    VStack(spacing: 0) {
                        if shown.isEmpty { GudiText(S.placesNone, 13.5, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 14) }
                        ForEach(shown, id: \.place.id) { f in FoodRow(item: f) { Fx.shared.tick(0.3); sel = f.place.id } }
                        GudiText(S.placesCheck + " · © OpenStreetMap", 11.5, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                    }
                    .padding(.horizontal, 18).padding(.bottom, 10)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.bottom, bottomInset).frame(maxWidth: .infinity).frame(height: sheetH, alignment: .top)
        .background(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24).fill(g.surf).ignoresSafeArea(edges: .bottom))
        .overlay(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24).stroke(g.line, lineWidth: 1))
        .animation(drag != nil || reduceMotion ? nil : .easeOut(duration: 0.25), value: sheetH)
        .accessibilityElement(children: .contain)
    }

    /// The three chips, 44 high; one row when it fits, else two rows (English at 390, large text): never a sideways scroll.
    private func chips(_ counts: [FoodChip: Int]) -> some View {
        let all = ChipCell(text: S.appFoodAll(n: String(counts[.all] ?? 0)), on: chip == .all) { pick(.all) }
        let village = ChipCell(text: S.appFoodTabVillage(n: String(counts[.village] ?? 0)), on: chip == .village) { pick(.village) }
        let rest = ChipCell(text: S.appFoodTabRest(n: String(counts[.mountain] ?? 0)), on: chip == .mountain) { pick(.mountain) }
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { all; village; rest; Spacer(minLength: 0) }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) { all; village; Spacer(minLength: 0) }
                HStack(spacing: 8) { rest; Spacer(minLength: 0) }
            }
            VStack(alignment: .leading, spacing: 8) { all; village; rest }
        }
    }
    private func pick(_ c: FoodChip) { Fx.shared.tick(0.3); sel = nil; chip = c }
}

// MARK: parts

/// L-6: re-renders its content with every redraw of the live model (its published `rev`, bumped where the camera changes and the
/// Metal view is asked to draw), so the pins are projected with the camera of that draw, not a frame later by the 16 ms poll.
private struct LiveFollow<Content: View>: View {
    @ObservedObject var live: LiveStageModel
    @ViewBuilder let content: () -> Content
    var body: some View {
        let _ = live.rev
        content()
    }
}

/// L-6: the picture's pins in a body of their own: every read of the @Observable picture's pose in `content` (its `toScreen`) is
/// tracked by this body, so a pan re-renders them in the same update as the picture.
private struct PoseFollow<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { content() }
}

private struct ShownCluster: Identifiable {
    let c: FoodLabels.Cluster, p: CGPoint
    var id: String { c.ids.joined(separator: ",") }
}

private func kindColor(_ k: String) -> Color { k == "cafe" ? Color(rgb: 0x7A4A2B) : Color(rgb: 0xC2540A) }
private func kindIcon(_ k: String) -> String { k == "cafe" ? "cup.and.saucer.fill" : "fork.knife" }

private func whereText(_ w: FoodWhere) -> String {
    switch w {
    case .fromLift(let m, let l): S.appFoodFromLift(m: String(m), lift: l)
    case .nearTop(let l): l.isEmpty ? S.placesNearTop : S.appFoodNearTop(lift: l)
    case .nearBottom(let l): l.isEmpty ? S.placesNearBottom : S.appFoodNearBottom(lift: l)
    case .onRun(let l): S.appFoodOnRun(run: l)
    case .none: ""
    }
}
private func line(_ f: FoodItem) -> String { [placeKindName(f.place.kind), whereText(f.where)].filter { !$0.isEmpty }.joined(separator: " · ") }

/// A 26 circle with a white border (40 and an accent ring when chosen), the chosen one with its name 38 above; a place the collision
/// rule names (`named`) carries its name under the pin, at most 78 wide (the rule's box).
private struct Pin: View {
    let item: FoodItem
    let on: Bool
    var named = false
    /// L-5: a touch's point in `FoodLayer.marksSpace`, so where pins overlap the screen takes the nearest; nil: the touch is this pin's
    var tapAt: ((CGPoint) -> Void)? = nil
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let d: CGFloat = on ? 40 : 26
        Image(systemName: kindIcon(item.place.kind)).font(.system(size: on ? 18 : 12, weight: .bold)).foregroundStyle(.white)
            .frame(width: d, height: d).background(Circle().fill(kindColor(item.place.kind)))
            .overlay(Circle().stroke(.white, lineWidth: 2)).overlay(Circle().stroke(on ? g.acc : .clear, lineWidth: 3).padding(-3))
            .frame(minWidth: 44, minHeight: 44).contentShape(Circle())
            .gesture(SpatialTapGesture(coordinateSpace: .named(FoodLayer.marksSpace)).onEnded { v in
                if let tapAt { tapAt(v.location) } else { tap() }
            })
        .overlay(alignment: .top) {
            if on {
                GudiText("\u{2068}\(placeLabel(item.place))\u{2069}", 12.5, 700).foregroundStyle(g.onInk).lineLimit(1).padding(.horizontal, 10).frame(height: 26)
                    .background(Capsule().fill(g.ink)).fixedSize().offset(y: -38 - 8)
            }
        }
        .overlay(alignment: .bottom) {
            if named && !on {
                GudiText("\u{2068}\(placeLabel(item.place))\u{2069}", 11, 700).foregroundStyle(g.ink).lineLimit(1).truncationMode(.tail)
                    .padding(.horizontal, 6).frame(maxWidth: 78).frame(height: 18)
                    .background(Capsule().fill(g.surf.opacity(0.92))).fixedSize(horizontal: false, vertical: true)
                    .offset(y: 16).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(placeLabel(item.place))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { tap() }
    }
}

/// A place outside the chip (round 2, `SF11B`): a 10 dot, the accent at 45 percent with a 1.5 casing ring, never named, still tappable
/// (44 hit area); the screen reader reads the place's name.
private struct QuietDot: View {
    let item: FoodItem
    let night: Bool
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            Circle().fill(g.acc.opacity(0.45)).frame(width: 10, height: 10)
                .overlay(Circle().stroke(night ? Color(rgb: 0x0B1220) : .white, lineWidth: 1.5))
                .frame(width: 44, height: 44).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(placeLabel(item.place)).accessibilityAddTraits(.isButton)
    }
}

/// Three or more places under 30 points of one another: a counted circle (r 20, accent, a soft halo); a tap zooms in to fit them.
private struct ClusterMark: View {
    let n: Int
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            GudiText("\(n)", 15, 700).foregroundStyle(g.onAcc).monospacedDigit()
                .frame(width: 40, height: 40).background(Circle().fill(g.acc))
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .background(Circle().fill(g.acc.opacity(0.25)).padding(-6))
                .frame(width: 52, height: 52).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(S.appFoodClusterA11y(count: n)).accessibilityAddTraits(.isButton)
    }
}

/// A chip of the sheet header, 44 high, as wide as its text.
private struct ChipCell: View {
    let text: String, on: Bool, tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            GudiText(text, 14, 700).foregroundStyle(on ? g.onAcc : g.ink).lineLimit(1).fixedSize()
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(Capsule().fill(on ? g.acc : .clear)).overlay(Capsule().stroke(on ? .clear : g.line, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

private struct FoodRow: View {
    let item: FoodItem, tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(systemName: kindIcon(item.place.kind)).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 36, height: 36).background(Circle().fill(kindColor(item.place.kind)))
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText("\u{2068}\(placeLabel(item.place))\u{2069}", 15.5, 700).foregroundStyle(g.ink).lineLimit(1)
                        GudiText(line(item), 12.5, 400).foregroundStyle(g.ink2).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(g.ink2)
                }
                .frame(minHeight: 58)
                Rectangle().fill(g.line).frame(height: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore).accessibilityLabel(placeLabel(item.place) + ", " + line(item)).accessibilityAddTraits(.isButton)
    }
}

/// The place card: name, kind and where, "navigate" and "share", X.
private struct PlaceHead: View {
    let item: FoodItem
    let close: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    var body: some View {
        let name = placeLabel(item.place)
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: kindIcon(item.place.kind)).font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(Circle().fill(kindColor(item.place.kind)))
                VStack(alignment: .leading, spacing: 2) {
                    GudiText("\u{2068}\(name)\u{2069}", 21, 700).foregroundStyle(g.ink).lineLimit(2)
                    GudiText(line(item), 12.5, 400).foregroundStyle(g.ink2).lineLimit(1)
                    if item.place.seasonal { GudiText(S.placesSeasonal, 12.5, 400).foregroundStyle(g.ink2) }
                }
                Spacer(minLength: 0)
                Button(action: close) { Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44) }
                    .accessibilityLabel(S.appVillBack)
            }
            .padding(.top, 8)
            HStack(spacing: 10) {
                Button {
                    var c = URLComponents(string: "https://maps.apple.com/")!
                    c.queryItems = [URLQueryItem(name: "ll", value: "\(item.place.lat),\(item.place.lon)"), URLQueryItem(name: "q", value: name)]
                    if let u = c.url { openURL(u) }
                } label: {
                    HStack(spacing: 6) { Image(systemName: "arrow.triangle.turn.up.right.diamond"); GudiText(S.appFoodNavigate, 15, 700) }
                        .foregroundStyle(g.onAcc).frame(maxWidth: .infinity, minHeight: 46).background(Capsule().fill(g.acc))
                }
                ShareLink(item: URL(string: "https://maps.apple.com/?ll=\(item.place.lat),\(item.place.lon)&q=\(name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")!, message: Text(name)) {
                    HStack(spacing: 6) { Image(systemName: "square.and.arrow.up"); GudiText(S.appFoodShare, 15, 700) }
                        .foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 46).overlay(Capsule().stroke(g.line, lineWidth: 1))
                }
            }
        }
    }
}

/// The village's roads, buildings, runs and lift wires (`Data/village-layer.json`, Android's village.json) in the picture's points.
struct VillageLayer: @unchecked Sendable {
    struct Detail { let kind: String; let pts: [CGPoint]; let fill: Color?; let stroke: Color?; let w: Double; let o: Double }
    let day: [Detail], night: [Detail]
    let pistes: [(Color, [[CGPoint]])], lifts: [[CGPoint]]

    static func load() async -> VillageLayer? {
        await Task.detached(priority: .utility) { () -> VillageLayer? in
            guard let u = Bundle.main.url(forResource: "village-layer", withExtension: "json", subdirectory: "Data"),
                  let d = try? Data(contentsOf: u), let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
                  let det = o["details"] as? [String: Any] else { return nil }
            func pts(_ a: Any?) -> [CGPoint] {
                guard let n = (a as? [NSNumber])?.map(\.doubleValue) else { return [] }
                return stride(from: 0, to: n.count - 1, by: 2).map { CGPoint(x: n[$0], y: n[$0 + 1]) }
            }
            func hex(_ s: Any?) -> Color? { (s as? String).flatMap { Int($0.dropFirst(), radix: 16) }.map { Color(rgb: UInt32($0)) } }
            func details(_ a: Any?) -> [Detail] {
                ((a as? [[String: Any]]) ?? []).map { Detail(kind: $0["k"] as? String ?? "", pts: pts($0["p"]), fill: hex($0["f"]), stroke: hex($0["s"]),
                                                              w: ($0["w"] as? NSNumber)?.doubleValue ?? 1, o: ($0["o"] as? NSNumber)?.doubleValue ?? 1) }
            }
            let pistes = ((o["pistes"] as? [[String: Any]]) ?? []).map { p -> (Color, [[CGPoint]]) in
                let c: Color
                switch p["color"] as? String { case "green": c = Color(rgb: 0x2E9E4F); case "red": c = Color(rgb: 0xD93A2F); case "black": c = Color(rgb: 0x1B1F26); default: c = Color(rgb: 0x2F6FDB) }
                return (c, ((p["l"] as? [Any]) ?? []).map { pts($0) })
            }
            let lifts = ((o["lifts"] as? [Any]) ?? []).flatMap { w -> [[CGPoint]] in
                if let l = w as? [Any], l.first is [Any] { return l.map { pts($0) } }
                return [pts(w)]
            }
            return VillageLayer(day: details(det["day"]), night: details(det["night"]), pistes: pistes, lifts: lifts)
        }.value
    }
}

/// The village layer in the site's metres (the picture points taken back through the village frame), drawn on the live model:
/// buildings and roads only; the live model already draws the runs and the lifts.
struct VillageMetres: @unchecked Sendable {
    struct Part { let fill: Bool; let pts: [CGPoint]; let fillC: Color?; let strokeC: Color?; let w: Double; let o: Double }
    /// A shape on the screen now: its path and its line width in points.
    struct Drawn: @unchecked Sendable { let fill: Bool; let path: Path; let fillC: Color?; let strokeC: Color?; let width: Double; let o: Double }
    let day: [Part], night: [Part]
    /// the middle of the layer, in metres: where the zoom is measured
    let centre: CGPoint

    init(_ l: VillageLayer, frame: VillageFrame) {
        func conv(_ ds: [VillageLayer.Detail]) -> [Part] {
            ds.compactMap { d in
                guard d.kind == "p" || d.kind == "l", d.pts.count > 1 else { return nil }
                let m = d.pts.compactMap { p in frame.unproject(x: Double(p.x), y: Double(p.y)).map { CGPoint(x: $0.x, y: $0.y) } }
                guard m.count == d.pts.count else { return nil }
                // a width in picture points is a width in metres over the picture's scale
                return Part(fill: d.kind == "p", pts: m, fillC: d.fill, strokeC: d.stroke, w: d.w / max(frame.scale, 0.01), o: d.o)
            }
        }
        day = conv(l.day); night = conv(l.night)
        let all = day.flatMap(\.pts)
        centre = all.isEmpty ? .zero : CGPoint(x: all.map(\.x).reduce(0, +) / CGFloat(all.count), y: all.map(\.y).reduce(0, +) / CGFloat(all.count))
    }

    /// Every shape projected by `toScreen` (metres to screen points); a shape with a point off the model, or wholly off the screen, is left out.
    func project(night: Bool, ppm: Double, size: CGSize, _ toScreen: (CGPoint) -> CGPoint?) -> [Drawn] {
        let pad: CGFloat = 40
        return (night ? self.night : day).compactMap { s in
            var p = Path(), minX = CGFloat.infinity, maxX = -CGFloat.infinity, minY = CGFloat.infinity, maxY = -CGFloat.infinity
            for (i, q) in s.pts.enumerated() {
                guard let o = toScreen(q), o.x.isFinite, o.y.isFinite else { return nil }
                if i == 0 { p.move(to: o) } else { p.addLine(to: o) }
                minX = min(minX, o.x); maxX = max(maxX, o.x); minY = min(minY, o.y); maxY = max(maxY, o.y)
            }
            guard maxX > -pad, minX < size.width + pad, maxY > -pad, minY < size.height + pad else { return nil }
            if s.fill { p.closeSubpath() }
            return Drawn(fill: s.fill, path: p, fillC: s.fillC, strokeC: s.strokeC, width: max(s.w * ppm, 0.5), o: s.o)
        }
    }
}
