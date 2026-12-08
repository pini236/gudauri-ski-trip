import Foundation

/// The explaining game's word deck and text fit (same values as `tools/explain/explain.js`).

/// The generator of the prototype and the fixtures (mulberry32). The tests seed it; the app seeds from secure random
/// (`SystemRandomNumberGenerator`), so a deck is never the same twice.
public struct Mulberry32: Sendable {
    private var s: UInt32
    public init(seed: UInt32) { s = seed }
    /// A seed from the system's secure random, for the app.
    public static func secure() -> Mulberry32 { Mulberry32(seed: UInt32.random(in: 0 ... UInt32.max)) }
    public mutating func next() -> Double {
        s = s &+ 0x6D2B_79F5
        var t = s
        t = (t ^ (t >> 15)) &* (t | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        return Double(t ^ (t >> 14)) / 4_294_967_296
    }
}

/// The saved state of one pack: the shuffled order and the next index. Plain values, so it saves as JSON.
public struct ExplainDeckState: Codable, Equatable, Sendable {
    public var o: [Int]
    public var i: Int
    public init(o: [Int], i: Int) { self.o = o; self.i = i }
}

public struct ExplainDraw: Equatable, Sendable {
    public var pack: String
    public var word: String
    public var index: Int
}

public enum ExplainDeck {
    /// A descending Fisher-Yates, `j = floor(rnd() * (i + 1))`.
    public static func shuffle(_ n: Int, _ rnd: () -> Double) -> [Int] {
        var a = Array(0 ..< n)
        var i = n - 1
        while i > 0 {
            let j = Int((rnd() * Double(i + 1)).rounded(.down))
            a.swapAt(i, j)
            i -= 1
        }
        return a
    }

    /// One word. `ids` are the packs switched on; the pack is picked with a weight equal to its size (one `rnd()` is spent
    /// even for one pack), then the pack is reshuffled (n more `rnd()` calls) only when it is used up or its size changed.
    /// `decks` is the saved state, changed in place; save it after every draw.
    public static func draw(ids: [String], packs: [String: [String]], decks: inout [String: ExplainDeckState], rnd: () -> Double) -> ExplainDraw {
        let tot = ids.reduce(0) { $0 + (packs[$1]?.count ?? 0) }
        var r = rnd() * Double(tot)
        var id = ids[0]
        for k in ids {
            r -= Double(packs[k]?.count ?? 0)
            if r < 0 { id = k; break }
        }
        let ws = packs[id] ?? []
        var d = decks[id]
        if d == nil || d!.i >= d!.o.count || d!.o.count != ws.count { d = ExplainDeckState(o: shuffle(ws.count, rnd), i: 0) }
        let index = d!.o[d!.i]
        d!.i += 1
        decks[id] = d
        return ExplainDraw(pack: id, word: ws[index], index: index)
    }
}

public enum ExplainFit {
    /// The largest integer size in `lo ... hi` for which `fits` holds; `lo` when none does. The app passes a `fits` that
    /// measures with the real font; the fixture's `fits(metric:)` is the stated table.
    public static func size(hi: Int, lo: Int, fits: (Int) -> Bool) -> Int {
        var a = lo, b = hi
        while a < b {
            let m = Int((Double(a + b) / 2).rounded(.up))
            if fits(m) { a = m } else { b = m - 1 }
        }
        return a
    }

    /// The fixture's metric: width = size x (space .25, narrow characters .28, all others .5); greedy wrap on spaces; fits when
    /// the lines x size x 1.08 are within `h` and every line within `w`.
    public static func fits(metric text: String, size: Int, w: Double, h: Double) -> Bool {
        func width(_ s: String, _ size: Double) -> Double {
            var t = 0.0
            for c in s.unicodeScalars { t += c == " " ? 0.25 : "\"'.,:;!\u{05F3}\u{05F4}".unicodeScalars.contains(c) ? 0.28 : 0.5 }
            return t * size
        }
        let sz = Double(size)
        var lines: [String] = [], cur = ""
        for word in text.split(separator: " ", omittingEmptySubsequences: false).map(String.init) {
            let t = cur.isEmpty ? word : cur + " " + word
            if !cur.isEmpty, width(t, sz) > w { lines.append(cur); cur = word } else { cur = t }
        }
        lines.append(cur)
        return Double(lines.count) * sz * 1.08 <= h && lines.allSatisfy { width($0, sz) <= w }
    }
}
