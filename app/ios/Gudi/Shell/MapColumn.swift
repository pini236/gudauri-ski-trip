import SwiftUI

/// A-054, A-055: the button column at the end side (right in left-to-right, left in Hebrew), 12 from the edge, 44 round glass, icon 20, gap 8.
/// From the top: the compass of the Kobi side (picture only), the picture/live switch, the compass home (once the view has moved) and
/// where-am-I. The switch shows the user's choice: in a moment of the live model it does not move.
struct MapColumn: View {
    let locateOn: Bool
    let onLocate: () -> Void
    /// The view has moved from the opening one: the compass shows, its needle turned to north.
    var away = false
    var north = 0.0
    var onHome: () -> Void = {}
    /// nil: the live model cannot run here (no Metal) and there is no switch.
    var photo: Bool?
    var onPhoto: (Bool) -> Void = { _ in }
    var kobiBack = false
    var onKobiBack: () -> Void = {}

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if kobiBack { KobiCompass(action: onKobiBack).transition(.opacity) }
            VStack(spacing: 0) {
                if away && !kobiBack { HomeCompass(north: north, action: onHome).transition(.opacity); wire }
                if let p = photo { StageSwitch(photo: p, onPhoto: onPhoto); wire }
                ZStack {
                    Color.black.opacity(locateOn ? 0.22 : 0)
                    Image(systemName: locateOn ? "location.fill" : "location").font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(locateOn ? Enamel.saffron : Color.white)
                }
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
                .nameHold(S.locButton, above: false, action: onLocate)
                .accessibilityValue(locateOn ? S.appOn : S.appOff)
                .hintTarget("where")
            }
            .frame(width: 48)
            .glassSurface(radius: 16)
        }
        .animation(.easeInOut(duration: 0.15), value: away)
        .animation(.easeInOut(duration: 0.15), value: kobiBack)
    }

    private var wire: some View { Rectangle().fill(Enamel.wire).frame(width: 48, height: 2).accessibilityHidden(true) }
}

/// A-058, A-060: the box under the pill: what "where am I" knows, in one text at a time, tap for its action. 12 sides, radius 18, min 56.
struct WhereBox: View {
    let words: WhereWords
    let onAction: () -> Void
    private let g = GudiColors.chrome

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(words.dotOff ? g.ink2.opacity(0.4) : Enamel.you).frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(words.title, 15, 700).foregroundStyle(g.ink).lineLimit(2)
                GudiText(words.sub, 13, 400).foregroundStyle(g.ink2).lineLimit(2)
            }
            Spacer(minLength: 0)
            if let a = words.action {
                Button(action: onAction) { GudiText(a, 14, 700).foregroundStyle(g.acc).frame(minHeight: 44) }.buttonStyle(.press)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 56)
        .glassSurface(radius: 18)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}
