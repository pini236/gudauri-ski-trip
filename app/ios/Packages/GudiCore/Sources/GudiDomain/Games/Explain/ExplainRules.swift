import Foundation

/// The rules of the explaining game (אליאס): the same values as `tools/explain/explain.js` and the fixture
/// `tools/fixtures/explain-rules.json` (decisions 98 to 104: the snowball clock only, the number wheels and the stamp
/// card instead of a route). Pure functions and plain structs: no clock, no randomness of their own (the deck takes a
/// generator), no UIKit. Spec: docs/handoff/2026-12-03-games-explain-design/HANDOFF.md, section 3.

public enum ExplainRes: String, Sendable { case ok, skip, last }
public enum ExplainKind: String, Sendable { case normal, mime, open, tie }
public enum SkipRule: String, Sendable, CaseIterable { case minus, free, three }

/// One word of a round. `by` is the team that took the last word (nil: nobody), only meaningful with `.last`.
public struct ExplainWord: Equatable, Sendable {
    public var res: ExplainRes
    public var by: Int?
    public init(_ res: ExplainRes, by: Int? = nil) { self.res = res; self.by = by }
}

public extension ExplainRound {
    /// The words guessed right in a finished timed round (the games page's result line); nil for the open and tie rounds, which
    /// have no word count. The last word counts only when a team took it. Same rule as Android's `ExplainRules.guessed`.
    var guessed: Int? {
        if kind == .open || kind == .tie { return nil }
        return words.filter { $0.res == .ok || ($0.res == .last && $0.by != nil) }.count
    }
}

public struct ExplainRound: Sendable {
    public var team: Int
    public var kind: ExplainKind
    public var words: [ExplainWord]
    public init(team: Int, kind: ExplainKind, words: [ExplainWord]) { self.team = team; self.kind = kind; self.words = words }
}

public struct ExplainTotal: Equatable, Sendable {
    public var total: Int, ok: Int, cost: Int
    /// Another team took the last word: it gets this many points.
    public var otherTeam: Int?, otherPoints: Int
}

public struct ExplainTeam: Equatable, Sendable, Codable {
    public let id: Int
    public var score = 0
    /// Stations passed: 0, 1 or 2.
    public var st = 0
    public var mimeNext = false
    public init(id: Int) { self.id = id }
}

/// What is played next.
public struct ExplainNext: Equatable, Sendable {
    public var kind: ExplainKind
    public var team: Int?
    public var teams: [Int]?
    public var seconds: Int?
    public var pack: String?
}

public enum ExplainEvent: String, Sendable { case open, mime }

public struct ExplainBoxes: Equatable, Sendable {
    public var perRow: Int, rows: Int, size: Int
}

public struct ExplainBall: Sendable {
    public var segment: Int
    public var x, y, cx, cy, r, rot: Double
}

/// Codable so a game in progress is kept on the phone between rounds (as Android's saved game).
public struct ExplainGame: Sendable, Codable {
    public private(set) var teams: [ExplainTeam]
    public let target: Int
    public private(set) var turn = 0
    public private(set) var isFinal = false
    public private(set) var queue: [Int] = []
    public private(set) var over = false
    public private(set) var winner: Int?
    public private(set) var tied: [Int]?

    public init(teams n: Int, target: Int) {
        teams = (0 ..< n).map { ExplainTeam(id: $0) }
        self.target = target
    }

    // MARK: round total

    /// The skip cost of each word of a round, in order. `minus` costs 1, `free` 0, `three` 0 for the first three skips and 1
    /// after. Open and tie rounds never cost. Recomputed from scratch whenever the review changes a row.
    public static func skipCosts(_ words: [ExplainWord], rule: SkipRule, kind: ExplainKind) -> [Int] {
        var free = 3
        let open = kind == .open || kind == .tie
        return words.map { w in
            guard w.res == .skip else { return 0 }
            if open || rule == .free { return 0 }
            if rule == .minus { return 1 }
            if free > 0 { free -= 1; return 0 }
            return 1
        }
    }

    public static func roundTotal(_ round: ExplainRound, rule: SkipRule) -> ExplainTotal {
        let m = round.kind == .mime ? 2 : 1
        let costs = skipCosts(round.words, rule: rule, kind: round.kind)
        var ok = 0, cost = 0
        var lastBy: Int?
        var sawLast = false
        for (i, w) in round.words.enumerated() {
            if w.res == .ok { ok += 1 }
            if w.res == .skip { cost += costs[i] }
            if w.res == .last { sawLast = true; lastBy = w.by }
        }
        let bonus = sawLast && lastBy == round.team ? m : 0
        let other = sawLast ? lastBy.flatMap { $0 != round.team ? $0 : nil } : nil
        return ExplainTotal(total: ok * m - cost + bonus, ok: ok, cost: cost, otherTeam: other, otherPoints: other == nil ? 0 : 1)
    }

