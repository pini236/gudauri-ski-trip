import Foundation

/// The ski day's screens as pure values (round 29): the live numbers as text, the speed scale of the day's map, and the end
/// of the day as chapters of cards. Android's dayrec/ui/LiveNumbers.kt, SpeedScale.kt and DayModel.kt, with the same tests.
/// Nothing here reads a position (the result has none, but the max speed's place and the falls).
extension DayRec {
    public enum LiveNumbers {
        /// A speed in m/s as whole km/h; "0" while there is none.
        public static func kmh(_ ms: Double?) -> String { guard let ms, ms >= 0 else { return "0" }; return String(Int((ms * 3.6).rounded())) }
        /// A reading this far off (metres) is too coarse to take a speed from: indoors iOS gives Wi-Fi positions of tens of metres.
        /// A display threshold only (not in dayrec-params.json: the analyser has its own sigma from `hacc`).
        public static let displayMaxHacc = 15.0
        /// The big number's speed, for display only (never in the journal, never in the max speed, which stays the Doppler's).
        /// iOS gives `speed = -1` while walking slowly, indoors or before the fix settles. Then the speed comes from the distance
        /// between the last two readings (metres in the plane, ms), smoothed half and half with what was shown, but only while both
        /// readings are accurate (<= 15 m) and close in time. nil: no honest speed, shown as a dash and never as 0.
        public static func displaySpeed(doppler: Double?, prev: (t: Int64, x: Double, y: Double, hacc: Double?)?,
                                        cur: (t: Int64, x: Double, y: Double, hacc: Double?), shown: Double?) -> Double? {
            if let d = doppler, d >= 0 { return d }
            guard let p = prev, let h0 = p.hacc, let h1 = cur.hacc, h0 <= displayMaxHacc, h1 <= displayMaxHacc else { return nil }
            let dt = Double(cur.t - p.t) / 1000
            guard dt >= 0.5, dt <= 10 else { return nil }
            let v = hypot(cur.x - p.x, cur.y - p.y) / dt
            guard v.isFinite, v < 60 else { return nil }
            return shown.map { ($0 + v) / 2 } ?? v
        }
        /// The big number as text: a dash while there is no honest speed.
        public static func speedText(_ ms: Double?) -> String { ms.map { kmh($0) } ?? "\u{2014}" }
        /// A maximum in km/h, rounded.
        public static func maxKmh(_ kmh: Double?) -> String { guard let kmh else { return "0" }; return String(Int(kmh.rounded())) }
        /// Metres as kilometres with one decimal, a dot in every language (the digits of the site).
        public static func km(_ m: Double?) -> String { String(format: "%.1f", (m ?? 0) / 1000) }
        public static func metres(_ m: Double?) -> String { String(Int((m ?? 0).rounded())) }
        /// How long the recording has gone on: "0:12", and "1:05:03" after the first hour.
        public static func elapsed(ms: Int64) -> String {
            let s = max(0, ms / 1000), h = s / 3600, m = s % 3600 / 60, ss = s % 60
            return h > 0 ? String(format: "%d:%02d:%02d", h, m, ss) : String(format: "%d:%02d", m, ss)
        }
        /// No reading for this long while recording: the signal is weak.
        public static let weakMs: Int64 = 20_000
        public static func weakGps(now: Int64, lastFix: Int64, startedAt: Int64) -> Bool {
            let since = lastFix > 0 ? lastFix : startedAt
            return since > 0 && now - since > weakMs
        }
    }

