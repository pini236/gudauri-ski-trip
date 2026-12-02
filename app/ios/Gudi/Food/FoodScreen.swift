import SwiftUI
import ImageIO
import GudiData
import GudiDomain

/// The food screen over a FREE live mountain (P.27, decision 91 addendum 2; Android: `redesign/LiveFood.kt`). A low sheet (peek 214, half 452,
/// the place card 176) with no veil: above it the mountain keeps its pan, pinch and turn, and the pins follow the camera. Opening a tab frames
/// all its places; a row or a pin glides the camera to the place and the sheet becomes its card. The caller (the shell) forces the live model
/// while this is up (`needLive`) and hides the top pill, the picture/live switch and the Kobi tag.
/// The village tab is the painted village picture of the light now with its pins spread (Android's `LiveVillage` picture); the mountain tab runs on the live model.
/// Not built here: the ticket office and parking pins and the live layer (roads, buildings, names) over the picture.
struct FoodLayer: View {
    let data: RunsData
    let places: Places
    let frame: VillageFrame?
    /// The stage as it is now: it swaps (picture to live) after this screen opens, and the tasks below must see the new one.
    let stageNow: () -> MountainStage?
    private var stage: MountainStage? { stageNow() }
    /// the live model is needed while the screen is up
    var needLive: (Bool) -> Void = { _ in }
    var onBack: () -> Void
    /// a tap on the compass turns north up
    var onNorth: () -> Void = {}
    /// the village picture's light now (the picture's name) and whether it is a night one
    var light: (name: String, night: Bool) = ("noon", false)
    /// me on the mountain in metres, when "where am I" has a place: the mountain list sorts by distance from it
    var you: CGPoint?
    /// "where am I": nil hides the button
    var locate: (() -> Void)?
    /// QA only: the tab, the chosen place and the sheet's height to open on
    var qaTab = 0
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
    @State private var tab = 0
    @State private var sel: String?
    @State private var base = FoodMap.peak
    @State private var drag: Double?
    @State private var started = false
    /// bumped when the live model has redrawn since the last look: pins and the compass project again only then
    @State private var tick = 0
    @State private var picture: UIImage?
    @State private var layer: VillageLayer?

    private var items: [FoodItem] {
        let names = Dictionary(data.runs.lifts.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        return FoodRules.items(places, liftName: { names[$0] }, inVillage: { p in frame?.contains(lat: p.lat, lon: p.lon) ?? false },
                               height: { data.terrain.elev(Geo.x(lon: $0.lon), Geo.y(lat: $0.lat)) })
    }

    var body: some View {
        let all = items
        let village = all.filter(\.inVillage)
        let rest = nearestFirst(all.filter { !$0.inVillage })
        let shown = tab == 0 ? village : rest
        let chosen = all.first { $0.place.id == sel }
        let sheetH = chosen != nil ? FoodMap.card : (drag ?? base)
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                if tab == 0 { villageLayer(village, size: geo.size, sheetH: sheetH) } else { pins(shown, chosen: chosen, size: geo.size, sheetH: sheetH) }
                if tab == 1 { topButtons(geo) } else { backButton }
                if tab == 1, let locate { whereButton(locate, sheetH: sheetH) }
                sheet(shown: shown, village: village.count, rest: rest.count, chosen: chosen, sheetH: sheetH, bottomInset: Self.insets.bottom)
            }
            .onAppear { guard !started else { return }; started = true; tab = qaTab; sel = qaSel; if qaHalf { base = FoodMap.half }; needLive(tab == 1); reframe(all, geo.size) }
            .onDisappear { needLive(false) }
            .task {
                // the live model comes up after this screen opens (it is forced): frame the places once it has drawn
                var last = -1, framed = false, again: Date?, seenTab = tab
                while !Task.isCancelled {
                    if tab != seenTab { seenTab = tab; framed = false; again = nil }
                    let r = stage?.rev ?? 0
                    if r != last { last = r; tick &+= 1 }
                    if tab == 1, r > 0, !framed { framed = true; reframe(all, geo.size); again = Date().addingTimeInterval(0.9) }
                    // the live model's own opening move can cancel the first call: once more after it
                    if let t = again, Date() > t { again = nil; reframe(all, geo.size); qaSteps(all, geo.size) }
                    try? await Task.sleep(for: .milliseconds(16))
                }
            }
            .onChange(of: tab) { needLive(tab == 1); reframe(all, geo.size) }
            .onChange(of: you != nil) { _, found in if found, tab == 1 { frameMe(all, geo.size) } }
            .task(id: light.name) { picture = await VillagePicture.load(light.name) }
            .task { layer = await VillageLayer.load() }
            .onChange(of: sel) { reframe(all, geo.size) }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
    }