    // MARK: stations

    public static func stations(_ target: Int) -> [Int] { [Int((Double(target) / 3).rounded(.up)), Int((Double(target) * 2 / 3).rounded(.up))] }

    /// A team gains or loses points. A station fires the first time the score is at or above it and below the target.
    @discardableResult
    public mutating func addPoints(_ id: Int, _ pts: Int) -> [ExplainEvent] {
        var ev: [ExplainEvent] = []
        let s = Self.stations(target)
        teams[id].score = max(0, teams[id].score + pts)
        if pts > 0, teams[id].score < target {
            if teams[id].st < 1, teams[id].score >= s[0] { teams[id].st = 1; queue.append(id); ev.append(.open) }
            if teams[id].st < 2, teams[id].score >= s[1] { teams[id].st = 2; teams[id].mimeNext = true; ev.append(.mime) }
        }
        if pts > 0, teams[id].score >= target { isFinal = true }
        return ev
    }

    /// A queued open round first (explained by the team that passed the station), then a tie round, then the regular turn.
    public func nextRound() -> ExplainNext? {
        if over { return nil }
        if let t = tied { return ExplainNext(kind: .tie, teams: t) }
        if let q = queue.first { return ExplainNext(kind: .open, team: q) }
        let team = turn % teams.count
        if teams[team].mimeNext { return ExplainNext(kind: .mime, team: team, seconds: 45, pack: "verbs") }
        return ExplainNext(kind: .normal, team: team)
    }

    public func leaders() -> [Int] {
        let top = teams.map(\.score).max() ?? 0
        return teams.filter { $0.score == top }.map(\.id)
    }

    private mutating func checkEnd() {
        if !isFinal || (tied == nil && turn % teams.count != 0) { return }
        let l = leaders()
        if l.count == 1 { over = true; winner = l[0]; tied = nil } else { tied = l }
    }

    /// Apply a finished round. `picked` is the team that gets the open word's +2 (or the tie round's +1); nil for nobody.
    @discardableResult
    public mutating func applyRound(_ round: ExplainRound, rule: SkipRule, picked: Int? = nil) -> [ExplainEvent] {
        var ev: [ExplainEvent] = []
        switch round.kind {
        case .open:
            if !queue.isEmpty { queue.removeFirst() }
            if let p = picked { ev += addPoints(p, 2) }
            checkEnd(); return ev
        case .tie:
            if let p = picked { addPoints(p, 1) }
            checkEnd(); return ev
        case .normal, .mime:
            let r = Self.roundTotal(round, rule: rule)
            if round.kind == .mime { teams[round.team].mimeNext = false }
            ev += addPoints(round.team, r.total)
            if let o = r.otherTeam { ev += addPoints(o, r.otherPoints) }
            turn += 1
            checkEnd(); return ev
        }
    }

    /// Only the tests jump to the next step with the queue dropped (the fixture's `ignoreQueue`).
    public mutating func dropQueue() { queue = [] }

    // MARK: stamp card boxes

    public static func boxes(target: Int, width: Double = 250) -> ExplainBoxes {
        let s = stations(target)[0]
        return ExplainBoxes(perRow: s, rows: Int((Double(target) / Double(s)).rounded(.up)), size: min(46, Int((width / Double(s) - 3).rounded(.down))))
    }

    // MARK: the snowball clock

    /// The course on a 342 x CH band: two straight segments A to B and B to C; the last five seconds are the second one.
    /// `p` is elapsed / T. The ball turns -56 degrees a second.
    public static func snowball(seconds T: Double, band CH: Double, p raw: Double) -> ExplainBall {
        let p = min(1, max(0, raw))
        let a = (330.0, 18.0), b = (128.0, (CH * 0.44).rounded()), c = (20.0, CH - 8)
        let u5 = 1 - 5 / T
        let two = p > u5
        let f = two ? (p - u5) / (1 - u5) : p / u5
        let P = two ? b : a, Q = two ? c : b
        let l = hypot(Q.0 - P.0, Q.1 - P.1)
        let nx = -(Q.1 - P.1) / l, ny = -(P.0 - Q.0) / l
        let r = two ? 22 + 15 * f : 6 + 16 * f
        let x = P.0 + (Q.0 - P.0) * f, y = P.1 + (Q.1 - P.1) * f
        return ExplainBall(segment: two ? 2 : 1, x: x, y: y, cx: x + nx * r, cy: y + ny * r, r: r, rot: (-p * T * 56).truncatingRemainder(dividingBy: 360))
    }
}
