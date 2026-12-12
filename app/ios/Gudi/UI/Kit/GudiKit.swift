import SwiftUI
import GudiDomain

/// The component kit of the redesign (part I1b), used by I3 to I9. Colours from `GudiColors`, text from `GudiText`.
enum GudiButtonKind { case primary, secondary, pill }

struct GudiButtonStyle: ButtonStyle {
    var kind: GudiButtonKind = .primary
    @Environment(\.gudi) private var g
    @ScaledMetric(relativeTo: .body) private var tall: CGFloat = 52

    func makeBody(configuration: Configuration) -> some View {
        let h = max(44, kind == .pill ? tall * 0.85 : tall)
        configuration.label
            .frame(minHeight: h)
            .padding(.horizontal, kind == .pill ? 16 : 22)
            .foregroundStyle(kind == .primary ? g.onAcc : g.ink)
            .background(shape.fill(kind == .primary ? g.acc : kind == .pill ? g.surf : Color.clear))
            .overlay(shape.stroke(kind == .primary ? Color.clear : g.line, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(shape)
    }
    private var shape: some Shape { RoundedRectangle(cornerRadius: kind == .pill ? 999 : 16, style: .continuous) }
}

/// The glass surface: translucent `surf` with a hairline; opaque `paper` with a darker `line` under reduced
/// transparency or increased contrast.
struct GlassSurface: ViewModifier {
    var radius: CGFloat = 20
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let solid = reduceTransparency || contrast == .increased
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(solid ? g.paper : g.surf))
            .overlay(shape.stroke(solid ? g.lineStrong : g.line, lineWidth: 1))
    }
}
extension View { func glassSurface(radius: CGFloat = 20) -> some View { modifier(GlassSurface(radius: radius)) } }

/// A skeleton bar of the real size, with a light sweeping over it (reduced motion: no sweep).
struct SkeletonBar: View {
    var width: CGFloat? = nil
    var height: CGFloat = 14
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweep = false

    var body: some View {
        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
            .fill(g.line)
            .frame(width: width, height: height)
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, g.halo.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.5)
                            .offset(x: sweep ? geo.size.width : -geo.size.width * 0.5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: height / 2, style: .continuous))
                }
            }
            .accessibilityHidden(true)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) { sweep = true }
            }
    }
}

/// B10: a long press on an icon-only button shows its name in a pill (32 high, radius 16, `ink` background, `bg` text
/// 13.5/600, 10 from the button, 150 ms in and out). The button's action does not run on the long press; the pill stays
/// while the finger is down and 1.5 s after. `onLongPressGesture`, not `.contextMenu`, not `.help`.
struct NameHoldModifier: ViewModifier {
    let name: String
    var above = true
    let action: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var seq = 0

    func body(content: Content) -> some View {
        content
            .onTapGesture { action() }
            .onLongPressGesture(minimumDuration: 0.5, pressing: { down in
                if down { Fx.shared.prepare(); seq += 1 }
                else if shown { let mine = seq; Task { try? await Task.sleep(for: .milliseconds(1500)); if seq == mine { shown = false } } }
            }, perform: { Fx.shared.impact(.medium); shown = true })
            .overlay(alignment: above ? .top : .bottom) {
                if shown {
                    GudiText(name, 13.5, 600)
                        .foregroundStyle(g.onInk)
                        .lineLimit(1)
                        .padding(.horizontal, 12).frame(height: 32)
                        .background(Capsule().fill(g.ink))
                        .fixedSize()
                        .offset(y: above ? -(32 + 10) : (32 + 10))
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92)))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .animation(.easeInOut(duration: 0.15), value: shown)
            .accessibilityLabel(name)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}
extension View {
    func nameHold(_ name: String, above: Bool = true, action: @escaping () -> Void) -> some View {
        modifier(NameHoldModifier(name: name, above: above, action: action))
    }
}
