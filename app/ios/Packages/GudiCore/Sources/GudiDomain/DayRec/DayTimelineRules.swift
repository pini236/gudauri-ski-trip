import Foundation

extension DayRec {
    /// The rules of the day timeline "the ridge of the day" (boards DT1 to DT5): which rows the page has, what a long break is
    /// called, where the day went, the strip of a descent and the scrolled strip's window. Port of Android
    /// `redesign/DayTimelineRules`, same cases in `DayTimelineTests`. Pure. Nothing here invents a stop type: the analysis
    /// knows a queue, a lift, a descent, a long break and a walk, and that is all a row can be.
    public enum DayTimelineRules {
        /// A long break this close to a named cafe or restaurant takes its name (board DT5).
        public static let placeM = 250.0
        /// A queue ends this close before a lift's start for the two to be one row.
        public static let queueJoinMs: Int64 = 3 * 60_000
        /// The timeline's two chapters change at this hour of the resort's clock.
        public static let middayStartHour = 12

        public enum BreakKind: Equatable, Sendable {
            case cafe(String)
            case food(String)
            /// No named place near: a bench, and the lift the break follows, if it follows one.
            case bench(atopLift: String?)
        }

        /// A lift ride from the analysis' lift segment.
        public struct LiftIn: Equatable, Sendable {
            public var t0: Int64, name: String, kind: String?, minutes: Int, riseM: Double?
            public init(t0: Int64, name: String, kind: String?, minutes: Int, riseM: Double?) {
                self.t0 = t0; self.name = name; self.kind = kind; self.minutes = minutes; self.riseM = riseM
            }
        }

        public enum Row: Equatable, Sendable {
            case lift(t0: Int64, name: String, kind: String?, minutes: Int, riseM: Double?, queueMin: Int)
            case descent(DayModel.Descent, stops: Int, top: Bool, gapAt: Int64?)
            case rest(t0: Int64, minutes: Int, kind: BreakKind)
            case walk(t0: Int64, distM: Double)
            /// A queue with no lift after it in the data.
            case queue(t0: Int64, minutes: Int)

            public var t0: Int64 {
                switch self {
                case .lift(let t, _, _, _, _, _), .rest(let t, _, _), .walk(let t, _), .queue(let t, _): return t
                case .descent(let d, _, _, _): return d.t0
                }
            }
        }

        /// The day's rows in time order. A queue right before a lift is that lift's chip and moves the row's time to its
        /// start; a rest that is not long is not a row; a long break is named by `kindOf` (its start, the lift it follows).
        public static func rows(items: [DayModel.Item], lifts: [LiftIn], stopsOf: (DayModel.Descent) -> Int, topAt: Int64?,
                                gapOf: (DayModel.Descent) -> Int64?, kindOf: (Int64, String?) -> BreakKind) -> [Row] {
            enum E { case item(DayModel.Item), lift(LiftIn)
                var t: Int64 { switch self { case .item(let i): return i.t0; case .lift(let l): return l.t0 } } }
            // a stable sort by time (Kotlin `sortedBy`): items first at equal times
            let all = (items.map { E.item($0) } + lifts.map { E.lift($0) }).enumerated()
                .sorted { ($0.element.t, $0.offset) < ($1.element.t, $1.offset) }.map(\.element)
            var out: [Row] = []
            var lastLift: String?
            var i = 0
            while i < all.count {
                switch all[i] {
                case .item(.queue(let t0, let m, _)):
                    if i + 1 < all.count, case .lift(let next) = all[i + 1], next.t0 - (t0 + Int64(m) * 60_000) <= queueJoinMs {
                        out.append(.lift(t0: t0, name: next.name, kind: next.kind, minutes: next.minutes, riseM: next.riseM, queueMin: m))
                        lastLift = next.name; i += 2; continue
                    }
                    out.append(.queue(t0: t0, minutes: m))
                case .lift(let l):
                    out.append(.lift(t0: l.t0, name: l.name, kind: l.kind, minutes: l.minutes, riseM: l.riseM, queueMin: 0)); lastLift = l.name
                case .item(.descent(let d)):
                    out.append(.descent(d, stops: stopsOf(d), top: d.maxAt != nil && d.maxAt == topAt, gapAt: gapOf(d)))
                case .item(.rest(let t0, let m, let long)):
                    if long { out.append(.rest(t0: t0, minutes: m, kind: kindOf(t0, lastLift))) }
                case .item(.walk(let t0, let d)):
                    out.append(.walk(t0: t0, distM: d))
                }
                i += 1
            }
            return out
        }

        /// What a long break is: the nearest named cafe or restaurant inside `placeM` gives a cup or a fork and its name;
        /// else a bench, with the lift the break follows. No coordinate: a bench.
        public static func breakKind(lat: Double?, lon: Double?, places: [(kind: String, name: String?, lat: Double, lon: Double)],
                                     afterLift: String?) -> BreakKind {
            if let lat, let lon {
                let near = places.filter { ($0.kind == "cafe" || $0.kind == "food") && !($0.name ?? "").trimmingCharacters(in: .whitespaces).isEmpty }
                    .map { ($0, distM(lat, lon, $0.lat, $0.lon)) }.filter { $0.1 <= placeM }.min { $0.1 < $1.1 }?.0
                if let near, let n = near.name { return near.kind == "cafe" ? .cafe(n) : .food(n) }
            }
            return .bench(atopLift: afterLift)
        }

