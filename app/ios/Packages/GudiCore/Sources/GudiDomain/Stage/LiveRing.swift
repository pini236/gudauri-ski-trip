import Foundation

/// The far ground round the live mountain (Android's `LiveRing`, `assets/redesign/live/ring.json`, schema 2): real heights in two
/// grids, an inner one (300 m cells) and an outer one (1,400 m), under the height model's box, bent to it over its last 1,500 m
/// (the designer's step 4). Pure: the file's heights arrive already inflated (the app target does the zlib), the shadows are marched
/// here. Y up, z south, row 0 of a grid north.
public final class LiveRing: @unchecked Sendable {
    public struct Grid: Sendable {
        public let x0: Float, y0: Float, cell: Float
        public let nx: Int, ny: Int
        public let h: [Int16]
        public init(x0: Float, y0: Float, cell: Float, nx: Int, ny: Int, h: [Int16]) { self.x0 = x0; self.y0 = y0; self.cell = cell; self.nx = nx; self.ny = ny; self.h = h }
        public var x1: Float { x0 + Float(nx - 1) * cell }
        public var y1: Float { y0 + Float(ny - 1) * cell }
        public func inside(_ x: Float, _ y: Float) -> Bool { x >= x0 && x <= x1 && y >= y0 && y <= y1 }
        /// Bilinear, clamped to the edge.
        public func at(_ x: Float, _ y: Float) -> Float {
            // a NaN or infinite point must not reach Int(): it traps (GUDI-IOS-4, I-57)
            let fx = x.isFinite ? x : x0, fy = y.isFinite ? y : y0
            let c = min(max((fx - x0) / cell, 0), Float(nx) - 1.0001), r = min(max((fy - y0) / cell, 0), Float(ny) - 1.0001)
            let c0 = Int(c), r0 = Int(r), fc = c - Float(c0), fr = r - Float(r0), i = r0 * nx + c0
            let a = Float(h[i]) * (1 - fc) + Float(h[i + 1]) * fc, b = Float(h[i + nx]) * (1 - fc) + Float(h[i + nx + 1]) * fc
            return a * (1 - fr) + b * fr
        }
    }

    public static let stride = 6
    /// How far under the mesh the inner ring lies where the model is over it (metres).
    public static let under: Float = 3
    /// The model's last metres, bent to the ring's heights.
    public static let bendM: Float = 1500
    public static let bandHandover: Float = 400
    /// Where the model's shader hands its maps over to the band (metres inside the edge).
    public static let seamIn: Float = 600
    public static let underInner: Float = 30
    public static let shadowMs = 150.0

    /// x, y, z and the normal, for every vertex: the inner grid's first, then the outer's.
    public let vertices: [Float]
    public let indices: [UInt32]
    /// Half the ring's side: its last 5 km go into the air.
    public let half: Float
    public let inner: Grid, outer: Grid
    /// The relief map's box over the inner ring: x0, y0, x1, y1.
    public let reliefBox: [Float]
    /// The model's box: x0, y0, x1, y1.
    public let model: [Float]
    public let seam: Bool
    private let elev: @Sendable (Float, Float) -> Float
    public private(set) var outerShadowOff = false
    public var points: Int { vertices.count / Self.stride }

    init(vertices: [Float], indices: [UInt32], half: Float, inner: Grid, outer: Grid, reliefBox: [Float], model: [Float], seam: Bool, elev: @escaping @Sendable (Float, Float) -> Float) {
        self.vertices = vertices; self.indices = indices; self.half = half; self.inner = inner; self.outer = outer
        self.reliefBox = reliefBox; self.model = model; self.seam = seam; self.elev = elev
    }

    /// The heights of a grid as the file packs them: little-endian int16, row by row, each value after the first of a row the
    /// difference from the one before it. `raw` is the inflated bytes.
    public static func heights(raw: [UInt8], nx: Int, ny: Int) -> [Int16]? {
        guard raw.count == nx * ny * 2 else { return nil }
        var h = [Int16](repeating: 0, count: nx * ny)
        for j in 0..<ny {
            var v: Int32 = 0
            for i in 0..<nx {
                let k = j * nx + i
                let d = Int32(Int16(bitPattern: UInt16(raw[k * 2]) | UInt16(raw[k * 2 + 1]) << 8))
                v = i == 0 ? d : v + d
                h[k] = Int16(truncatingIfNeeded: v)
            }
        }
        return h
    }

