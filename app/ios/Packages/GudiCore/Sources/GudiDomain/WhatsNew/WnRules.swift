import Foundation
import GudiData

/// The run shelf lenses of WN (`WN3` to `WN7`): new this season (the six announced items), night runs, snow guns.
public enum WnLens: String, Sendable, CaseIterable { case new, night, snow }

/// The pure rules of the map and the cards of "new this season" (WN3 to WN9, WN18), a port of Android's
/// `whatsnew/WnRules.kt` run on the same data files: the shelf lenses' contents and order, the cards' numbers (MTA only,
/// never from a line), and the "new" mark's anchor, slide and merge rule.
public enum WnRules {
    /// shelf keys of the WN cards: "wn:<item id>"; every other shelf key is a piste key
    public static let prefix = "wn:"
    public static let mtaMapURL = "https://mta.ski/en/resorts/gudauri-kobi/maps"
    public static let camsURL = "https://mta.ski/en/resorts/gudauri-kobi#webcams"
    public static let beforeID = "before-you-go"
    /// the Kobi run the Kobi-face items move to
    public static let kobiRun = "Kobi"
    /// the six announced items first, then the two not announced (WN3)
    public static let newOrder = ["tatra-3", "kobi-3", "tbars", "carpet", "night", "snow", "kobi-2", "new-goodaura-3"]
    /// "new this season" is the shelf's first chip until this day (ISO); after it, after the snow chip
    public static let firstUntil = "2027-02-01"

    /// A tap near an approximate line (decision 110, Android's `WnRules.approxWins`): the approximate line wins only when it is
    /// strictly nearer the finger than the real run the stage would choose there and the lift station a tap would open; a tie
    /// goes to the real one. Distances in screen points; nil where nothing is within the tap radius. Tatra 3 runs between Tatra 1
    /// and 2, so any other order would leave a real run unselectable.
    public static func approxWins(approx: Double?, run: Double?, station: Double?) -> Bool {
        guard let a = approx else { return false }
        return (run.map { a < $0 } ?? true) && (station.map { a < $0 } ?? true)
    }

    /// The tap radius of an approximate line, in screen points (the live stage's run radius).
    public static let tapRadius: Double = 28

    /// The approximate line nearest a tap within `radius`: its index in `lines` (screen x, y pairs, one list per route; nil
    /// points are off the screen or hidden and break the line) and the distance, or nil.
    public static func approxHit(_ lines: [[(Double, Double)?]], x: Double, y: Double, radius: Double = tapRadius) -> (index: Int, d: Double)? {
        var best: (Int, Double)?
        for (i, l) in lines.enumerated() {
            guard l.count >= 2 else { continue }
            for j in 0..<(l.count - 1) {
                guard let a = l[j], let b = l[j + 1] else { continue }
                let vx = b.0 - a.0, vy = b.1 - a.1
                let t = min(max(((x - a.0) * vx + (y - a.1) * vy) / max(vx * vx + vy * vy, 1e-9), 0), 1)
                let d = hypot(a.0 + t * vx - x, a.1 + t * vy - y)
                if d < radius, d < (best?.1 ?? .infinity) { best = (i, d) }
            }
        }
        return best.map { (index: $0.0, d: $0.1) }
    }

    public static func isWn(_ key: String?) -> Bool { key?.hasPrefix(prefix) == true }
    public static func itemId(_ key: String) -> String { key.hasPrefix(prefix) ? String(key.dropFirst(prefix.count)) : key }
    public static func key(_ itemId: String) -> String { prefix + itemId }

    /// the new chip leads the chips on `today` (ISO date, yyyy-MM-dd)
    public static func newFirst(_ today: String) -> Bool { today < firstUntil }

    /// The shelf keys of a lens, in order. `pistes`: the keys of the named pistes (a ref that is not one is skipped).
    public static func lensKeys(_ d: WhatsNew.Data, _ lens: WnLens, pistes: Set<String>) -> [String] {
        func distinct(_ a: [String]) -> [String] { var seen = Set<String>(); return a.filter { seen.insert($0).inserted } }
        switch lens {
        case .new:
            let shown = d.items.filter { $0.kind != .info }
            let ordered = newOrder.compactMap { id in shown.first { $0.id == id } } + shown.filter { !newOrder.contains($0.id) }
            return ordered.map { key($0.id) }
        case .night:
            // WN5: the new lit route leads, then the lit pistes
            return distinct(d.nightRoutes().compactMap { d.itemForRoute($0.id).map { key($0.id) } }) + distinct(d.nightRefs().filter { pistes.contains($0) })
        case .snow:
            return distinct(d.snowRefs().filter { pistes.contains($0) }) + distinct(d.snowRoutes().compactMap { d.itemForRoute($0.id).map { key($0.id) } })
        }
    }

    /// What a card shows as its number: `text` nil means "at opening" (app.wn_at_opening); never a number from the line.
    public struct Num: Equatable, Sendable { public let text: String?; public let km: Bool }

