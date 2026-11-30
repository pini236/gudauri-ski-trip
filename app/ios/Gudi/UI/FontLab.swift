#if DEBUG
import SwiftUI
import UIKit
import GudiDomain

/// THROWAWAY (branch claude/ios-fontlab, never merged): one new-design screen in two typefaces, for Pini to choose by eye.
/// `-qaRoute fontlab:heebo` (Heebo for Hebrew and Latin, system font for Cyrillic, Noto Sans Georgian for Georgian)
/// or `fontlab:system` (the iPhone system font for everything, Noto Sans Georgian for Georgian only).
struct FontLabView: View {
    let heebo: Bool
    let lang: Lang
    let dark: Bool
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts

    private var he: Bool { lang == .he }
    private func L(_ h: String, _ e: String) -> String { he ? h : e }

    private enum Script { case latinHe, cyrillic, georgian }
    private func script(_ s: String) -> Script {
        for u in s.unicodeScalars {
            if (0x0400...0x04FF).contains(u.value) { return .cyrillic }
            if (0x10A0...0x10FF).contains(u.value) || (0x1C90...0x1CBF).contains(u.value) { return .georgian }
        }
        return .latinHe
    }

    /// Same sizes and weights in both routes; only the family differs.
    private func font(_ s: String, _ size: CGFloat, _ w: CGFloat) -> Font {
        let sz = dts >= .xxxLarge ? size * 1.35 : size   // body 17 to 23 pt at the largest size before accessibility
        switch script(s) {
        case .georgian: return variable("NotoSansGeorgian-Regular", sz, w)
        case .cyrillic: return .system(size: sz, weight: sysWeight(w))
        case .latinHe: return heebo ? variable("Heebo-Regular", sz, w) : .system(size: sz, weight: sysWeight(w))
        }
    }
    private func sysWeight(_ w: CGFloat) -> Font.Weight {
        switch w { case ..<350: .light; case ..<450: .regular; case ..<600: .medium; default: .bold }
    }
    private func variable(_ name: String, _ size: CGFloat, _ weight: CGFloat) -> Font {
        let d = UIFontDescriptor(fontAttributes: [.name: name, UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [NSNumber(value: 0x7767_6874): weight]])
        return Font(UIFont(descriptor: d, size: size))
    }
    private func T(_ s: String, _ size: CGFloat, _ w: CGFloat, _ color: Color? = nil) -> some View {
        Text(s).font(font(s, size, w)).foregroundColor(color ?? ski.colors.ink)
    }

    private var hero: UIImage? {
        Bundle.main.url(forResource: dark ? "hero-night" : "hero-noon", withExtension: "webp", subdirectory: "FontLab")
            .flatMap { try? Data(contentsOf: $0) }.flatMap(UIImage.init(data:))
    }

    var body: some View {
        let c = ski.colors
        let panel = dark ? Color(rgb: 0x16202C).opacity(0.92) : Color.white.opacity(0.94)
        ZStack(alignment: .top) {
            if let h = hero {
                Image(uiImage: h).resizable().scaledToFill().ignoresSafeArea()
            } else { c.snow.ignoresSafeArea() }
            VStack(spacing: 10) {
                pill(c, panel)
                sample(c, panel)
                Spacer(minLength: 0)
                HStack { runsButton(c, panel); Spacer() }
                runCard(c, panel)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 10)
        }
    }

    private func pill(_ c: SkiColors, _ panel: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(c.rule, lineWidth: 4)
                Circle().trim(from: 0, to: 11.0 / 14).stroke(c.green, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
            }.frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 1) {
                T(L("11 מתוך 14", "11 of 14"), 17, 700)
                T(L("מעליות פתוחות", "lifts open"), 12, 400, c.muted)
            }
            Spacer(minLength: 4)
            T("-6°", 20, 500)
            ZStack { Circle().fill(c.ink.opacity(0.1)); T(L("אני", "me"), 12, 500) }.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(panel, in: Capsule())
    }

    private func sample(_ c: SkiColors, _ panel: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            T("השלג הטוב ביותר הוא בבוקר, לפני שהמסלולים מתמלאים", 18, 400)
            T("השלג הטוב ביותר הוא בבוקר, לפני שהמסלולים מתמלאים", 14, 400)
            T("השלג הטוב ביותר הוא בבוקר, לפני שהמסלולים מתמלאים", 11, 400, c.muted)
            T("Best snow is in the morning, before the runs fill up", 14, 400)
            T("Лучший снег утром, пока трассы не заполнились", 14, 400)
            T("საუკეთესო თოვლი დილით არის, ტრასების გაჭედვამდე", 14, 400)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private func runsButton(_ c: SkiColors, _ panel: Color) -> some View {
        HStack(spacing: 10) {
            T("28", 40, 300)
            T(L("מסלולים", "Runs"), 15, 500)
            Image(systemName: "chevron.up").font(.system(size: 13, weight: .semibold)).foregroundColor(c.ink)
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .background(panel, in: Capsule())
    }

    private func runCard(_ c: SkiColors, _ panel: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                T("Tatra 2", 24, 700)
                Text("7A").font(font("7A", 13, 700)).foregroundColor(.white).padding(.horizontal, 8).padding(.vertical, 3).background(c.red, in: Rectangle())
                Spacer()
            }
            Profile().stroke(c.red, lineWidth: 3).frame(height: 44)
            HStack(alignment: .top) {
                stat("2.7", L("ק״מ", "km"))
                Spacer()
                stat("536", L("מ׳ ירידה", "m drop"))
                Spacer()
                stat("20°", L("שיפוע ממוצע", "avg slope"))
            }
            ZStack {
                Capsule().fill(Color(rgb: 0x6B4FE0))
                T(L("טיסה מעל המסלול", "Fly over the run"), 16, 500, .white)
            }.frame(height: 48)
            HStack(spacing: 8) {
                ForEach(0..<3) { _ in RoundedRectangle(cornerRadius: 6).fill(c.ink.opacity(0.12)).frame(width: 46, height: 30) }
                T(L("סרטונים · 3", "Videos · 3"), 13, 500, c.muted)
                Spacer()
                Image(systemName: "chevron.up").font(.system(size: 13, weight: .semibold)).foregroundColor(c.muted)
            }
        }
        .padding(14)
        .background(panel, in: RoundedRectangle(cornerRadius: 20))
    }

    private func stat(_ n: String, _ cap: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            T(n, 44, 300)
            T(cap, 12, 400, ski.colors.muted)
        }
    }

    private struct Profile: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            let pts: [CGFloat] = [0.0, 0.1, 0.25, 0.2, 0.45, 0.6, 0.55, 0.8, 1.0]
            for (i, y) in pts.enumerated() {
                let pt = CGPoint(x: r.minX + r.width * CGFloat(i) / CGFloat(pts.count - 1), y: r.minY + r.height * y)
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            return p
        }
    }
}
#endif
