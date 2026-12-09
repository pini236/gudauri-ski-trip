import SwiftUI
import GudiDomain

/// One Yaniv game on the phone: the setup, the table against the five rule-based bots, the real-cards scoreboard, the reveal and
/// the end. The rules are `Yaniv.Game` (checked against the shared fixtures); this class only sequences them in time, keeps the
/// choices on the phone and plays the sounds. Names stay on the phone and are never sent or measured. No score leaves the phone.
@MainActor
@Observable
final class YanivModel {
    enum Stage { case setup, playing, reveal, over }
    enum Mode: String, Codable { case bots, cards }

    struct Setup: Codable, Equatable {
        var mode = Mode.bots
        var seats = 4
        var limit = 200
        var handSize = 5
        var set = YanivNames.SetId.language
        /// Typed names by seat (seat 0 is me against the phone); empty means the set's name or "Player N".
        var typed = Array(repeating: "", count: 6)
    }
    private struct Saved: Codable { var setup: Setup; var game: Yaniv.Game; var stage: String }

    var setup = Setup()
    var stage = Stage.setup
    var game = Yaniv.Game(players: 2)
    var selected: [String] = []
    var line = ""                                   // the status line under the table
    var reveal: Yaniv.Reveal?
    var scoreDone = false
    var hasSaved = false
    var slapUntil: Date?
    // real cards
    var sums = Array(repeating: 0, count: 6)
    var caller: Int?
    // the wheels
    struct Turning { var run: YanivWheels.Run; var start: Date }
    var settled: [Double] = []
    var turning: [Int: Turning] = [:]
    /// A bot's cards in the air (I-60, I-64; MOTION.md; Android `CardStage`): a throw from its fan to the pile, a take from the deck
    /// or the pile to its fan. `prevBefore` and `curBefore` are the pile as it lay before a take, so the screen finds where the
    /// taken card was. While a throw flies its cards are hidden on the pile; while a take flies the fan shows one card fewer.
    struct Flight: Identifiable, Equatable {
        let id = UUID()
        var seat: Int
        var kind: YanivFlightPath.Kind
        var cards: [String]
        var start: Date
        var prevBefore: [String] = []
        var curBefore: [String] = []
        /// The deal (one flight a card): when it leaves the deck and, for mine, when it turns up (ms from `start`); seat -1 is
        /// the open card on the pile.
        var delay: Double = 0
        var flipAt: Double = -1
    }
    /// The bots wait for the deal to land before the first move.
    @ObservationIgnored private var dealEnds: Date?
    var flights: [Flight] = []
    @ObservationIgnored private var flightTasks: [UUID: Task<Void, Never>] = [:]
    var botSeat: Int?                               // the bot that is thinking
    // the reveal, card by card (MOTION.md; Android `RevealLayer`): rows shown, cards of the last row, stamps (1 the call, 2 Assaf),
    // and the six ticks of Assaf's +30 on the caller's sum. Everything shown at once in calm, Reduce Motion and the screenshots.
    var revShown = Int.max
    var revCards = Int.max
    var revStamp = 2
    var revTicks = 6
    @ObservationIgnored var still = false
    /// Screenshots only (`YanivQA.swift`): a frozen clock for the wheels, and a flag that keeps sound and saving off.
    @ObservationIgnored var qaNow: Date?
    @ObservationIgnored var qaApplied = false
    @ObservationIgnored private let rng = GameRandom()
    @ObservationIgnored private var mem: [YanivBots.Mem] = []
    @ObservationIgnored private var botTask: Task<Void, Never>?
    @ObservationIgnored private var scoreTask: Task<Void, Never>?
    @ObservationIgnored private var slapTask: Task<Void, Never>?
    @ObservationIgnored private var started: Date?
    @ObservationIgnored private var roundsPlayed = 0
    @ObservationIgnored private var lastTick = Date.distantPast
    @ObservationIgnored private var lastHaptic = Date.distantPast
    let synth = Synth()
    /// The real card recordings (`YanivSamples`); the short notes stay in `synth`.
    @ObservationIgnored let samples = YanivSamples()

    private static let setupKey = "yaniv.setup"

