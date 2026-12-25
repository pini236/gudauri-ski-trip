import SwiftUI
import UIKit
import CoreGraphics
import GudiData
import GudiDomain

/// The one drawing of the day for sharing (board L11): the picture (4:5, `still`), the video's frames (9:16) and the live card
/// all call `draw`, so what is seen is what is written. Core Graphics with a top-left origin (the caller flips a bitmap
/// context). The day's lines of light fill in on `now` (the day's clock); `Int64.max` draws the whole day.
/// No coordinates as text, no fall, no off-piste (its stretches are not drawn), no place name, no user name.
/// Android's `StoryVideo.Frame`.
struct ShareScene: @unchecked Sendable {
    struct Words: Sendable {
        var title: String?
        var numbers: [(value: String, label: String)]
        var site: String
        var place: String
    }

    let paint: DayPaint.Day
    let hide: [(Int64, Int64)]
    let night: Bool
    let words: Words
    let rtl: Bool
    let w: CGFloat, h: CGFloat
    let pin: (x: Float, y: Float)?
    let mountain: PaintedMountain?

    private let u: CGFloat
    private let ramp: [UInt32]
    private let fit: [CGFloat]                  // x0, y1, k, ox, oy (from above)
    private let onMountain: [[Float]]
    private let liftsOn: [[Float]]
    private let place: (k: Float, ox: Float, oy: Float)?
    private let backdrop: CGImage?
    private let pinOn: (x: Float, y: Float)?

