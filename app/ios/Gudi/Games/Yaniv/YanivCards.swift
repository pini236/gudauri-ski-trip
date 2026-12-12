import SwiftUI
import GudiDomain

/// The Yaniv card fronts and back as Pini approved them on the stills (8.12.2026, `design/games-yaniv/faces/`,
/// `design/games-yaniv/cards-wheels/board.html`; Android `Cards.kt`): drawn K, Q and J (two-way, in a panel with a printed
/// lattice), number cards with roomier pips, the ace in a ring, a jester for the joker, the corner index the Rubik outline set in
/// from the edge by `YanivCardGeometry`. All paths come from `YanivCardArt`, parsed once and kept.
enum YanivCardPaths {
    struct Layer { let path: Path; let fill: Int; let stroke: Int; let width: CGFloat }
    nonisolated(unsafe) private static var glyphs: [String: Path] = [:]
    nonisolated(unsafe) private static var suits: [Character: Path] = [:]
    nonisolated(unsafe) private static var layers: [String: [Layer]] = [:]
    nonisolated(unsafe) private static var corners: [String: [YanivCardGeometry.Mark]] = [:]
    nonisolated(unsafe) private static var fields: [String: [YanivCardGeometry.Mark]] = [:]
    static let lattice = parse(YanivCardArt.lattice)

    static func glyph(_ k: String) -> Path {
        if let p = glyphs[k] { return p }
        let p = parse(YanivCardArt.glyphs[k]?.d ?? ""); glyphs[k] = p; return p
    }
    static func suit(_ s: Character) -> Path {
        if let p = suits[s] { return p }
        let p = parse(YanivCardArt.suits[s] ?? ""); suits[s] = p; return p
    }
    static func layers(_ code: String) -> [Layer] {
        if let l = layers[code] { return l }
        let l: [Layer] = (YanivCardArt.layers[code] ?? "").split(separator: ";").compactMap { part in
            let f = part.split(separator: ",", maxSplits: 3).map(String.init)
            guard f.count == 4 else { return nil }
            return Layer(path: parse(f[3]), fill: Int(f[0]) ?? -1, stroke: Int(f[1]) ?? -1, width: CGFloat(Double(f[2]) ?? 0))
        }
        layers[code] = l; return l
    }
    static func corner(_ code: String) -> [YanivCardGeometry.Mark] {
        if let c = corners[code] { return c }
        let c = YanivCardGeometry.corner(code); corners[code] = c; return c
    }
    static func field(_ code: String) -> [YanivCardGeometry.Mark] {
        if let c = fields[code] { return c }
        let c = YanivCardGeometry.field(code); fields[code] = c; return c
    }

    /// Absolute SVG path data (M L C Q Z, as the generator writes it) to a SwiftUI path.
    static func parse(_ d: String) -> Path {
        var p = Path()
        var nums: [CGFloat] = [], cmd: Character = "M", cur = ""
        func flushNum() { if let v = Double(cur) { nums.append(CGFloat(v)) }; cur = "" }
        func emit() {
            var i = 0
            func pt() -> CGPoint { defer { i += 2 }; return CGPoint(x: nums[i], y: nums[i + 1]) }
            switch cmd {
            case "M": if nums.count >= 2 { p.move(to: pt()); while i + 1 < nums.count { p.addLine(to: pt()) } }
            case "L": while i + 1 < nums.count { p.addLine(to: pt()) }
            case "C": while i + 5 < nums.count { let a = pt(), b = pt(), c = pt(); p.addCurve(to: c, control1: a, control2: b) }
            case "Q": while i + 3 < nums.count { let a = pt(), b = pt(); p.addQuadCurve(to: b, control: a) }
            case "Z", "z": p.closeSubpath()
            default: break
            }
            nums = []
        }
        for ch in d {
            if ch.isLetter { flushNum(); emit(); cmd = ch; if ch == "Z" || ch == "z" { emit() } }
            else if ch.isNumber || ch == "." { if ch == "." && cur.contains(".") { flushNum() }; cur.append(ch) }
            else if ch == "-" { flushNum(); cur = "-" }
            else { flushNum() }
        }
        flushNum(); emit()
        return p
    }
}