    /// The speed scale of the day's map: its own, so it is not mixed with the run or slope colours. 0 light yellow, 20 orange,
    /// 40 red, 60 and up purple, blended between.
    public enum SpeedScale {
        private static let stops: [(Double, UInt32)] = [(0, 0xF5D76E), (20, 0xF08A24), (40, 0xD62B2B), (60, 0x7B2D9B)]
        /// The colour as 0xRRGGBB for `kmh`; nil or negative is the first.
        public static func rgb(_ kmh: Double?) -> UInt32 {
            let v = min(max(kmh ?? 0, 0), stops.last!.0)
            for i in 0..<(stops.count - 1) {
                let (a, ca) = stops[i], (b, cb) = stops[i + 1]
                if v <= b { return mix(ca, cb, (v - a) / (b - a)) }
            }
            return stops.last!.1
        }
        private static func mix(_ a: UInt32, _ b: UInt32, _ f: Double) -> UInt32 {
            func ch(_ shift: UInt32) -> UInt32 {
                let x = Double((a >> shift) & 0xFF) * (1 - f) + Double((b >> shift) & 0xFF) * f
                return UInt32(min(max(Int(x), 0), 255)) << shift
            }
            return ch(16) | ch(8) | ch(0)
        }
    }

    /// The end of the day, as the screens draw it (the timeline): from an analysis to chapters of cards. The timeline is the
    /// truth (the live screen only guessed): a descent is a card with its runs and top speed; a lift appears only as the queue
    /// before it; a long rest is a bar; a stretch off the runs is said so and never given a name.
    public enum DayModel {
        public enum Item: Equatable, Sendable {
            case descent(Descent)
            /// A wait for a lift of at least `queueMin` minutes; `lift` is the lift after it, when there was one.
            case queue(t0: Int64, minutes: Int, lift: String?)
            case rest(t0: Int64, minutes: Int, long: Bool)
            case walk(t0: Int64, distM: Double)

            public var t0: Int64 {
                switch self {
                case .descent(let d): return d.t0
                case .queue(let t, _, _), .rest(let t, _, _), .walk(let t, _): return t
                }
            }
        }

        public struct Descent: Equatable, Sendable {
            public var t0: Int64
            public var runs: [String]
            public var maxKmh: Double?
            public var offRuns: Bool
            public var dropM: Double, distM: Double
            /// The card of a descent: its end, the time it moved, its average, and when the top speed was.
            public var t1: Int64
            public var movingS: Double
            public var avgKmh: Double?
            public var maxAt: Int64?
            /// Only a hole in the recording shows it (tools/dayrec/README.md, step 11): its drop and its time are known, nothing else.
            public var gap = false
            /// Whole minutes with no signal inside a recorded descent (board DD63): its joined holes, and holes of over `holeMs`. 0: none.
            public var holeMinutes = 0
            /// The hole's length in whole minutes, at least 1.
            public var gapMinutes: Int { DayModel.minutes(t1 - t0) }
        }

        /// Milliseconds as whole minutes, at least 1.
        static func minutes(_ ms: Int64) -> Int { max(1, Int((Double(ms) / 60_000 + 0.5).rounded(.down))) }

        /// A shorter hole inside a descent has a chip of its own (`DayTimelineRules.minuteGap`, 30 to 90 s).
        static let holeMs: Int64 = 90_000

        private static func holeMinutes(_ s: Segment, _ gaps: [Span]) -> Int {
            let inside = gaps.filter { $0.t1 - $0.t0 > holeMs && $0.t0 >= s.t0 && $0.t1 <= s.t1 }
            // a joined hole is also one of the day's gaps: counted once
            let joined = (s.gapParts ?? []).map { Span(t0: $0.t0, t1: $0.t1) }.filter { !inside.contains($0) }
            let ms = (inside + joined).reduce(Int64(0)) { $0 + $1.t1 - $1.t0 }
            return ms == 0 ? 0 : minutes(ms)
        }

        /// The descent the end of a one-descent recording speaks of: the last recorded one, and one that only a hole shows when there is no
        /// other (board DD66).
        public static func oneDescent(_ segs: [Segment]) -> Segment? {
            segs.last { $0.type == "descent" && $0.gap != true } ?? segs.last { $0.type == "descent" }
        }

        /// The minutes with no signal of a descent that only a hole shows; nil for a recorded one.
        public static func gapMinutes(_ s: Segment) -> Int? { s.gap == true ? minutes(s.t1 - s.t0) : nil }

