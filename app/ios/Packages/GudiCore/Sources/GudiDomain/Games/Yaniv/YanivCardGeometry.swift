import Foundation

/// Where the marks of a Yaniv card front sit, on the 100 x 147 card grid (the same layout as `design/games-yaniv/faces/corners.js`
/// and Android `CardGeometry`; Pini, 8.12.2026: "the corner number or letter is pushed against the frame"). The corner rank is a
/// Rubik outline, so its ink box is exact: the ink starts `margin` from the card's left edge and below its top edge, the suit pip is
/// centred under it, the court and joker panel starts at `panelX`. Every corner mark keeps at least `minGap` from the edges, the
/// panel frame and the nearest pip (`margins`, held by `YanivCardGeometryTests`).
public enum YanivCardGeometry {
    public static let margin = 5.5, minGap = 5.0, gap = 3.0, rank = 21.0, ten = 19.5, tenGap = 0.8, pipH = 10.0
    public static let jokerLetter = 7.2, jokerGap = 1.5
    public static let panelX = 26.0, panelY = 8.0, panelW = 48.0, panelH = 131.0
    public static let cx = 50.0, cy = 73.5

    /// A box: x0, y0, x1, y1.
    public struct Box: Equatable, Sendable { public var x0, y0, x1, y1: Double }

    /// One corner or field mark: a glyph (`glyph` key) or a pip (`suit`); drawn by translate(x, y) then scale(k), a pip also
    /// translate(-12, -12) (its 24-unit box) and turned over when `flip`. `box` is its ink box (a pip's control-point box).
    public struct Mark: Sendable {
        public let glyph: String?, suit: Character, role: String, x: Double, y: Double, k: Double, flip: Bool, box: Box
    }

    /// The control-point box of a suit in its 24-unit square (a safe outer bound for its ink).
    public static func suitBox(_ s: Character) -> Box {
        let n = numbers(YanivCardArt.suits[s] ?? "")
        let xs = stride(from: 0, to: n.count, by: 2).map { n[$0] }, ys = stride(from: 1, to: n.count, by: 2).map { n[$0] }
        return Box(x0: xs.min() ?? 0, y0: ys.min() ?? 0, x1: xs.max() ?? 24, y1: ys.max() ?? 24)
    }

    /// Every number in path data, in order.
    static func numbers(_ d: String) -> [Double] {
        var out: [Double] = [], cur = ""
        func flush() { if let v = Double(cur) { out.append(v) }; cur = "" }
        for ch in d {
            if ch.isNumber || ch == "." { if ch == "." && cur.contains(".") { flush() }; cur.append(ch) }
            else if ch == "-" { flush(); cur = "-" }
            else { flush() }
        }
        flush()
        return out
    }

    /// A pip of height `h` centred at x, y (upside down when `flip`).
    public static func pip(_ s: Character, _ x: Double, _ y: Double, _ h: Double, flip: Bool = false, role: String = "suit") -> Mark {
        let b = suitBox(s), k = h / 22
        let box = !flip ? Box(x0: x + (b.x0 - 12) * k, y0: y + (b.y0 - 12) * k, x1: x + (b.x1 - 12) * k, y1: y + (b.y1 - 12) * k)
            : Box(x0: x - (b.x1 - 12) * k, y0: y - (b.y1 - 12) * k, x1: x - (b.x0 - 12) * k, y1: y - (b.y0 - 12) * k)
        return Mark(glyph: nil, suit: s, role: role, x: x, y: y, k: k, flip: flip, box: box)
    }

    /// Glyphs in a row whose ink starts at x0, cap top at `top` (Rubik's cap height is 700 units).
    private static func run(_ keys: [String], _ s: Double, _ x0: Double, _ top: Double, _ gap: Double, _ role: String) -> [Mark] {
        let k = s / 1000, base = top + 700 * k
        var x = x0
        return keys.map { key in
            let g = YanivCardArt.glyphs[key]!
            let gx = x - g.x0 * k
            let m = Mark(glyph: key, suit: " ", role: role, x: gx, y: base, k: k, flip: false,
                         box: Box(x0: gx + g.x0 * k, y0: base + g.y0 * k, x1: gx + g.x1 * k, y1: base + g.y1 * k))
            x = m.box.x1 + gap
            return m
        }
    }

