import SwiftUI
import UIKit
import GudiDomain

/// Enamel (design/enamel/README.md): Georgian cloisonné as an interface. Colour under glass, a silver wire between everything, and
/// pins with a real picture. The fixed colours are the same by day and by night; the grounds and the inks come from `GudiColors`.
enum Enamel {
    static let petrol = Color(rgb: 0x0B3840), wire = Color(rgb: 0xD9E5E4), ink = Color(rgb: 0x0A1F26)
    static let saffron = Color(rgb: 0xFFC02E), saffronRim = Color(rgb: 0xFFF0C4), saffronFoot = Color(rgb: 0xC98A00)
    static let record = Color(rgb: 0xA5163B), sub = Color(rgb: 0xC9DEDD)
    static let good = Color(rgb: 0x148046), you = Color(red: 0.18, green: 0.48, blue: 1)

    /// The app's places, each with its own enamel and its own pin.
    enum Section: String, CaseIterable {
        case trip, skipass, group, lifts, weather, food, games, days, useful, cams, new, village, meet
        var color: Color {
            switch self {
            case .trip: Color(rgb: 0x2440A8)
            case .skipass: Color(rgb: 0x0B7F77)
            case .group: Color(rgb: 0xF0702C)
            case .lifts, .weather, .meet: Color(rgb: 0xA5163B)
            case .food: Color(rgb: 0x8FD0EA)
            case .games: Color(rgb: 0x5E2470)
            case .days: Color(rgb: 0x0B3F48)
            case .useful: Color(rgb: 0x2F8049)
            case .cams: Color(rgb: 0xFFC02E)
            case .new, .village: Enamel.petrol
            }
        }
        /// Dark ink on the light enamels.
        var dark: Bool { self == .group || self == .food || self == .cams }
        var ink: Color { dark ? Enamel.ink : .white }
        var sub: Color { dark ? Enamel.ink.opacity(0.86) : Color.white.opacity(0.88) }
    }
}

/// The enamel painted once into a picture for each size, shape and colour and kept: the rays, the light, the pooled rim, the wire and the
/// shadow cost nothing afterwards, so the chrome never draws again while the mountain moves under it.
@MainActor enum EnamelPaint {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 48 << 20
        return c
    }()
    /// Room round the picture for the shadow.
    static let margin: CGFloat = 18

    static func face(_ size: CGSize, path: CGPath, shape: String, color: Color, wire: CGFloat, rim: CGFloat, lift: Bool, scale: CGFloat) -> UIImage? {
        guard size.width >= 1, size.height >= 1, size.width < 2000, size.height < 2000 else { return nil }
        let ui = UIColor(color)
        let key = "\(Int(size.width * 2))x\(Int(size.height * 2)) \(shape) \(ui.cgColor.components ?? []) \(wire) \(rim) \(lift) \(scale)" as NSString
        if let i = cache.object(forKey: key) { return i }
        let pad = lift ? margin : 0
        let f = UIGraphicsImageRendererFormat()
        f.scale = scale; f.opaque = false
        let full = CGSize(width: size.width + 2 * pad, height: size.height + 2 * pad)
        let img = UIGraphicsImageRenderer(size: full, format: f).image { r in
            let c = r.cgContext
            c.translateBy(x: pad, y: pad)
            c.saveGState()
            if lift { c.setShadow(offset: CGSize(width: 0, height: 5), blur: 14, color: UIColor(red: 0.027, green: 0.153, blue: 0.176, alpha: 0.34).cgColor) }
            c.addPath(path); c.setFillColor(ui.cgColor); c.fillPath()
            c.restoreGState()
            c.saveGState()
            c.addPath(path); c.clip()
            // rays from below the bottom edge: wedges of 1.6 degrees every 3.2, one light and one dark set
            let o = CGPoint(x: size.width / 2, y: size.height * 1.18), far = hypot(size.width, size.height * 1.2) + 4
            for (off, col) in [(0.0, UIColor(white: 1, alpha: 0.05)), (1.6, UIColor(white: 0, alpha: 0.04))] {
                for k in 0..<57 {
                    let a = (-180 + Double(k) * 3.2 + off) * .pi / 180, b = a + 1.6 * .pi / 180
                    c.move(to: o)
                    c.addLine(to: CGPoint(x: o.x + far * cos(a), y: o.y + far * sin(a)))
                    c.addLine(to: CGPoint(x: o.x + far * cos(b), y: o.y + far * sin(b)))
                    c.closePath()
                }
                c.setFillColor(col.cgColor); c.fillPath()
            }
            // the light from the upper corner, an ellipse as wide as the piece
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 1, alpha: 0.19).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
                c.saveGState()
                c.translateBy(x: size.width * 0.26, y: 0); c.scaleBy(x: size.width * 0.7, y: max(size.height * 0.7, 1))
                c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1, options: [])
                c.restoreGState()
            }
            // the darker rim pooled along the wire: the shadow of everything outside the shape
            if rim > 0 {
                c.setShadow(offset: .zero, blur: rim * 1.6, color: UIColor(white: 0, alpha: 0.42).cgColor)
                c.addRect(CGRect(x: -60, y: -60, width: size.width + 120, height: size.height + 120)); c.addPath(path)
                c.setFillColor(UIColor.black.cgColor); c.fillPath(using: .evenOdd)
            }
            c.restoreGState()
            if wire > 0 {
                c.saveGState(); c.addPath(path); c.clip()
                c.addPath(path); c.setStrokeColor(UIColor(Enamel.wire).cgColor); c.setLineWidth(wire * 2); c.strokePath()
                c.restoreGState()
            }
        }
        cache.setObject(img, forKey: key, cost: Int(full.width * full.height * scale * scale * 4))
        return img
    }
}