extension YanivStyle {
    static let spade = Color(rgb: 0x1A1B25), heart = Color(rgb: 0xD63A2B), diamond = Color(rgb: 0x2456C9), club = Color(rgb: 0x17824F)
    static let gold = Color(rgb: 0xE8B54A), gold2 = Color(rgb: 0xB8770B), skin = Color(rgb: 0xF7E0C6), jBlue = Color(rgb: 0x2456C9), tint2 = Color(rgb: 0xF4A890)
    static let paperRGB: (Double, Double, Double) = (0xFB / 255.0, 0xF5 / 255.0, 0xE6 / 255.0)
}

/// A colour between the card's paper and an ink, as Android `mix(Y.paper, c, t)`.
private func paperMix(_ rgb: UInt32, _ t: Double) -> Color {
    let p = YanivStyle.paperRGB
    let r = Double((rgb >> 16) & 0xFF) / 255, g = Double((rgb >> 8) & 0xFF) / 255, b = Double(rgb & 0xFF) / 255
    return Color(red: p.0 + (r - p.0) * t, green: p.1 + (g - p.1) * t, blue: p.2 + (b - p.2) * t)
}

private func suitRGB(_ code: String) -> UInt32 {
    let ch = Array(code)
    if ch.first == "X" { return ch.count > 1 && ch[1] == "2" ? 0x2456C9 : 0xD63A2B }
    switch ch.count > 1 ? ch[1] : "S" { case "H": return 0xD63A2B; case "D": return 0x2456C9; case "C": return 0x17824F; default: return 0x1A1B25 }
}

/// The colour of a role (`YanivCardArt.roles`) on a card whose suit ink is `suit`.
private func role(_ i: Int, _ suit: UInt32) -> Color {
    switch i {
    case 0: Color(rgb: suit)
    case 1: paperMix(suit, 0.22)
    case 2: paperMix(suit, 0.07)
    case 3: YanivStyle.ink
    case 4: YanivStyle.paper
    case 5: YanivStyle.gold
    case 6: YanivStyle.gold2
    case 7: YanivStyle.skin
    case 8: YanivStyle.red
    case 9: YanivStyle.jBlue
    default: YanivStyle.tint2
    }
}
private func role(_ name: String, _ suit: UInt32) -> Color { role(YanivCardArt.roles.firstIndex(of: name) ?? 0, suit) }