    /// The top-left corner of a card; the bottom-right one is the same turned 180 degrees about the card's centre (the view
    /// keeps what it draws; this is cheap and pure).
    public static func corner(_ code: String) -> [Mark] {
        let ch = Array(code)
        if ch[0] == "X" {
            let zero = run(["0"], rank, margin, margin, 0, "gold2")[0]
            let mid = (zero.box.x0 + zero.box.x1) / 2
            var out = [zero], y = zero.box.y1 + gap + 0.5
            for l in "JOKER" {
                let g = YanivCardArt.glyphs["j\(l)"]!
                let w = (g.x1 - g.x0) * jokerLetter / 1000
                let m = run(["j\(l)"], jokerLetter, mid - w / 2, y, 0, "red")[0]
                out.append(m); y = m.box.y1 + jokerGap
            }
            return out
        }
        let glyphs = ch[0] == "T" ? run(["1", "0"], ten, margin, margin, tenGap, "suit") : run([String(ch[0])], rank, margin, margin, 0, "suit")
        let x0 = glyphs.map(\.box.x0).min()!, x1 = glyphs.map(\.box.x1).max()!, y1 = glyphs.map(\.box.y1).max()!
        let b = suitBox(ch[1])
        return glyphs + [pip(ch[1], (x0 + x1) / 2, y1 + gap - (b.y0 - 12) * pipH / 22, pipH)]
    }

    /// The field pips of a number card (2 to 10).
    public static func pipRows(_ n: Int) -> [(Double, Double)] {
        let t = 30.0, bt = 117.0, m = cy, q = (bt - t) / 3
        let l = n >= 9 ? 38.0 : 35.5, c = 50.0, r = n >= 9 ? 62.0 : 64.5
        switch n {
        case 2: return [(c, t), (c, bt)]
        case 3: return [(c, t), (c, m), (c, bt)]
        case 4: return [(l, t), (r, t), (l, bt), (r, bt)]
        case 5: return [(l, t), (r, t), (c, m), (l, bt), (r, bt)]
        case 6: return [(l, t), (r, t), (l, m), (r, m), (l, bt), (r, bt)]
        case 7: return [(l, t), (r, t), (c, (t + m) / 2), (l, m), (r, m), (l, bt), (r, bt)]
        case 8: return [(l, t), (r, t), (c, (t + m) / 2), (l, m), (r, m), (c, (m + bt) / 2), (l, bt), (r, bt)]
        case 9: return [(l, t), (r, t), (l, t + q), (r, t + q), (c, m), (l, bt - q), (r, bt - q), (l, bt), (r, bt)]
        case 10: return [(l, t), (r, t), (c, t + q / 2), (l, t + q), (r, t + q), (l, bt - q), (r, bt - q), (c, bt - q / 2), (l, bt), (r, bt)]
        default: return []
        }
    }

    public static func pipSize(_ n: Int) -> Double { n >= 9 ? 14 : (n >= 7 ? 16.5 : 18) }

    /// The field pips of a card (number cards and the ace's big one), each turned over below the middle.
    public static func field(_ code: String) -> [Mark] {
        let ch = Array(code)
        switch ch[0] {
        case "A": return [pip(ch[1], cx, cy, 34)]
        case "J", "Q", "K", "X": return []
        default:
            let n = ch[0] == "T" ? 10 : Int(String(ch[0])) ?? 0
            return pipRows(n).map { pip(ch[1], $0.0, $0.1, pipSize(n), flip: $0.1 > 73.6) }
        }
    }

    /// The smallest gaps from any corner mark to the card's left edge, its top edge, and the panel frame or the nearest pip.
    public struct Margins: Sendable { public let left, top, inner: Double; public var min: Double { Swift.min(left, top, inner) } }

    public static func margins(_ code: String) -> Margins {
        let others = "JQKX".contains(code.first!) ? [Box(x0: panelX, y0: panelY, x1: panelX + panelW, y1: panelY + panelH)] : field(code).map(\.box)
        var left = Double.greatestFiniteMagnitude, top = left, inner = left
        for g in corner(code) {
            left = Swift.min(left, g.box.x0); top = Swift.min(top, g.box.y0)
            for o in others {
                let dx = Swift.max(o.x0 - g.box.x1, g.box.x0 - o.x1, 0), dy = Swift.max(o.y0 - g.box.y1, g.box.y0 - o.y1, 0)
                inner = Swift.min(inner, (dx * dx + dy * dy).squareRoot())
            }
        }
        return Margins(left: left, top: top, inner: inner)
    }

    /// All 54 codes.
    public static let codes: [String] = "A23456789TJQK".flatMap { r in "SHDC".map { "\(r)\($0)" } } + ["X1", "X2"]
}

/// The table centre's one geometry (G-17, G-18; Android `TableGeo`): the anchors and the cards are placed from these numbers, in
/// points, **left to right in every language** (the Android root cause of G-17 and G-18 was a card layer mirrored in Hebrew).
public enum YanivTableGeo {
    /// A hand card (scale 1): width, height ratio and corner radius (a share of the width).
    public static let cardW = 68.0, ratio = 1.47, radius = 0.11
    /// The deck's place is exactly one deck card.
    public static let deckS = 0.82
    public static var deckW: Double { cardW * deckS }
    public static var deckH: Double { deckW * ratio }
    /// The throw place (150 x 104 centred on the pile) and the room between it and the deck.
    public static let pileW = 150.0, pileH = 104.0, gap = 26.0
    /// The pile: the last throw alone lies at the centre; when a new one lands, the previous slides up and the new one lies below.
    public static let prevS = 0.82, prevUnderS = 0.78, curS = 0.86, prevUp = 56.0, curDown = 28.0
    /// A spread: 25 pt step for up to four cards, never under `spread`; four degrees of turn per card.
    public static let wideStep = 25.0, tilt = 4.0
    /// Room between a landing group's cards and the dashed frame around them.
    public static let framePad = 5.0