/// One enamel surface: the colour, a soft light from the upper corner, the rays, the pooled darker rim and the wire round it. Flat
/// (colour and wire only) when the phone asks for more contrast or less transparency.
struct EnamelFace<S: InsettableShape>: View {
    let color: Color
    let shape: S
    var wire: CGFloat = 2
    var rim: CGFloat = 8
    var lift = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var scale

    var body: some View {
        if reduceTransparency || contrast == .increased {
            shape.fill(color).overlay(shape.strokeBorder(Enamel.wire, lineWidth: wire))
        } else {
            GeometryReader { p in
                let cg = shape.path(in: CGRect(origin: .zero, size: p.size)).cgPath
                if let i = EnamelPaint.face(p.size, path: cg, shape: "\(shape)", color: color, wire: wire, rim: rim, lift: lift, scale: scale) {
                    // drawn left to right; the mirror is the shape's own mirror in Hebrew
                    Image(uiImage: i).resizable().flipsForRightToLeftLayoutDirection(true)
                        .frame(width: i.size.width, height: i.size.height).position(x: p.size.width / 2, y: p.size.height / 2)
                } else {
                    shape.fill(color)
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

extension View {
    /// The view on a rounded enamel plate; `lift` stands it off the mountain.
    func enamel(_ color: Color = Enamel.petrol, radius: CGFloat = 18, wire: CGFloat = 2, lift: Bool = true) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background {
            EnamelFace(color: color, shape: shape, wire: wire, lift: lift)
        }
    }

    /// A raised block on a light or dark ground: the plate's colour and a wire.
    func plate(radius: CGFloat = 16) -> some View { modifier(PlateSurface(radius: radius)) }

    /// The one main action: saffron with a light rim and a foot. The text on it is `Enamel.ink`.
    func saffron(radius: CGFloat = 16, pressed: Bool = false) -> some View { background { SaffronFace(radius: radius, pressed: pressed) } }

    /// A choice: petrol with a wire when chosen, else outlined. The text is white when chosen.
    func enamelChip(_ on: Bool, radius: CGFloat = 12) -> some View { modifier(ChipSurface(on: on, radius: radius)) }

    /// The one frame round a row of segments.
    func segmentFrame(radius: CGFloat = 14) -> some View { modifier(SegmentFrame(radius: radius)) }
}

private struct PlateSurface: ViewModifier {
    let radius: CGFloat
    @Environment(\.gudi) private var g
    @Environment(\.colorSchemeContrast) private var contrast
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.background(shape.fill(g.paper)).overlay(shape.strokeBorder(contrast == .increased ? g.lineStrong : g.line, lineWidth: 2).allowsHitTesting(false))
    }
}

private struct ChipSurface: ViewModifier {
    let on: Bool
    let radius: CGFloat
    @Environment(\.gudi) private var g
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(on ? Enamel.petrol : g.paper))
            .overlay(shape.strokeBorder(on ? Enamel.wire : g.line, lineWidth: 2).allowsHitTesting(false))
    }
}

private struct SegmentFrame: ViewModifier {
    let radius: CGFloat
    @Environment(\.gudi) private var g
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        // the frame lies under the segments, so a count on a tab's corner is never crossed by it
        content.background { ZStack { shape.fill(g.paper); shape.strokeBorder(g.line, lineWidth: 2) } }
    }
}

