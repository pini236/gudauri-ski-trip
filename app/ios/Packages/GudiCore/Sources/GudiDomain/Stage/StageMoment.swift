import Foundation
import GudiData

/// The selection moment of the painted mountain (K09 and K11; Android's `redesign/PeakScreen.kt` and `PictureStage.kt`):
/// its timings, the marks of a chosen run and where its beads, arrows and sign sit. Numbers are read by the tests from
/// `tools/fixtures/stage-moment.json`. Pure: no UIKit, no SwiftUI.
public enum StageMoment {
    public static let revealMs = 600.0, settleMs = 200.0, momentMs = 2000.0
    public static let closeDelayMs = 300.0, closeMs = 600.0, sheetDelayMs = 900.0, againMs = 200.0, reducedMs = 200.0
    public static let veilAlpha = 0.42
    public static let corridorAlphaDay = 0.502, corridorAlphaNight = 0.62
    public static let corridorWidthM = 250.0, corridorBlurM = 56.0
    public static let ghostNamed = 0.55, ghostUnnamed = 0.35, liftDim = 0.6
    /// The close-up's own line scales and picture scale (Android's `zf_runs`, `zf_lifts`, `proj.S`), the far picture's scale,
    /// the run sheet's height before it is measured, and the bottom of the near picture that fades out.
    public static let nearRuns = 1.514, nearLifts = 1.598, nearS = 0.25, farS = 0.128, sheetPt = 236.0, bottomFadePt = 48.0
    public static let kmBeadM = 500.0, arrowM = 240.0, beadPx = 10.5

    /// What the moment looks like `ms` after the touch (0 to 2000). `again`: a run chosen while another is shown (the shade
    /// takes 200 ms). `reduced`: one soft change of 200 ms, no running light and no coming closer (A-024).
    public struct Frame: Sendable, Equatable {
        /// The shade over the rest of the mountain, 0...1.
        public let dim: Double
        /// How far the running light has got down the run, 0...1 of its length; 1 after the reveal.
        public let head: Double
        /// The change from the running light to the final marking, 0...1.
        public let settle: Double
        /// The far picture growing to the near frame (only for a run with a near view), 0...1.
        public let close: Double
        /// The sign's opacity, 0...1 (from 300 ms).
        public let sign: Double
        /// The run's sheet may rise.
        public let sheet: Bool
    }

    public static func frame(ms: Double, again: Bool = false, reduced: Bool = false) -> Frame {
        func c(_ v: Double) -> Double { min(max(v, 0), 1) }
        if reduced {
            let d = c(ms / reducedMs)
            return Frame(dim: d, head: 1, settle: 1, close: 0, sign: d, sheet: ms >= reducedMs)
        }
        let dim = c(ms / (again ? againMs : revealMs))
        let close = ms <= closeDelayMs ? 0 : ease(c((ms - closeDelayMs) / closeMs))
        return Frame(dim: dim, head: c(ms / revealMs), settle: c((ms - revealMs) / settleMs), close: close,
                     sign: c((ms - 300) / 300) * dim, sheet: ms >= sheetDelayMs)
    }

    /// Android's `CubicBezierEasing(.2, 0, 0, 1)`.
    public static func ease(_ t: Double) -> Double {
        let (x1, y1, x2, y2) = (0.2, 0.0, 0.0, 1.0)
        func bez(_ a: Double, _ b: Double, _ s: Double) -> Double { 3 * a * s * (1 - s) * (1 - s) + 3 * b * s * s * (1 - s) + s * s * s }
        var lo = 0.0, hi = 1.0
        for _ in 0..<30 { let m = (lo + hi) / 2; if bez(x1, x2, m) < t { lo = m } else { hi = m } }
        return bez(y1, y2, (lo + hi) / 2)
    }

    /// The runs with a close-up, from `peak.json` alone: every point of a named run's far lines, moved by `from_hero`, lies in the
    /// near frame within `slack` points (the same twelve as Android's `peak-poc.json`, checked in the tests).
    public static let nearSlack = 20.0
    public static func nearKeys(_ v: PeakContract.View) -> Set<String> {
        guard let z = v.zoom else { return [] }
        var out = Set<String>()
        for r in v.runs where r.named {
            var ok = !r.lines.isEmpty
            for l in r.lines where ok {
                var i = 0
                while i + 1 < l.count {
                    let x = l[i] * z.k + z.tx, y = l[i + 1] * z.k + z.ty
                    if x < -nearSlack || x > Double(z.width) + nearSlack || y < -nearSlack || y > Double(z.height) + nearSlack { ok = false; break }
                    i += 2
                }
            }
            if ok { out.insert(r.key) }
        }
        return out
    }

