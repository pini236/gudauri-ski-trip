import SwiftUI
import GudiData
import GudiDomain

/// One run as the picture draws it: its lines in the picture's own points, built once (not per frame).
struct StageRun {
    let key: String, color: String
    let named: Bool, dashed: Bool, lit: Bool
    let path: Path
}

/// What `PictureStage` draws, a value copied out of the model so the canvas follows it.
struct StageFrame {
    var far = StageLayerData(), near: StageLayerData?
    var pictureW = 390.0, pictureH = 844.0, nearW = 390.0, nearH = 560.0
    var hero: PicturePlace, zoom: PicturePlace
    var zoomIn = 0.0
    var fade = 1.0
    var image: CGImage?, previous: CGImage?, nearImage: CGImage?
    var farInput: StageLayerInput, nearInput: StageLayerInput
    var touch: CGPoint?, ring = 1.0
}

/// The text the stage puts over the picture, in screen points: the four names, the kilometre numbers and the sign of the chosen run.
struct StageTexts {
    struct Name { let text: String, sub: String?, x: Double, y: Double }
    struct Km { let text: String, x: Double, y: Double }
    struct Sign { let text: String, color: String, x: Double, y: Double }
    var names: [Name] = [], nameAlpha = 1.0
    var km: [Km] = [], kmAlpha = 0.0
    var sign: Sign?, signAlpha = 0.0
    var night = false, fit = 1.0, width = 390.0
}

/// The picture half of the `Stage` (the architect's Gate 0 (a)): the hour's picture, then the small real things, the runs,
/// the lifts with their towers, cabins and stations, and the four names, with pan and pinch; a chosen run gets the moment of
/// K09 (the shade, the running light, the close-up) and its marking (K11). The live model does not exist yet (I2b); this one
/// can be freed in a single call (`release()`).
@MainActor
@Observable
final class PictureStageModel: MountainStage {
    let contract: PeakContract
    let view: PeakContract.View
    let runs: [StageRun]
    let lights: [PeakLight.Light]
    private let farData: StageLayerData
    private let nearData: StageLayerData?
    private let nearKeys: Set<String>
    private let day: StagePalette.Colors
    private let nightPal: StagePalette.Colors
    private let pictures = StagePictures()
    private let pictureW: Double, pictureH: Double
    private let meta: [String: Piste]
    private let slope: [StagePalette.RGB]

    var size: CGSize = .zero
    var z = 1.0
    var cx: Double
    var cy: Double
    var chosen: String?
    var lightName: String
    var night: Bool
    /// The light the lines and shadows follow: changes in the middle of the pictures' soft change (the designer's 10).
    private(set) var layerLight: String
    private(set) var image: CGImage?
    private(set) var previous: CGImage?
    private(set) var nearImage: CGImage?
    private(set) var fade = 1.0
    private(set) var drawn = false
    /// The height model's metres for `toScreen` and `framePoints`; nil until the terrain is parsed (then they say "nowhere").
    var elev: ((Double, Double) -> Double?)?
    var reduceMotion = false
    /// The run sheet's height in points (Android's 236 until it is measured): the close-up and the lifted mountain stop above it.
    var sheetHeight = StageMoment.sheetPt
    private var terrain: Terrain?
    private var epoch: Int64
    private var mode: DayNight.Mode
    private var forced: String?
    private var lastPan = CGSize.zero
    private var lastPinch = 1.0
    // the selection moment
    private var marksFar: RunMarks?
    private var marksNear: RunMarks?
    private var momentMs = 0.0
    private var again = false
    private var closeHeld = false
    private var leave = 1.0
    private var momentTask: Task<Void, Never>?
    private var ringTask: Task<Void, Never>?
    private var touch: CGPoint?
    private var ring = 1.0

