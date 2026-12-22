import SwiftUI
import GudiDomain

/// The games' family components (design/games-page/project/g.css, lines 62 to 86; Android `games/yaniv/ui/GameKit.kt`): the corner
/// control `ctl`, the title stamp `stampT`, the segmented switch `seg`, the label `lb`, the row `rr`, the cream button `btnc`, the seat
/// label, and the printed cloth (`Cloth.dc.html`, Android `Cloth`). Shared by Yaniv and אליאס. Colours are the family's (`YanivStyle`).
enum GK {
    static let veil = YanivStyle.night.opacity(0.5)      // the dark field of a control
    static let veilRow = YanivStyle.night.opacity(0.42)  // a row
    static let hair = Color(rgb: 0xD9E5E4)               // the silver wire
    static let hairRow = Color(rgb: 0xD9E5E4).opacity(0.7)
    static let edge = Color(rgb: 0xBFB28C)               // the paper edge under a cream block
    static let label = YanivStyle.cream.opacity(0.82)
}

/// A line icon on a 24 unit grid; the back chevron points to the reading start (right in Hebrew).
struct GameIcon: View {
    enum Kind { case back, fwd, pause, pencil, rules }
    let kind: Kind
    var size: CGFloat = 22
    var color: Color = YanivStyle.cream
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        let rtl = dir == .rightToLeft
        Canvas { c, sz in
            let u = min(sz.width, sz.height) / 24
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * u, y: y * u) }
            var path = Path()
            switch kind {
            case .back, .fwd:
                let left = (kind == .back) != rtl // points left
                if left { path.move(to: p(15, 5)); path.addLine(to: p(8, 12)); path.addLine(to: p(15, 19)) }
                else { path.move(to: p(9, 5)); path.addLine(to: p(16, 12)); path.addLine(to: p(9, 19)) }
            case .pause:
                path.move(to: p(9, 6)); path.addLine(to: p(9, 18)); path.move(to: p(15, 6)); path.addLine(to: p(15, 18))
            case .rules:
                path.move(to: p(4, 7)); path.addLine(to: p(14, 7)); path.move(to: p(18, 7)); path.addLine(to: p(20, 7))
                path.move(to: p(4, 17)); path.addLine(to: p(6, 17)); path.move(to: p(10, 17)); path.addLine(to: p(20, 17))
                path.addEllipse(in: CGRect(x: 14 * u, y: 5 * u, width: 4 * u, height: 4 * u)); path.addEllipse(in: CGRect(x: 6 * u, y: 15 * u, width: 4 * u, height: 4 * u))
            case .pencil:
                path.move(to: p(4, 20)); path.addLine(to: p(8, 20)); path.addLine(to: p(19, 9)); path.addLine(to: p(15, 5)); path.addLine(to: p(4, 16)); path.closeSubpath()
            }
            c.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: (kind == .pause ? 2.8 : kind == .pencil ? 2 : 2.3) * u, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight) // the canvas is drawn in plain coordinates; the direction is read above
        .accessibilityHidden(true)
    }
}

/// `ctl`: a 48 pt dark square with a hairline cream frame (radius 14) and one icon; the words are for VoiceOver only.
struct GameCtl: View {
    let icon: GameIcon.Kind
    let a11y: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GameIcon(kind: icon)
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 14).fill(GK.veil))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(GK.hair, lineWidth: 2))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(a11y)
    }
}

/// `stampT`: the game's name as a cream ink stamp on the cloth: a thick outer line, a band of cloth, a thin inner line, Suez One,
/// tilted four degrees, on a faint dark field.
struct GameStampTitle: View {
    let text: String
    var size: CGFloat = 64

    var body: some View {
        Text(text).font(YanivStyle.shout(size, Strings.shared.lang)).foregroundStyle(YanivStyle.cream).lineLimit(1).fixedSize()
            .padding(.horizontal, 30).padding(.top, 8).padding(.bottom, 4)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(YanivStyle.night.opacity(0.28))
                    RoundedRectangle(cornerRadius: 12).strokeBorder(YanivStyle.cream, lineWidth: 4)
                    RoundedRectangle(cornerRadius: 6).strokeBorder(YanivStyle.cream, lineWidth: 1.5).padding(7.75)
                }
            }
            .rotationEffect(.degrees(-4))
            .accessibilityAddTraits(.isHeader)
    }
}