    /// The sign's words: "7A · Tatra 2", the name alone when there is no number.
    public static func signText(ref: String?, name: String) -> String {
        guard let r = ref?.trimmingCharacters(in: .whitespaces), !r.isEmpty else { return name }
        return r + " · " + name
    }

    /// A lift with cabins of a gondola's size (2.6 square) rather than a chair's (1.7 high).
    public static func isGondola(kind: String) -> Bool { ["gondola", "cable_car", "mixed_lift"].contains(kind) }
}

/// One piece of a chosen run, top to bottom, a point every ~10 m (Android's `PeakData.Seg`): the place in the view's
/// points, whether it is seen (inside the picture and not behind a ridge), the metres from its start and the slope class.
public struct MarkSeg: Sendable {
    public let x: [Double], y: [Double], vis: [Bool], m: [Double], cls: [Int]
    public init(x: [Double], y: [Double], vis: [Bool], m: [Double], cls: [Int]) { self.x = x; self.y = y; self.vis = vis; self.m = m; self.cls = cls }
    public var n: Int { x.count }
    public var length: Double { m.last ?? 0 }

    public func index(_ metres: Double) -> Int {
        var i = 0
        while i < n - 1 && m[i + 1] <= metres { i += 1 }
        return i
    }
    public func at(_ metres: Double) -> (x: Double, y: Double) {
        guard n >= 2 else { return (x.first ?? 0, y.first ?? 0) }
        let i = min(index(metres), n - 2)
        let t = min(max((metres - m[i]) / max(m[i + 1] - m[i], 1e-3), 0), 1)
        return (x[i] + (x[i + 1] - x[i]) * t, y[i] + (y[i + 1] - y[i]) * t)
    }
    /// The direction down the run at `metres`, unit length.
    public func dir(_ metres: Double) -> (x: Double, y: Double) {
        guard n >= 2 else { return (0, 1) }
        let i = min(max(index(metres), 1), max(n - 2, 1)), j = min(i + 1, n - 1), h = max(i - 1, 0)
        let dx = x[j] - x[h], dy = y[j] - y[h], l = max(hypot(dx, dy), 1e-3)
        return (dx / l, dy / l)
    }
    /// The seen part up to `to` metres as lines of points (a hidden stretch breaks the line).
    public func lines(to: Double = .greatestFiniteMagnitude) -> [[(x: Double, y: Double)]] {
        var out: [[(x: Double, y: Double)]] = [], cur: [(x: Double, y: Double)] = []
        for i in 0..<n {
            if m[i] > to {
                if !cur.isEmpty && vis[i] { cur.append(at(to)) }
                break
            }
            if vis[i] { cur.append((x[i], y[i])) } else if !cur.isEmpty { out.append(cur); cur = [] }
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }
}

/// The chosen run's pieces, built from the run's own lines, the height model and the view's projection (no `sel` in
/// `peak.json`): a point every 10 m from the top, the class of its slope by the site's limits (15, 25, 30 degrees).
public struct RunMarks: Sendable {
    public let segs: [MarkSeg]
    public let main: Int
    public var mainSeg: MarkSeg { segs[main] }

    /// `place` maps the view's far points to the points the marks are drawn in (the identity for the far view, the
    /// near frame's `x * k + tx` for the close-up).
    public static func build(view: PeakContract.View, terrain: Terrain, lines: [[(x: Double, y: Double)]],
                             place: (Double, Double) -> (Double, Double) = { ($0, $1) }) -> RunMarks? {
        var segs: [MarkSeg] = []
        for l in lines where l.count >= 2 {
            let pts = RunFacts.sample(terrain, RunFacts.topDown(terrain, l), step: 10)
            guard pts.count >= 2 else { continue }
            var xs: [Double] = [], ys: [Double] = [], vs: [Bool] = [], ms: [Double] = [], cs: [Int] = []
            for p in pts {
                let s = view.project(x: p.x, y: p.y, z: p.h)
                let q = place(s.x, s.y)
                xs.append(q.0); ys.append(q.1); vs.append(view.visible(s)); ms.append(p.d)
                cs.append(slopeClass(p.a))
            }
            segs.append(MarkSeg(x: xs, y: ys, vis: vs, m: ms, cls: cs))
        }
        guard !segs.isEmpty else { return nil }
        let main = segs.indices.max { segs[$0].length < segs[$1].length }!
        return RunMarks(segs: segs, main: main)
    }