    init() {
        if let d = UserDefaults.standard.data(forKey: Self.setupKey), let s = try? JSONDecoder().decode(Setup.self, from: d) {
            setup = s
            if setup.typed.count < 6 { setup.typed += Array(repeating: "", count: 6 - setup.typed.count) }
        }
        setup.set = YanivNames.picker(Strings.shared.lang).contains(setup.set) ? setup.set : .language
        hasSaved = (try? loadSaved()) != nil
    }

    // MARK: names

    var lang: Lang { Strings.shared.lang }
    func name(_ seat: Int) -> String {
        let typed = seat < setup.typed.count ? setup.typed[seat] : ""
        if setup.mode == .bots {
            if seat == 0 { let t = YanivNames.clean(typed); return t.isEmpty ? S.yanivUMe : t }
            return YanivNames.shown(typed: typed, set: setup.set, lang: lang, bot: seat - 1, fallback: S.yanivPlayerN(n: String(seat + 1)))
        }
        return YanivNames.shown(typed: typed, set: setup.set, lang: lang, bot: seat, fallback: S.yanivPlayerN(n: String(seat + 1)))
    }
    func rename(_ seat: Int, _ raw: String) {
        setup.typed[seat] = String(raw.replacingOccurrences(of: "\n", with: " ").prefix(YanivNames.maxLength))
        saveSetup()
    }
    func saveSetup() { if let d = try? JSONEncoder().encode(setup) { UserDefaults.standard.set(d, forKey: Self.setupKey) } }

    var seatsList: [Int] { Array(0..<game.n) }
    var iAmOut: Bool { setup.mode == .bots && game.players.first?.out == true }

    // MARK: starting

    func start() {
        saveSetup()
        var o = Yaniv.Options(); o.limit = setup.limit; o.handSize = setup.handSize
        game = Yaniv.Game(players: setup.seats, opts: o)
        mem = Array(repeating: YanivBots.Mem(), count: setup.seats)
        settled = Array(repeating: 0, count: setup.seats)
        turning = [:]; selected = []; reveal = nil; roundsPlayed = 0; caller = nil; sums = Array(repeating: 0, count: 6)
        started = .now
        game.starter = rng.int(setup.seats)
        GameRecords.markStarted("yaniv")
        Telemetry.shared.event("game_start", ["game": "yaniv", "mode": setup.mode == .bots ? "bots" : "real_cards", "seats": setup.seats])
        if setup.mode == .bots { dealRound() } else { stage = .playing; line = "" }
        persist()
    }

    private func dealRound() {
        landAll()
        try? game.deal(Yaniv.shuffle(Yaniv.fullDeck()) { rng.double() })
        stage = .playing; selected = []; reveal = nil; scoreDone = false
        for i in mem.indices { mem[i].plan = nil }
        line = game.turn == 0 ? S.yanivYourTurn : S.yanivTurnOf(name: name(game.turn))
        samples.play("deck-riffle", 0.8)
        flyDeal()
        driveBots()
    }

    // MARK: my moves (against the phone)

    var canThrow: Bool { game.turn == 0 && game.phase == .throwing && Yaniv.classify(selected, game.opts) != nil }
    var canCall: Bool { stage == .playing && game.canCall(0) }
    var takeables: [String] { game.turn == 0 && game.phase == .take ? Yaniv.takeable(game.prev) : [] }

    func toggle(_ c: String) {
        guard stage == .playing, game.turn == 0, game.phase == .throwing else { return }
        if let i = selected.firstIndex(of: c) { selected.remove(at: i) } else { selected.append(c) }
        GameHaptics.tick(0.2)
        samples.play("card-tick", 0.7)
    }
    func throwSelected() {
        guard canThrow else { return }
        let s = selected; selected = []
        run(.throwCards(s))
    }
    func takeDeck() { guard game.turn == 0, game.phase == .take else { return }; run(.takeDeck) }
    func takeTable(_ c: String) { guard game.turn == 0, game.phase == .take, takeables.contains(c) else { return }; run(.takeTable(c)) }
    func slap(_ yes: Bool) { guard game.turn == 0, game.phase == .slap else { return }; slapTask?.cancel(); slapUntil = nil; run(yes ? .slap : .noSlap) }
    func call() { guard canCall else { return }; selected = []; run(.yaniv) }

