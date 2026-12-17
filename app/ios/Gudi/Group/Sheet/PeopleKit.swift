import SwiftUI
import GudiDomain

/// A person's circle (design/handoff/2026-11-23-redesign-people, section 1): the first letter on one of seven colours,
/// by the user id, the same person the same colour on every screen. No photos. Hidden from VoiceOver: the name is read
/// from the row.
struct PersonCircle: View {
    let userId: String
    let name: String
    var size: CGFloat = 36
    /// The small circle overlaps its neighbours and has a ring in the surface below it.
    var ring: Color? = nil
    var group = false

    var body: some View {
        let hex = group ? PeopleRules.groupColor : PeopleRules.color(userId)
        Circle().fill(Color(rgb: hex))
            .frame(width: size, height: size)
            .overlay { GudiText(PeopleRules.initial(name), size * 0.42, 700).foregroundStyle(.white) }
            .overlay { if let ring { Circle().stroke(ring, lineWidth: 2) } }
            .accessibilityHidden(true)
    }
}

/// Up to six small circles, overlapping by 8, and "+N" in a `line` circle for the rest (R02, R04).
struct PersonStack: View {
    let people: [(id: String, name: String)]
    var ring: Color
    @Environment(\.gudi) private var g

    var body: some View {
        let (shown, more) = PeopleRules.circles(people.count)
        HStack(spacing: -8) {
            ForEach(Array(people.prefix(shown).enumerated()), id: \.offset) { _, p in PersonCircle(userId: p.id, name: p.name, size: 28, ring: ring) }
            if more > 0 {
                Circle().fill(g.line).frame(width: 28, height: 28).overlay(Circle().stroke(ring, lineWidth: 2))
                    .overlay { GudiText("+\(more)", 11, 700).foregroundStyle(g.ink2) }.accessibilityHidden(true)
            }
        }
    }
}

/// The role tag (height 20, radius 9, border 1, text 11/700 in `ink2`).
struct RoleTag: View {
    let text: String
    @Environment(\.gudi) private var g
    /// Round 3 (`GL12`, `GL40`): a 22 high pill on the name's line, no border, the text centred; it never shrinks.
    var body: some View {
        GudiText(text, 11, 700).foregroundStyle(g.ink2).lineLimit(1).fixedSize().padding(.horizontal, 8)
            .frame(height: 22).background(Capsule().fill(g.line))
    }
}

/// A row (`rl`): at least 54 high, title 15.5/500, a sub line 12.5 in `ink2`, an end view; the whole row is the target.
struct PeopleRow<Lead: View, End: View>: View {
    let title: String
    var sub: String? = nil
    var danger = false
    /// A role tag right after the title on its line (`GL12`): the title ellipsizes, the tag never.
    var tag: String? = nil
    /// A small pin at the start of the sub line (the member is on the map, `GL12`).
    var subPin = false
    @ViewBuilder var lead: () -> Lead
    @ViewBuilder var end: () -> End
    @Environment(\.gudi) private var g

    var body: some View {
        HStack(spacing: 12) {
            lead()
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    GudiText(title, 15.5, danger ? 700 : 500).foregroundStyle(danger ? g.red : g.ink).lineLimit(tag == nil ? nil : 1).truncationMode(.tail)
                    if let tag { RoleTag(text: tag).layoutPriority(1) }
                }
                if let sub {
                    HStack(spacing: 4) {
                        if subPin { Image(systemName: "mappin").font(.system(size: 11, weight: .bold)).foregroundStyle(g.acc).frame(width: 14).accessibilityHidden(true) }
                        GudiText(sub, 12.5, 400).foregroundStyle(g.ink2)
                    }
                }
            }
            Spacer(minLength: 0)
            end()
        }
        .frame(minHeight: 54)
        .accessibilityElement(children: .combine)
    }
}

/// The hairline between rows.
struct PeopleDivider: View {
    @Environment(\.gudi) private var g
    var body: some View { Rectangle().fill(g.line).frame(height: 1) }
}

/// A switch-like bell for a meetup's reminder: filled when on, outline when off; the whole 44 x 44 is the target.
struct BellButton: View {
    let on: Bool
    let label: String
    let action: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: action) {
            Image(systemName: on ? "bell.fill" : "bell").font(.system(size: 17)).foregroundStyle(on ? g.acc : g.ink2).frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label).accessibilityValue(on ? S.appOn : S.appOff).accessibilityAddTraits(.isToggle)
    }
}

/// A text field (height 52, radius 16, border 1 in `line`, 2 in `acc` in focus, text 16).
struct PeopleField: View {
    let label: String
    @Binding var text: String
    var hint = ""
    var max = 40
    @FocusState private var focused: Bool
    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski

    var body: some View {
        TextField("", text: $text, prompt: Text(hint).foregroundStyle(g.ink2.opacity(0.7)))
            .font(Font(GudiFace.uiFont(.heebo, size: 16, weight: 400)))
            .foregroundStyle(g.ink).focused($focused)
            .padding(.horizontal, 16).frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(focused ? g.acc : g.line, lineWidth: focused ? 2 : 1))
            .environment(\.layoutDirection, ski.type.lang.rtl ? .rightToLeft : .leftToRight)
            .accessibilityLabel(label)
            .onChange(of: text) { _, v in if v.count > max { text = String(v.prefix(max)) } }
    }
}

/// A text link (14.5 / 700 in `acc`, at least 44 high).
struct PeopleLink: View {
    let text: String
    var danger = false
    let action: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: action) { GudiText(text, 14.5, 700).foregroundStyle(danger ? g.red : g.acc).frame(minHeight: 44) }.buttonStyle(.plain)
    }
}