    /// 0...3 by the site's limits (`SlopeColors.limits`).
    public static func slopeClass(_ deg: Double) -> Int { SlopeColors.limits.firstIndex { deg < $0 } ?? SlopeColors.limits.count }

    public func bounds() -> (minX: Double, minY: Double, maxX: Double, maxY: Double)? {
        var b: (minX: Double, minY: Double, maxX: Double, maxY: Double)?
        for s in segs { for i in 0..<s.n where s.vis[i] {
            b = b.map { (min($0.minX, s.x[i]), min($0.minY, s.y[i]), max($0.maxX, s.x[i]), max($0.maxY, s.y[i])) } ?? (s.x[i], s.y[i], s.x[i], s.y[i])
        } }
        return b
    }
}

/// Where the marks of a piece sit (day: arrows and kilometre beads; night: a light every 10.5 points on the screen).
public enum StageBeads {
    /// A bead every 500 m on the main piece, only where seen: place and metres.
    public static func km(_ g: MarkSeg) -> [(x: Double, y: Double, m: Double)] {
        var out: [(x: Double, y: Double, m: Double)] = []
        var b = StageMoment.kmBeadM
        while b < g.length {
            if g.vis[g.index(b)] { let q = g.at(b); out.append((q.x, q.y, b)) }
            b += StageMoment.kmBeadM
        }
        return out
    }
    /// An arrow each time more than 240 m have gathered: the point's index.
    public static func arrows(_ g: MarkSeg) -> [Int] {
        var out: [Int] = [], acc = 0.0
        guard g.n > 2 else { return out }
        for j in 1..<(g.n - 1) {
            acc += g.m[j] - g.m[j - 1]
            if acc > StageMoment.arrowM && g.vis[j] { acc = 0; out.append(j) }
        }
        return out
    }
    /// Night: a light every `beadPx / s * pw` metres-in-points; `s` the view's scale (points per metre), `pw` the pinch factor.
    public static func night(_ g: MarkSeg, s: Double, pw: Double) -> [(x: Double, y: Double, cls: Int)] {
        let step = StageMoment.beadPx / s * pw
        var out: [(x: Double, y: Double, cls: Int)] = []
        guard step > 0 else { return out }
        var t = 0.0
        while t <= g.length {
            let j = g.index(t)
            if g.vis[j] { let q = g.at(t); out.append((q.x, q.y, g.cls[min(j, g.n - 1)])) }
            t += step
        }
        return out
    }
}

/// The four names on the far picture (A-018): centred on their point, a name and a height under it, never one over another
/// (the data's order wins; a name that would touch one already placed is left out). Sizes are measured by the caller.
public enum StageNames {
    public struct Placed: Sendable, Equatable {
        public let index: Int
        public let x: Double, y: Double       // the centre, in screen points
        public let w: Double, h: Double
    }
    public static func layout(_ names: [PeakContract.Name], place: PicturePlace, pad: Double,
                              measure: (PeakContract.Name) -> (w: Double, h: Double), reserved: [StageGeo.Box] = []) -> [Placed] {
        var taken = reserved, out: [Placed] = []
        for (i, n) in names.enumerated() {
            let q = place.on(n.x, n.y), s = measure(n)
            let box = StageGeo.Box(l: q.x - s.w / 2 - pad, t: q.y - s.h / 2 - pad, r: q.x + s.w / 2 + pad, b: q.y + s.h / 2 + pad)
            if StageGeo.clashes(box, taken) { continue }
            taken.append(box)
            out.append(Placed(index: i, x: q.x, y: q.y, w: s.w, h: s.h))
        }
        return out
    }
}