    /// One action of whoever's turn it is; the events make the sounds and the hand-over.
    private func run(_ a: Yaniv.Action) {
        let me = game.turn
        let prevB = game.prev?.cards ?? [], curB = game.cur?.cards ?? []
        guard let ev = try? game.apply(a, reshuffle: { Yaniv.shuffle($0) { self.rng.double() } }) else { return }
        for e in ev {
            switch e {
            case .thrown(_, _, let cards):
                samples.play("card-lay", 0.95)
                if me == 0 { GameHaptics.click(0.5) } else { fly(Flight(seat: me, kind: .botThrow, cards: cards, start: .now)) }
            case .draw(_, let c):
                samples.play("card-take", 0.8) // HAPTICS.md: I take a card, thump
                if me == 0 { GameHaptics.thud(0.6) } else { fly(Flight(seat: me, kind: .takeDeck, cards: [c], start: .now)) }
            case .pick(_, let c):
                samples.play("card-take", 0.8)
                if me == 0 { GameHaptics.thud(0.6) } else { fly(Flight(seat: me, kind: .takePile, cards: [c], start: .now, prevBefore: prevB, curBefore: curB)) }
            case .slapped: samples.play("pad-soft", 1); samples.play("card-lay", 1, 0.9); if me == 0 { GameHaptics.double() }
            case .reveal(let r): begin(r); return
            default: break
            }
        }
        if game.phase == .slap && game.turn == 0 { startSlapWindow(); GameHaptics.tick(0.5) } // the slapdown window opens: tick
        else if me != 0 && game.turn == 0 { GameHaptics.soft() } // my turn begins: soft
        line = game.turn == 0 ? (game.phase == .take ? S.yanivTakeWhich : S.yanivYourTurn) : S.yanivTurnOf(name: name(game.turn))
        persist()
        driveBots()
    }

    /// Puts a bot's cards in the air, and takes them out when they have landed.
    private func fly(_ f: Flight) {
        flights.append(f)
        let id = f.id, ms = YanivFlightPath.duration(f.kind, calm: still, delay: f.delay, flipAt: f.flipAt)
        flightTasks[id] = Task { @MainActor [self] in
            try? await Task.sleep(for: .milliseconds(Int(ms) + 16))
            if Task.isCancelled { return }
            flights.removeAll { $0.id == id }
            flightTasks[id] = nil
        }
    }

    /// Every card lands at once (a new round, leaving, the reveal).
    func landAll() {
        for t in flightTasks.values { t.cancel() }
        flightTasks = [:]
        if !flights.isEmpty { flights = [] }
    }

    /// The cards of a bot's throw still in the air (hidden on the pile until they land).
    var flyingToPile: Set<String> { Set(flights.filter { $0.kind == .botThrow || ($0.kind == .deal && $0.seat < 0) }.flatMap(\.cards)) }
    /// How many cards are still flying into a seat's fan.
    func flyingTo(_ seat: Int) -> Int { flights.filter { $0.seat == seat && $0.kind != .botThrow }.reduce(0) { $0 + $1.cards.count } }
    /// My cards still being dealt (hidden in my hand until they have turned up there).
    var flyingToHand: Set<String> { Set(flights.filter { $0.kind == .deal && $0.seat == 0 }.flatMap(\.cards)) }

    /// The deal (MOTION.md; Android `tableSpots` cues): round the table from the starter, 48 ms a card, face down; then my cards
    /// turn up left to right, 55 ms apart, and the open card lands face up on the pile. The bots wait until it is over.
    private func flyDeal() {
        dealEnds = nil
        guard !still else { return }
        let n = game.players.count
        var order: [Int] = [], p = game.starter
        repeat { if !game.players[p].out { order.append(p) }; p = (p + 1) % n } while p != game.starter
        var counts: [Int: Int] = [:]
        for q in order { counts[q] = game.players[q].hand.count }
        let mine = game.players[0].out ? 0 : game.players[0].hand.count
        let cues = YanivFlightPath.dealCues(order: order, counts: counts, mine: mine)
        let now = Date.now
        for q in order {
            for (r, c) in game.players[q].hand.enumerated() {
                fly(Flight(seat: q, kind: .deal, cards: [c], start: now, delay: cues.delays[q]?[safe: r] ?? 0,
                           flipAt: q == 0 ? cues.flips[safe: r] ?? -1 : -1))
            }
        }
        let open = cues.flips.first ?? cues.end - YanivFlightPath.dealMs
        for c in game.prev?.cards ?? [] { fly(Flight(seat: -1, kind: .deal, cards: [c], start: now, delay: open, flipAt: open)) }
        dealEnds = now.addingTimeInterval((max(cues.end, open + YanivFlightPath.dealMs)) / 1000)
    }

