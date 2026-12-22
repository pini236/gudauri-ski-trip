import SwiftUI
import GudiDomain

/// The language, from the home page (decision 47, as Android's home/LangSheet.kt): a small tag in the head with the
/// language's mark (עב, EN, RU, KA) opens the list.
struct LangTag: View {
    let action: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        Button(action: action) {
            Text(ski.type.lang.code).font(ski.type.text(13, .bold)).foregroundStyle(c.ink)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .overlay(Rectangle().stroke(c.ink, lineWidth: 1.5))
                .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.press)
        .accessibilityLabel(S.appLangButton(name: ski.type.lang.name))
    }
}

/// The list (the site's .lang-sheet): each language in its own script and title font, so anyone finds theirs even in a
/// language they do not read, and "from the phone" goes back to the phone's language.
struct LangSheet: View {
    /// A language, or nil for the phone's.
    let onPick: (Lang?) -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let current = ski.type.lang
        EnamelSheet(section: .village, title: S.aboutLanguage + (current == .en ? "" : " · \u{2068}Language\u{2069}"), sub: S.aboutLanguageHint, onBack: { dismiss() }) {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Lang.allCases, id: \.self) { l in row(l, on: l == current) }
                    Button { onPick(nil) } label: {
                        GudiText(S.appLangPhone, 15, 700).foregroundStyle(g.acc).frame(minHeight: 48)
                    }
                    .buttonStyle(.press).padding(.top, 6)
                }
                .padding(16)
            }
            .scrollIndicators(.hidden)
        }
        .gudiColors(night: ski.colors.dark)
        .environment(\.layoutDirection, current.rtl ? .rightToLeft : .leftToRight)
    }

    private var g: GudiColors { GudiColors(night: ski.colors.dark) }

    private func row(_ l: Lang, on: Bool) -> some View {
        Button { onPick(l) } label: {
            HStack {
                Text(l.name).font(SkiType(lang: l).display(30)).foregroundStyle(on ? Color.white : g.ink)
                Spacer()
                if on { Image(systemName: "checkmark").font(.system(size: 18, weight: .heavy)).foregroundStyle(Enamel.saffron) }
            }
            .padding(.horizontal, 18).frame(minHeight: 60)
            .enamelChip(on, radius: 16)
            .contentShape(Rectangle())
            // each row in its own direction, whatever the app's language is now
            .environment(\.layoutDirection, l.rtl ? .rightToLeft : .leftToRight)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
