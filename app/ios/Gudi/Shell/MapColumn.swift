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
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if kobiBack { KobiCompass(action: onKobiBack).transition(.opacity) }
            if let p = photo { StageSwitch(photo: p, onPhoto: onPhoto) }
            if away && !kobiBack { HomeCompass(north: north, action: onHome).transition(.opacity) }
            Image(systemName: locateOn ? "location.fill" : "location")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(locateOn ? Color.white : g.ink)
                .frame(width: 44, height: 44)
                .background(Circle().fill(locateOn ? Color(red: 0.18, green: 0.48, blue: 1) : Color.clear))
                .glassSurface(radius: 22)
                .nameHold(S.locButton, above: false, action: onLocate)
                .accessibilityValue(locateOn ? S.appOn : S.appOff)
                .hintTarget("where")
        }
        .animation(.easeInOut(duration: 0.15), value: away)
        .animation(.easeInOut(duration: 0.15), value: kobiBack)
    }
}

/// A-058, A-060: the box under the pill: what "where am I" knows, in one text at a time, tap for its action. 12 sides, radius 18, min 56.
struct WhereBox: View {
    let words: WhereWords
    let onAction: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(words.dotOff ? g.ink2.opacity(0.4) : Color(red: 0.18, green: 0.48, blue: 1)).frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(words.title, 15, 700).foregroundStyle(g.ink).lineLimit(2)
                GudiText(words.sub, 13, 400).foregroundStyle(g.ink2).lineLimit(2)
            }
            Spacer(minLength: 0)
            if let a = words.action {
                Button(action: onAction) { GudiText(a, 14, 700).foregroundStyle(g.acc).frame(minHeight: 44) }.buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(g.surf))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(g.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}