        /// A day whose every descent was in a hole (board DD64): no way to show or share, and no kilometres.
        public static func onlyHoles(_ segs: [Segment]) -> Bool {
            let ds = segs.filter { $0.type == "descent" }
            return !ds.isEmpty && ds.allSatisfy { $0.gap == true }
        }

        public struct Chapter: Equatable, Sendable {
            public var afternoon: Bool
            public var items: [Item]
            public var descents: Int { items.filter { if case .descent = $0 { return true }; return false }.count }
        }

        public struct Summary: Equatable, Sendable {
            public var start: Int64, end: Int64
            public var descents: Int, lifts: Int
            public var dropM: Double, distM: Double
            public var maxKmh: Double?
            public var maxAt: Int64?, maxLat: Double?, maxLon: Double?
        }

        public struct Day: Equatable, Sendable { public var summary: Summary; public var chapters: [Chapter] }

        /// A queue shorter than this is not worth a line.
        public static let queueMin = 3
        /// A rest of this many minutes or more is shown.
        public static let restMin = 10
        /// From this hour on (the resort's clock) it is the afternoon.
        public static let noonHour = 13
        /// A walk shorter than this is the skier moving about, not a line of the day.
        public static let walkM = 150.0

        public static func build(_ a: Analysis, zone: TimeZone) -> Day {
            var items: [Item] = []
            for (i, s) in a.segments.enumerated() {
                switch s.type {
                case "descent":
                    var runs: [String] = [], off = false
                    for g in s.legs ?? [] {
                        if g.kind == "run", !g.runs.isEmpty { let n = g.runs.joined(separator: " · "); if !runs.contains(n) { runs.append(n) } }
                        if g.kind == "off" { off = true }
                    }
                    if !(s.offpiste ?? []).isEmpty { off = true }
                    items.append(.descent(Descent(t0: s.t0, runs: runs, maxKmh: s.maxKmh, offRuns: off, dropM: s.dropM ?? 0, distM: s.distM ?? 0,
                                                  t1: s.t1, movingS: Double(s.movingS ?? 0), avgKmh: s.avgKmh, maxAt: s.maxAt?.t,
                                                  gap: s.gap == true, holeMinutes: s.gap == true ? 0 : holeMinutes(s, a.gaps))))
                case "stop":
                    let min = Int((s.t1 - s.t0) / 60_000)
                    switch s.kind {
                    case "queue": if min >= queueMin { items.append(.queue(t0: s.t0, minutes: min, lift: nextLift(a.segments, from: i))) }
                    case "long": if min >= restMin { items.append(.rest(t0: s.t0, minutes: min, long: true)) }
                    case "rest": if min >= restMin { items.append(.rest(t0: s.t0, minutes: min, long: false)) }
                    default: break
                    }
                case "walk":
                    let d = s.distM ?? 0
                    if d >= walkM { items.append(.walk(t0: s.t0, distM: d)) }
                default: break
                }
            }
            let st = a.stats
            let summary = Summary(start: a.start ?? 0, end: a.end ?? 0, descents: st?.descents ?? 0, lifts: st?.lifts ?? 0,
                                  dropM: st?.dropM ?? 0, distM: st?.skiDistM ?? 0, maxKmh: st?.maxKmh,
                                  maxAt: st?.maxAt?.t, maxLat: st?.maxAt?.lat, maxLon: st?.maxAt?.lon)
            var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
            var chapters: [Chapter] = []
            for it in items {
                let pm = cal.component(.hour, from: Date(timeIntervalSince1970: Double(it.t0) / 1000)) >= noonHour
                if chapters.last?.afternoon != pm { chapters.append(Chapter(afternoon: pm, items: [])) }
                chapters[chapters.count - 1].items.append(it)
            }
            return Day(summary: summary, chapters: chapters)
        }

        private static func nextLift(_ segs: [Segment], from: Int) -> String? {
            for i in (from + 1)..<max(from + 1, min(segs.count, from + 3)) where segs[i].type == "lift" { return segs[i].name }
            return nil
        }
    }
}
