import SwiftUI
import GudiDomain

/// A puff of particles from one point (Android `Burst.kt`, the prototype's `FX.burst`): paper dust when a throw lands, red ink and
/// lines when Assaf hits. Points, closed-form motion (drag and gravity), at most 90 circles or short lines, one `Canvas` that redraws
/// only while the puff lives. Not drawn with Reduce Motion.
struct YanivBurstSpec {
    var n: Int, speed: Double, g: Double = 380, drag: Double = 1.6, life: Double = 0.8, r: Double = 2.4, a: Double = 0.95
    var cols: [Color], dir: Double? = nil, spread: Double = 1, w: Double = 0, h: Double = 0, lines = false

    /// The prototype's puffs (game.js): a throw's paper dust, Assaf's lines and ink.
    static let dust = YanivBurstSpec(n: 6, speed: 70, g: 120, life: 0.4, a: 0.5, cols: [YanivStyle.cream], dir: -1.57, spread: 0.5, w: 70)
    static let assafLines = YanivBurstSpec(n: 40, speed: 640, g: 0, drag: 3.2, life: 0.42, r: 2.4, cols: [YanivStyle.cream, Color(rgb: 0xFFB4A6)], lines: true)
    static let assafInk = YanivBurstSpec(n: 46, speed: 380, g: 520, life: 0.9, r: 3.2, cols: [YanivStyle.red, YanivStyle.red, YanivStyle.redDeep, YanivStyle.cream], w: 210, h: 70)
}

struct YanivBurst: View {
    /// A new value plays the puff (the value it has when first shown does not).
    let trigger: String?
    /// The puff's centre in this view's points, and each spec with its offset from it.
    let at: CGPoint
    let specs: [(YanivBurstSpec, CGPoint)]
    var delay: Double = 0
    var off = false

    private struct Part { var x0, y0, vx, vy, r, life: Double; var spec: Int; var col: Color }
    @State private var parts: [Part] = []
    @State private var start: Date?

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: start == nil)) { tl in
            Canvas { ctx, _ in
                guard let start else { return }
                let tt = tl.date.timeIntervalSince(start) - delay
                guard tt >= 0 else { return }
                for p in parts where tt < p.life {
                    let sp = specs[p.spec].0
                    let d = sp.drag, g = sp.g, e = exp(-d * tt)
                    // dv/dt = g - d v: v = g/d + (v0 - g/d) e^(-dt); x = v0 (1 - e^(-dt)) / d
                    let x = at.x + p.x0 + p.vx * (1 - e) / d
                    let y = at.y + p.y0 + g / d * tt + (p.vy - g / d) * (1 - e) / d
                    let kk = 1 - tt / p.life
                    let alpha = min(1, max(0, min(1, kk * 1.6) * sp.a))
                    if sp.lines {
                        let lx = p.vx * e * 0.05, ly = (g / d + (p.vy - g / d) * e) * 0.05
                        var path = Path(); path.move(to: CGPoint(x: x, y: y)); path.addLine(to: CGPoint(x: x - lx, y: y - ly))
                        ctx.stroke(path, with: .color(p.col.opacity(alpha)), style: StrokeStyle(lineWidth: p.r, lineCap: .round))
                    } else {
                        let rr = p.r * (0.5 + kk * 0.5)
                        ctx.fill(Path(ellipseIn: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2)), with: .color(p.col.opacity(alpha)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { _, v in
            guard let v, !off else { return }
            play(v)
        }
    }

    private func play(_ key: String) {
        var rnd = SplitMix(seed: UInt64(bitPattern: Int64(key.hashValue)))
        var out: [Part] = []
        for (si, (sp, d)) in specs.enumerated() {
            for i in 0..<sp.n where out.count < 90 {
                let ang = sp.dir.map { $0 + (rnd.unit() - 0.5) * 6.283 * sp.spread } ?? rnd.unit() * 6.283
                let s = sp.speed * (0.35 + rnd.unit() * 0.65)
                out.append(Part(x0: d.x + (rnd.unit() - 0.5) * sp.w, y0: d.y + (rnd.unit() - 0.5) * sp.h,
                                vx: cos(ang) * s, vy: sin(ang) * s, r: sp.r * (0.5 + rnd.unit()), life: sp.life * (0.6 + rnd.unit() * 0.6),
                                spec: si, col: sp.cols[i % sp.cols.count]))
            }
        }
        parts = out
        let begun = Date.now
        start = begun
        let total = delay + (specs.map { $0.0.life }.max() ?? 0) * 1.2
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Int(total * 1000) + 50))
            if start == begun { start = nil }
        }
    }
}

/// A small seeded generator, so a puff is the same each time it plays from the same key.
private struct SplitMix {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