    private func startSlapWindow() {
        slapUntil = Date().addingTimeInterval(2.5)
        slapTask?.cancel()
        slapTask = Task { @MainActor [self] in
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled, game.phase == .slap, game.turn == 0 { slapUntil = nil; run(.noSlap) }
        }
    }

    // MARK: the bots

    func driveBots() {
        botTask?.cancel(); botSeat = nil
        guard setup.mode == .bots, stage == .playing, game.turn != 0 else { return }
        botTask = Task { @MainActor [self] in
            if let e = dealEnds, e > .now { try? await Task.sleep(for: .milliseconds(Int(e.timeIntervalSinceNow * 1000))) }
            while !Task.isCancelled, stage == .playing, game.turn != 0, game.phase != .reveal, game.phase != .gameover {
                let p = game.turn, persona = YanivBots.persona(p - 1)
                botSeat = p
                let wait = game.phase == .throwing ? Int.random(in: persona.think) : (game.phase == .take ? 1000 : 400)
                try? await Task.sleep(for: .milliseconds(wait))
                if Task.isCancelled { return }
                var m = mem[p]
                let a = YanivBots.move(game, p, persona, { self.rng.double() }, &m)
                mem[p] = m
                run(a)
            }
            botSeat = nil
        }
    }

    // MARK: the call and the score

    private func begin(_ r: Yaniv.Reveal) {
        botTask?.cancel(); slapTask?.cancel(); botSeat = nil; slapUntil = nil; landAll()
        reveal = r; stage = .reveal; roundsPlayed += 1; scoreDone = false
        Telemetry.shared.event("game_round", ["game": "yaniv", "mode": setup.mode == .bots ? "bots" : "real_cards", "seats": setup.seats,
                                             "round": roundsPlayed, "called": r.assaf ? "assaf" : "yaniv"])
        persist()
        playScore(r)
    }

    /// The wheels turn seat by seat: the caller first; the thirty of an Assaf as three even turns; an exact landing runs backward.
    private func playScore(_ r: Yaniv.Reveal) {
        scoreTask?.cancel()
        for (p, b) in r.before { settled[p] = Double(b) }
        let all = still || r.hands.isEmpty
        revShown = all ? Int.max : 0; revCards = all ? Int.max : 0; revStamp = all ? 2 : 0; revTicks = all ? 6 : 0
        scoreTask = Task { @MainActor [self] in
            if !still && !r.hands.isEmpty {
                // the stamp first, then each hand one row at a time, the caller first, each card turning up in turn
                revStamp = 1; samples.play("brass", 0.8); samples.play("pad-soft", 0.9); GameHaptics.rise() // HAPTICS.md: Yaniv called, rise
                try? await Task.sleep(for: .milliseconds(420))
                for (i, s) in r.order.enumerated() {
                    if Task.isCancelled { return }
                    revShown = i + 1; revCards = 0
                    for c in 1...max(1, r.hands[s]?.count ?? 0) {
                        try? await Task.sleep(for: .milliseconds(130)); revCards = c
                        samples.play("card-tick", 0.6, min(1.5, 1 + Float(c) * 0.012 * 5))
                    }
                    try? await Task.sleep(for: .milliseconds(180))
                }
                revCards = Int.max
                if r.assaf {
                    // the held breath (MOTION.md +0): 240 ms of nothing on the fatal number, one soft beat
                    GameHaptics.soft()
                    try? await Task.sleep(for: .milliseconds(240))
                    if Task.isCancelled { return }
                    revStamp = 2; samples.play("pad-heavy", 1); samples.play("brass", 1, 0.8); synth.tone(0, 128, 40, 0.8, 0.6); GameHaptics.slam()
                    try? await Task.sleep(for: .milliseconds(520 + 440))
                    for v in 1...6 { revTicks = v; if v == 6 { GameHaptics.thud(0.8) }; try? await Task.sleep(for: .milliseconds(60)) } // the 30 lands: thump
                }
                revShown = Int.max
            }
            try? await Task.sleep(for: .milliseconds(still ? 100 : 500))
            for p in r.order {
                if Task.isCancelled { return }
                guard let b = r.before[p], let g = r.gains[p] else { continue }
                if g > 0 { await turn(p, from: b, to: b + g, style: (p == r.caller && r.assaf) ? .assaf : .up) }
                if let l = r.landings.first(where: { $0.p == p }) {
                    samples.play("brass", 0.7, 1.5); synth.tone(0, 1175, 1175, 0.6, 0.1); GameHaptics.double()
                    try? await Task.sleep(for: .milliseconds(still ? 50 : 500))
                    await turn(p, from: l.from, to: l.to, style: .backward)
                }
                if r.out.contains(p) { samples.play("pad-heavy", 0.7, 0.85); synth.tone(0, 196, 82, 0.7, 0.3); if p == 0 { GameHaptics.slam() } } // I pass the limit: slam
            }
            finishScore(r)
        }
    }
    private func finishScore(_ r: Yaniv.Reveal) {
        for (p, a) in r.after { settled[p] = Double(a) }
        turning = [:]; scoreDone = true
    }
    func skipScore() {
        guard let r = reveal, !scoreDone else { return }
        revShown = Int.max; revCards = Int.max; revStamp = 2; revTicks = 6
        scoreTask?.cancel(); finishScore(r)
    }