    var onChoose: ((String?) -> Void)?
    var onTap: ((CGPoint) -> Void)?
    var onPreTap: ((CGPoint) -> Bool)?
    var wake: (() -> Void)?
    var onTapAt: ((CGPoint) -> Void)?
    /// Two fingers turned more than 15 degrees in one gesture (the picture cannot turn; Android's `onRotateTry`).
    var onRotateTry: (() -> Void)?
    var onMoment: ((Double, Double, Double) -> Void)?
    /// The picture has no Kobi face (L-2, L-3): a run or a lift beyond the ridge is asked of the live model. The shell answers true when
    /// it brings the live model up (and hands this over to it); false (no Metal) leaves the picture to do what it can.
    var onNeedLive: ((StageHandOver) -> Bool)?
    /// The data's lifts (set by the shell when the stage is made): a chosen lift's line and stations.
    var liftData: [Lift] = []
    // a chosen lift (L-3): its index in the view's lifts, its stations (bottom, top) in picture points, and how far it is in (0...1)
    private(set) var chosenLift: String?
    private var liftIndex: Int?
    private var liftEnds: [CGPoint] = []
    private(set) var liftOn = 0.0
    private var liftTask: Task<Void, Never>?

    init?(contract: PeakContract, meta: [String: Piste], gondolas: Set<String> = [], mode: DayNight.Mode = .auto, forcedLight: String? = nil, now: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        guard let v = contract.view("front"), let pal = StagePalette.read(contract.pal) else { return nil }
        day = pal.day; nightPal = pal.night
        self.contract = contract; view = v; self.meta = meta
        pictureW = Double(v.width); pictureH = Double(v.height)
        cx = pictureW / 2; cy = pictureH / 2
        lights = PeakLight.lights(v)
        epoch = now; self.mode = mode; forced = forcedLight
        let first = forcedLight.flatMap { n in PeakLight.lights(v).first { $0.name == n } } ?? PeakLight.pick(PeakLight.lights(v), epochMs: now, mode: mode)
        lightName = first.name; night = first.night; layerLight = first.name
        slope = SlopeColors.hex.map { StagePalette.RGB(hex: UInt32($0.dropFirst(), radix: 16) ?? 0) }
        // the colour, the kind and the lit lines come from the run's own data (the same keys as peak.json's runs)
        let built: [StageRun] = v.runs.map { r in
            let m = meta[r.key]
            return StageRun(key: r.key, color: m?.color ?? "black", named: r.named, dashed: !r.named || m?.kind == "ski-way", lit: !(m?.lit.isEmpty ?? true), path: StageLayerBuild.path(r.lines))
        }
        runs = built
        farData = StageLayerBuild.far(v, runs: built, gondolas: gondolas)
        nearData = StageLayerBuild.near(v, runs: built, gondolas: gondolas)
        nearKeys = StageMoment.nearKeys(v)
    }

    // MARK: the picture

    private func file(_ light: String) -> String? { view.images.first { $0.light == light }?.file }

    /// Shows the picture of the light: decoded first, then a soft change of 600 ms (A-008); at most two kept.
    func show(_ light: String) async {
        guard let f = file(light), let next = await pictures.get(f) else { drawn = true; return }
        let n = lights.first { $0.name == light }?.night ?? false
        if image == nil || reduceMotion {
            image = next; previous = nil; fade = 1; lightName = light; layerLight = light; night = n; drawn = true; return
        }
        previous = image; image = next; fade = 0; lightName = light
        let steps = 20
        for i in 1...steps {
            try? await Task.sleep(nanoseconds: 30_000_000)
            fade = Double(i) / Double(steps)
            // the lines change their light in the middle of the change
            if i == steps / 2 { night = n; layerLight = light }
        }
        previous = nil; night = n; layerLight = light; drawn = true
    }

    /// The light for now (by the sun, not the clock): changes only the name; `show` does the loading.
    func wanted() -> String {
        forced ?? PeakLight.pick(lights, epochMs: epoch, mode: mode).name
    }

    func release() { pictures.release(); image = nil; previous = nil; nearImage = nil; drawn = false }

    /// The height model, for the marks of a chosen run and for `toScreen`.
    func setTerrain(_ t: Terrain) {
        terrain = t
        elev = { x, y in t.elev(x, y) }
    }

    // MARK: places

