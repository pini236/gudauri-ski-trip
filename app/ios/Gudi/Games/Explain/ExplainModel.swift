import SwiftUI
import UIKit
import GudiDomain

/// The four teams of the game: the family's seat colours and shapes (design language), with the darker ink for printing on paper.
struct ExplainTeamLook {
    let key: String
    let c: UInt32, ink: UInt32
    let shape: Glyph
    enum Glyph { case circle, square, pentagon, diamond }
    var color: Color { Color(rgb: c) }
    var inkColor: Color { Color(rgb: ink) }
    var name: String {
        switch key {
        case "orange": S.explainTeamOrange
        case "blue": S.explainTeamBlue
        case "green": S.explainTeamGreen
        default: S.explainTeamViolet
        }
    }
    static let all = [
        ExplainTeamLook(key: "orange", c: 0xFF9A3D, ink: 0xC9610F, shape: .circle),
        ExplainTeamLook(key: "blue", c: 0x62B5FF, ink: 0x2456C9, shape: .square),
        ExplainTeamLook(key: "green", c: 0x55D694, ink: 0x17824F, shape: .pentagon),
        ExplainTeamLook(key: "violet", c: 0xC9A8FF, ink: 0x6E46C8, shape: .diamond),
    ]
    static func of(_ key: String) -> ExplainTeamLook { all.first { $0.key == key } ?? all[0] }
}

enum ExplainPhase { case setup, hand, count, round, who, review, end }

/// One word shown in the round, and what became of it.
struct ExplainPlayed: Identifiable {
    let id = UUID()
    let text: String
    var word: ExplainWord
}

/// The state of a game on the screen. The rules are `ExplainGame` (GudiDomain); this holds the phone's side: the setup, the
/// deck, the round's clock, the review, and the scores the wheels show while they turn.
@MainActor
@Observable
final class ExplainModel {
    var settings: ExplainSettings
    var packFile: ExplainPackFile?
    var phase: ExplainPhase = .setup
    var game: ExplainGame?
    var paused = false

    // the round
    var next: ExplainNext?
    var word = ""
    var played: [ExplainPlayed] = []
    var count = 3
    var secondsLeft = 0
    var lastEvents: [ExplainEvent] = []
    var shown: [Int] = [] // the wheels' numbers while they turn
    var toast: String?
    var foreheadReady = false
    var flash: Int? // +1 correct, -1 skip, for the forehead screen
    /// Screenshots only (`ExplainQA.swift`): a fixed clock position, and a flag that keeps sound and saving off.
    @ObservationIgnored var qaProgress: Double?
    @ObservationIgnored var qaApplied = false

    @ObservationIgnored private var saved: ExplainSaved
    @ObservationIgnored private var rng = Mulberry32.secure()
    @ObservationIgnored private var roundStart = Date()
    @ObservationIgnored private var pausedAt: Date?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var animator: Task<Void, Never>?
    @ObservationIgnored private var startedAt: Date?
    @ObservationIgnored private var rounds = 0
    @ObservationIgnored private var ended = false
    @ObservationIgnored private var counted = false
    @ObservationIgnored private var lastRound: ExplainRound?
    /// A game left between rounds is waiting on the phone (the front screen's `ממשיכים`).
    var hasSaved = ExplainStore.hasSavedGame()
    let synth = Synth()
    let motion = ForeheadMotion()

    init() {
        saved = ExplainStore.load()
        settings = saved.settings
        packFile = ExplainStore.loadPacks()
    }

    var teamKeys: [String] { settings.teams }
    var rule: SkipRule { SkipRule(rawValue: settings.rule) ?? .three }
    var kind: ExplainKind { next?.kind ?? .normal }
    var team: Int { next?.team ?? 0 }
    var forehead: Bool { settings.mode == "forehead" }
    var hasClock: Bool { kind == .normal || kind == .mime }