        /// The four parts of "where the day went", in seconds; `rest` is what is left of the day (breaks and walking).
        public struct Where: Equatable, Sendable {
            public var ski: Double, lift: Double, queue: Double, rest: Double
            public var total: Double { ski + lift + queue + rest }
        }

        public static func `where`(totalS: Double, skiS: Double, liftS: Double, queueS: Double) -> Where {
            let used = skiS + liftS + queueS
            // the three parts can pass the day's length (overlapping segments): then they are scaled down, never a negative rest
            let k = used > totalS && used > 0 ? totalS / used : 1.0
            return Where(ski: skiS * k, lift: liftS * k, queue: queueS * k, rest: max(totalS - used * k, 0))
        }

        /// Whole minutes of a part of the bar, for its legend.
        public static func minutes(_ s: Double) -> Int { Int((s / 60.0).rounded()) }

        /// Hours on the mountain, one decimal ("3.5").
        public static func hours(startMs: Int64, endMs: Int64) -> String { String(format: "%.1f", Double(max(endMs - startMs, 0)) / 3_600_000.0) }

        /// The speed bands of a descent for its strip: `bins` bins between `t0` and `t1`, each the mean band of the track
        /// points in it (an empty bin takes the one before; before any point, the first). Empty when no point is inside.
        public static func strip(t: [Int64], band: [Int], t0: Int64, t1: Int64, bins: Int) -> [Int] {
            guard t1 > t0, bins > 0 else { return [] }
            var sum = [Int](repeating: 0, count: bins), n = [Int](repeating: 0, count: bins)
            for i in t.indices where t[i] >= t0 && t[i] <= t1 {
                let b = min(max(Int((t[i] - t0) * Int64(bins) / (t1 - t0)), 0), bins - 1)
                sum[b] += band[i]; n[b] += 1
            }
            if n.allSatisfy({ $0 == 0 }) { return [] }
            var out = [Int](repeating: -1, count: bins), prev = -1
            for b in 0..<bins {
                if n[b] > 0 { prev = Int((Double(sum[b]) / Double(n[b])).rounded()) }
                out[b] = prev
            }
            let first = out.first { $0 >= 0 } ?? 0
            return out.map { $0 < 0 ? first : $0 }
        }

        /// The altitude grid of the ridge chart: the lines of 2,200, 2,600 and 3,000 m inside the day's heights.
        public static let gridM = [2200, 2600, 3000]
        public static func gridLines(lo: Float, hi: Float) -> [Int] { gridM.filter { Float($0) >= lo && Float($0) <= hi } }

        /// The time a tap at `x` of a strip `w` wide means, for a day from `t0` to `t1`.
        public static func tapTime(x: Float, w: Float, t0: Int64, t1: Int64) -> Int64 {
            t0 + Int64(min(max(x / max(w, 1), 0), 1) * Float(t1 - t0))
        }

        /// The window of the scrolled strip (board DT2): from the first visible row's time to the one after the last visible
        /// row (`next`, or the day's end), at least 3 percent of the day so it can be seen. Nil when no row is visible.
        public static func window(visible: [Int64], next: Int64?, t0: Int64, t1: Int64) -> (Int64, Int64)? {
            guard let a = visible.min(), let hi = visible.max() else { return nil }
            let b = max(next ?? t1, hi)
            let minLen = Int64(Double(t1 - t0) * 0.03)
            return (a, min(max(b, a + minLen), max(t1, a + minLen)))
        }

        /// The list index a tap on the strip scrolls to: the first row at or after `t`, else the last row. `times`: the row
        /// time per list index, nil for heads and cards.
        public static func scrollTarget(times: [Int64?], t: Int64) -> Int? {
            if let i = times.firstIndex(where: { $0 != nil && $0! >= t }) { return i }
            return times.lastIndex { $0 != nil }
        }

        /// The start of a gap of about a minute (30 to 90 s) between the day's lines inside `t0...t1`, or nil: the words say
        /// "a minute without reception", so a longer or shorter gap is not named so. `lines`: the time of each line's points.
        public static func minuteGap(lines: [[Int64]], t0: Int64, t1: Int64) -> Int64? {
            let inside = lines.compactMap { l -> (Int64, Int64)? in
                let ts = l.filter { $0 >= t0 && $0 <= t1 }
                return ts.count < 2 ? nil : (ts.first!, ts.last!)
            }.sorted { $0.0 < $1.0 }
            for k in 0..<max(inside.count - 1, 0) {
                let g = inside[k + 1].0 - inside[k].1
                if g >= 30_000 && g <= 90_000 { return inside[k].1 }
            }
            return nil
        }

        /// Metres between two places (haversine).
        public static func distM(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
            let r = 6_371_000.0, p = Double.pi / 180
            let s1 = sin((lat2 - lat1) * p / 2), s2 = sin((lon2 - lon1) * p / 2)
            let a = s1 * s1 + cos(lat1 * p) * cos(lat2 * p) * s2 * s2
            return 2 * r * asin(min(1.0, sqrt(a)))
        }
    }
}