struct SaffronFace: View {
    var radius: CGFloat = 16
    var pressed = false
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            shape.fill(Enamel.saffronFoot).offset(y: pressed ? 0 : 3)
            shape.fill(Enamel.saffron)
            shape.fill(LinearGradient(colors: [Color(rgb: 0xC97900, opacity: 0), Color(rgb: 0xC97900, opacity: 0.22)], startPoint: UnitPoint(x: 0.5, y: 0.6), endPoint: .bottom))
            shape.fill(EllipticalGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0)], center: UnitPoint(x: 0.26, y: 0), startRadiusFraction: 0, endRadiusFraction: 0.7))
            shape.strokeBorder(Enamel.saffronRim, lineWidth: 2.5)
        }
        .accessibilityHidden(true)
    }
}

/// A piece that sinks 3 pt under the finger (Reduce Motion: it dims instead).
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed && !reduceMotion ? 3 : 0)
            .opacity(configuration.isPressed && reduceMotion ? 0.75 : 1)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}
extension ButtonStyle where Self == PressStyle { static var press: PressStyle { PressStyle() } }

/// The design's pictures, from the bundle (`Data/enamel`, made by tools/build-ios-data.py), painted once for each size with their shadow.
@MainActor enum EnamelPins {
    private static var cache: [String: UIImage] = [:]
    /// Room round a pin for its shadow.
    static let margin: CGFloat = 8
    static func image(_ name: String, _ size: CGFloat, shadow: Bool, scale: CGFloat) -> UIImage? {
        let key = "\(name) \(size) \(shadow) \(scale)"
        if let i = cache[key] { return i }
        guard let path = Bundle.main.path(forResource: name, ofType: "webp", inDirectory: "Data/enamel"), let raw = UIImage(contentsOfFile: path),
              raw.size.width > 0, raw.size.height > 0 else { return nil }
        let f = UIGraphicsImageRendererFormat()
        f.scale = scale; f.opaque = false
        let side = size + 2 * margin, k = size / max(raw.size.width, raw.size.height)
        let w = raw.size.width * k, h = raw.size.height * k
        let i = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: f).image { r in
            if shadow { r.cgContext.setShadow(offset: CGSize(width: 0, height: 3), blur: 6, color: UIColor(red: 0.027, green: 0.153, blue: 0.176, alpha: 0.38).cgColor) }
            r.cgContext.interpolationQuality = .high
            raw.draw(in: CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h))
        }
        cache[key] = i
        return i
    }
}

/// A pin's picture. Decoration only: the text beside it says the place.
struct EnamelPin: View {
    let name: String
    let size: CGFloat
    var shadow = true
    @Environment(\.displayScale) private var scale
    init(_ name: String, _ size: CGFloat, shadow: Bool = true) { self.name = name; self.size = size; self.shadow = shadow }
    init(_ s: Enamel.Section, _ size: CGFloat, shadow: Bool = true) { self.init(s.rawValue, size, shadow: shadow) }
    var body: some View {
        Color.clear.frame(width: size, height: size)
            .overlay {
                if let i = EnamelPins.image(name, size, shadow: shadow, scale: scale) { Image(uiImage: i).resizable().frame(width: i.size.width, height: i.size.height) }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The borjgali, Georgia's seven-armed sun, turning once in seven seconds: loading. Still with Reduce Motion.
struct Borjgali: View {
    var size: CGFloat = 56
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        if reduceMotion { EnamelPin(.new, size) } else {
            TimelineView(.animation) { t in
                EnamelPin(.new, size, shadow: false)
                    .rotationEffect(.degrees(t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 7) / 7 * 360))
            }
        }
    }
}

/// The head of a sheet: the section's enamel, a title, one line, and the section's pin standing out of it.
struct EnamelHead: View {
    let section: Enamel.Section
    let title: String
    var sub: String? = nil
    var onBack: (() -> Void)? = nil
    /// The title is a button too (an admin renames the group).
    var onTitle: (() -> Void)? = nil
    /// A grab bar drawn on the enamel (a sheet), or none (a full page).
    var grab = true
    var pin: CGFloat = 104
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The sheet's own corner, so the wire follows it.
    static let corner: CGFloat = 32
    @State private var landed = false