    private func turn(_ p: Int, from: Int, to: Int, style: YanivWheels.Run.Style) async {
        if still {
            settled[p] = Double(to); samples.play("wood-tap", 0.32, 1.7); return
        }
        let run = YanivWheels.Run(from: Double(from), to: Double(to), style: style)
        let t0 = Date()
        turning[p] = Turning(run: run, start: t0)
        var last = from
        while !Task.isCancelled {
            let dt = Date().timeIntervalSince(t0)
            if dt >= run.total { break }
            let v = Int(run.value(at: dt).rounded(.down))
            if v != last { click(seat: p, value: v, up: v > last, style: style); last = v }
            try? await Task.sleep(for: .milliseconds(8))
        }
        samples.play("wood-tap", 0.8, 0.9); samples.play("pad-soft", 0.4); if p == 0 { GameHaptics.thud(0.7) }
        settled[p] = Double(to); turning[p] = nil
    }

    private func click(seat: Int, value: Int, up: Bool, style: YanivWheels.Run.Style) {
        let now = Date()
        if style == .assaf && value % 10 == 0 { samples.play("pad-soft", min(1, 0.5 + 0.15 * Float(value / 10))); GameHaptics.thud(0.9); return }
        if now.timeIntervalSince(lastTick) < 0.038 { return }
        lastTick = now
        // the number wheels (SOUND.md wheel.tick, wheel.back, wheel.tok): a light wooden tick, a heavier one on every ten
        if up { samples.play("wood-tap", 0.32, min(2, 1.7 + Float(value % 10) * 0.01)) } else { samples.play("wood-tap", 0.26, 1.5) }
        if value % 10 == 0 { samples.play("wood-tap", 0.6, 1.1) }
        if seat == 0, now.timeIntervalSince(lastHaptic) >= 0.064 { lastHaptic = now; GameHaptics.tick(0.3) }
    }

    /// The wheel value of a seat at a moment (a turning run, or where it stopped).
    func value(_ seat: Int, _ now: Date) -> Double {
        if let t = turning[seat] { return t.run.value(at: (qaNow ?? now).timeIntervalSince(t.start)) }
        return seat < settled.count ? settled[seat] : 0
    }

    // MARK: after the reveal

    func next() {
        guard stage == .reveal else { return }
        if !scoreDone { skipScore(); return }
        if game.phase == .gameover || (setup.mode == .bots && iAmOut) { finish(); return }
        if setup.mode == .bots { dealRound() } else { stage = .playing; caller = nil; sums = Array(repeating: 0, count: 6); game.phase = .idle; reveal = nil }
        persist()
    }