    init(paint: DayPaint.Day, hide: [(Int64, Int64)], night: Bool, words: Words, rtl: Bool, w: CGFloat, h: CGFloat,
         pin: (x: Float, y: Float)? = nil, mountain: PaintedMountain? = nil) {
        self.paint = paint; self.hide = hide; self.night = night; self.words = words; self.rtl = rtl; self.w = w; self.h = h
        self.pin = pin; self.mountain = mountain
        u = w / 318
        ramp = night ? DayPaint.night : DayPaint.day
        var x0 = Float.greatestFiniteMagnitude, x1 = -Float.greatestFiniteMagnitude
        var y0 = Float.greatestFiniteMagnitude, y1 = -Float.greatestFiniteMagnitude
        func take(_ x: Float, _ y: Float) { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) }
        for l in paint.lines { for i in 0..<(l.xy.count / 2) { take(l.xy[i * 2], l.xy[i * 2 + 1]) } }
        for c in paint.lifts { take(c[0], c[1]); take(c[2], c[3]) }
        if x0 > x1 { x0 = 0; x1 = 1; y0 = 0; y1 = 1 }
        let pad = 22 * (w / 318), area = h - 70 * (w / 318)
        let k = min((w - pad * 2) / CGFloat(max(x1 - x0, 1)), (area - pad * 2) / CGFloat(max(y1 - y0, 1)))
        fit = [CGFloat(x0), CGFloat(y1), k, (w - CGFloat(x1 - x0) * k) / 2, pad + (area - pad * 2 - CGFloat(y1 - y0) * k) / 2]
        if let m = mountain {
            onMountain = paint.lines.map { OnMountain.project(m.view, elev: m.elev, xy: $0.xy, up: 2) }
            liftsOn = paint.lifts.map { c in
                var xy = [Float](repeating: 0, count: 18)
                for i in 0...8 { let t = Float(i) / 8; xy[i * 2] = c[0] + (c[2] - c[0]) * t; xy[i * 2 + 1] = c[1] + (c[3] - c[1]) * t }
                return OnMountain.project(m.view, elev: m.elev, xy: xy, up: 12)
            }
            let pl = OnMountain.place(vw: m.vw, vh: m.vh, projected: onMountain, w: Float(w), h: Float(h), pad: Float(34 * (w / 318)), area: Float(h - 120 * (w / 318)))
            place = pl
            pinOn = pin.flatMap { p in let q = OnMountain.project(m.view, elev: m.elev, xy: [p.x, p.y], up: 2); return q[0].isNaN ? nil : (q[0], q[1]) }
            // the picture placed once, so a video frame only copies it
            let rect = CGRect(x: CGFloat(pl.ox), y: CGFloat(pl.oy), width: CGFloat(m.vw * pl.k), height: CGFloat(m.vh * pl.k))
            backdrop = Self.bake(m.image, w: Int(w), h: Int(h), rect: rect)
        } else {
            onMountain = []; liftsOn = []; place = nil; backdrop = nil; pinOn = nil
        }
    }

    private static func bake(_ img: CGImage, w: Int, h: Int, rect: CGRect) -> CGImage? {
        guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        c.interpolationQuality = .high
        c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)
        // an image draws upside down in a flipped context: flip it inside its own rect
        c.saveGState(); c.translateBy(x: rect.minX, y: rect.maxY); c.scaleBy(x: 1, y: -1)
        c.draw(img, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height)); c.restoreGState()
        return c.makeImage()
    }

    private func hidden(_ t: Int64) -> Bool { hide.contains { t >= $0.0 && t <= $0.1 } }
    private func rgb(_ v: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
    }

    /// One frame, in a context with a top-left origin of size `w` by `h`.
    func draw(_ c: CGContext, now: Int64) {
        c.saveGState(); defer { c.restoreGState() }
        c.setLineCap(.round); c.setLineJoin(.round)
        if let bd = backdrop, let pl = place {
            // the baked picture is upright already: a flipped context draws images upside down, so flip it back around its box
            c.saveGState(); c.translateBy(x: 0, y: h); c.scaleBy(x: 1, y: -1)
            c.draw(bd, in: CGRect(x: 0, y: 0, width: w, height: h)); c.restoreGState()
            drawOnMountain(c, now, pl)
            drawWords(c); return
        }
        drawFromAbove(c, now)
        drawWords(c)
    }

    private func light(_ c: CGContext, _ band: Int, _ width: CGFloat, _ pass: Int) {
        if pass == 0 { c.setStrokeColor(rgb(night ? DayPaint.caseNight : DayPaint.caseDay, 0.9)); c.setLineWidth(5.2 * u) }
        else { c.setStrokeColor(rgb(ramp[min(max(band, 0), ramp.count - 1)])); c.setLineWidth(3 * u) }
    }

    private func stroke(_ c: CGContext, _ a: CGPoint, _ b: CGPoint) { c.beginPath(); c.move(to: a); c.addLine(to: b); c.strokePath() }

    private func dotted(_ c: CGContext) {
        c.setStrokeColor(rgb(night ? 0xB8C4D6 : 0x22303F, 0.8)); c.setLineWidth(1.4 * u); c.setLineDash(phase: 0, lengths: [0.01, 4 * u])
    }

    /// 0...1: how much of a lift ride has happened at `now` (the line draws from the bottom station up).
    private func liftFraction(_ i: Int, _ now: Int64) -> Double {
        guard paint.liftT.indices.contains(i), paint.liftT[i].count >= 2 else { return 1 }
        let t0 = paint.liftT[i][0], t1 = paint.liftT[i][1]
        if now >= t1 || t1 <= t0 { return 1 }
        return min(max(Double(now - t0) / Double(t1 - t0), 0), 1)
    }

    private func drawOnMountain(_ c: CGContext, _ now: Int64, _ pl: (k: Float, ox: Float, oy: Float)) {
        let k = CGFloat(pl.k), ox = CGFloat(pl.ox), oy = CGFloat(pl.oy)
        c.saveGState(); dotted(c)
        for (i, l) in liftsOn.enumerated() {
            if (paint.liftT.indices.contains(i) ? paint.liftT[i][0] : Int64.min) > now { continue }
            let f = liftFraction(i, now)
            let n = l.count / 2 - 1
            for j in 0..<max(n, 0) where !(l[j * 2].isNaN || l[j * 2 + 2].isNaN) {
                let a = Double(j) / Double(n), b = Double(j + 1) / Double(n)
                if a >= f { break }
                let e = b <= f ? 1.0 : (f - a) / (b - a)
                let ax = ox + CGFloat(l[j * 2]) * k, ay = oy + CGFloat(l[j * 2 + 1]) * k
                let bx = ox + CGFloat(l[j * 2 + 2]) * k, by = oy + CGFloat(l[j * 2 + 3]) * k
                stroke(c, CGPoint(x: ax, y: ay), CGPoint(x: ax + (bx - ax) * e, y: ay + (by - ay) * e))
            }
        }
        c.restoreGState()
        for pass in 0..<2 {
            for (li, l) in paint.lines.enumerated() where l.band.count >= 2 && li < onMountain.count {
                let q = onMountain[li]
                for i in 0..<(l.band.count - 1) {
                    if l.t[i + 1] > now || hidden(l.t[i]) || hidden(l.t[i + 1]) || q[i * 2].isNaN || q[i * 2 + 2].isNaN { continue }
                    light(c, l.band[i], 3 * u, pass)
                    stroke(c, CGPoint(x: ox + CGFloat(q[i * 2]) * k, y: oy + CGFloat(q[i * 2 + 1]) * k), CGPoint(x: ox + CGFloat(q[i * 2 + 2]) * k, y: oy + CGFloat(q[i * 2 + 3]) * k))
                }
            }
        }
        if let p = pinOn, now == Int64.max { dot(c, CGPoint(x: ox + CGFloat(p.x) * k, y: oy + CGFloat(p.y) * k)) }
    }

    private func drawFromAbove(_ c: CGContext, _ now: Int64) {
        c.setFillColor(rgb(night ? 0x13233A : 0xE8EEF5)); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        func x(_ v: Float) -> CGFloat { fit[3] + (CGFloat(v) - fit[0]) * fit[2] }
        func y(_ v: Float) -> CGFloat { fit[4] + (fit[1] - CGFloat(v)) * fit[2] }
        c.saveGState(); dotted(c)
        for (i, l) in paint.lifts.enumerated() {
            if (paint.liftT.indices.contains(i) ? paint.liftT[i][0] : Int64.min) > now { continue }
            let f = CGFloat(liftFraction(i, now))
            let ax = x(l[0]), ay = y(l[1]), bx = x(l[2]), by = y(l[3])
            stroke(c, CGPoint(x: ax, y: ay), CGPoint(x: ax + (bx - ax) * f, y: ay + (by - ay) * f))
        }
        c.restoreGState()
        for pass in 0..<2 {
            for l in paint.lines where l.band.count >= 2 {
                for i in 0..<(l.band.count - 1) {
                    if l.t[i + 1] > now || hidden(l.t[i]) || hidden(l.t[i + 1]) { continue }
                    light(c, l.band[i], 3 * u, pass)
                    stroke(c, CGPoint(x: x(l.xy[i * 2]), y: y(l.xy[i * 2 + 1])), CGPoint(x: x(l.xy[i * 2 + 2]), y: y(l.xy[i * 2 + 3])))
                }
            }
        }
        if let p = pin, now == Int64.max { dot(c, CGPoint(x: x(p.x), y: y(p.y))) }
    }

    private func dot(_ c: CGContext, _ at: CGPoint) {
        let r = 4.6 * u
        c.setFillColor(rgb(0xFFFFFF)); c.fillEllipse(in: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
        c.setStrokeColor(rgb(0xE0246E)); c.setLineWidth(2.2 * u); c.strokeEllipse(in: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
    }

    // MARK: the words

    private func attrs(_ text: String, _ size: CGFloat, _ weight: CGFloat, _ color: UIColor, tabular: Bool = false) -> [NSAttributedString.Key: Any] {
        let script = FontScript.runs(text).first?.script ?? .heebo
        return [.font: GudiFace.uiFont(script, size: size, weight: weight, tabular: tabular), .foregroundColor: color]
    }

    private func width(_ s: String, _ size: CGFloat, _ weight: CGFloat, tabular: Bool = false) -> CGFloat {
        (s as NSString).size(withAttributes: attrs(s, size, weight, .white, tabular: tabular)).width
    }

    private func text(_ s: String, at x: CGFloat, baseline: CGFloat, size: CGFloat, weight: CGFloat, color: UIColor, right: Bool, tabular: Bool = false) -> CGFloat {
        let a = attrs(s, size, weight, color, tabular: tabular)
        let sz = (s as NSString).size(withAttributes: a)
        let font = a[.font] as! UIFont
        let px = right ? x - sz.width : x
        (s as NSString).draw(at: CGPoint(x: px, y: baseline - font.ascender), withAttributes: a)
        return sz.width
    }

    /// The veil and the words over it: the kind of day, the numbers, "Gudi" and the place.
    private func drawWords(_ c: CGContext) {
        let veilTop = h - 190.0 / 398.0 * h
        let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [rgb(0x080E1C, 0), rgb(0x080E1C, 0.86), rgb(0x080E1C, 0.86)] as CFArray, locations: [0, 0.62, 1])!
        c.saveGState(); c.clip(to: CGRect(x: 0, y: veilTop, width: w, height: h - veilTop))
        c.drawLinearGradient(grad, start: CGPoint(x: 0, y: veilTop), end: CGPoint(x: 0, y: h), options: []); c.restoreGState()
        UIGraphicsPushContext(c); defer { UIGraphicsPopContext() }
        let left = 16 * u, right = w - 16 * u
        let start = rtl ? right : left
        let foot = h - 14 * u
        let white = UIColor.white, soft = UIColor(white: 1, alpha: 0.85)
        _ = text(words.site, at: left, baseline: foot, size: 11.5 * u, weight: 400, color: soft, right: false)
        _ = text(words.place, at: right, baseline: foot, size: 11.5 * u, weight: 400, color: soft, right: true)
        let capY = foot - 11.5 * u - 8 * u
        let numY = capY - 11 * u - 2 * u
        // words longer than the picture (Georgian) are drawn smaller; what fits is not touched
        let room = right - left, gap = 18 * u
        let row = words.numbers.reduce(-gap) { $0 + max(width($1.value, 27 * u, 300, tabular: true), width($1.label, 11 * u, 400)) + gap }
        let k = row > room ? room / row : 1
        var cx = start
        for (v, l) in words.numbers {
            let wv = text(v, at: cx, baseline: numY, size: 27 * u * k, weight: 300, color: white, right: rtl, tabular: true)
            let wl = text(l, at: cx, baseline: capY, size: 11 * u * k, weight: 400, color: soft, right: rtl)
            let step = max(wv, wl) + gap * k
            cx += rtl ? -step : step
        }
        if let t = words.title {
            let long = width(t, 25 * u, 700)
            _ = text(t, at: start, baseline: numY - 27 * u - 8 * u, size: long > room ? 25 * u * room / long : 25 * u, weight: 700, color: white, right: rtl)
        }
    }

    // MARK: still and card

    /// The picture (L11, 4:5), rendered on the phone: 1080 by 1350.
    func still() -> UIImage {
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { r in draw(r.cgContext, now: Int64.max) }
    }
}

/// The scene live in a card: the same `draw`, scaled to the card (the video's own 720 by 1280 grid).
struct ShareSceneView: View {
    let scene: ShareScene
    let now: Int64
    var body: some View {
        Canvas { ctx, size in
            ctx.withCGContext { cg in
                cg.scaleBy(x: size.width / scene.w, y: size.height / scene.h)
                scene.draw(cg, now: now)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}