    /// The free view: pan and pinch.
    var place: PicturePlace {
        guard size.width > 0, size.height > 0 else { return PicturePlace(k: 1, x: 0, y: 0) }
        return StageGeo.raised(freePlace, pictureH: pictureH, w: size.width, h: size.height, raise: raise)
    }
    /// The view before the raise: what the centre, the pan and the framing are held against.
    private var freePlace: PicturePlace {
        guard size.width > 0, size.height > 0 else { return PicturePlace(k: 1, x: 0, y: 0) }
        return StageGeo.free(w: size.width, h: size.height, pictureW: pictureW, pictureH: pictureH, z: z, cx: cx, cy: cy)
    }
    /// How far a sheet has lifted the mountain (A-176: the shelf and the station raise it 120 points, 300 ms); the picture scales up
    /// about the top centre just enough to keep its bottom edge, then rises.
    private(set) var raise = 0.0
    private var raiseTask: Task<Void, Never>?
    func setShift(_ px: Double) {
        let target = max(px, 0)
        guard target != raiseTo else { return }
        raiseTo = target
        raiseTask?.cancel()
        if reduceMotion || size.width == 0 { raise = target; return }
        let from = raise
        raiseTask = Task { @MainActor [weak self] in
            let steps = 10
            for i in 1...steps {
                try? await Task.sleep(nanoseconds: 30_000_000)
                if Task.isCancelled { return }
                let t = Double(i) / Double(steps), e = t * t * (3 - 2 * t)
                self?.raise = from + (target - from) * e
            }
        }
    }
    private var raiseTo = 0.0
    private var fit: Double { StageGeo.fit(w: size.width, h: size.height, pictureW: pictureW, pictureH: pictureH) }
    private var isNear: Bool { chosen.map { nearKeys.contains($0) } == true && marksNear != nil && nearData != nil }

    private struct Geometry {
        var hero: PicturePlace, zoom: PicturePlace
        var zoomIn: Double, wf: Double
        var frame: StageMoment.Frame, close: Double, leave: Double, near: Bool
    }