    /// Against the phone the game also ends for me the moment I am out; the lowest total is then the winner.
    var winner: Int {
        if let w = game.winner { return w }
        let live = game.players.indices.min { game.players[$0].total < game.players[$1].total }
        return live ?? 0
    }
    var iWon: Bool { winner == 0 }

    private func finish() {
        stage = .over; clearSaved()
        if setup.mode == .bots && iWon && !qaApplied { GameHaptics.rise() } // I win: rise with the stamp
        // the result stays on the phone (never sent, never measured): a finished game, and a win only when the engine's own winner is me
        if !qaApplied { GameRecords.updateYaniv { $0.finished(againstPhone: setup.mode == .bots, humanWon: game.winner == 0) } }
        let result = setup.mode == .bots ? (iWon ? "won" : "lost") : "finished"
        Telemetry.shared.event("game_end", ["game": "yaniv", "mode": setup.mode == .bots ? "bots" : "real_cards", "seats": setup.seats,
                                           "rounds": roundsPlayed, "result": result,
                                           "seconds": Int(Date.now.timeIntervalSince(started ?? .now)), "completed": true])
        started = nil
    }

    func leave() {
        botTask?.cancel(); scoreTask?.cancel(); slapTask?.cancel(); landAll()
        if let s = started, stage != .over, stage != .setup {
            Telemetry.shared.event("game_end", ["game": "yaniv", "mode": setup.mode == .bots ? "bots" : "real_cards", "seats": setup.seats,
                                               "rounds": roundsPlayed, "result": "left", "seconds": Int(Date.now.timeIntervalSince(s)), "completed": false])
            started = nil
        }
    }
    func toSetup() { stage = .setup; hasSaved = (try? loadSaved()) != nil }

    // MARK: the real-cards scoreboard (the phone only counts)

    var liveSeats: [Int] { game.active() }
    func score() {
        guard setup.mode == .cards, stage == .playing, let c = caller else { return }
        var s: [Int: Int] = [:]
        for p in liveSeats { s[p] = max(0, sums[p]) }
        game.round += 1
        let r = game.scoreFromSums(caller: c, sums: s)
        begin(r)
    }

    // MARK: kept on the phone (app-private, not in the backup)

    private static var file: URL? {
        guard var dir = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else { return nil }
        dir.append(path: "yaniv-game.json")
        return dir
    }
    private func persist() {
        guard !qaApplied, stage == .playing || stage == .reveal, let url = Self.file else { return }
        let saved = Saved(setup: setup, game: game, stage: stage == .reveal ? "reveal" : "playing")
        guard let d = try? JSONEncoder().encode(saved) else { return }
        try? d.write(to: url, options: .atomic)
        var u = url; var v = URLResourceValues(); v.isExcludedFromBackup = true; try? u.setResourceValues(v)
    }
    private func loadSaved() throws -> Saved {
        guard let url = Self.file else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode(Saved.self, from: Data(contentsOf: url))
    }
    /// Whether a game is waiting to be continued (the games page shows "game in progress" on the tile).
    static func hasSavedGame() -> Bool {
        guard let url = file, let d = try? Data(contentsOf: url) else { return false }
        return (try? JSONDecoder().decode(Saved.self, from: d)) != nil
    }
    private func clearSaved() { Self.discardSavedGame(); hasSaved = false }
    /// The settings' reset of game data also drops a game waiting to be continued.
    static func discardSavedGame() { if let url = file { try? FileManager.default.removeItem(at: url) } }

    func resume() {
        guard let s = try? loadSaved() else { hasSaved = false; return }
        setup = s.setup; game = s.game
        mem = Array(repeating: YanivBots.Mem(), count: game.n)
        settled = game.players.map { Double($0.total) }
        turning = [:]; selected = []; started = .now
        if s.stage == "reveal", let r = game.last { reveal = r; stage = .reveal; scoreDone = true; for (p, a) in r.after { settled[p] = Double(a) } }
        else { stage = .playing; reveal = nil }
        line = game.turn == 0 ? S.yanivYourTurn : S.yanivTurnOf(name: name(game.turn))
        if game.phase == .slap { try? game.apply(.noSlap) }          // a slapdown window does not wait while the app is away
        driveBots()
    }
}

private extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