/// One front on the 100 x 147 grid (the context is already scaled to it).
private func drawFront(_ code: String, _ ctx: GraphicsContext) {
    let joker = code.first == "X"
    let suit = suitRGB(code)
    let G = YanivCardGeometry.self
    let center = CGPoint(x: G.cx, y: G.cy)
    let panel = CGRect(x: G.panelX, y: G.panelY, width: G.panelW, height: G.panelH)
    let panelPath = Path(roundedRect: panel, cornerRadius: 2)
    let upper = CGRect(x: G.panelX, y: G.panelY, width: G.panelW, height: G.cy - G.panelY)
    func turned(_ c: GraphicsContext) -> GraphicsContext {
        var t = c; t.translateBy(x: center.x, y: center.y); t.rotate(by: .degrees(180)); t.translateBy(x: -center.x, y: -center.y); return t
    }
    func drawLayers(_ c: GraphicsContext) {
        for l in YanivCardPaths.layers(code) {
            if l.fill >= 0 { c.fill(l.path, with: .color(role(l.fill, suit))) }
            if l.stroke >= 0 { c.stroke(l.path, with: .color(role(l.stroke, suit)), style: StrokeStyle(lineWidth: l.width, lineCap: .round, lineJoin: .round)) }
        }
    }
    func mark(_ m: YanivCardGeometry.Mark, _ c: GraphicsContext) {
        var g = c
        g.translateBy(x: m.x, y: m.y)
        if let k = m.glyph {
            g.scaleBy(x: m.k, y: m.k)
            g.fill(YanivCardPaths.glyph(k), with: .color(role(m.role, suit)))
        } else {
            let k = m.flip ? -m.k : m.k
            g.scaleBy(x: k, y: k); g.translateBy(x: -12, y: -12)
            g.fill(YanivCardPaths.suit(m.suit), with: .color(role(m.role, suit)))
        }
    }
    if joker {
        ctx.fill(panelPath, with: .color(paperMix(0xE8B54A, 0.16)))
        var c = ctx; c.clip(to: Path(panel)); drawLayers(c)
        ctx.stroke(panelPath, with: .color(YanivStyle.gold2), lineWidth: 1.2)
    } else {
        switch code.first {
        case "J", "Q", "K":
            ctx.fill(panelPath, with: .color(role(2, suit)))
            var lat = ctx; lat.clip(to: Path(panel))
            lat.stroke(YanivCardPaths.lattice, with: .color(Color(rgb: suit).opacity(0.13)), lineWidth: 0.45)
            // the upper half, then the same turned over about the card's centre
            var top = ctx; top.clip(to: Path(upper)); drawLayers(top)
            var bottom = turned(ctx); bottom.clip(to: Path(upper)); drawLayers(bottom)
            ctx.stroke(panelPath, with: .color(Color(rgb: suit)), lineWidth: 1.3)
        case "A":
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 25, y: center.y - 25, width: 50, height: 50)), with: .color(Color(rgb: suit)), lineWidth: 0.8)
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 22.6, y: center.y - 22.6, width: 45.2, height: 45.2)), with: .color(Color(rgb: suit)),
                       style: StrokeStyle(lineWidth: 0.4, dash: [1, 1.6]))
            for m in YanivCardPaths.field(code) { mark(m, ctx) }
        default:
            for m in YanivCardPaths.field(code) { mark(m, ctx) }
        }
    }
    let corner = YanivCardPaths.corner(code)
    for m in corner { mark(m, ctx) }
    let t = turned(ctx)
    for m in corner { mark(m, t) }
}

/// An eight-point star (the joker; the leader of the score; the back's medallion).
func yanivStar(_ c: CGPoint, _ r: CGFloat, inner: CGFloat = 0.45) -> Path {
    var p = Path()
    for i in 0..<16 {
        let rr = i % 2 == 0 ? r : r * inner, a = -Double.pi / 2 + Double(i) * .pi / 8
        let pt = CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a))
        if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
    }
    p.closeSubpath()
    return p
}

