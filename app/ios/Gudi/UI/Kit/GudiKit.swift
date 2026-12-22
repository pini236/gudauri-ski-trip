import SwiftUI
import GudiDomain

/// The component kit of the redesign (part I1b), used by I3 to I9. Colours from `GudiColors`, text from `GudiText`.
enum GudiButtonKind { case primary, secondary, pill }

struct GudiButtonStyle: ButtonStyle {
    var kind: GudiButtonKind = .primary
    @Environment(\.gudi) private var g
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var tall: CGFloat = 52

    func makeBody(configuration: Configuration) -> some View {
        let h = max(44, kind == .pill ? tall * 0.85 : tall)
        let r: CGFloat = kind == .pill ? 14 : 16
        let down = configuration.isPressed && !reduceMotion
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        configuration.label
            .frame(minHeight: h)
            .padding(.horizontal, kind == .pill ? 16 : 22)
            .foregroundStyle(kind == .primary ? Enamel.ink : g.ink)
            .background {
                if kind == .primary { SaffronFace(radius: r, pressed: down) } else {
                    shape.fill(kind == .pill ? g.paper : Color.clear).overlay(shape.strokeBorder(g.line, lineWidth: 2))
                }
            }
            .offset(y: down ? 3 : 0)
            .opacity(enabled ? (configuration.isPressed && reduceMotion ? 0.8 : 1) : 0.5)
            .contentShape(shape)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}

/// A piece of the chrome over the mountain: petrol enamel with a wire (`EnamelFace` is flat under reduced transparency or increased
/// contrast). What stands on it takes its colours from `GudiColors.chrome`.
extension View { func glassSurface(radius: CGFloat = 18) -> some View { enamel(radius: radius) } }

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

/// B10: a long press on an icon-only button shows its name in a pill (32 high, an enamel tag, white text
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
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .padding(.horizontal, 12).frame(height: 32)
                        .enamel(radius: 11, lift: false)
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