/// `lb`: the label over a group of controls.
struct GameLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(YanivStyle.rubik(13.5, 700)).foregroundStyle(GK.label).padding(.horizontal, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// `seg`: one dark band (radius 16, 50 high, 3 pt inside) with the options side by side; the chosen one is a cream block with ink in
/// weight 800 and a paper edge under it (so it is not told by colour alone).
struct GameSeg: View {
    let options: [String]
    let selected: Int
    var fontSize: CGFloat = 16
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options.indices, id: \.self) { i in
                let on = i == selected
                Button { onSelect(i) } label: {
                    Text(options[i]).font(YanivStyle.rubik(fontSize, on ? 800 : 700)).foregroundStyle(on ? YanivStyle.ink : YanivStyle.cream)
                        .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if on {
                                RoundedRectangle(cornerRadius: 12).fill(GK.edge).offset(y: 2)
                                RoundedRectangle(cornerRadius: 12).fill(YanivStyle.cream)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(options[i])
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(3)
        .frame(minHeight: 50)
        .background(RoundedRectangle(cornerRadius: 16).fill(GK.veil))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(GK.hair, lineWidth: 2))
    }
}

/// `rr`: a dark row with a hairline frame (radius 14), at least `minH` high.
struct GameRow<Content: View>: View {
    var minH: CGFloat = 48
    var dashed = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 10) { content() }
            .padding(.horizontal, 14).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: minH, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14).fill(GK.veilRow))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(GK.hairRow, style: StrokeStyle(lineWidth: 1.5, dash: dashed ? [5, 4] : [])))
    }
}

/// `btnc`: the one primary button: a saffron block, 58 high, radius 16, ink 19 in weight 800, a paper edge under it that closes
/// when pressed.
struct GameButtonC: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(YanivStyle.rubik(19, 800)).foregroundStyle(YanivStyle.ink).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity).frame(height: 58)
        }
        .buttonStyle(EdgeBlockStyle(fill: YanivStyle.saffron, edge: YanivStyle.saffronFoot, radius: 16, depth: 4))
        .accessibilityLabel(title)
    }
}

/// A raised block of `fill` with its edge `depth` under it, which closes when pressed (the family's buttons).
struct EdgeBlockStyle: ButtonStyle {
    let fill: Color
    var edge: Color = GK.edge
    var radius: CGFloat = 14
    var depth: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .offset(y: down ? depth : 0)
            .background(RoundedRectangle(cornerRadius: radius).fill(edge).offset(y: depth).opacity(down ? 0 : 1))
            .padding(.bottom, depth)
            .animation(.easeOut(duration: 0.08), value: down)
    }
}

/// A seat label (`seat`): a dark chip with a hairline frame, the seat's shape and the name (cut with an ellipsis); mine is cream.
/// On the seat's turn the frame is the seat's colour and breathes (`breathe` false: a still ring).
struct GameSeatChip: View {
    let seat: Int
    let name: String
    var turn = false
    var me = false
    var breathe = true
    @State private var lit = false