    /// How far (x, y) is inside the model's edge (metres; below 0 outside it).
    public func inward(_ x: Float, _ y: Float) -> Float { min(min(x - model[0], model[2] - x), min(y - model[1], model[3] - y)) }

    /// The model's height bent to the ring's over its last `bendM` metres: at the edge the two are one height.
    public func bent(_ x: Float, _ y: Float, _ h: Float) -> Float {
        if !seam { return h }
        let d = inward(x, y)
        if d >= Self.bendM || d < 0 { return h }
        let t = 1 - d / Self.bendM, w = t * t * (3 - 2 * t)
        return h + (inner.at(x, y) - h) * w
    }

    /// A copy of the model's interleaved vertices (`stride` floats, y second) with the last metres bent.
    public func bend(_ v: [Float], stride s: Int) -> [Float] {
        var o = v
        for k in 0..<(v.count / s) { let i = k * s; o[i + 1] = bent(v[i], v[i + 2], v[i + 1]) }
        return o
    }

    /// The ground's height at a point: the model in its box, then the inner grid, then the outer one.
    public func ground(_ x: Float, _ y: Float) -> Float {
        if x > model[0] && x < model[2] && y > model[1] && y < model[3] { return bent(x, y, elev(x, y)) }
        return inner.inside(x, y) ? inner.at(x, y) : outer.at(x, y)
    }

    /// The cast shadow at every vertex for the sun in `dir` (x east, y up, z south): 0 in the sun, 1 in the shade, softened 1 2 1.
    /// The inner ring first; the outer one only while the whole stays within `budgetMs`, otherwise it has none from then on.
    public func shadows(dir: SIMD3<Float>, budgetMs: Double = shadowMs) -> [Float] {
        let t0 = ProcessInfo.processInfo.systemUptime
        var out = [Float](repeating: 0, count: points)
        if dir.y <= 0 { return [Float](repeating: 1, count: points) }
        let horiz = max((dir.x * dir.x + dir.z * dir.z).squareRoot(), 1e-4)
        let ux = dir.x / horiz, uz = dir.z / horiz, rise = dir.y / horiz
        func march(_ k: Int, _ base: Float) {
            let x = vertices[k * Self.stride], z = vertices[k * Self.stride + 2]
            if inward(x, z) > 2 * inner.cell { return }   // under the model: hidden, but for two cells in
            let h0 = ground(x, z) + 3
            var s: Float = 0, dd = base
            while dd < 24_000 {
                let ray = h0 + rise * dd
                if ray > 5200 { break }
                let over = ground(x + ux * dd, z + uz * dd) - ray
                if over > 0 { s = max(s, min(over / 30, 1)); if s >= 1 { break } }
                dd += base * (1 + dd / 6000)
            }
            out[k] = s
        }
        let ni = inner.nx * inner.ny
        for k in 0..<ni { march(k, inner.cell / 2) }
        out.replaceSubrange(0..<ni, with: LiveLight.soften(Array(out[0..<ni]), nx: inner.nx, ny: inner.ny))
        if !outerShadowOff {
            let deadline = t0 + budgetMs / 1000
            var k = ni
            while k < points {
                march(k, outer.cell / 2); k += 1
                if ProcessInfo.processInfo.systemUptime > deadline { outerShadowOff = true; break }
            }
            if outerShadowOff { for i in ni..<points { out[i] = 0 } }
            else { out.replaceSubrange(ni..<points, with: LiveLight.soften(Array(out[ni..<points]), nx: outer.nx, ny: outer.ny)) }
        }
        return out
    }

    private static func place(_ g: Grid, _ ys: [Float], _ v: inout [Float], at: Int) {
        let nx = g.nx, ny = g.ny, cell = g.cell
        for j in 0..<ny { for i in 0..<nx {
            let k = j * nx + i
            let i0 = max(i - 1, 0), i1 = min(i + 1, nx - 1), j0 = max(j - 1, 0), j1 = min(j + 1, ny - 1)
            let sx = (ys[j * nx + i1] - ys[j * nx + i0]) / (cell * Float(i1 - i0)), sz = (ys[j1 * nx + i] - ys[j0 * nx + i]) / (cell * Float(j1 - j0))
            let l = (sx * sx + 1 + sz * sz).squareRoot(), o = (at + k) * stride
            v[o] = g.x0 + Float(i) * cell; v[o + 1] = ys[k]; v[o + 2] = g.y0 + Float(j) * cell
            v[o + 3] = -sx / l; v[o + 4] = 1 / l; v[o + 5] = -sz / l
        } }
    }