    /// 0...1 of the round's time gone, for the clock.
    func progress(_ now: Date) -> Double {
        if let q = qaProgress { return q }
        guard hasClock, settings.seconds > 0 else { return 0 }
        let e = (pausedAt ?? now).timeIntervalSince(roundStart)
        return min(1, max(0, e / Double(roundTime)))
    }
    var roundTime: Int { kind == .mime ? 45 : settings.seconds }

    func save() { saved.settings = settings; ExplainStore.save(saved) }

    // MARK: setup

    func toggleTeam(_ key: String) {
        if let i = settings.teams.firstIndex(of: key) {
            if settings.teams.count > 2 { settings.teams.remove(at: i) } else { toast = S.explainTeamsMin }
        } else {
            settings.teams = ExplainTeamLook.all.map(\.key).filter { $0 == key || settings.teams.contains($0) }
        }
    }
    func togglePack(_ id: String) {
        if let i = settings.packs.firstIndex(of: id) {
            if settings.packs.count > 1 { settings.packs.remove(at: i) } else { toast = S.explainPacksMin }
        } else { settings.packs.append(id) }
    }

    // MARK: the game

    func start() {
        guard packFile != nil else { return }
        save()
        game = ExplainGame(teams: settings.teams.count, target: settings.target)
        shown = Array(repeating: 0, count: settings.teams.count)
        rounds = 0; ended = false; counted = false; startedAt = .now
        ExplainStore.clearGame(); hasSaved = false
        GameRecords.markStarted("alias")
        Telemetry.shared.event("game_start", ["game": "explain", "mode": settings.mode, "teams": settings.teams.count])
        synth.start()
        toHand()
    }

    private func toHand() {
        guard let g = game else { return }
        guard let n = g.nextRound() else { finish(); return }
        next = n; played = []; word = ""; foreheadReady = false
        phase = .hand
        if forehead { startMotion() }
    }

    /// "Ready": the count-in, then the round.
    func ready() {
        phase = .count; count = 3
        Task { @MainActor [weak self] in
            for i in stride(from: 3, through: 1, by: -1) {
                guard let self, self.phase == .count else { return }
                self.count = i
                self.synth.tone(0, 880, 880, 0.08, 0.2)
                GameHaptics.tick(0.4)
                try? await Task.sleep(nanoseconds: 700_000_000)
            }
            guard let self, self.phase == .count else { return }
            self.beginRound()
        }
    }

