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
    var runs: [StageRun] = []
    var lifts: [(wire: Path, ends: [CGPoint])] = []
    var pictureW = 390.0, pictureH = 844.0
    var place: PicturePlace
    var z: Double
    var night: Bool
    var pal: StagePalette.Colors
    var fade: Double
    var image: CGImage?, previous: CGImage?
    var chosen: String?
}

/// The picture half of the `Stage` (the architect's Gate 0 (a), I2a-1): the hour's picture, then the lifts and the runs,
/// at the fit of the handoff, with pan and pinch. The names, towers, cabins and the small real things wait for the contract
/// to carry them (see docs/handoff/2026-11-30-ios-i2a1/REPORT.md). The live model does not exist yet; this one can be freed
/// in a single call (`release()`).
@MainActor
@Observable
final class PictureStageModel: MountainStage {
    let contract: PeakContract
    let view: PeakContract.View
    let runs: [StageRun]
    let lifts: [(wire: Path, ends: [CGPoint])]
    let lights: [PeakLight.Light]
    private let day: StagePalette.Colors
    private let nightPal: StagePalette.Colors
    private let pictures = StagePictures()
    private let pictureW: Double, pictureH: Double

    var size: CGSize = .zero
    var z = 1.0
    var cx: Double
    var cy: Double
    var chosen: String?
    var lightName: String
    var night: Bool
    private(set) var image: CGImage?
    private(set) var previous: CGImage?
    private(set) var fade = 1.0
    private(set) var drawn = false
    /// The height model's metres for `toScreen` and `framePoints`; nil until the terrain is parsed (then they say "nowhere").
    var elev: ((Double, Double) -> Double?)?
    var reduceMotion = false
    private var epoch: Int64
    private var mode: DayNight.Mode
    private var forced: String?
    private var lastPan = CGSize.zero
    private var lastPinch = 1.0

    var onChoose: ((String?) -> Void)?
    var onTap: ((CGPoint) -> Void)?
    var onPreTap: ((CGPoint) -> Bool)?
    var wake: (() -> Void)?
    var onTapAt: ((CGPoint) -> Void)?
    var onMoment: ((Double, Double, Double) -> Void)?

    init?(contract: PeakContract, meta: [String: Piste], mode: DayNight.Mode = .auto, forcedLight: String? = nil, now: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        guard let v = contract.view("front"), let pal = StagePalette.read(contract.pal) else { return nil }
        day = pal.day; nightPal = pal.night
        self.contract = contract; view = v
        pictureW = Double(v.width); pictureH = Double(v.height)
        cx = pictureW / 2; cy = pictureH / 2
        lights = PeakLight.lights(v)
        epoch = now; self.mode = mode; forced = forcedLight
        let first = forcedLight.flatMap { n in PeakLight.lights(v).first { $0.name == n } } ?? PeakLight.pick(PeakLight.lights(v), epochMs: now, mode: mode)
        lightName = first.name; night = first.night
        func path(_ lines: [[Double]]) -> Path {
            var p = Path()
            for l in lines where l.count >= 4 {
                p.move(to: CGPoint(x: l[0], y: l[1]))
                var i = 2
                while i + 1 < l.count { p.addLine(to: CGPoint(x: l[i], y: l[i + 1])); i += 2 }
            }
            return p
        }
        // the colour, the kind and the lit lines come from the run's own data (the same keys as peak.json's runs)
        runs = v.runs.map { r in
            let m = meta[r.key]
            return StageRun(key: r.key, color: m?.color ?? "black", named: r.named, dashed: !r.named || m?.kind == "ski-way", lit: !(m?.lit.isEmpty ?? true), path: path(r.lines))
        }
        lifts = v.lifts.map { l in
            let ends = l.wire.compactMap { w -> [CGPoint]? in w.count >= 4 ? [CGPoint(x: w[0], y: w[1]), CGPoint(x: w[w.count - 2], y: w[w.count - 1])] : nil }.flatMap { $0 }
            return (path(l.wire), ends)
        }
    }

    // MARK: the picture

    private func file(_ light: String) -> String? { view.images.first { $0.light == light }?.file }

    /// Shows the picture of the light: decoded first, then a soft change of 600 ms (A-008); at most two kept.
    func show(_ light: String) async {
        guard let f = file(light), let next = await pictures.get(f) else { drawn = true; return }
        let n = lights.first { $0.name == light }?.night ?? false
        if image == nil || reduceMotion {
            image = next; previous = nil; fade = 1; lightName = light; night = n; drawn = true; return
        }
        previous = image; image = next; fade = 0; lightName = light
        let steps = 20
        for i in 1...steps {
            try? await Task.sleep(nanoseconds: 30_000_000)
            fade = Double(i) / Double(steps)
            // the lines change their light in the middle of the change
            if i == steps / 2 { night = n }
        }
        previous = nil; night = n; drawn = true
    }

    /// The light for now (by the sun, not the clock): changes only the name; `show` does the loading.
    func wanted() -> String {
        forced ?? PeakLight.pick(lights, epochMs: epoch, mode: mode).name
    }