    private var heading: some View {
        GudiText(title, 30, 700).lineLimit(2).minimumScaleFactor(0.55).multilineTextAlignment(.leading).accessibilityAddTraits(.isHeader)
    }

    var body: some View {
        let big = dts.isAccessibilitySize
        let p = big ? pin * 0.7 : pin
        let shape = UnevenRoundedRectangle(topLeadingRadius: Self.corner, topTrailingRadius: Self.corner, style: .continuous)
        HStack(spacing: 0) {
            if let onBack {
                Button(action: onBack) { Image(systemName: "chevron.backward").font(.system(size: 18, weight: .bold)).frame(width: 44, height: 52).contentShape(Rectangle()) }
                    .buttonStyle(.press).accessibilityLabel(S.appGBack)
            }
            VStack(alignment: .leading, spacing: 3) {
                if let onTitle { Button(action: onTitle) { heading }.buttonStyle(.press) } else { heading }
                if let sub, !sub.isEmpty { GudiText(sub, 13.5, 400).foregroundStyle(section.sub).lineLimit(big ? 4 : 2).minimumScaleFactor(0.8) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(width: p + 10, height: 1)
        }
        .foregroundStyle(section.ink)
        .padding(.leading, onBack == nil ? 22 : 8).padding(.trailing, 8).padding(.top, grab ? 20 : 12).padding(.bottom, 10)
        .frame(minHeight: 104)
        .background { EnamelFace(color: section.color, shape: shape, wire: 2.5, rim: 10) }
        .overlay(alignment: .top) {
            if grab { Capsule().fill((section.dark ? Enamel.ink : Color.white).opacity(0.55)).frame(width: 40, height: 4).padding(.top, 9).accessibilityHidden(true) }
        }
        .overlay(alignment: .bottomTrailing) {
            EnamelPin(section, p).padding(.trailing, 14).padding(.bottom, -8)
                .scaleEffect(landed || reduceMotion ? 1 : 0.8)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6).delay(0.28)) { landed = true }
        }
    }
}

/// A whole sheet: the head from edge to edge at its top, and the ground under it.
struct EnamelSheet<Content: View>: View {
    let section: Enamel.Section
    let title: String
    var sub: String? = nil
    var onBack: (() -> Void)? = nil
    var onTitle: (() -> Void)? = nil
    @ViewBuilder let content: () -> Content
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(spacing: 0) {
            EnamelHead(section: section, title: title, sub: sub, onBack: onBack, onTitle: onTitle).zIndex(1)
            content().frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background { UnevenRoundedRectangle(topLeadingRadius: EnamelHead.corner, topTrailingRadius: EnamelHead.corner, style: .continuous).fill(g.surf).ignoresSafeArea(edges: .bottom) }
        .presentationBackground(g.surf)
        .presentationCornerRadius(EnamelHead.corner)
        .presentationDragIndicator(.hidden)
        // a presented sheet does not inherit the app's right-to-left
        .environment(\.layoutDirection, Strings.shared.lang.rtl ? .rightToLeft : .leftToRight)
    }
}

/// A state said in words on a label: green enamel for open, an outline for the rest. Never by colour alone.
struct StatusTag: View {
    enum Kind { case open, off, plain }
    let text: String
    var kind: Kind = .plain
    @Environment(\.gudi) private var g
    init(_ text: String, _ kind: Kind = .plain) { self.text = text; self.kind = kind }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        GudiText(text, 13.5, 700).lineLimit(1)
            .foregroundStyle(kind == .open ? Color.white : kind == .off ? g.ink2 : g.ink)
            .padding(.horizontal, 11).padding(.vertical, 5)
            .background(shape.fill(kind == .open ? Enamel.good : Color.clear))
            .overlay(shape.strokeBorder(kind == .open ? Color.white.opacity(0.5) : g.line, lineWidth: 1.5))
    }
}

