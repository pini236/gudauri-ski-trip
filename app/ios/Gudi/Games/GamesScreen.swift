import SwiftUI
import UIKit
import GudiDomain

/// The games page of the new design (UX pass part 6, boards GA1 and GA2; Android `redesign/LiveGames.kt`): the veiled
/// mountain behind, the first card the game last played (or the merge game, to start), then the other four in a grid with
/// my best. Only the entry and the list are new; the games and their end screens do not change. The choices are plain
/// functions in `GamesRules` (as Android's), so a test can hold them.
enum GamesRules {
    static let all = ["merge", "descent", "school", "snowball", "fresh"]
    /// With no history: the merge game first, then the order of the board.
    static let first = "merge"
    static let defaultRest = ["descent", "school", "snowball", "fresh"]
    static let lastKey = "games_page.last_played"

    /// The first game and the other four; `last` is the key played last (nil with no history).
    static func order(last: String?) -> (first: String, rest: [String]) {
        guard let last, all.contains(last) else { return (first, defaultRest) }
        let rest = all.filter { $0 != last }.sorted { (defaultRest.firstIndex(of: $0) ?? 99) < (defaultRest.firstIndex(of: $1) ?? 99) }
        return (last, rest)
    }
    /// Two columns up to text scale 1.3, then one.
    static func columns(accessibilitySize: Bool) -> Int { accessibilitySize ? 1 : 2 }
}

/// Whether the game has any score or star on this phone, and my best as one line (the strings of Android's list).
@MainActor
private enum GamesInfo {
    static func played(_ g: String) -> Bool {
        switch g {
        case "school": return (1...LESSONS.count).contains { Bests.lesson($0) > 0 }
        case "snowball", "descent": return Bests.get(g) > 0 || (1...Rung.all.count).contains { Bests.level(g, $0) > 0 }
        default: return Bests.get(g) > 0
        }
    }
    static func name(_ g: String) -> String {
        switch g {
        case "merge": S.gamesMergeName
        case "descent": S.gamesDescentName
        case "school": S.gamesSchoolName
        case "snowball": S.gamesSnowballName
        default: S.gamesFreshName
        }
    }
    static func tag(_ g: String) -> String {
        switch g {
        case "merge": S.gamesMergeTag
        case "descent": S.gamesDescentTag
        case "school": S.gamesSchoolTag
        case "snowball": S.gamesSnowballTag
        default: S.gamesFreshTag
        }
    }
    static func thumb(_ g: String) -> String { g == "fresh" ? "fresh-snow" : g }
    static func best(_ g: String) -> String {
        if !played(g) { return S.appCabinNotPlayed }
        switch g {
        case "school":
            let n = max(1, (1...LESSONS.count).filter { Bests.lesson($0) > 0 }.count)
            return S.appCabinLesson(n: String(n), total: String(LESSONS.count))
        case "snowball":
            let n = max(1, (1...Rung.all.count).filter { Bests.level(g, $0) > 0 }.count)
            return S.appCabinLevel(n: String(n), total: String(Rung.all.count))
        default:
            let s = Bests.get(g)
            return s > 0 ? S.appCabinBest(score: String(s)) : S.gamesFreshMeta
        }
    }
}