/// The back, "excellent: keep it" (Pini, 8.12.2026): a paper border, a red field, a cream frame, a fine cream lattice, four
/// cream-ringed studs and an oval medallion with an eight-point star, on the 100 x 147 grid.
private func drawBack(_ ctx: GraphicsContext, _ u: CGFloat) {
    let cream = YanivStyle.cream, red = YanivStyle.red
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * u, y: y * u, width: w * u, height: h * u) }
    let hair = max(0.6, 0.8 * u)
    ctx.fill(Path(roundedRect: r(5, 5, 90, 137), cornerRadius: 7 * u), with: .color(red))
    ctx.stroke(Path(roundedRect: r(9, 9, 82, 129), cornerRadius: 4 * u), with: .color(cream), lineWidth: max(0.8, 1.1 * u))
    let field = Path(roundedRect: r(11.5, 11.5, 77, 124), cornerRadius: 2.5 * u)
    var f = ctx; f.clip(to: field)
    var lines = Path(), x: CGFloat = -140
    while x <= 240 {
        lines.move(to: CGPoint(x: x * u, y: 0)); lines.addLine(to: CGPoint(x: (x + 147) * u, y: 147 * u))
        lines.move(to: CGPoint(x: x * u, y: 147 * u)); lines.addLine(to: CGPoint(x: (x + 147) * u, y: 0))
        x += 7
    }
    f.stroke(lines, with: .color(cream.opacity(0.42)), lineWidth: hair)
    ctx.stroke(field, with: .color(cream), lineWidth: max(0.5, 0.6 * u))
    for (cx, cy) in [(18.0, 18.0), (82.0, 18.0), (18.0, 129.0), (82.0, 129.0)] as [(CGFloat, CGFloat)] {
        let o = r(cx - 4.2, cy - 4.2, 8.4, 8.4)
        ctx.fill(Path(ellipseIn: o), with: .color(red)); ctx.stroke(Path(ellipseIn: o), with: .color(cream), lineWidth: hair)
        ctx.fill(Path(ellipseIn: r(cx - 1.4, cy - 1.4, 2.8, 2.8)), with: .color(cream))
    }
    ctx.fill(Path(ellipseIn: r(28, 46.5, 44, 54)), with: .color(red))
    ctx.stroke(Path(ellipseIn: r(28, 46.5, 44, 54)), with: .color(cream), lineWidth: max(0.8, 1.1 * u))
    ctx.stroke(Path(ellipseIn: r(31.5, 50, 37, 47)), with: .color(cream), lineWidth: max(0.5, 0.6 * u))
    ctx.fill(yanivStar(CGPoint(x: 50 * u, y: 73.5 * u), 15 * u, inner: 0.55), with: .color(cream))
    ctx.fill(Path(ellipseIn: r(46, 69.5, 8, 8)), with: .color(red))
}

/// A card: the front for a code, the back for nil. `selected` lifts it, `glow` rings a card that may be taken (amber), `dim` greys
/// a face off my turn.
struct YanivCard: View {
    let code: String?
    var width: CGFloat = 52
    var selected = false
    var glow = false
    var dim = false

    var body: some View {
        let h = width * YanivTableGeo.ratio
        let rad = width * YanivTableGeo.radius
        let shape = RoundedRectangle(cornerRadius: rad)
        Canvas { ctx, size in
            let u = size.width / 100
            if let code {
                var c = ctx; c.scaleBy(x: u, y: u)
                drawFront(code, c)
            } else {
                drawBack(ctx, u)
            }
        }
        .frame(width: width, height: h)
        .background(shape.fill(YanivStyle.paper))
        .overlay(shape.fill(YanivStyle.night.opacity(dim && code != nil ? 0.4 : 0)))
        .clipShape(shape)
        .overlay(shape.inset(by: glow ? 1.5 : 0.5).stroke(glow ? YanivStyle.amber : YanivStyle.paper2, lineWidth: glow ? 3 : 1))
        .offset(y: selected ? -24 : 0)
        .shadow(color: YanivStyle.night.opacity(selected || glow ? 0.38 : 0.3), radius: selected || glow ? 4 : 1.5, y: selected || glow ? 5 : 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(code.map { "\(YanivStyle.rankText($0)) \(YanivStyle.suitGlyph(Yaniv.suit($0)))" } ?? S.yanivDeck)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The throw frame (G-17, Y-T1; Android `TableMarks`): one dashed card-cornered outline round the pile and where the lifted group
/// will land, under the cards, breathing gently while it may be thrown (still with Reduce Motion).
struct ThrowFrame: View {
    let rect: CGRect
    let radius: CGFloat
    let calm: Bool
    @State private var pulse = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        let k = calm ? 0.5 : (pulse ? 1.0 : 0.0)
        ZStack {
            shape.fill(YanivStyle.cream.opacity(0.05 + 0.07 * k))
            shape.inset(by: 2).stroke(YanivStyle.ink.opacity(0.5), style: StrokeStyle(lineWidth: 4, dash: [7, 5]))
            shape.inset(by: 2).stroke(YanivStyle.cream.opacity(0.95), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
        .zIndex(60)
        .accessibilityHidden(true)
        .onAppear { if !calm { withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { pulse = true } } }
    }
}
