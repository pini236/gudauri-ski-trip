import SwiftUI
import UIKit
import GudiDomain

/// The games page of the new design (UX pass part 6, boards GA1 and GA2; Android `redesign/LiveGames.kt`): the veiled
/// mountain behind, the first card the game last played (or the merge game, to start), then the other four in a grid with
/// my best. Only the entry and the list are new; the games and their end screens do not change. The choices are plain
/// functions in `GamesRules` (as Android's), so a test can hold them.
enum GamesRules {
    static let lastKey = "games_page.last_played"
    /// The games that were opened on this phone (for the `חדש` stamp), beside the last played.
    static let playedKey = "games_page.played"
    static func played() -> [String] { UserDefaults.standard.stringArray(forKey: playedKey) ?? [] }
    static func markOpened(_ g: String) {
        UserDefaults.standard.set(g, forKey: lastKey)
        var p = played(); if !p.contains(g) { p.append(g); UserDefaults.standard.set(p, forKey: playedKey) }
    }
    /// The route id of a tile (the explaining game's tile is `alias`, its screen `explain`).
    static func route(_ g: String) -> String { g == "alias" ? "explain" : g }
}

/// Whether the game has any score or star on this phone, and my best as one line (the strings of Android's list).
@MainActor
private enum GamesInfo {
    static func played(_ g: String) -> Bool {
        switch g {
        case "yaniv", "alias": return false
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
        case "yaniv": S.yanivName
        case "alias": S.explainName
        default: S.gamesFreshName
        }
    }
    static func tag(_ g: String) -> String {
        switch g {
        case "merge": S.gamesMergeTag
        case "descent": S.gamesDescentTag
        case "school": S.gamesSchoolTag
        case "snowball": S.gamesSnowballTag
        case "yaniv", "alias": S.appGamesPlay
        default: S.gamesFreshTag
        }
    }
    static func thumb(_ g: String) -> String { g == "fresh" ? "fresh-snow" : g }
    /// A game waiting to be continued (Yaniv and אליאס keep one).
    static func inProgress(_ g: String) -> Bool {
        switch g {
        case "yaniv": YanivModel.hasSavedGame()
        case "alias": ExplainStore.hasSavedGame()
        default: false
        }
    }
    /// The tile's status line: one rule for the seven games (`GamesStatus`, held by `tools/fixtures/games-status.json`).
    static func status(_ g: String) -> String {
        let hasBest = !["yaniv", "alias"].contains(g) && played(g)
        let line = GamesStatus.line(game: g, inProgress: inProgress(g), record: GameRecords.record(g), hasBest: hasBest)
        switch line.key {
        case GamesStatus.midgame: return S.appGamesMidgame
        case GamesStatus.yanivWon: return S.appGamesYanivWon(wins: String(line.args[0]), games: String(line.args[1]))
        case GamesStatus.yanivPlayed: return S.appGamesYanivPlayed(games: String(line.args[0]))
        case GamesStatus.aliasWords: return S.appGamesAliasWords(words: String(line.args[0]))
        case GamesStatus.best: return best(g)
        default: return S.appGamesFreshMeta
        }
    }
    private static func best(_ g: String) -> String {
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
    @State private var started = GameRecords.started()
    @State private var mid: Set<String> = []
    /// The tiles' places (global points) and the game rising from one (Yaniv and אליאס only, board `PL1`).
    @State private var frames: [String: CGRect] = [:]
    @State private var rise: Rise?
    private struct Rise: Equatable { let game: String; let tile: CGRect }

    var body: some View {
        let night = ski.colors.dark
        let k = GudiColors(night: night)
        let tile = night ? Color.white.opacity(0.07) : Color.white.opacity(0.74)
        // the rule is one pure function held by the shared fixture; an accessibility size is the "font scale above 1.3" of the board
        let big = dts.isAccessibilitySize || dts >= .accessibility1
        let lay = GamesPage.layout(lang: Strings.shared.lang.rawValue, last: last, played: started, fontScale: big ? 1.5 : 1)
        let open = { (g: String) in
            GameHaptics.tick(0.3)
            GamesRules.markOpened(g)
            last = g
            if ["yaniv", "alias"].contains(g), let f = frames[g], g != "alias" || ExplainStore.available(Strings.shared.lang) {
                rise = Rise(game: g, tile: f)
            } else {
                app.go(.game(GamesRules.route(g)))
            }
        }
        let place: (String) -> (CGRect) -> Void = { g in { f in frames[g] = f } }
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
                        FirstCard(game: lay.card, hasLast: last != nil, mid: mid.contains(lay.card), stamp: lay.newStamp.contains(lay.card), k: k, tile: tile) { open(lay.card) }
                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(lay.card))
                        if lay.columns == 1 {
                            ForEach(lay.grid, id: \.self) { g in
                                RowTile(game: g, mid: mid.contains(g), stamp: lay.newStamp.contains(g), wide: false, k: k, tile: tile) { open(g) }
                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(g))
                            }
                        } else {
                            let body = lay.wideTail.map { w in lay.grid.filter { $0 != w } } ?? lay.grid
                            let grid = Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 2)
                            LazyVGrid(columns: grid, spacing: 10) {
                                ForEach(body, id: \.self) { g in GridCard(game: g, mid: mid.contains(g), stamp: lay.newStamp.contains(g), k: k, tile: tile) { open(g) }
                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(g)) }
                            }
                            if let w = lay.wideTail {
                                RowTile(game: w, mid: mid.contains(w), stamp: lay.newStamp.contains(w), wide: true, k: k, tile: tile) { open(w) }
                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(w))
                            }
                        }
                    }
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 16).padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .overlay {
            if let r = rise {
                ClothRiseLayer(game: r.game, tile: r.tile) {
                    rise = nil
                    mid = Set(["yaniv", "alias"].filter(GamesInfo.inProgress)); started = GameRecords.started()
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { mid = Set(["yaniv", "alias"].filter(GamesInfo.inProgress)); started = GameRecords.started() }
        .task(id: night) {
            // the veiled mountain: the sunset picture by day, the night picture at night
            hero = await Task.detached(priority: .userInitiated) {
                StagePictures.url(night ? "hero-night.webp" : "hero-sunset.webp").flatMap(StagePictures.decode)
            }.value
        }
    }
}

/// The status line of a tile: a game in progress (amber dot), the last result, or not played.
private struct Status: View {
    let game: String
    let mid: Bool
    let k: GudiColors
    var body: some View {
        if mid {
            // the day amber is #8A5600 for contrast on the paper tile (design review 2, P1; Android LiveGames), #B8741A at night
            let amber = Color(rgb: k.t.ink == RedesignTokens.night.ink ? 0xB8741A : 0x8A5600)
            HStack(spacing: 5) {
                Circle().fill(amber).frame(width: 7, height: 7)
                GudiText(GamesInfo.status(game), 12, 700).foregroundStyle(amber).lineLimit(2)
            }
        } else {
            GudiText(GamesInfo.status(game), 12, 400)
                .foregroundStyle(k.ink2).lineLimit(2)
        }
    }
}

@MainActor private func label(_ game: String, _ mid: Bool, _ stamp: Bool) -> String {
    let status = stamp && !mid ? S.appGamesNew : GamesInfo.status(game)
    return "\(GamesInfo.name(game)), \(status)"
}

/// A tile's picture: a drawn picture for the new games, the stored thumbnail for the old five; the `חדש` stamp at the end-top corner.
private struct TilePicture: View {
    let game: String
    let stamp: Bool
    var body: some View {
        ZStack(alignment: .topTrailing) {
            switch game {
            case "yaniv": GameArt(kind: .yaniv)
            case "alias": GameArt(kind: .alias)
            default: Thumb(name: GamesInfo.thumb(game))
            }
            if stamp { NewStamp().padding(6) }
        }
        .clipped().accessibilityHidden(true)
    }
}

private struct PressShrink: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

private extension View {
    func tileFrame(_ k: GudiColors, _ tile: Color) -> some View {
        self.background(RoundedRectangle(cornerRadius: 20).fill(tile))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(k.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20))
    }
}

