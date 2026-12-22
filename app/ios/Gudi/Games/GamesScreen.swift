import SwiftUI
import UIKit
import GudiDomain

/// The games page: a mosaic of enamel in one silver frame on deep petrol, a colour and a pin for every game. The wide first cell is the
/// game last played (or the one to start with), then the others in pairs with
/// my best. The choices are plain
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
    /// The game's enamel and whether its words are dark on it.
    static func look(_ g: String) -> (color: Color, dark: Bool) {
        switch g {
        case "yaniv": (Color(rgb: 0x2440A8), false)
        case "alias": (Color(rgb: 0xA5163B), false)
        case "descent": (Color(rgb: 0x0B7F77), false)
        case "school": (Color(rgb: 0xFFC02E), true)
        case "merge": (Color(rgb: 0x8FD0EA), true)
        case "fresh": (Color(rgb: 0x2F8049), false)
        default: (Color(rgb: 0x5E2470), false)
        }
    }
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
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts
    @State private var last: String? = UserDefaults.standard.string(forKey: GamesRules.lastKey)
    @State private var started = GameRecords.started()
    @State private var mid: Set<String> = []
    /// The tiles' places (global points) and the game rising from one (Yaniv and אליאס only, board `PL1`).
    @State private var frames: [String: CGRect] = [:]
    @State private var rise: Rise?
    private struct Rise: Equatable { let game: String; let tile: CGRect }

    var body: some View {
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
            Color(rgb: 0x07272D).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText(S.appCabinTitle, 40, 700).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                        GudiText(S.appGamesOffline, 14.5, 400).foregroundStyle(Enamel.sub).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 4)
                    VStack(spacing: 3) {
                        FirstCell(game: lay.card, hasLast: last != nil, mid: mid.contains(lay.card), stamp: lay.newStamp.contains(lay.card), column: lay.columns == 1) { open(lay.card) }
                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(lay.card))
                        if lay.columns == 1 {
                            ForEach(lay.grid, id: \.self) { g in row(g, lay.newStamp.contains(g), open, place) }
                        } else {
                            let pairs = lay.wideTail.map { w in lay.grid.filter { $0 != w } } ?? lay.grid
                            ForEach(Array(stride(from: 0, to: pairs.count, by: 2)), id: \.self) { i in
                                EnamelRow(weights: [1, 1]) {
                                    ForEach(pairs[i..<min(i + 2, pairs.count)], id: \.self) { g in
                                        GridCell(game: g, mid: mid.contains(g), stamp: lay.newStamp.contains(g)) { open(g) }
                                            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(g))
                                    }
                                }
                            }
                            if let w = lay.wideTail { row(w, lay.newStamp.contains(w), open, place) }
                        }
                    }
                    .modifier(MetalFrame())
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 12).padding(.top, 62).padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .overlay(alignment: .topLeading) {
            Button { GameHaptics.tick(0.2); dismiss() } label: {
                Image(systemName: "chevron.backward").font(.system(size: 18, weight: .bold)).foregroundStyle(Color.white)
                    .frame(width: 48, height: 48).enamel(radius: 16)
            }
            .buttonStyle(.press).padding(.leading, 12).padding(.top, 4)
            .accessibilityLabel(S.appGBack)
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
        .lightStatus()
        .onAppear { mid = Set(["yaniv", "alias"].filter(GamesInfo.inProgress)); started = GameRecords.started() }
    }

    private func row(_ g: String, _ stamp: Bool, _ open: @escaping (String) -> Void, _ place: (String) -> (CGRect) -> Void) -> some View {
        RowCell(game: g, mid: mid.contains(g), stamp: stamp) { open(g) }
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: place(g))
    }
}

/// The status line of a cell: a game in progress (a dot), the last result, or not played.
private struct Status: View {
    let game: String
    let mid: Bool
    var body: some View {
        let look = GamesInfo.look(game)
        HStack(spacing: 6) {
            if mid { Circle().fill(look.dark ? Enamel.record : Enamel.saffron).overlay(Circle().stroke(.white, lineWidth: 1.5)).frame(width: 9, height: 9) }
            GudiText(GamesInfo.status(game), 13, mid ? 700 : 400).lineLimit(2).minimumScaleFactor(0.85).multilineTextAlignment(.leading)
        }
        .foregroundStyle(look.dark ? Enamel.ink.opacity(0.86) : Color.white.opacity(0.9))
    }
}