    func release() { pictures.release(); image = nil; previous = nil; drawn = false }

    var place: PicturePlace {
        guard size.width > 0, size.height > 0 else { return PicturePlace(k: 1, x: 0, y: 0) }
        return StageGeo.free(w: size.width, h: size.height, pictureW: pictureW, pictureH: pictureH, z: z, cx: cx, cy: cy)
    }
    var frame: StageFrame {
        StageFrame(runs: runs, lifts: lifts, pictureW: pictureW, pictureH: pictureH, place: place, z: z, night: night, pal: night ? nightPal : day, fade: fade, image: image, previous: previous, chosen: chosen)
    }
    private var fit: Double { StageGeo.fit(w: size.width, h: size.height, pictureW: pictureW, pictureH: pictureH) }

    // MARK: gestures (pan and pinch, tap)

    func pan(_ t: CGSize) {
        guard size.width > 0 else { return }
        let k = place.k
        cx -= Double(t.width - lastPan.width) / k; cy -= Double(t.height - lastPan.height) / k
        lastPan = t
        let c = StageGeo.centre(w: size.width, h: size.height, place); cx = c.x; cy = c.y
        wake?()
    }
    func endPan() { lastPan = .zero }
    func pinch(_ magnification: Double, at anchor: CGPoint) {
        guard size.width > 0 else { return }
        let step = magnification / lastPinch; lastPinch = magnification
        let before = place.back(Double(anchor.x), Double(anchor.y))
        z = min(max(z * step, 1), StageGeo.zoomMax)
        let k = fit * z
        cx = before.x - (Double(anchor.x) - size.width / 2) / k; cy = before.y - (Double(anchor.y) - size.height / 2) / k
        let c = StageGeo.centre(w: size.width, h: size.height, place); cx = c.x; cy = c.y
        wake?()
    }
    func endPinch() { lastPinch = 1 }

    /// One tap: the named run nearest the finger within the contract's radius (A-012); empty ground deselects (A-013).
    func tap(_ p: CGPoint) {
        if onPreTap?(p) == true { return }
        onTapAt?(p); onTap?(p)
        let key = StageGeo.pick(view, radius: contract.radius, place: place, sx: Double(p.x), sy: Double(p.y))
        choose(key)
    }

    // MARK: MountainStage

    func choose(_ key: String?) { chosen = key; onChoose?(key) }
    func pickKey(_ key: String) { chosen = key }

    func toScreen(x: Double, y: Double, up: Double) -> CGPoint? {
        guard size.width > 0, let e = elev?(x, y) else { return nil }
        let s = view.project(x: x, y: y, z: e + up)
        guard s.x >= -pictureW, s.x <= 2 * pictureW, s.y >= -pictureH, s.y <= 2 * pictureH else { return nil }
        let p = place.on(s.x, s.y)
        return CGPoint(x: p.x, y: p.y)
    }
    func spotOf(key: String) -> CGPoint? {
        guard let b = bounds(of: [key]) else { return nil }
        let p = place.on((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2)
        return CGPoint(x: p.x, y: p.y)
    }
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
        let bw = max(b.maxX - b.minX, 1) * 1.25, bh = max(b.maxY - b.minY, 1) * 1.25
        let kWant = min(size.width / bw, avail / bh)
        z = min(max(kWant / fit, max(1, zoomFloor)), StageGeo.zoomMax)
        let k = fit * z
        cx = (b.minX + b.maxX) / 2
        cy = (b.minY + b.maxY) / 2 - (top + avail / 2 - size.height / 2 - shift) / k
        let c = StageGeo.centre(w: size.width, h: size.height, place); cx = c.x; cy = c.y
        return true
    }
    func showRun(_ key: String, top: Double, bottom: Double, shift: Double) { showKeys([key], top: top, bottom: bottom, shift: shift) }
    func showKeys(_ keys: Set<String>, top: Double, bottom: Double, shift: Double) {
        if let b = bounds(of: keys) { frameBox(b, top: top, bottom: bottom, shift: shift) }
    }
    func frameLift(ends: [Double], free: Double) {
        guard ends.count >= 4, let ea = elev?(ends[0], ends[1]), let eb = elev?(ends[2], ends[3]) else { return }
        let a = view.project(x: ends[0], y: ends[1], z: ea), b = view.project(x: ends[2], y: ends[3], z: eb)
        frameBox((min(a.x, b.x), min(a.y, b.y), max(a.x, b.x), max(a.y, b.y)), top: 0, bottom: size.height * free, shift: 0)
    }
    func center(x: Double, y: Double, edge: Double) {
        guard let e = elev?(x, y) else { return }
        if let p = toScreen(x: x, y: y, up: 0), Double(p.x) >= edge, Double(p.x) <= size.width - edge, Double(p.y) >= edge, Double(p.y) <= size.height - edge { return }
        let s = view.project(x: x, y: y, z: e); cx = s.x; cy = s.y
        let c = StageGeo.centre(w: size.width, h: size.height, place); cx = c.x; cy = c.y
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
    var lightTime: Int64 { epoch }
    func sunUp() -> Bool { Sun.position(epoch).alt > 0 }
}