private struct FirstCard: View {
    let game: String
    let hasLast: Bool
    let mid: Bool
    let stamp: Bool
    let k: GudiColors
    let tile: Color
    let action: () -> Void

    var body: some View {
        let name = GamesInfo.name(game)
        Button(action: action) {
            HStack(spacing: 0) {
                Color.clear.frame(width: 150)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(hasLast ? S.appGamesLast : S.appGamesStartHere, 12, 700).foregroundStyle(k.acc)
                    GudiText(name, 18, 700).foregroundStyle(k.ink).lineLimit(2)
                    if hasLast { Status(game: game, mid: mid, k: k) } else { GudiText(GamesInfo.tag(game), 12, 400).foregroundStyle(k.ink2).lineLimit(2) }
                    GudiText(hasLast || mid ? S.appGamesContinue : S.appGamesPlay, 13, 700).foregroundStyle(k.onAcc)
                        .padding(.horizontal, 14).frame(height: 32).background(Capsule().fill(k.acc)).padding(.top, 8)
                }
                .padding(14).frame(maxWidth: .infinity, minHeight: 140, alignment: .leading).accessibilityHidden(true)
            }
            // at least 140 high: a two-line English subtitle (IP2) and larger text grow the card instead of cutting it; the
            // picture is the card's start-side background, so it always fills the card's height and never runs under the text (IP1)
            .background(alignment: .leading) { TilePicture(game: game, stamp: stamp).frame(width: 150).frame(maxHeight: .infinity).clipped() }
            .tileFrame(k, tile)
        }
        .buttonStyle(PressShrink())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(game, mid, stamp))
        .accessibilityAddTraits(.isButton)
    }
}