struct GamesScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts
    @State private var hero: CGImage?
    @State private var last: String? = UserDefaults.standard.string(forKey: GamesRules.lastKey)

    var body: some View {
        let night = ski.colors.dark
        let k = GudiColors(night: night)
        let tile = night ? Color.white.opacity(0.07) : Color.white.opacity(0.74)
        let (first, rest) = GamesRules.order(last: last)
        let cols = GamesRules.columns(accessibilitySize: dts.isAccessibilitySize || dts >= .accessibility1)
        let open = { (g: String) in
            GameHaptics.tick(0.3)
            UserDefaults.standard.set(g, forKey: GamesRules.lastKey)
            last = g
            app.go(.game(g))
        }
        ZStack {
            (night ? Color(rgb: 0x0A1322) : Color(rgb: 0xE9EFF6)).ignoresSafeArea()
            // the picture fills the screen but must not size the stack: as a sibling of the header it made the stack taller than the screen
            // and pushed the header into the status bar (design review G1, I-42); in an overlay of a flexible clear view it only paints
            if let hero { Color.clear.overlay { Image(decorative: hero, scale: 1).resizable().scaledToFill() }.clipped().ignoresSafeArea() }
            k.veil.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button { GameHaptics.tick(0.2); dismiss() } label: {
                        Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(k.ink)
                            .frame(width: 44, height: 44).background(Circle().fill(k.surf))
                    }
                    .accessibilityLabel(S.appGBack)
                    GudiText(S.appCabinTitle, 21, 700).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                    GudiText(S.appGamesOffline, 12, 400).foregroundStyle(k.ink2).padding(.horizontal, 12).frame(height: 36)
                        .background(Capsule().fill(k.surf)).overlay(Capsule().stroke(k.line, lineWidth: 1))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                ScrollView {
                    VStack(spacing: 10) {
                        FirstCard(game: first, hasLast: last != nil, k: k, tile: tile) { open(first) }
                        let grid = Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: cols)
                        LazyVGrid(columns: grid, spacing: 10) {
                            ForEach(rest, id: \.self) { g in GridCard(game: g, k: k, tile: tile) { open(g) } }
                        }
                        // Yaniv: a plain entry until the games page (seven games) is built by its own session
                        Button { GameHaptics.tick(0.3); app.go(.game("yaniv")) } label: {
                            GudiText(S.yanivName, 18, 700).foregroundStyle(k.ink).frame(maxWidth: .infinity, minHeight: 56)
                                .background(RoundedRectangle(cornerRadius: 16).fill(tile))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(k.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 16).padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: night) {
            // the veiled mountain: the sunset picture by day, the night picture at night
            hero = await Task.detached(priority: .userInitiated) {
                StagePictures.url(night ? "hero-night.webp" : "hero-sunset.webp").flatMap(StagePictures.decode)
            }.value
        }
    }
}

private struct FirstCard: View {
    let game: String
    let hasLast: Bool
    let k: GudiColors
    let tile: Color
    let action: () -> Void

    var body: some View {
        let name = GamesInfo.name(game)
        let best = hasLast ? GamesInfo.best(game) : GamesInfo.tag(game)
        Button(action: action) {
            HStack(spacing: 0) {
                Thumb(name: GamesInfo.thumb(game)).frame(width: 150).frame(maxHeight: .infinity).clipped().accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(hasLast ? S.appGamesLast : S.appGamesStartHere, 12, 700).foregroundStyle(k.acc)
                    GudiText(name, 18, 700).foregroundStyle(k.ink).lineLimit(2)
                    GudiText(best, 12, 400).foregroundStyle(k.ink2).lineLimit(2)
                    GudiText(hasLast ? S.appGamesContinue : S.appGamesPlay, 13, 700).foregroundStyle(k.onAcc)
                        .padding(.horizontal, 14).frame(height: 32).background(Capsule().fill(k.acc)).padding(.top, 8)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
            }
            .frame(height: 140)
            .background(RoundedRectangle(cornerRadius: 20).fill(tile))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(k.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name). \(best)")
        .accessibilityAddTraits(.isButton)
    }
}

private struct GridCard: View {
    let game: String
    let k: GudiColors
    let tile: Color
    let action: () -> Void

    var body: some View {
        let name = GamesInfo.name(game)
        let best = GamesInfo.best(game)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Thumb(name: GamesInfo.thumb(game)).frame(height: 118).frame(maxWidth: .infinity).clipped().accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(name, 15, 700).foregroundStyle(k.ink).lineLimit(2)
                    GudiText(best, 12, 400).foregroundStyle(k.ink2).lineLimit(2)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(tile))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(k.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name). \(best)")
        .accessibilityAddTraits(.isButton)
    }
}

/// The game's picture (Data/thumbs), without a mark on it.
private struct Thumb: View {
    let name: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.13)
            if let img = Thumb.image(name) { Image(uiImage: img).resizable().scaledToFill() }
        }
    }

    @MainActor private static var cache: [String: UIImage] = [:]
    @MainActor static func image(_ name: String) -> UIImage? {
        if let i = cache[name] { return i }
        guard let url = Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "Data/thumbs"),
              let d = try? Data(contentsOf: url), let i = UIImage(data: d) else { return nil }
        cache[name] = i
        return i
    }
}