    private func beginRound() {
        phase = .round; paused = false; pausedAt = nil
        roundStart = .now
        draw()
        secondsLeft = roundTime
        UIApplication.shared.isIdleTimerDisabled = true // awake only during a round
        guard hasClock else { return }
        ticker?.cancel()
        ticker = Task { @MainActor [weak self] in
            var lastBeep = -1
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard let self, self.phase == .round, !self.paused else { continue }
                let left = max(0, Double(self.roundTime) - Date().timeIntervalSince(self.roundStart))
                self.secondsLeft = Int(left.rounded(.up))
                if left <= 5, Int(left.rounded(.up)) != lastBeep, left > 0 {
                    lastBeep = Int(left.rounded(.up)); self.synth.tone(0, 660, 660, 0.06, 0.18); GameHaptics.tick(0.3)
                }
                if left <= 0 { self.timeUp(); return }
            }
        }
    }

    /// One word from the deck; saved at once (a word is spent when drawn, also when the round is interrupted).
    private func draw() {
        guard let f = packFile else { return }
        var ids = settings.packs
        if kind == .mime { ids = ["verbs"] }
        else if kind == .open, let g = game, g.teams.contains(where: { $0.st >= 2 }) { ids = ["hard"] }
        ids = ids.filter { f.byId[$0] != nil }
        if ids.isEmpty { ids = [f.packs[0].id] }
        let d = ExplainDeck.draw(ids: ids, packs: f.byId, decks: &saved.decks) { [self] in rng.next() }
        word = d.word
        ExplainStore.save(saved)
    }

    func mark(_ res: ExplainRes) {
        guard phase == .round, !paused, hasClock else { return }
        played.append(ExplainPlayed(text: word, word: ExplainWord(res)))
        if res == .ok { synth.tone(0, 520, 780, 0.16, 0.25); GameHaptics.click(0.8); flash = 1 }
        else { synth.grain(0, 0.12, 0.2, .band, 900, 1); GameHaptics.tick(0.5); flash = -1 }
        draw()
        Task { @MainActor [weak self] in try? await Task.sleep(nanoseconds: 450_000_000); self?.flash = nil }
    }

    /// Time is up: the word on the card is the last one; who guessed it?
    func timeUp() {
        guard phase == .round, hasClock else { return }
        ticker?.cancel()
        synth.tone(0, 220, 180, 0.5, 0.3, saw: true); GameHaptics.thud()
        played.append(ExplainPlayed(text: word, word: ExplainWord(.last)))
        phase = .who
        stopMotion()
    }

    /// The last word of a timed round: taken by `by` (nil nobody). Then the review.
    func took(_ by: Int?) {
        guard let i = played.indices.last, played[i].word.res == .last else { return }
        played[i].word.by = by
        phase = .review
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The open and tie rounds: one word, then the team that guessed it (or nobody).
    func pick(_ team: Int?) {
        guard phase == .round, kind == .open || kind == .tie, var g = game else { return }
        let r = ExplainRound(team: self.team, kind: kind, words: [])
        let before = g.teams.map(\.score)
        lastEvents = g.applyRound(r, rule: rule, picked: team)
        game = g; rounds += 1; lastRound = r
        afterApply(before)
    }

    /// The review: a word flips between correct and skipped (the last word is decided already).
    func toggle(_ id: UUID) {
        guard let i = played.firstIndex(where: { $0.id == id }), played[i].word.res != .last else { return }
        played[i].word.res = played[i].word.res == .ok ? .skip : .ok
        GameHaptics.tick(0.3)
    }

    var reviewRound: ExplainRound { ExplainRound(team: team, kind: kind, words: played.map(\.word)) }
    var reviewTotal: ExplainTotal { ExplainGame.roundTotal(reviewRound, rule: rule) }
    var reviewCosts: [Int] { ExplainGame.skipCosts(played.map(\.word), rule: rule, kind: kind) }

    func confirmReview() {
        guard var g = game else { return }
        let before = g.teams.map(\.score)
        let r = reviewRound
        lastEvents = g.applyRound(r, rule: rule)
        game = g; rounds += 1; lastRound = r
        afterApply(before)
    }

    private func afterApply(_ before: [Int]) {
        guard let g = game else { return }
        recordResult(g, round: lastRound)
        UIApplication.shared.isIdleTimerDisabled = false
        stopMotion()
        // as Android: straight to the next team's ready screen (the stamp cards, their wheels turning), or the end
        if g.over { finish() } else { toHand() }
        animate(from: before, to: g.teams.map(\.score))
    }

    /// The results stay on the phone (never sent, never measured): the words of the finished timed round, the finished game;
    /// a game still going is saved for `ממשיכים`, a finished one is not. Not in screenshot states.
    private func recordResult(_ g: ExplainGame, round: ExplainRound?) {
        guard !qaApplied else { return }
        if let w = round?.guessed { GameRecords.updateAlias { $0.roundFinished(words: w) } }
        if g.over {
            ExplainStore.clearGame(); hasSaved = false
            if !counted { counted = true; GameRecords.updateAlias { $0.gameFinished() } }
        } else {
            ExplainStore.saveGame(ExplainSavedGame(game: g, settings: settings, rounds: rounds)); hasSaved = true
        }
    }

    /// The wheels turn one point at a time, a click per point (300 ms, then 170 ms a point).
    private func animate(from: [Int], to: [Int]) {
        shown = from
        animator?.cancel()
        animator = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            for t in to.indices where from.indices.contains(t) {
                guard let self else { return }
                var v = from[t]
                while v != to[t], !Task.isCancelled {
                    v += v < to[t] ? 1 : -1
                    self.shown[t] = v
                    self.synth.tone(0, 720, 480, 0.04, 0.2); self.synth.grain(0.03, 0.03, 0.15, .band, 1200, 2)
                    GameHaptics.tick(0.3)
                    try? await Task.sleep(nanoseconds: 170_000_000)
                }
                if v == to[t], from[t] != to[t] { self.synth.grain(0, 0.1, 0.25, .low, 200, 1); GameHaptics.thud(0.5) }
            }
        }
    }

    /// `משחק חדש` on the front screen with a kept game (E3): asks nothing, the kept game is dropped and the setup shows.
    func dropSaved() { ExplainStore.clearGame(); hasSaved = false; GameHaptics.tick(0.3) }
    /// The kept game for the front screen's card, read when there is one.
    func savedPreview() -> ExplainSavedGame? { hasSaved ? ExplainStore.loadGame() : nil }
    /// The setup's number of teams: the first n of orange, blue, green, violet (Android: teams 0 to n-1).
    func setTeams(_ n: Int) { settings.teams = Array(ExplainTeamLook.all.prefix(max(2, min(4, n))).map(\.key)); save() }

    private func finish() {
        phase = .end
        sendEnd(completed: true)
    }

    private func sendEnd(completed: Bool) {
        guard !ended, startedAt != nil else { return }
        ended = true
        Telemetry.shared.event("game_end", ["game": "explain", "mode": settings.mode, "teams": settings.teams.count, "rounds": rounds,
                                            "result": completed ? "finished" : "left", "completed": completed,
                                            "seconds": Int(Date().timeIntervalSince(startedAt ?? .now))])
    }

    // MARK: pause, leave

    func setPaused(_ on: Bool) {
        guard phase == .round, hasClock else { return }
        if on { pausedAt = .now } else if let p = pausedAt { roundStart = roundStart.addingTimeInterval(Date().timeIntervalSince(p)); pausedAt = nil }
        paused = on
    }

    func newGame() { leaveGame(); phase = .setup; game = nil; hasSaved = ExplainStore.hasSavedGame() }

    /// `ממשיכים`: the game left between rounds goes on at the next hand-over.
    func resume() {
        guard packFile != nil, let s = ExplainStore.loadGame() else { hasSaved = false; return }
        settings = s.settings; game = s.game; rounds = s.rounds
        shown = s.game.teams.map(\.score)
        ended = false; counted = false; startedAt = .now
        synth.start()
        toHand()
    }



    func leaveGame() {
        ticker?.cancel(); animator?.cancel()
        stopMotion()
        sendEnd(completed: false)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func closeScreen() {
        leaveGame()
        synth.stop()
    }

    // MARK: the forehead

    private func startMotion() {
        guard motion.available else { return }
        motion.start { [weak self] out in
            Task { @MainActor in self?.tilt(out) }
        }
    }
    private func stopMotion() { motion.stop() }

    private func tilt(_ out: ForeheadTilt.Output) {
        switch out {
        case .ready:
            guard phase == .hand else { return }
            foreheadReady = true
            ready()
        case .correct: mark(.ok)
        case .skip: mark(.skip)
        case .none: break
        }
    }

    /// Measures the word with the real font: the largest size in 22...84 (forehead 40...150) at which it fits the box.
    static func fitSize(_ text: String, width: CGFloat, height: CGFloat, hi: Int, lo: Int) -> CGFloat {
        let para = NSMutableParagraphStyle(); para.alignment = .center; para.lineHeightMultiple = 1.08
        let longest = text.split(separator: " ").map(String.init)
        let fits: (Int) -> Bool = { s in
            let font = ExplainInk.rubikUI(CGFloat(s), 900)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: para]
            if longest.contains(where: { ($0 as NSString).size(withAttributes: [.font: font]).width > width }) { return false }
            let r = (text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], attributes: attrs, context: nil)
            // up to two lines (Android `maxLines = 2`)
            return ceil(r.height) <= min(height, font.lineHeight * 1.08 * 2 + 2)
        }
        return CGFloat(ExplainFit.size(hi: hi, lo: lo, fits: fits))
    }
}
