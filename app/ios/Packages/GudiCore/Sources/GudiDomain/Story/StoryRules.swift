import Foundation

/// Pure rules of the day story page, its player and the share sheet buttons (canvas DS1-DS5, DV4-DV8; handoff
/// `design/handoff/2026-11-27-redesign-day-pages/README.md` sections 3 and 4). Port of Android `StoryRules`;
/// values in `tools/fixtures/story-rules.json`. No UIKit or SwiftUI.
public enum StoryRules {
    /// Engine keys that never get a card (the fall and the off-piste part stay out).
    public static let hidden: Set<String> = ["fall", "offpiste"]
    /// One moment of the player lasts this long.
    public static let momentMs: Int64 = 6000
    /// The glide between two moments' cameras lasts this long (DS2).
    public static let glideMs = 300

    /// The cards of the story with no holes: each item of `story` (indexes into `keys`) whose key is hidden or has no words
    /// is replaced by the next item that is not in the story ("more from the day"), in the day's order.
    /// Returns the indexes of the cards, and of the rows left in "more".
    public static func fill(keys: [String], story: [Int], hasWords: @escaping (Int) -> Bool) -> (cards: [Int], more: [Int]) {
        func ok(_ i: Int) -> Bool { keys.indices.contains(i) && !hidden.contains(keys[i]) && hasWords(i) }
        var pool = keys.indices.filter { !story.contains($0) && ok($0) }
        var cards: [Int] = []
        for i in story {
            if !keys.indices.contains(i) { continue }
            if ok(i) { cards.append(i) } else if !pool.isEmpty { cards.append(pool.removeFirst()) }
        }
        return (cards, pool)
    }

    /// Where a tap at `x` of a `width` wide player goes: the inline-end half goes back, the rest forward.
    public static func tapBack(x: Float, width: Float, rtl: Bool) -> Bool { rtl ? x >= width / 2 : x < width / 2 }

    /// The moment after `i` of `count` (the last one is the finale); nil past the end.
    public static func next(_ i: Int, count: Int) -> Int? { i + 1 < count ? i + 1 : nil }

    /// The moment before `i`; stays on the first.
    public static func prev(_ i: Int) -> Int { i > 0 ? i - 1 : 0 }

    /// How full segment `seg` is while the player is at `cur` with `frac` of the moment elapsed.
    public static func segmentFill(seg: Int, cur: Int, frac: Float) -> Float {
        if seg < cur { return 1 }
        if seg == cur { return min(max(frac, 0), 1) }
        return 0
    }

    public enum Btn: String, Sendable { case idle, busy, saved, failed }

    /// What a share-sheet button shows. `kind` is "share" or "save"; `pressed` the one running now, `saved` the saved flash
    /// (save only), `failKind` the one that failed last.
    public static func button(kind: String, pressed: String?, saved: Bool, failKind: String?) -> Btn {
        if pressed == kind { return .busy }
        if kind == "save" && saved { return .saved }
        if failKind == kind { return .failed }
        return .idle
    }

    /// The fill of a busy button: the video's progress, or full for a picture (which is quick).
    public static func fill(video: Bool, progress: Float?) -> Float { video ? min(max(progress ?? 0, 0), 1) : 1 }

    /// Ease-out for the glide, close to the board's (0.2, 0, 0, 1) curve: fast start, soft landing. `f` 0..1.
    public static func ease(_ f: Float) -> Float { let g = 1 - min(max(f, 0), 1); return 1 - g * g * g * g }

    public static func lerp(_ a: Float, _ b: Float, _ f: Float) -> Float { a + (b - a) * f }

    /// The pin on the mountain window (DS2: "28°"): the steepest pitch in degrees, the fastest in km/h; other moments have none.
    public static func pin(key: String, deg: Int?, kmh: Int?) -> String? {
        switch key {
        case "steepest": if let d = deg, d > 0 { return "\(d)\u{B0}" }; return nil
        case "fastest": if let k = kmh, k > 0 { return String(k) }; return nil
        default: return nil
        }
    }

    /// DS5: a day with one moment shows it big, then where the day went, then the picture.
    public static func solo(cards: Int) -> Bool { cards == 1 }

    /// "m:ss" of `ms` (the video card's clock, "0:25 / 1:00").
    public static func clock(_ ms: Int64) -> String {
        let s = (max(ms, 0) + 500) / 1000
        let r = s % 60
        return "\(s / 60):\(r < 10 ? "0" : "")\(r)"
    }

    public static func clockPair(posMs: Int64, totalMs: Int64) -> String { clock(posMs) + " / " + clock(totalMs) }

    /// How much of the video has played, 0..1.
    public static func videoFrac(posMs: Int64, totalMs: Int64) -> Float { totalMs <= 0 ? 0 : min(max(Float(posMs) / Float(totalMs), 0), 1) }

    public enum Press: String, Sendable { case run, queue, ignore }

    /// A tap on share or save (while one runs, the other stays enabled and queues after it). `pressed` is the one running,
    /// `queued` the one waiting. Nothing running: run it. The other running: queue this one (one place only). The same one again: ignore.
    public static func press(kind: String, pressed: String?, queued: String?) -> Press {
        if pressed == nil { return .run }
        if pressed == kind { return .ignore }
        if queued == kind { return .ignore }
        return .queue
    }

    /// The in-card video's state: playing, paused, or at its end (the replay circle).
    public enum Film: String, Sendable { case playing, paused, ended }

    /// A tap on the card toggles play and pause; at the end it replays.
    public static func toggle(_ s: Film) -> Film { s == .playing ? .paused : .playing }

    /// The share card's size in points: the picture is 4:5 across the full width; the film is 9:16, as large as the free
    /// height allows (never wider than `maxW`).
    public static func cardSize(maxW: Float, maxH: Float, video: Bool) -> (w: Float, h: Float) {
        if !video { return (maxW, maxW * 5 / 4) }
        let h = max(min(maxH, maxW * 16 / 9), 0)
        return (h * 9 / 16, h)
    }
}