    /// a run: MTA's km only ("3.0"), or none
    public static func runNum(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> Num {
        Num(text: WhatsNew.mtaKm(item.mtaLenM ?? item.routes.lazy.compactMap { d.route($0)?.mtaLenM }.first), km: true)
    }

    /// a lift: MTA's metres of each of its lifts, as published ("600 · 800"), or none
    public static func liftNum(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> Num {
        var m = item.routes.compactMap { d.route($0)?.mtaLenM }
        if m.isEmpty, let one = item.mtaLenM { m = [one] }
        return Num(text: m.isEmpty ? nil : m.map(String.init).joined(separator: " · "), km: false)
    }

    /// the routes of an item drawn on the map (never the Snow Park T-bar: it is a tag on the old chair line)
    public static func drawnRoutes(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> [WhatsNew.Route] {
        item.routes.compactMap { d.route($0) }.filter(\.drawable)
    }

    /// the lifts an item tags on an existing line (the Snow Park T-bar on the old chair)
    public static func tags(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> [WhatsNew.Route] {
        item.routes.compactMap { d.route($0) }.filter { $0.onLift != nil && $0.replacedBy == nil }
    }

    /// the item's side: true for the Kobi face
    public static func onKobi(_ d: WhatsNew.Data, _ routeId: String) -> Bool { d.itemForRoute(routeId)?.side == "kobi" }

    /// The number on the tiles and the discovery card: only the MTA-announced items (WN00).
    public static func count(_ d: WhatsNew.Data?) -> Int { d?.announcedCount ?? 0 }

    /// Whether the discovery card shows now: once per phone per `rev`, only when something is announced, the mountain is
    /// bare and the first-run flow is over.
    public static func showDiscovery(seenRev: Int, rev: Int, count: Int, mountainBare: Bool, firstRunDone: Bool) -> Bool {
        rev > 0 && count > 0 && seenRev < rev && mountainBare && firstRunDone
    }

    /// What the discovery card's three tiles say (WN2), all from the announced items as published: the new runs' names (in
    /// shelf order), how many new lifts (each route of an announced lift item is one lift: two T-bars and the carpet), whether night
    /// skiing is announced, and MTA's new snowmaking km.
    public struct Discovery: Equatable, Sendable {
        public let runs: [String]
        public let lifts: Int
        public let liftItems: [String]
        public let night: Bool
        public let snowNewKm: Double?
    }

    public static func discovery(_ d: WhatsNew.Data) -> Discovery {
        let ann = newOrder.compactMap { id in d.announced.first { $0.id == id } } + d.announced.filter { !newOrder.contains($0.id) }
        let runs = ann.filter { $0.kind == .run }.map { it in it.routes.lazy.compactMap { d.route($0)?.name }.first ?? it.title("en") }
        let lifts = ann.filter { $0.kind == .lift }
        return Discovery(runs: runs, lifts: lifts.reduce(0) { $0 + max($1.routes.count, 1) }, liftItems: lifts.map(\.id),
                         night: ann.contains { $0.kind == .night }, snowNewKm: ann.first { $0.kind == .snow }?.extra["snowNewKm"])
    }

    /// "20.12" from "2026-12-20" (the before-you-go card's opening tile); nil for anything else.
    public static func dayMonth(_ iso: String?) -> String? {
        guard let p = iso?.split(separator: "-"), p.count == 3, p[0].count == 4, let m = Int(p[1]), let dd = Int(p[2]),
              (1...12).contains(m), (1...31).contains(dd) else { return nil }
        return "\(dd).\(m)"
    }

    /// A km figure as published: "7.5", "12", never more than one decimal.
    public static func km(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v)
    }

    public static func before(_ d: WhatsNew.Data?) -> WhatsNew.Item? { d?.item(beforeID).flatMap { $0.kind == .info ? $0 : nil } }

    // ---- geometry helpers (screen points; the line itself is never measured for the user)

    /// The point at `f` (0 to 1) along a polyline `xy` (x, y pairs), by the cumulative distance in the same units.
    /// Used only to place the mark; no number from it is shown anywhere.
    public static func along(_ xy: [Float], _ f: Float) -> (Float, Float)? {
        let n = xy.count / 2
        guard n > 0 else { return nil }
        if n == 1 { return (xy[0], xy[1]) }
        var total: Float = 0
        for i in 0..<(n - 1) { total += hypotf(xy[i * 2 + 2] - xy[i * 2], xy[i * 2 + 3] - xy[i * 2 + 1]) }
        var want = total * min(max(f, 0), 1)
        for i in 0..<(n - 1) {
            let s = hypotf(xy[i * 2 + 2] - xy[i * 2], xy[i * 2 + 3] - xy[i * 2 + 1])
            if want <= s || i == n - 2 {
                let t: Float = s < 1e-6 ? 0 : min(max(want / s, 0), 1)
                return (xy[i * 2] + (xy[i * 2 + 2] - xy[i * 2]) * t, xy[i * 2 + 1] + (xy[i * 2 + 3] - xy[i * 2 + 1]) * t)
            }
            want -= s
        }
        return (xy[0], xy[1])
    }

    /// A line turned so its start is up and its end down, fitted in w by h with margin m (the cards' shape panel).
    public static func shape(_ xy: [Float], w: Float, h: Float, m: Float) -> [Float] {
        let n = xy.count / 2
        guard n >= 2 else { return [] }
        let dx = xy[(n - 1) * 2] - xy[0], dy = xy[(n - 1) * 2 + 1] - xy[1]
        let ang = Float.pi / 2 - atan2f(dy, dx)
        let c = cosf(ang), s = sinf(ang)
        var t = [Float](repeating: 0, count: n * 2)
        for i in 0..<n { let x = xy[i * 2], y = xy[i * 2 + 1]; t[i * 2] = x * c - y * s; t[i * 2 + 1] = x * s + y * c }
        var x0 = Float.greatestFiniteMagnitude, y0 = x0, x1 = -x0, y1 = -x0
        for i in 0..<n { x0 = min(x0, t[i * 2]); x1 = max(x1, t[i * 2]); y0 = min(y0, t[i * 2 + 1]); y1 = max(y1, t[i * 2 + 1]) }
        let k = min((w - 2 * m) / max(x1 - x0, 1), (h - 2 * m) / max(y1 - y0, 1))
        let ox = (w - (x1 - x0) * k) / 2, oy = (h - (y1 - y0) * k) / 2
        return (0..<(n * 2)).map { i in i % 2 == 0 ? ox + (t[i] - x0) * k : oy + (t[i] - y0) * k }
    }

    // ---- the "new" mark (round 4 spec)

    /// One mark on the screen: the mark line's index in the input, where, and whether it is the capsule.
    public struct Mark: Equatable, Sendable { public let route: Int; public let x: Float; public let y: Float; public let capsule: Bool }

    /// Where the marks go (round 4, corrected), the same rule as Android's `WnRules.place`: `cands` per mark line (in
    /// shelf order) the screen points at `WnStyle.markSlides` along the line, nil where hidden or off the free screen.
    /// A candidate within `station` of a `stations` point (x, y pairs) is skipped, and so is one whose box (half sizes
    /// `half`, or `capHalfW` by `capHalfH` for a capsule) comes within `margin` of a `boxes` box (l, t, r, b quads).
    /// With `selected` only that mark shows, as the capsule. Otherwise a mark closer than `merge` to one already placed
    /// joins it (the first in shelf order stays); the near view makes every mark a capsule a capsule's width apart.
    public static func place(_ cands: [[(Float, Float)?]], stations: [Float], station: Float, merge: Float, selected: Int = -1,
                             boxes: [Float] = [], margin: Float = 0, half: Float = 0, capHalfW: Float? = nil, capHalfH: Float? = nil,
                             near: Bool = false) -> [Mark] {
        let cw = capHalfW ?? half, ch = capHalfH ?? half
        func freeOf(_ p: (Float, Float), _ pts: [Float], _ r: Float) -> Bool {
            var i = 0
            while i + 1 < pts.count { if hypotf(p.0 - pts[i], p.1 - pts[i + 1]) < r { return false }; i += 2 }
            return true
        }
        if selected >= 0 {
            guard selected < cands.count,
                  let p = cands[selected].first(where: { $0 != nil && freeOf($0!, stations, station) && clearOf($0!.0, $0!.1, cw, ch, boxes, margin) }) ?? nil
            else { return [] }
            return [Mark(route: selected, x: p.0, y: p.1, capsule: true)]
        }
        let hw = near ? cw : half, hh = near ? ch : half
        let gap = near ? max(merge, 2 * cw + margin) : merge
        var out: [Mark] = []
        for (i, list) in cands.enumerated() {
            let ok = list.compactMap { $0 }.filter { freeOf($0, stations, station) && clearOf($0.0, $0.1, hw, hh, boxes, margin) }
            if ok.isEmpty { continue }
            let placed = out.flatMap { [$0.x, $0.y] }
            guard let p = ok.first(where: { freeOf($0, placed, gap) }) else { continue } // merged into an earlier mark
            out.append(Mark(route: i, x: p.0, y: p.1, capsule: near))
        }
        return out
    }

    /// Whether a mark centred at (x, y) with half sizes hw by hh stays `margin` clear of every box (l, t, r, b quads).
    public static func clearOf(_ x: Float, _ y: Float, _ hw: Float, _ hh: Float, _ boxes: [Float], _ margin: Float) -> Bool {
        var i = 0
        while i + 3 < boxes.count {
            let l = boxes[i], t = boxes[i + 1], r = boxes[i + 2], b = boxes[i + 3]
            if x + hw > l - margin && x - hw < r + margin && y + hh > t - margin && y - hh < b + margin { return false }
            i += 4
        }
        return true
    }
}