@MainActor private func label(_ game: String, _ mid: Bool, _ stamp: Bool) -> String {
    let status = stamp && !mid ? S.appGamesNew : GamesInfo.status(game)
    return "\(GamesInfo.name(game)), \(status)"
}

private let gameCell = RoundedRectangle(cornerRadius: 7, style: .continuous)

/// The game's pin, with the `new` stamp on its shoulder.
private struct GamePin: View {
    let game: String
    let size: CGFloat
    let stamp: Bool
    var body: some View {
        EnamelPin("g_" + game, size).overlay(alignment: .topTrailing) { if stamp { NewStamp().offset(x: 14, y: 0) } }
    }
}

private struct GameName: View {
    let game: String
    var size: CGFloat = 20
    var lines = 2
    var body: some View {
        GudiText(GamesInfo.name(game), size, 700).foregroundStyle(GamesInfo.look(game).dark ? Enamel.ink : Color.white)
            .lineLimit(lines).minimumScaleFactor(0.75).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
    }
}

private struct CellButton<V: View>: View {
    let game: String, mid: Bool, stamp: Bool
    let action: () -> Void
    @ViewBuilder let content: V
    var body: some View {
        Button(action: action) {
            content.background(EnamelFace(color: GamesInfo.look(game).color, shape: gameCell, wire: 0)).contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(game, mid, stamp))
        .accessibilityAddTraits(.isButton)
    }
}

/// The wide first cell: what it is, the game, its line and the one saffron button.
private struct FirstCell: View {
    let game: String
    let hasLast: Bool
    let mid: Bool
    let stamp: Bool
    let column: Bool
    let action: () -> Void

    var body: some View {
        let look = GamesInfo.look(game)
        let go = GudiText(hasLast || mid ? S.appGamesContinue : S.appGamesPlay, 17, 700).lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, 20).frame(minHeight: 44)
        CellButton(game: game, mid: mid, stamp: stamp, action: action) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    GudiText(hasLast ? S.appGamesLast : S.appGamesStartHere, 13.5, 600).foregroundStyle(look.dark ? Enamel.ink.opacity(0.86) : Color.white.opacity(0.9))
                    GameName(game: game, size: 29, lines: 3)
                    if hasLast { Status(game: game, mid: mid) }
                    else { GudiText(GamesInfo.tag(game), 13, 400).foregroundStyle(look.dark ? Enamel.ink.opacity(0.86) : Color.white.opacity(0.9)).lineLimit(3) }
                    Spacer(minLength: 8)
                    Group {
                        // saffron on every enamel but the saffron one itself
                        if game == "school" { go.foregroundStyle(Color.white).enamel(radius: 14, lift: false) } else { go.foregroundStyle(Enamel.ink).saffron(radius: 14) }
                    }
                    .padding(.bottom, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                GamePin(game: game, size: column ? 110 : 168, stamp: stamp)
            }
            .padding(.leading, 16).padding(.trailing, 8).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 208)
        }
    }
}

private struct GridCell: View {
    let game: String
    let mid: Bool
    let stamp: Bool
    let action: () -> Void

    var body: some View {
        CellButton(game: game, mid: mid, stamp: stamp, action: action) {
            VStack(spacing: 4) {
                GamePin(game: game, size: 108, stamp: stamp).frame(maxWidth: .infinity)
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 1) { GameName(game: game, size: 19); Status(game: game, mid: mid) }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 11)
            .frame(maxWidth: .infinity, minHeight: 186, maxHeight: .infinity)
        }
    }
}

/// A full-width cell: the odd one out of the pairs, or every game at an accessibility size.
private struct RowCell: View {
    let game: String
    let mid: Bool
    let stamp: Bool
    let action: () -> Void

    var body: some View {
        CellButton(game: game, mid: mid, stamp: stamp, action: action) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) { GameName(game: game, size: 20, lines: 3); Status(game: game, mid: mid) }
                    .frame(maxWidth: .infinity, alignment: .leading)
                GamePin(game: game, size: 88, stamp: stamp)
            }
            .padding(.leading, 14).padding(.trailing, 18).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 108)
        }
    }
}