    var body: some View {
        let ring = YanivStyle.seatColors[seat % YanivStyle.seatColors.count]
        HStack(spacing: 7) {
            SeatShape(seat: seat).fill(ring).frame(width: 14, height: 14)
            Text(name).font(YanivStyle.rubik(14, 700)).foregroundStyle(me ? YanivStyle.ink : YanivStyle.cream).lineLimit(1).truncationMode(.tail)
        }
        .padding(.horizontal, 10).frame(height: 34)
        .background(RoundedRectangle(cornerRadius: 12).fill(me ? YanivStyle.cream : YanivStyle.night.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(turn ? ring.opacity(breathe && !lit ? 0.45 : 1) : GK.hair, lineWidth: turn ? 2.5 : 1.5))
        .onAppear { if turn && breathe { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { lit = true } } }
    }
}

/// The blue printed cloth (`Cloth.dc.html`): four-petal flowers and dots in cream at 8 percent on a 52 pt grid, a printed border
/// (a zigzag between two lines) at the top and the bottom, one warm lamp over the lower middle and a dark vignette.
struct GameCloth: View {
    var body: some View {
        Canvas { c, size in
            c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(YanivStyle.cloth))
            let step: CGFloat = 52, ink = GraphicsContext.Shading.color(YanivStyle.cream.opacity(0.08))
            let rx: CGFloat = 3.4, ry: CGFloat = 7, off: CGFloat = 9
            var flowers = Path()
            var y: CGFloat = 0
            while y < size.height + step {
                var x: CGFloat = 0
                while x < size.width + step {
                    let cx = x + step / 2, cy = y + step / 2
                    flowers.addEllipse(in: CGRect(x: cx - rx, y: cy - off - ry, width: 2 * rx, height: 2 * ry))
                    flowers.addEllipse(in: CGRect(x: cx - rx, y: cy + off - ry, width: 2 * rx, height: 2 * ry))
                    flowers.addEllipse(in: CGRect(x: cx - off - ry, y: cy - rx, width: 2 * ry, height: 2 * rx))
                    flowers.addEllipse(in: CGRect(x: cx + off - ry, y: cy - rx, width: 2 * ry, height: 2 * rx))
                    flowers.addEllipse(in: CGRect(x: cx - 2.6, y: cy - 2.6, width: 5.2, height: 5.2))
                    flowers.addEllipse(in: CGRect(x: x - 1.8, y: y - 1.8, width: 3.6, height: 3.6))
                    x += step
                }
                y += step
            }
            c.fill(flowers, with: ink)
            let line = YanivStyle.cream.opacity(0.3)
            for top in [6, size.height - 22] {
                var l = Path()
                l.move(to: CGPoint(x: 0, y: top)); l.addLine(to: CGPoint(x: size.width, y: top))
                l.move(to: CGPoint(x: 0, y: top + 16)); l.addLine(to: CGPoint(x: size.width, y: top + 16))
                c.stroke(l, with: .color(line), lineWidth: 1)
                var z = Path(); var zx: CGFloat = 0; var up = true
                z.move(to: CGPoint(x: 0, y: top + 11))
                while zx < size.width { zx += 4; z.addLine(to: CGPoint(x: zx, y: top + (up ? 5 : 11))); up.toggle() }
                c.stroke(z, with: .color(line), lineWidth: 1.4)
            }
            let all = Path(CGRect(origin: .zero, size: size))
            c.fill(all, with: .radialGradient(Gradient(colors: [YanivStyle.amber.opacity(0.17), .clear]),
                                              center: CGPoint(x: size.width / 2, y: size.height * 0.66), startRadius: 0, endRadius: size.width * 0.78))
            c.fill(all, with: .radialGradient(Gradient(stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 0.42),
                                                               .init(color: YanivStyle.night.opacity(0.66), location: 1)]),
                                              center: CGPoint(x: size.width / 2, y: size.height / 2), startRadius: 0, endRadius: size.height * 0.62))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A big button: a raised block of `fill` with the printed edge under it, which closes when it is pressed (Android `Button` in ExplainParts).
struct BlockButton: View {
    let title: String
    let fill: Color
    let onFace: Color
    var size: CGFloat = 18
    let action: () -> Void

    init(title: String, fill: Color, onFace: Color, size: CGFloat = 18, action: @escaping () -> Void) {
        self.title = title; self.fill = fill; self.onFace = onFace; self.size = size; self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title).font(YanivStyle.rubik(size, 800)).foregroundStyle(onFace).multilineTextAlignment(.center).lineLimit(2)
                .padding(.horizontal, 20).frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(EdgeBlockStyle(fill: fill, edge: fill == YanivStyle.cream ? GK.edge : YanivStyle.night.opacity(0.45), radius: 14, depth: 4))
        .accessibilityLabel(title)
    }
}
