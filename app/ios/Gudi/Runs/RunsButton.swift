import SwiftUI
import GudiDomain

/// The "מסלולים" button of the bottom bar, version 4, option A "the window" (design/handoff/2026-11-27-redesign-run-button-v4):
/// a surface with the app's own mountain picture, in the light of the hour, cropped on the peak at the end edge and fading
/// toward the word; the word, the count, an up chevron. Identical at 28 and at 120 runs (only the count changes).
/// Entry view for the shell owner: it takes the hero picture of the current light (`StagePictures.get`) and cuts the crop
/// itself with `RunsCrop` (the packaged seven thumbs are not in the package yet: an architect question in the I4 report).
struct RunsButton: View {
    let count: Int
    /// The hero picture of the mountain's light now, nil while it loads (the surface shows alone). Only the fallback: when
    /// `light` names one of the seven packaged thumbs, the thumb is used and this picture is not read.
    let image: CGImage?
    /// The mountain's light now (`dawn`, `morning`, `noon`, `after`, `sunset`, `blue`, `night`): picks the packaged thumb.
    var light: String? = nil
    /// The width in points of the view the hero picture was laid out for (the peak's contract), for the crop.
    var heroWidth: CGFloat = 390
    /// The night picture is brightened (1.7 on Android).
    var night = false
    var hidden = false
    /// The window already cut (the shell keeps only the crop, never the whole hero picture): used as is, `image` is then ignored.
    var cropped: CGImage? = nil
    let action: () -> Void

    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir
    @Environment(\.colorScheme) private var scheme
    /// I-26: the plate follows the app's dark theme too; the picture's own brightening follows only the mountain's light (`night`).
    private var dark: Bool { night || scheme == .dark }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var scaledHeight: CGFloat = 48
    /// I-41: the same height as the dock's menu button (`Dock.tap`: 48 grown with the text, at most 64).
    private var height: CGFloat { min(scaledHeight, 64) }
    @State private var crop: CGImage?
    @GestureState private var pressed = false

    var body: some View {
        let rtl = dir == .rightToLeft
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        GeometryReader { geo in
            let narrow = geo.size.width < 175
            ZStack {
                shape.fill(LinearGradient(colors: dark ? [Color(red: 0.11, green: 0.17, blue: 0.28), Color(red: 0.07, green: 0.11, blue: 0.19)]
                                                         : [.white, Color(red: 0.93, green: 0.96, blue: 0.98)], startPoint: .top, endPoint: .bottom))
                // the picture sits at the end edge, fading toward the word (it never mirrors)
                HStack(spacing: 0) {
                    // the row mirrors with the layout direction, so this is always the end edge
                    Spacer(minLength: 0)
                    window(width: narrow ? 84 : (pressed ? 150 : 132), endOnLeft: rtl)
                }
                HStack(spacing: 7) {
                    GudiText(S.appRunsButton, narrow ? 16 : 17, 700).foregroundStyle(g.ink).lineLimit(1)
                    if !narrow { GudiNumber(String(count), 13.5, weight: 700).foregroundStyle(g.ink2) }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 18)
                HStack {
                    Spacer(minLength: 0)
                    Chevron().stroke(g.ink, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)).frame(width: 18, height: 18)
                        .shadow(color: g.halo.opacity(0.6), radius: 3)
                        .padding(.trailing, 12)
                }
                shape.stroke(dark ? Color.white.opacity(0.12) : Color(red: 0.05, green: 0.13, blue: 0.2).opacity(0.10), lineWidth: 1)
            }
            .clipShape(shape)
            .shadow(color: .black.opacity(0.14), radius: 8, y: 2)
        }
        .frame(height: height)
        .scaleEffect(pressed && !reduceMotion ? 0.965 : 1)
        .animation(.easeOut(duration: 0.09), value: pressed)
        .opacity(hidden ? 0 : 1)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).updating($pressed) { _, s, _ in s = true }.onEnded { v in
            if abs(v.translation.width) < 10 && abs(v.translation.height) < 10 { action() }
        })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appRunsButton + ", " + String(count))
        .accessibilityHint(S.appSrDockFind)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
        .task(id: CropKey(image: (cropped ?? image).map { ObjectIdentifier($0) }, light: light, rtl: rtl)) {
            if let light, let t = await RunsThumb.packaged(light: light, endOnLeft: rtl) { withAnimation(.easeInOut(duration: reduceMotion ? 0.01 : 0.6)) { crop = t }; return }
            if let cropped { crop = cropped; return }
            guard let image else { crop = nil; return }
            crop = RunsThumb.crop(hero: image, heroWidth: heroWidth, endOnLeft: rtl)
        }
    }

    private struct CropKey: Hashable { let image: ObjectIdentifier?; let light: String?; let rtl: Bool }

    @ViewBuilder private func window(width: CGFloat, endOnLeft: Bool) -> some View {
        if let crop {
            Image(decorative: crop, scale: 1)
                .resizable().scaledToFill()
                .brightness(night ? 0.2 : 0)
                .frame(width: width).clipped()
                .scaleEffect(pressed && !reduceMotion ? 1.1 : 1)
                .mask(LinearGradient(stops: endOnLeft
                    ? [.init(color: .black, location: 0), .init(color: .black, location: 0.46), .init(color: .clear, location: 0.96), .init(color: .clear, location: 1)]
                    : [.init(color: .clear, location: 0), .init(color: .clear, location: 0.04), .init(color: .black, location: 0.54), .init(color: .black, location: 1)],
                                     startPoint: .leading, endPoint: .trailing))
                // the layout direction must not turn the picture or its fade
                .environment(\.layoutDirection, .leftToRight)
                .transition(.opacity)
        } else {
            Color.clear.frame(width: width)
        }
    }

    private struct Chevron: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.width * 0.12, y: r.height * 0.66))
            p.addLine(to: CGPoint(x: r.width * 0.5, y: r.height * 0.3))
            p.addLine(to: CGPoint(x: r.width * 0.88, y: r.height * 0.66))
            return p
        }
    }
}

/// The button's picture: the packaged thumb of the light (`Data/peak/runs/runs-<light>-<l|r>.webp`, cut by
/// `tools/build-runs-thumbs.py` with the numbers of `RunsCrop`), or, as a fallback, the window cut out of a hero picture.
enum RunsThumb {
    /// The packaged thumb of `light`, decoded off the main thread; nil when the light has none or the file is missing.
    static func packaged(light: String, endOnLeft: Bool) async -> CGImage? {
        guard let file = RunsThumbs.file(light: light, endOnLeft: endOnLeft) else { return nil }
        return await Task.detached(priority: .userInitiated) {
            let name = (file as NSString).deletingPathExtension
            return Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "Data/peak/runs").flatMap(StagePictures.decode)
        }.value
    }

    static func crop(hero: CGImage, heroWidth: CGFloat, endOnLeft: Bool) -> CGImage? {
        let r = RunsCrop.rect(fullW: hero.width, fullH: hero.height, viewW: Float(heroWidth), endOnLeft: endOnLeft)
        return hero.cropping(to: CGRect(x: r[0], y: r[1], width: r[2], height: r[3]))
    }
}