    private static func lerp(_ a: PicturePlace, _ b: PicturePlace, _ t: Double) -> PicturePlace {
        PicturePlace(k: a.k + (b.k - a.k) * t, x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    private func geometry() -> Geometry {
        let free = place
        guard chosen != nil, size.width > 0, let zv = view.zoom else {
            return Geometry(hero: free, zoom: free, zoomIn: 0, wf: 1, frame: StageMoment.frame(ms: 0), close: 0, leave: 1, near: false)
        }
        let W = size.width, H = size.height
        let fr = StageMoment.frame(ms: momentMs, again: again, reduced: reduceMotion)
        let close = (closeHeld ? 1 : fr.close) * leave
        let near = isNear
        // the close-up: k = max(width / 390, (height - sheet + 12) / 560), at the top, centred on the chosen run's pieces
        let kz = max(W / Double(zv.width), (H - sheetHeight + 12) / Double(zv.height))
        let over = Double(zv.width) * kz - W
        var zoom = PicturePlace(k: kz, x: (W - Double(zv.width) * kz) / 2, y: 0)
        if over > 0, let m = marksNear {
            var lo = Double.greatestFiniteMagnitude, hi = -Double.greatestFiniteMagnitude
            for g in m.segs { for x in g.x { lo = min(lo, x); hi = max(hi, x) } }
            zoom = PicturePlace(k: kz, x: -min(max((lo + hi) / 2 * kz - W / 2, 0), over), y: 0)
        }
        let whole = StageGeo.free(w: W, h: H, pictureW: pictureW, pictureH: pictureH, z: 1, cx: pictureW / 2, cy: pictureH / 2)
        var target: PicturePlace
        if near {
            target = PicturePlace(k: zv.k * kz, x: zv.tx * kz + zoom.x, y: zv.ty * kz + zoom.y)
        } else {
            // a run without a close-up: the mountain rises until the run is above the sheet
            var lift = 0.0
            if let b = marksFar?.bounds() {
                lift = min(max(whole.on(0, b.maxY).y - (H - sheetHeight - 12), 0), sheetHeight - 12)
            }
            target = PicturePlace(k: whole.k, x: whole.x, y: whole.y - lift)
            // I-27: with the shelf or a station sheet up (`raise`) nothing covers the bottom edge, so a lifted picture that no longer
            // reaches it scales up about the top centre until it does (as `StageGeo.raised` does for the free view)
            if raise > 0 {
                let bottom = target.y + pictureH * target.k
                let s = max(1, H / max(bottom, 1))
                target = PicturePlace(k: target.k * s, x: target.x * s + W / 2 * (1 - s), y: target.y * s)
            }
        }
        let hero = Self.lerp(free, target, close)
        let zoomIn = near ? min(max((close - 0.5) / 0.5, 0), 1) : 0
        let zp = pow(z, -0.38)
        let wf = (zp + (1 - zp) * close) * (near ? free.k / hero.k : 1)
        return Geometry(hero: hero, zoom: zoom, zoomIn: zoomIn, wf: wf, frame: fr, close: close, leave: leave, near: near)
    }

    var frame: StageFrame {
        let g = geometry()
        let pal = night ? nightPal : day
        let ms = reduceMotion ? StageMoment.momentMs : momentMs
        var fi = StageLayerInput(pal: pal, slope: slope)
        fi.a = 1 - g.zoomIn; fi.night = night; fi.light = layerLight; fi.pw = pow(z, -0.38); fi.wf = g.wf
        fi.dm = chosen == nil ? 0 : g.frame.dim * g.leave; fi.lit = chosen == nil ? 0 : g.leave; fi.ms = ms
        fi.key = chosen; fi.marks = marksFar; fi.closeUp = g.near
        fi.lift = liftIndex; fi.liftOn = liftOn; fi.liftEnds = liftEnds; fi.px = 1 / max(g.hero.k, 0.0001)
        var ni = fi
        ni.a = g.zoomIn; ni.pw = 1; ni.wf = 1; ni.marks = marksNear; ni.closeUp = true; ni.lift = nil
        return StageFrame(far: farData, near: nearData, pictureW: pictureW, pictureH: pictureH,
                          nearW: Double(view.zoom?.width ?? 390), nearH: Double(view.zoom?.height ?? 560),
                          hero: g.hero, zoom: g.zoom, zoomIn: g.zoomIn, fade: fade, image: image, previous: previous,
                          nearImage: g.zoomIn > 0 ? nearImage : nil, farInput: fi, nearInput: ni, touch: touch, ring: ring)
    }

    // MARK: names, kilometres and the sign (A-018, A-025, A-028)

    private static let numbers: NumberFormatter = { let f = NumberFormatter(); f.numberStyle = .decimal; return f }()

    func texts() -> StageTexts {
        var t = StageTexts()
        guard size.width > 0 else { return t }
        let g = geometry()
        t.night = night; t.fit = fit; t.width = size.width
        let normal = (1 - g.zoomIn) * (1 - (chosen == nil ? 0 : g.frame.dim * g.leave))
        t.nameAlpha = normal
        if normal > 0.01 {
            let sc = fit
            let laid = StageNames.layout(view.names, place: g.hero, pad: 2 * sc, measure: { n in
                let a = StageLabelFont.width(n.t, size: 11.5 * sc, weight: 700)
                let sub = n.sub.map { StageLabelFont.width(Self.height($0), size: 10.5 * sc, weight: 400) } ?? 0
                return (max(a, sub), StageLabelFont.line(11.5 * sc) + (n.sub != nil ? StageLabelFont.line(10.5 * sc) : 0))
            })
            t.names = laid.map { p in
                let n = view.names[p.index]
                return StageTexts.Name(text: n.t, sub: n.sub.map(Self.height), x: p.x, y: p.y)
            }
        }
        guard let k = chosen else { return t }
        let marks = g.zoomIn > 0.5 ? marksNear : marksFar
        let pl = g.zoomIn > 0.5 ? g.zoom : g.hero
        let ms = reduceMotion ? StageMoment.momentMs : momentMs
        if let m = marks?.mainSeg {
            if !night && ms >= StageMoment.revealMs {
                t.kmAlpha = g.frame.dim * g.leave * min(max((ms - StageMoment.revealMs) / StageMoment.settleMs, 0), 1) * (g.zoomIn > 0.5 ? g.zoomIn : 1 - g.zoomIn)
                t.km = StageBeads.km(m).map { b in
                    let d = m.dir(b.m)
                    let p = pl.on(b.x + 13 * d.y, b.y - 13 * d.x + 3.4)
                    var s = String(format: "%.1f", b.m / 1000)
                    if s.hasSuffix(".0") { s.removeLast(2) }
                    return StageTexts.Km(text: s, x: p.x, y: p.y)
                }
            }
            if let piste = meta[k], m.n > 0 {
                let p = pl.on(m.x[0], m.y[0] - 4)
                t.sign = StageTexts.Sign(text: StageMoment.signText(ref: piste.refs.first, name: piste.name), color: piste.color, x: p.x, y: p.y)
                t.signAlpha = g.frame.sign * g.leave
            }
        }
        return t
    }
    private static func height(_ m: Int) -> String { S.commonUnitM(n: numbers.string(from: NSNumber(value: m)) ?? String(m)) }

    // MARK: gestures (pan and pinch, tap)

    private var glideTask: Task<Void, Never>?
    func pan(_ t: CGSize) {
        guard size.width > 0, chosen == nil else { return }
        let k = place.k
        cx -= Double(t.width - lastPan.width) / k; cy -= Double(t.height - lastPan.height) / k
        lastPan = t
        let c = StageGeo.centre(w: size.width, h: size.height, freePlace); cx = c.x; cy = c.y
        wake?()
    }
    func endPan() { lastPan = .zero }
    func pinch(_ magnification: Double, at anchor: CGPoint) {
        guard size.width > 0, chosen == nil else { return }
        let step = magnification / lastPinch; lastPinch = magnification
        let before = place.back(Double(anchor.x), Double(anchor.y))
        z = min(max(z * step, 1), StageGeo.zoomMax)
        let k = fit * z
        cx = before.x - (Double(anchor.x) - size.width / 2) / k; cy = before.y - (Double(anchor.y) - size.height / 2 + raise) / k
        let c = StageGeo.centre(w: size.width, h: size.height, freePlace); cx = c.x; cy = c.y
        wake?()
    }
    func endPinch() { lastPinch = 1 }

    /// One tap: the named run nearest the finger within the contract's radius (A-012); empty ground deselects (A-013).
    func tap(_ p: CGPoint) {
        if onPreTap?(p) == true { return }
        onTapAt?(p); onTap?(p)
        let key = StageGeo.pick(view, radius: contract.radius, place: geometry().hero, sx: Double(p.x), sy: Double(p.y))
        if let key { if key != chosen { showRing(at: p); choose(key); frameChosen(key) } } else { choose(nil) }
    }

    // MARK: the selection moment (A-020 to A-028)

    /// The ring that leaves the finger: 300 ms, widening and fading.
    private func showRing(at p: CGPoint) {
        touch = p; ringTask?.cancel()
        if reduceMotion { ring = 1; return }
        ring = 0
        ringTask = Task { [self] in
            let t0 = Date()
            while !Task.isCancelled {
                let r = min(Date().timeIntervalSince(t0) * 1000 / 300, 1)
                ring = r
                if r >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
        }
    }

    private func marksOf(_ key: String) -> (far: RunMarks?, near: RunMarks?) {
        guard let t = terrain, let piste = meta[key], let zv = view.zoom else { return (nil, nil) }
        let lines = piste.lines
        let far = RunMarks.build(view: view, terrain: t, lines: lines)
        let near = nearKeys.contains(key) ? RunMarks.build(view: view, terrain: t, lines: lines, place: { ($0 * zv.k + zv.tx, $1 * zv.k + zv.ty) }) : nil
        return (far, near)
    }

    /// Chooses a run with its moment; with `hold` the moment stands at that many ms (the QA shots).
    private func select(_ key: String, hold: Double? = nil) {
        dropLift()
        let nearNow = isNear
        again = chosen != nil
        let m = marksOf(key)
        chosen = key; marksFar = m.far; marksNear = m.near; leave = 1
        closeHeld = again && nearNow && isNear
        momentTask?.cancel()
        if let f = (view.images.first { $0.light == lightName }?.file), isNear {
            let zf = f.replacingOccurrences(of: "hero-", with: "zoom-")
            Task { [self] in nearImage = await pictures.get(zf) }
        } else { nearImage = nil }
        if let h = hold { momentMs = h; return }
        Fx.shared.tick(0.5)
        momentMs = 0
        let near = isNear
        let reduced = reduceMotion
        momentTask = Task { [self] in
            let t0 = Date()
            var second = false
            while !Task.isCancelled {
                let ms = Date().timeIntervalSince(t0) * 1000
                momentMs = min(ms, StageMoment.momentMs)
                if near && !second && ms >= StageMoment.closeDelayMs { second = true; Fx.shared.tick(0.6) }
                if ms >= (reduced ? StageMoment.reducedMs : StageMoment.sheetDelayMs + 120) { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
            if !Task.isCancelled { momentMs = StageMoment.momentMs }
        }
    }

    /// Back to the whole mountain in 200 ms (A-024: 200 ms also with reduced motion).
    private func clearSelection() {
        guard chosen != nil else { return }
        momentTask?.cancel()
        let t0 = Date()
        momentTask = Task { [self] in
            while !Task.isCancelled {
                let t = min(Date().timeIntervalSince(t0) * 1000 / StageMoment.reducedMs, 1)
                leave = 1 - t
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
            if Task.isCancelled { return }
            chosen = nil; marksFar = nil; marksNear = nil; nearImage = nil; momentMs = 0; leave = 1; closeHeld = false; again = false
            z = 1; cx = pictureW / 2; cy = pictureH / 2
        }
    }

    // MARK: MountainStage

    func choose(_ key: String?) {
        if let key { select(key) } else { clearSelection() }
        onChoose?(key)
    }
    func pickKey(_ key: String) { select(key, hold: StageMoment.momentMs); frameChosen(key) }

    func chooseLift(_ id: String?) {
        guard let id, let l = liftData.first(where: { $0.id == id }) else { fadeLift(to: 0); return }
        if LiftFocus.beyondRidge(lat: l.lat), onNeedLive?(.lift(id)) == true { fadeLift(to: 0); return }
        // a chosen run steps aside at once (no flight home: the lift's framing follows)
        if chosen != nil {
            momentTask?.cancel()
            chosen = nil; marksFar = nil; marksNear = nil; nearImage = nil; momentMs = 0; leave = 1; closeHeld = false; again = false
        }
        let fresh = chosenLift != id
        chosenLift = id
        liftIndex = view.lifts.firstIndex { $0.name == l.name }
        liftEnds = []
        if let el = elev, let e = LiftFocus.ends(l.line, elev: { el($0.x, $0.y) ?? 0 }) {
            for q in [e.bottom, e.top] {
                guard let z = el(q.x, q.y) else { liftEnds = []; break }
                let s = view.project(x: q.x, y: q.y, z: z)
                liftEnds.append(CGPoint(x: s.x, y: s.y))
            }
        }
        if fresh { liftOn = 0 }
        fadeLift(to: 1)
    }
    /// The chosen lift in or out (200 ms; 150 with reduced motion); out, it is forgotten at the end.
    private func fadeLift(to target: Double) {
        liftTask?.cancel()
        guard chosenLift != nil else { liftOn = 0; return }
        let from = liftOn, ms = reduceMotion ? LiftFocus.reducedFadeMs : LiftFocus.fadeMs
        let t0 = Date()
        liftTask = Task { [self] in
            while !Task.isCancelled {
                let t = min(Date().timeIntervalSince(t0) * 1000 / ms, 1)
                liftOn = from + (target - from) * t
                wake?()
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
            if !Task.isCancelled, target == 0 { chosenLift = nil; liftIndex = nil; liftEnds = [] }
        }
    }
    /// A run chosen: the lift goes at once.
    private func dropLift() { liftTask?.cancel(); chosenLift = nil; liftIndex = nil; liftEnds = []; liftOn = 0 }
    func moment(_ key: String, ms: Double) { select(key, hold: ms) }

    func zoomNow() -> Double { z }
    func runDistance(_ p: CGPoint) -> Double? {
        StageGeo.pickDistance(view, radius: contract.radius, place: geometry().hero, sx: Double(p.x), sy: Double(p.y))
    }
    // the layer draws each width times pinch^-0.38 inside the picture's scale (fit * z): on the screen z^0.62 of the fit's
    func lineScale() -> Double { pow(z, 0.62) }

    func toScreen(x: Double, y: Double, up: Double) -> CGPoint? {
        guard size.width > 0, let e = elev?(x, y) else { return nil }
        let s = view.project(x: x, y: y, z: e + up)
        guard s.x >= -pictureW, s.x <= 2 * pictureW, s.y >= -pictureH, s.y <= 2 * pictureH else { return nil }
        let p = geometry().hero.on(s.x, s.y)
        return CGPoint(x: p.x, y: p.y)
    }
    func spotOf(key: String) -> CGPoint? {
        guard let b = bounds(of: [key]) else { return nil }
        let p = geometry().hero.on((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2)
        return CGPoint(x: p.x, y: p.y)
    }
    func kobiTag() -> CGPoint? {
        guard size.width > 0 else { return nil }
        var top: (x: Double, y: Double)?
        for r in view.runs where r.key == "Kobi" { for l in r.lines { var i = 0
            while i + 1 < l.count { if top == nil || l[i + 1] < top!.y { top = (l[i], l[i + 1]) }; i += 2 } } }
        guard let t = top else { return nil }
        let p = geometry().hero.on(t.x, t.y)
        return CGPoint(x: p.x, y: p.y)
    }
    func chosenMs() -> Double { momentMs }
    func awayFromHome() -> Bool { z > 1.03 || abs(cx - pictureW / 2) > 4 || abs(cy - pictureH / 2) > 4 }
    func home() { z = 1; cx = pictureW / 2; cy = pictureH / 2 }
    func backToFront() { home() }

    private func bounds(of keys: Set<String>) -> (minX: Double, minY: Double, maxX: Double, maxY: Double)? {
        var b: (minX: Double, minY: Double, maxX: Double, maxY: Double)?
        for r in view.runs where keys.contains(r.key) { for l in r.lines { var i = 0
            while i + 1 < l.count { let x = l[i], y = l[i + 1]
                b = b.map { (min($0.minX, x), min($0.minY, y), max($0.maxX, x), max($0.maxY, y)) } ?? (x, y, x, y); i += 2 } } }
        return b
    }
    /// The box in picture points between `top` and `bottom` screen points, shifted up by `shift`; false when it cannot be framed.
    @discardableResult
    private func frameBox(_ b: (minX: Double, minY: Double, maxX: Double, maxY: Double), top: Double, bottom: Double, shift: Double, zoomFloor: Double = 1) -> Bool {
        guard size.width > 0, size.height > 0 else { return false }
        let avail = size.height - top - bottom
        guard avail > 40 else { return false }
        let (z0, x0, y0) = (self.z, cx, cy)
        // I-W4: under a raised sheet (the shelf, a station: 120 points) frame for the picture as it will be drawn, raised; the old
        // way framed the un-raised picture and the raise then left the item high and too big (WN-FRAME dy -0.24 to -0.56)
        if raiseTo > 0, let f = StageGeo.frameRaised(x0: b.minX, y0: b.minY, x1: b.maxX, y1: b.maxY, w: size.width, h: size.height,
                                                    pictureW: pictureW, pictureH: pictureH, top: top - shift, bottom: bottom + shift,
                                                    raise: raiseTo, zoomFloor: zoomFloor) {
            z = f.z; cx = f.cx; cy = f.cy
            glide(from: (z0, x0, y0), to: (f.z, f.cx, f.cy))
            return true
        }
        let bw = max(b.maxX - b.minX, 1) * 1.25, bh = max(b.maxY - b.minY, 1) * 1.25
        let kWant = min(size.width / bw, avail / bh)
        z = min(max(kWant / fit, max(1, zoomFloor)), StageGeo.zoomMax)
        let k = fit * z
        cx = (b.minX + b.maxX) / 2
        cy = (b.minY + b.maxY) / 2 - (top + avail / 2 - size.height / 2 - shift) / k
        let c = StageGeo.centre(w: size.width, h: size.height, freePlace)
        glide(from: (z0, x0, y0), to: (z, c.x, c.y))
        return true
    }
    /// 450 ms ease-out to the framed view (Android's `glide`); a cut with reduced motion.
    private func glide(from a: (z: Double, x: Double, y: Double), to b: (z: Double, x: Double, y: Double)) {
        glideTask?.cancel()
        z = a.z; cx = a.x; cy = a.y
        if reduceMotion { z = b.z; cx = b.x; cy = b.y; wake?(); return }
        let t0 = Date()
        glideTask = Task { [self] in
            while !Task.isCancelled {
                let t = min(Date().timeIntervalSince(t0) / 0.45, 1), e = 1 - pow(1 - t, 3)
                z = a.z + (b.z - a.z) * e; cx = a.x + (b.x - a.x) * e; cy = a.y + (b.y - a.y) * e
                wake?()
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
        }
    }
    /// A run chosen: framed in the top 60 percent under the 112-point guard, as Android's `frameKey` (`CHOSEN_FREE` .6).
    private func frameChosen(_ key: String) {
        guard let b = bounds(of: [key]), size.height > 0 else { return }
        frameBox(b, top: 112, bottom: size.height * 0.4, shift: 0)
    }
    /// Android's `frameKey(key, free ?: CHOSEN_FREE)`: the run in the top `free` share of the screen, under the 112-point guard.
    func frameRunAbove(_ key: String, free: Double?) {
        guard let b = bounds(of: [key]), size.height > 0 else { return }
        frameBox(b, top: 112, bottom: size.height * (1 - (free ?? 0.6)), shift: 0)
    }
    /// L-2: lights the run (its moment, no card) and frames it; a run beyond the ridge goes to the live model, inside the move.
    func showRun(_ key: String, top: Double, bottom: Double, shift: Double) {
        if let m = meta[key], LiftFocus.beyondRidge(lat: m.lat), onNeedLive?(.run(key)) == true { return }
        // the moment stands at its end (as the shelf's `pickKey` did): no sound and no wait on every settle
        select(key, hold: StageMoment.momentMs)
        showKeys([key], top: top, bottom: bottom, shift: shift)
    }
    func showKeys(_ keys: Set<String>, top: Double, bottom: Double, shift: Double) {
        if let b = bounds(of: keys) { frameBox(b, top: top, bottom: bottom, shift: shift) }
    }
    /// L-3: the lift's whole line (from the data, on the height model) between the top pill and the `free` share of the screen.
    func frameLift(id: String, free: Double) {
        guard let l = liftData.first(where: { $0.id == id }) else { return }
        if LiftFocus.beyondRidge(lat: l.lat), onNeedLive?(.lift(id)) == true { return }
        guard let el = elev, size.height > 0 else { return }
        var b: (minX: Double, minY: Double, maxX: Double, maxY: Double)?
        for q in l.line {
            guard let z = el(q.x, q.y) else { return }
            let s = view.project(x: q.x, y: q.y, z: z)
            b = b.map { (min($0.minX, s.x), min($0.minY, s.y), max($0.maxX, s.x), max($0.maxY, s.y)) } ?? (s.x, s.y, s.x, s.y)
        }
        if let b { frameBox(b, top: LiftFocus.topInset, bottom: size.height * (1 - free), shift: 0) }
    }
    func center(x: Double, y: Double, edge: Double) {
        guard let e = elev?(x, y) else { return }
        if let p = toScreen(x: x, y: y, up: 0), Double(p.x) >= edge, Double(p.x) <= size.width - edge, Double(p.y) >= edge, Double(p.y) <= size.height - edge { return }
        let s = view.project(x: x, y: y, z: e); cx = s.x; cy = s.y
        let c = StageGeo.centre(w: size.width, h: size.height, freePlace); cx = c.x; cy = c.y
    }
    func framePoints(_ points: [CGPoint], top: Double, bottom: Double, zoomFloor: Double) -> Bool {
        guard !points.isEmpty, elev != nil else { return false }
        var b: (minX: Double, minY: Double, maxX: Double, maxY: Double)?
        for p in points {
            guard let e = elev?(Double(p.x), Double(p.y)) else { return false }
            let s = view.project(x: Double(p.x), y: Double(p.y), z: e)
            b = b.map { (min($0.minX, s.x), min($0.minY, s.y), max($0.maxX, s.x), max($0.maxY, s.y)) } ?? (s.x, s.y, s.x, s.y)
        }
        return b.map { frameBox($0, top: top, bottom: bottom, shift: 0, zoomFloor: zoomFloor) } ?? false
    }
    private struct Saved { let z: Double, cx: Double, cy: Double }
    func viewNow() -> Any { Saved(z: z, cx: cx, cy: cy) }
    func backTo(_ view: Any) { if let s = view as? Saved { z = s.z; cx = s.cx; cy = s.cy } }

    func setTime(_ epochMs: Int64) { epoch = epochMs }
    /// The display mode changed (I-25): the light picked from now on follows it.
    func setMode(_ m: DayNight.Mode) { mode = m }
    var lightTime: Int64 { epoch }
    func sunUp() -> Bool { Sun.position(epoch).alt > 0 }
}