    /// Card units (of 100) from a card's left edge past its widest corner index plus the corner margin: the least step of a spread,
    /// so every card's rank and suit stay in sight under its right neighbour.
    public static let spread: Double = YanivCardGeometry.codes.map { c in YanivCardGeometry.corner(c).map(\.box.x1).max()! }.max()! + YanivCardGeometry.margin

    /// The step between neighbours of an m-card spread at scale s, in points.
    public static func step(_ m: Int, _ s: Double) -> Double { max(m <= 4 ? wideStep : 0, cardW * s * spread / 100) }

    /// How much a short phone pulls the two throws together (the middle of the table is under 210 pt).
    public static func squeeze(_ midHeight: Double) -> Double { min(1, max(0.62, midHeight / 210)) }

    /// One card's place: centre, turn in degrees, scale.
    public struct Spot: Equatable, Sendable { public var x, y, r, s: Double }

    /// An m-card spread centred at cx, cy at scale s: in play order left to right, each card a `step` right of the last.
    public static func fan(_ m: Int, _ cx: Double, _ cy: Double, _ s: Double) -> [Spot] {
        let st = step(m, s), tl = tilt * min(1, 4 / Double(max(1, m - 1)))
        return (0..<m).map { i in let t = Double(i) - Double(m - 1) / 2; return Spot(x: cx + t * st, y: cy, r: t * tl, s: s) }
    }

    /// The height at which a new throw lands: the pile's centre, or below the throw already lying there.
    public static func landingY(_ pileY: Double, onPrev: Bool, _ vk: Double) -> Double { pileY + (onPrev ? curDown * vk : 0) }

    /// The box around turned cards.
    public static func bounds(_ spots: [Spot]) -> YanivCardGeometry.Box {
        var b = YanivCardGeometry.Box(x0: .greatestFiniteMagnitude, y0: .greatestFiniteMagnitude, x1: -.greatestFiniteMagnitude, y1: -.greatestFiniteMagnitude)
        for sp in spots {
            let hw = cardW * sp.s / 2, hh = hw * ratio, a = sp.r * .pi / 180, cs = cos(a), sn = sin(a)
            for (dx, dy) in [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)] {
                let x = sp.x + dx * cs - dy * sn, y = sp.y + dx * sn + dy * cs
                b.x0 = min(b.x0, x); b.y0 = min(b.y0, y); b.x1 = max(b.x1, x); b.y1 = max(b.y1, y)
            }
        }
        return b
    }

    /// Where the pile's throws lie: the previous one (slid up and smaller when a new one lies below it) and the current one.
    public static func pileSpots(prev: Int, cur: Int, pileX: Double, pileY: Double, vk: Double) -> (prev: [Spot], cur: [Spot]) {
        if prev > 0 && cur > 0 {
            return (fan(prev, pileX, pileY - prevUp * vk, prevUnderS), fan(cur, pileX, landingY(pileY, onPrev: true, vk), curS))
        }
        if cur > 0 { return ([], fan(cur, pileX, pileY, curS)) }
        if prev > 0 { return (fan(prev, pileX, pileY, prevS), []) }
        return ([], [])
    }

    /// The throw frame (G-17, Y-T1): one dashed outline round the throws on the pile and where the m lifted cards will land, plus
    /// `framePad`. Drawn under the cards. Nil when nothing is lifted.
    public static func throwFrame(lifted m: Int, prev: Int, cur: Int, pileX: Double, pileY: Double, vk: Double) -> YanivCardGeometry.Box? {
        guard m > 0 else { return nil }
        var box = bounds(fan(m, pileX, landingY(pileY, onPrev: prev > 0, vk), curS))
        let lying = pileSpots(prev: prev, cur: cur, pileX: pileX, pileY: pileY, vk: vk)
        for s in [lying.prev, lying.cur] where !s.isEmpty {
            let b = bounds(s)
            box = .init(x0: min(box.x0, b.x0), y0: min(box.y0, b.y0 - 5), x1: max(box.x1, b.x1), y1: max(box.y1, b.y1))
        }
        return .init(x0: box.x0 - framePad, y0: box.y0 - framePad, x1: box.x1 + framePad, y1: box.y1 + framePad)
    }
}