/// A number and its word, for the rows of numbers divided by wires.
struct EnamelNumber: View {
    let value: String
    let label: String
    var size: CGFloat = 34
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            GudiNumber(value, size).foregroundStyle(g.ink)
            GudiText(label, 12.5, 400).foregroundStyle(g.ink2).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Children side by side with a wire between them (the numbers of a run, of a day, of a flight).
struct WireDivider: View {
    var width: CGFloat = 2
    @Environment(\.gudi) private var g
    var body: some View { Rectangle().fill(g.line).frame(width: width).frame(maxHeight: .infinity).accessibilityHidden(true) }
}

/// Children in a row by weights, all as tall as the tallest: the cells of a mosaic, the numbers of a card.
struct EnamelRow: Layout {
    var weights: [CGFloat] = []
    var spacing: CGFloat = 3
    private func widths(_ total: CGFloat, _ n: Int) -> [CGFloat] {
        let w = (0..<n).map { weights.indices.contains($0) ? weights[$0] : 1 }
        let free = max(total - spacing * CGFloat(max(0, n - 1)), 0), sum = max(w.reduce(0, +), 1)
        return w.map { free * $0 / sum }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 340
        let h = zip(subviews, widths(w, subviews.count)).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: w, height: h)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX
        for (s, w) in zip(subviews, widths(b.width, subviews.count)) {
            s.place(at: CGPoint(x: x, y: b.minY), anchor: .topLeading, proposal: ProposedViewSize(width: w, height: b.height))
            x += w + spacing
        }
    }
}

/// The silver frame of a mosaic: its cells sit in it with three points of metal between them.
struct MetalFrame: ViewModifier {
    var radius: CGFloat = 30
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.clipShape(RoundedRectangle(cornerRadius: radius - 4, style: .continuous)).padding(4)
            .background(shape.fill(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: Color(rgb: 0xB9C8C8), location: 0.4),
                                                          .init(color: Color(rgb: 0xF4F8F8), location: 0.6), .init(color: Color(rgb: 0xA9BABA), location: 1)],
                                                  startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: Color(rgb: 0x07272D, opacity: 0.4), radius: 14, y: 10))
    }
}

/// Numbers in a row with wires between them; one under another at the accessibility sizes.
struct EnamelNumbers: View {
    let items: [(String, String)]
    var size: CGFloat = 34
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        if dts.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) { ForEach(Array(items.enumerated()), id: \.offset) { _, it in EnamelNumber(value: it.0, label: it.1, size: size) } }
        } else {
            HStack(alignment: .top, spacing: 12) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, it in
                    if i > 0 { WireDivider() }
                    EnamelNumber(value: it.0, label: it.1, size: size)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A row of segments in one frame; the chosen one petrol.
struct EnamelSegments<ID: Hashable>: View {
    let items: [(ID, String)]
    let chosen: ID
    var size: CGFloat = 15
    let pick: (ID) -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.0) { id, label in
                let on = id == chosen
                Button { if !on { pick(id) } } label: { SegmentLabel(text: label, on: on, size: size) }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        .segmentFrame()
    }
}

struct SegmentLabel: View {
    let text: String
    let on: Bool
    var size: CGFloat = 15
    @Environment(\.gudi) private var g
    var body: some View {
        GudiText(text, size, 600).lineLimit(1).minimumScaleFactor(0.65)
            .foregroundStyle(on ? Color.white : g.ink)
            .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 46)
            .background { if on { EnamelFace(color: Enamel.petrol, shape: RoundedRectangle(cornerRadius: 14, style: .continuous), wire: 2, rim: 5) } }
            .contentShape(Rectangle())
    }
}

/// The head of a sheet that lies over a live map (food, useful places): the section's enamel with its title and pin, 78 high.
struct MapSheetHead: View {
    let section: Enamel.Section
    let title: String
    var sub: String? = nil

    var body: some View {
        let ink = section.ink
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                GudiText(title, 27, 700).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                if let sub { GudiText(sub, 13.5, 400).foregroundStyle(ink.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.8) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            EnamelPin(section, 72)
        }
        .padding(.leading, 18).padding(.trailing, 12).padding(.top, 8)
        .frame(minHeight: 78)
        .background(EnamelFace(color: section.color, shape: Rectangle(), wire: 0))
        .overlay(alignment: .top) { Capsule().fill(ink.opacity(0.45)).frame(width: 40, height: 4).padding(.top, 8) }
        .overlay(alignment: .bottom) { Rectangle().fill(Enamel.wire).frame(height: 2.5) }
    }
}

/// The body of a sheet that lies over a live map: the sheet's ground with the wire round its top.
struct MapSheetFrame: ViewModifier {
    @Environment(\.gudi) private var g
    func body(content: Content) -> some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous)
        content
            .background(g.surf)
            .clipShape(shape)
            .background(shape.fill(g.surf).ignoresSafeArea(edges: .bottom))
            .overlay(shape.strokeBorder(Enamel.wire, lineWidth: 2.5).allowsHitTesting(false))
            .shadow(color: Color(rgb: 0x07272D, opacity: 0.3), radius: 14, y: -3)
    }
}
