import SwiftUI
import Observation
import GudiDomain

/// Asks the app root for the dark scheme while a game is fully up, so the status bar is light on the cloth (the iPhone side of
/// Android's light status bar). The root `.preferredColorScheme` in `App/GudiApp.swift` outranks any preference set inside the
/// games, so the games only raise this flag and the root reads it.
@MainActor @Observable
final class GameChrome {
    static let shared = GameChrome()
    var forceDark = false
    /// Pages with a petrol head on screen now (`lightStatus`).
    var lights = 0
    /// QA only: a bare scene lies over the page that asked.
    var covered = false
    var light: Bool { forceDark || (lights > 0 && !covered) }
}

/// The light status bar over a petrol head, by day too.
private struct LightStatus: ViewModifier {
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .onAppear { if !on { on = true; GameChrome.shared.lights += 1 } }
            .onDisappear { if on { on = false; GameChrome.shared.lights -= 1 } }
    }
}
extension View {
    func lightStatus() -> some View { modifier(LightStatus()) }
}

/// The light status bar for a game screen however it was opened (design review IC1): a game pushed without the cloth rise (a
/// link, the screenshots' `game:yaniv` and `game:explain` routes) raises the flag itself while it is on screen; under the rise the
/// flag stays with `ClothRiseLayer`, which raises it only when the rise has finished, so the games page never flashes dark.
private struct GameChromeFlag: ViewModifier {
    @Environment(\.gameExit) private var underRise
    func body(content: Content) -> some View {
        content
            .onAppear { if underRise == nil { GameChrome.shared.forceDark = true } }
            .onDisappear { if underRise == nil { GameChrome.shared.forceDark = false } }
    }
}
extension View {
    func gameChrome() -> some View { modifier(GameChromeFlag()) }
}

/// How a game leaves when it was opened by the cloth rise: the game's own back controls call this instead of `dismiss`, so they
/// leave the same way they came (Android `ClothRiseHost`'s `back`). Nil when the game was pushed (a link, the screenshots).
struct GameExit: Sendable {
    let run: @MainActor @Sendable () -> Void
}
private struct GameExitKey: EnvironmentKey { static let defaultValue: GameExit? = nil }
extension EnvironmentValues {
    var gameExit: GameExit? {
        get { self[GameExitKey.self] }
        set { self[GameExitKey.self] = newValue }
    }
}

/// The game's cloth rising from its tile over the games page (board `PL1`, ROUND2-BRIEF section 3; Android `ClothRiseHost`): the
/// game is cut to a rectangle that grows from the tile to the screen in 320 ms (the top edge leads), the tile's picture fades from
/// the cloth in the first 45 percent, a soft shadow lifts it off the page; back runs it down in 280 ms. Reduce Motion: a
/// cross-fade. The numbers are `ClothRise` (GudiDomain), held by its test.
struct ClothRiseLayer: View {
    let game: String                 // the games-page id: yaniv or alias
    let tile: CGRect                 // the tapped tile, in global points
    let onGone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var t = 0.0
    @State private var leaving = false
    /// The game is fully up: only then the window takes the dark scheme, so the status bar is light on the cloth (the iPhone side of
    /// Android's light status bar). Set when the rise has finished, dropped at the first frame of the lowering, so the games page
    /// under the cloth never flashes dark. The preference goes with this view, so a system back swipe that pops the page clears it.
    @State private var risen = false

    var body: some View {
        // I-65: the rise ignores the safe area to fill the screen, which also zeroed the game's own insets, so its top bar (the
        // exit button) sat under the status bar and the Dynamic Island. The real insets are read outside and given back to the game.
        GeometryReader { outer in
            let ins = outer.safeAreaInsets
            rise(EdgeInsets(top: ins.top, leading: ins.leading, bottom: ins.bottom, trailing: ins.trailing))
        }
    }

    private func rise(_ ins: EdgeInsets) -> some View {
        GeometryReader { g in
            let origin = g.frame(in: .global).origin
            let from = ClothRise.Box(x: tile.minX - origin.x, y: tile.minY - origin.y, w: tile.width, h: tile.height)
            let to = ClothRise.Box(x: 0, y: 0, w: g.size.width, h: g.size.height)
            GameScreen(id: GamesRules.route(game))
                .safeAreaPadding(ins)
                .frame(width: g.size.width, height: g.size.height)
                .environment(\.gameExit, GameExit(run: { leave() }))
                .modifier(ClothCut(t: t, from: from, to: to, calm: calm, art: game == "yaniv" ? .yaniv : .alias))
        }
        .ignoresSafeArea()
        .onChange(of: risen) { _, up in GameChrome.shared.forceDark = up }
        .onDisappear { GameChrome.shared.forceDark = false }
        .onAppear {
            withAnimation(calm ? .linear(duration: 0.2) : .timingCurve(0.2, 0, 0, 1, duration: ClothRise.up)) { t = 1 } completion: { if !leaving { risen = true } }
        }
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        risen = false
        withAnimation(calm ? .linear(duration: 0.16) : .timingCurve(0.4, 0, 1, 1, duration: ClothRise.down)) { t = 0 } completion: { onGone() }
    }
}

/// The cut, the shadow and the tile's picture for one moment `t` of the rise (animatable, so every frame is computed from t).
private struct ClothCut: ViewModifier, Animatable {
    var t: Double
    let from: ClothRise.Box
    let to: ClothRise.Box
    let calm: Bool
    let art: GameArt.Kind
    nonisolated var animatableData: Double { get { t } set { t = newValue } }

    func body(content: Content) -> some View {
        if calm {
            content.opacity(t)
        } else if t >= 1 {
            content
        } else {
            let b = ClothRise.box(from: from, to: to, t: t)
            let rect = CGRect(x: b.x, y: b.y, width: b.w, height: b.h)
            let r = ClothRise.radius(t), s = ClothRise.shadow(t)
            ZStack(alignment: .topLeading) {
                // the cloth's shadow on the page
                ForEach(1...3, id: \.self) { k in
                    let d = CGFloat(4 * k) * s
                    RoundedRectangle(cornerRadius: r + d).fill(Color.black.opacity(0.10 * s))
                        .frame(width: rect.width + d, height: rect.height).offset(x: rect.minX - d / 2, y: rect.minY + d)
                }
                content
                    .clipShape(ClothShape(rect: rect, radius: r))
                // the tile's picture rides on the cloth, stretched with it, gone by 45 percent of the way
                GameArt(kind: art)
                    .frame(width: rect.width, height: rect.height)
                    .clipShape(RoundedRectangle(cornerRadius: r))
                    .offset(x: rect.minX, y: rect.minY)
                    .opacity(ClothRise.picture(t))
                    .allowsHitTesting(false)
            }
        }
    }
}

private struct ClothShape: Shape {
    let rect: CGRect
    let radius: CGFloat
    func path(in _: CGRect) -> Path { Path(roundedRect: rect, cornerRadius: radius) }
}