private struct GridCard: View {
    let game: String
    let mid: Bool
    let stamp: Bool
    let k: GudiColors
    let tile: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                TilePicture(game: game, stamp: stamp).frame(height: 96).frame(maxWidth: .infinity).clipped()
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(GamesInfo.name(game), 15, 700).foregroundStyle(k.ink).lineLimit(2)
                    Status(game: game, mid: mid, k: k)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
            }
            .tileFrame(k, tile)
        }
        .buttonStyle(PressShrink())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(game, mid, stamp))
        .accessibilityAddTraits(.isButton)
    }
}

/// A full-width row: the odd tail of the grid (88 high, picture 128 wide) or every tile at an accessibility size (picture 104 wide).
private struct RowTile: View {
    let game: String
    let mid: Bool
    let stamp: Bool
    let wide: Bool
    let k: GudiColors
    let tile: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                TilePicture(game: game, stamp: stamp).frame(width: wide ? 128 : 104).frame(minHeight: wide ? 88 : 96).frame(maxHeight: .infinity).clipped()
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(GamesInfo.name(game), 15, 700).foregroundStyle(k.ink).lineLimit(3)
                    Status(game: game, mid: mid, k: k)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
            }
            .frame(minHeight: wide ? 88 : 96)
            .tileFrame(k, tile)
        }
        .buttonStyle(PressShrink())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(game, mid, stamp))
        .accessibilityAddTraits(.isButton)
    }
}

/// The game's picture (Data/thumbs), without a mark on it.
private struct Thumb: View {
    let name: String

    var body: some View {
        // the picture only paints: as a ZStack child its fill size sized the tile picture past its frame, so it ran under the
        // card's text (design review IP1); an overlay of a flexible colour keeps it inside the frame it is given
        Color.black.opacity(0.13)
            .overlay { if let img = Thumb.image(name) { Image(uiImage: img).resizable().scaledToFill() } }
            .clipped()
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