    /// The mesh round the height model's box (`model`: x0, y0, x1, y1), whose height at a point is `elev`: an inner vertex keeps its
    /// own height, 3 m lower where the model is over it; an inner cell well inside the model is left out; an outer vertex inside the
    /// inner ring lies 30 m under it, and an outer cell two inner cells inside the inner ring is left out.
    public static func build(inner gi: Grid, outer go: Grid, reliefBox: [Float], model m: [Float], seam: Bool = true, elev: @escaping @Sendable (Float, Float) -> Float) -> LiveRing {
        let x0 = m[0], y0 = m[1], x1 = m[2], y1 = m[3]
        func inModel(_ x: Float, _ y: Float, _ mg: Float) -> Bool { x > x0 + mg && x < x1 - mg && y > y0 + mg && y < y1 - mg }
        var yi = [Float](repeating: 0, count: gi.nx * gi.ny)
        for j in 0..<gi.ny { for i in 0..<gi.nx {
            let x = gi.x0 + Float(i) * gi.cell, y = gi.y0 + Float(j) * gi.cell, hh = Float(gi.h[j * gi.nx + i])
            if seam { yi[j * gi.nx + i] = hh - (inModel(x, y, 0) ? under : 0) }
            else if inModel(x, y, 0) { yi[j * gi.nx + i] = elev(x, y) - 25 }
            else {
                let cx = min(max(x, x0), x1), cy = min(max(y, y0), y1)
                let w = min(max(((x - cx) * (x - cx) + (y - cy) * (y - cy)).squareRoot() / 900, 0), 1)
                yi[j * gi.nx + i] = elev(cx, cy) * (1 - w) + hh * w
            }
        } }
        func innerY(_ x: Float, _ y: Float) -> Float {
            let c = min(max((x.isFinite ? x - gi.x0 : 0) / gi.cell, 0), Float(gi.nx) - 1.0001), r = min(max((y.isFinite ? y - gi.y0 : 0) / gi.cell, 0), Float(gi.ny) - 1.0001)
            let c0 = Int(c), r0 = Int(r), fc = c - Float(c0), fr = r - Float(r0), k = r0 * gi.nx + c0
            return (yi[k] * (1 - fc) + yi[k + 1] * fc) * (1 - fr) + (yi[k + gi.nx] * (1 - fc) + yi[k + gi.nx + 1] * fc) * fr
        }
        var yo = [Float](repeating: 0, count: go.nx * go.ny)
        for j in 0..<go.ny { for i in 0..<go.nx {
            let x = go.x0 + Float(i) * go.cell, y = go.y0 + Float(j) * go.cell
            yo[j * go.nx + i] = gi.inside(x, y) ? innerY(x, y) - underInner : Float(go.h[j * go.nx + i])
        } }
        let ni = gi.nx * gi.ny
        var v = [Float](repeating: 0, count: (ni + go.nx * go.ny) * stride)
        place(gi, yi, &v, at: 0); place(go, yo, &v, at: ni)
        var idx = [UInt32]()
        idx.reserveCapacity(48_000 * 3)
        for j in 0..<(gi.ny - 1) { for i in 0..<(gi.nx - 1) {
            let x = gi.x0 + Float(i) * gi.cell, y = gi.y0 + Float(j) * gi.cell
            if inModel(x, y, gi.cell) && inModel(x + gi.cell, y + gi.cell, gi.cell) { continue }
            let a = UInt32(j * gi.nx + i), b = a + 1, c = a + UInt32(gi.nx), d = c + 1
            idx += [a, c, b, b, c, d]
        } }
        let mm = 2 * gi.cell
        func inInner(_ x: Float, _ y: Float) -> Bool { x > gi.x0 + mm && x < gi.x1 - mm && y > gi.y0 + mm && y < gi.y1 - mm }
        for j in 0..<(go.ny - 1) { for i in 0..<(go.nx - 1) {
            let x = go.x0 + Float(i) * go.cell, y = go.y0 + Float(j) * go.cell
            if inInner(x, y) && inInner(x + go.cell, y + go.cell) { continue }
            let a = UInt32(ni + j * go.nx + i), b = a + 1, c = a + UInt32(go.nx), d = c + 1
            idx += [a, c, b, b, c, d]
        } }
        return LiveRing(vertices: v, indices: idx, half: Float(go.nx - 1) * go.cell / 2, inner: gi, outer: go, reliefBox: reliefBox, model: m, seam: seam, elev: elev)
    }
}