    private static var insets: UIEdgeInsets {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow)?.safeAreaInsets ?? .zero
    }

    // MARK: camera

    /// All the tab's places in the space between the buttons and the sheet; one place when chosen (slightly zoomed in).
    private func reframe(_ all: [FoodItem], _ size: CGSize) {
        guard tab == 1, let stage else { return }
        let list = chosenList(all)
        guard !list.isEmpty else { return }
        let card = sel != nil
        let sheet = card ? FoodMap.card : FoodMap.peak
        let pts = list.map { CGPoint(x: Geo.x(lon: $0.place.lon), y: Geo.y(lat: $0.place.lat)) }
        // a card keeps the nearest station in view with the place (review FD2), so a lift and the run it serves show
        var all2 = pts
        if card, let p = list.first?.place,
           let st = places.stations.min(by: { hypot($0.lat - p.lat, $0.lon - p.lon) < hypot($1.lat - p.lat, $1.lon - p.lon) }) {
            all2.append(CGPoint(x: Geo.x(lon: st.lon), y: Geo.y(lat: st.lat)))
        }
        _ = stage.framePoints(all2, top: FoodMap.top, bottom: sheet + FoodMap.pinGap + 20, zoomFloor: card ? FoodMap.onePlaceM : FoodMap.manyPlacesM)
    }
    /// DEBUG shots only: `qa.you=1` frames me and the nearest places; `qa.turn=1` turns the mountain, and `qa.north=1` then taps the compass.
    private func qaSteps(_ all: [FoodItem], _ size: CGSize) {
        #if DEBUG
        let d = UserDefaults.standard
        if d.string(forKey: "qa.you") == "1" { frameMe(all, size) }
        if d.string(forKey: "qa.turn") == "1", let live = stage as? LiveStageModel {
            live.rotate(0.9, at: CGPoint(x: size.width / 2, y: size.height / 3)); live.endRotate()
            if d.string(forKey: "qa.north") == "1" { Task { try? await Task.sleep(for: .milliseconds(500)); onNorth() } }
        }
        #endif
    }
    private func chosenList(_ all: [FoodItem]) -> [FoodItem] {
        if let c = all.first(where: { $0.place.id == sel }) { return [c] }
        return tab == 0 ? all.filter(\.inVillage) : nearestFirst(all.filter { !$0.inVillage })
    }

    /// The mountain list nearest first once "where am I" has found me (Android: `FoodMap.byDistance`); as it came otherwise.
    private func nearestFirst(_ list: [FoodItem]) -> [FoodItem] {
        guard let you = me else { return list }
        return FoodMap.byDistance(list, x: Double(you.x), y: Double(you.y)) { (Geo.x(lon: $0.lon), Geo.y(lat: $0.lat)) }
    }

    /// "Where am I" found me: me and the three nearest places in the free space.
    private func frameMe(_ all: [FoodItem], _ size: CGSize) {
        guard let stage, let you = me else { return }
        let near = nearestFirst(all.filter { !$0.inVillage }).prefix(3).map { CGPoint(x: Geo.x(lon: $0.place.lon), y: Geo.y(lat: $0.place.lat)) }
        _ = stage.framePoints([you] + near, top: FoodMap.top, bottom: (sel != nil ? FoodMap.card : max(base, FoodMap.peak)) + FoodMap.pinGap + 20, zoomFloor: FoodMap.manyPlacesM)
    }

    // MARK: the village picture

    /// The painted village by the light now, scaled to the width and down to the peek sheet's top, with the pins spread over it.
    private func villageLayer(_ list: [FoodItem], size: CGSize, sheetH: Double) -> some View {
        let pw = frame?.width ?? 390, ph = frame?.height ?? 560
        let raw: [(x: Double, y: Double)] = list.map { f in frame?.project(lat: f.place.lat, lon: f.place.lon) ?? (x: 0, y: 0) }
        // review V1: the picture is centred on the pins (never baring a side), and the pins are spread inside the free window
        // (below the buttons, above the peek sheet) so all of them show, none runs off an edge
        let fit = FoodMap.villageFit(screenW: size.width, screenH: size.height, peek: FoodMap.peak, picW: pw, picH: ph,
                                     xs: raw.isEmpty ? nil : (min: raw.map(\.x).min()!, max: raw.map(\.x).max()!))
        let r = 13.0
        let at = FoodMap.relax(raw.map { (x: $0.x * fit.k + fit.xOff, y: $0.y * fit.k) }, minDist: 2 * r + 4,
                               xMin: r + 4, xMax: size.width - r - 4,
                               yMin: Self.insets.top + FoodMap.top + r + 2, yMax: size.height - FoodMap.peak - FoodMap.pinGap - r - 2)
        return ZStack(alignment: .topLeading) {
            (light.night ? Color(rgb: 0x0B1424) : Color(rgb: 0xE9EEF3)).contentShape(Rectangle()).onTapGesture { if sel != nil { sel = nil } }
            if let picture {
                Image(uiImage: picture).resizable().frame(width: pw * fit.k, height: ph * fit.k).offset(x: fit.xOff).accessibilityHidden(true).allowsHitTesting(false)
            }
            if let layer {
                Canvas { ctx, _ in layer.draw(&ctx, k: fit.k, xOff: fit.xOff, night: light.night) }
                    .frame(width: size.width, height: size.height).accessibilityHidden(true).allowsHitTesting(false)
            }
            ForEach(Array(list.enumerated()), id: \.element.place.id) { i, f in
                let c = CGPoint(x: at[i].x, y: at[i].y)
                let on = f.place.id == sel
                if on || FoodMap.pinShown(x: c.x, y: c.y, width: size.width, topLimit: Self.insets.top + FoodMap.top, sheetTop: size.height - sheetH, gap: FoodMap.pinGap, radius: 13) {
                    Pin(item: f, on: on) { Fx.shared.tick(0.3); sel = f.place.id }.position(c)
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading).clipped()
        // the picture's points run left to right whatever the language
        .environment(\.layoutDirection, .leftToRight)
    }

    private var backButton: some View {
        VStack {
            HStack {
                Button { Fx.shared.tick(0.3); if sel != nil { sel = nil } else { onBack() } } label: {
                    Image(systemName: "chevron.backward").font(.system(size: 18, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                        .background(Circle().fill(g.surf)).overlay(Circle().stroke(g.line, lineWidth: 1))
                }
                .accessibilityLabel(S.appVillBack)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.top, Self.insets.top + 8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: pins (projected every frame; only the ones whole above the sheet are drawn)

    private func pins(_ list: [FoodItem], chosen: FoodItem?, size: CGSize, sheetH: Double) -> some View {
        let _ = tick
        return ZStack {
                ForEach(list, id: \.place.id) { f in
                    if let p = stage?.toScreen(x: Geo.x(lon: f.place.lon), y: Geo.y(lat: f.place.lat), up: 0) {
                        let on = f.place.id == sel
                        if on || FoodMap.pinShown(x: p.x, y: p.y, width: size.width, topLimit: Self.insets.top + FoodMap.top, sheetTop: size.height - sheetH, gap: FoodMap.pinGap, radius: 13) {
                            Pin(item: f, on: on) { Fx.shared.tick(0.3); sel = f.place.id }
                                .position(p)
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height)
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

    private func sheet(shown: [FoodItem], village: Int, rest: Int, chosen: FoodItem?, sheetH: Double, bottomInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule().fill(g.line).frame(width: 38, height: 5).padding(.top, 10)
                if let c = chosen { PlaceHead(item: c) { sel = nil; base = FoodMap.peak } }
                else {
                    GudiText(S.appVillFood, 21, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 0) {
                        TabCell(text: S.appFoodTabVillage(n: String(village)), on: tab == 0) { sel = nil; tab = 0 }
                        TabCell(text: S.appFoodTabRest(n: String(rest)), on: tab == 1) { sel = nil; tab = 1 }
                    }
                    .frame(height: 44).background(Capsule().fill(g.line)).padding(.top, 8).padding(.bottom, 4)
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
}

// MARK: parts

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

/// A 26 circle with a white border (40 and an accent ring when chosen), the chosen one with its name 38 above.
private struct Pin: View {
    let item: FoodItem
    let on: Bool
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let d: CGFloat = on ? 40 : 26
        Button(action: tap) {
            Image(systemName: kindIcon(item.place.kind)).font(.system(size: on ? 18 : 12, weight: .bold)).foregroundStyle(.white)
                .frame(width: d, height: d).background(Circle().fill(kindColor(item.place.kind)))
                .overlay(Circle().stroke(.white, lineWidth: 2)).overlay(Circle().stroke(on ? g.acc : .clear, lineWidth: 3).padding(-3))
                .frame(minWidth: 44, minHeight: 44).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) {
            if on {
                GudiText("\u{2068}\(placeLabel(item.place))\u{2069}", 12.5, 700).foregroundStyle(g.onInk).lineLimit(1).padding(.horizontal, 10).frame(height: 26)
                    .background(Capsule().fill(g.ink)).fixedSize().offset(y: -38 - 8)
            }
        }
        .accessibilityLabel(placeLabel(item.place))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

private struct TabCell: View {
    let text: String, on: Bool, tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: tap) {
            GudiText(text, 14, 700).foregroundStyle(on ? g.onAcc : g.ink2).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(Capsule().fill(on ? g.acc : .clear)).padding(3)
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

/// The seven painted village pictures (`Data/village/vill-<light>.webp`, the files Android packs), decoded off the main thread.
enum VillagePicture {
    static func load(_ light: String) async -> UIImage? {
        await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let u = Bundle.main.url(forResource: "vill-\(light)", withExtension: "webp", subdirectory: "Data/village"),
                  let src = CGImageSourceCreateWithURL(u as CFURL, nil),
                  let img = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
            return UIImage(cgImage: img)
        }.value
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

    func draw(_ ctx: inout GraphicsContext, k: Double, xOff: Double, night: Bool) {
        func path(_ p: [CGPoint], close: Bool = false) -> Path {
            var r = Path()
            for (i, q) in p.enumerated() {
                let pt = CGPoint(x: q.x * k + xOff, y: q.y * k)
                if i == 0 { r.move(to: pt) } else { r.addLine(to: pt) }
            }
            if close { r.closeSubpath() }
            return r
        }
        for d in night ? self.night : day {
            if d.kind == "p" {
                let pa = path(d.pts, close: true)
                if let f = d.fill { ctx.fill(pa, with: .color(f)) }
                if let s = d.stroke { ctx.stroke(pa, with: .color(s), lineWidth: d.w * k) }
            } else if d.kind == "l", let s = d.stroke {
                ctx.stroke(path(d.pts), with: .color(s.opacity(d.o)), style: StrokeStyle(lineWidth: d.w * k, lineCap: .round, lineJoin: .round))
            }
        }
        for (c, ls) in pistes { for l in ls { ctx.stroke(path(l), with: .color(c), style: StrokeStyle(lineWidth: 3 * k, lineCap: .round, lineJoin: .round)) } }
        for l in lifts { ctx.stroke(path(l), with: .color(night ? .white.opacity(0.8) : Color(rgb: 0x2A2F38)), lineWidth: 1.2 * k) }
    }
}
