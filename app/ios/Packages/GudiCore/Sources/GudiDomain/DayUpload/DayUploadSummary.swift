import Foundation

/// The day summary of `dayrec_day_put` (server/CONTRACT.md, "Ski-day day summaries"), the twin of the shared rule
/// `tools/dayrec/summary.py`, held to it by `tools/fixtures/dayrec-summary.json`. Nothing with a position or a time of
/// day comes out: only the keys written here, built from the analysis and from why the recording ended.
public enum DayUploadSummary {
    private static let ends: Set = ["user", "idle", "outside", "crash_recovery", "full", "auto", "running"]
    private static let cleanEnds: Set = ["user", "auto"]
    private static let seconds = 86400, counts = 10000, metres = 200_000, kmh = 200
    private static let maxItems = 200, maxKeys = 8, maxBytes = 12000

    /// A finished day's summary from its journal and analysis file; nil when the analysis cannot be read.
    public static func make(_ day: DayJournal.Day, analysis: Data) -> JSON? {
        // the app's file has Swift's own key names; the rule reads the reference tool's (`DayRec.encoder`)
        guard let saved = try? JSONDecoder().decode(DayRec.Analysis.self, from: analysis),
              let data = try? DayRec.encoder.encode(saved), let result = JSON.parse(data) else { return nil }
        return make(result: result, end: end(day), points: day.points.count, mode: day.header.mode)
    }

    /// A checkpoint: the day so far, still recording, so the item going on is cut. `result` is nil only before the first
    /// reading; nil back when the analysis cannot be written as JSON.
    public static func make(running day: DayJournal.Day, result: DayRec.Analysis?) -> JSON? {
        var json: JSON?
        if let result {
            guard let data = try? DayRec.encoder.encode(result), let parsed = JSON.parse(data) else { return nil }
            json = parsed
        }
        return make(result: json, end: "running", points: day.points.count, mode: day.header.mode)
    }

    /// The summary of a day with no readable analysis: how it ended and how much was recorded.
    public static func make(withoutAnalysis day: DayJournal.Day) -> JSON {
        make(result: nil, end: end(day), points: day.points.count, mode: day.header.mode)
    }

    private static func end(_ day: DayJournal.Day) -> String? {
        // a full file is also closed by a stop: say that it was full
        day.events.contains { $0.ev == .full } ? "full" : day.events.last { $0.ev == .stop }?.reason
    }

    /// `points` and `mode` are read only when there is no result.
    public static func make(result: JSON?, end: String?, points: Int? = nil, mode: String? = nil) -> JSON {
        let end = end.flatMap { ends.contains($0) ? $0 : nil } ?? "unknown"
        var health: [String: JSON] = ["end": .string(end)]
        guard let result else {
            health["analysis"] = .string((points ?? 0) == 0 ? "no_points" : "failed")
            health["points"] = whole(Double(points ?? 0), seconds)
            if let mode, mode == "day" || mode == "run" { health["mode"] = .string(mode) }
            return .obj(["v": 1, "health": .object(health), "totals": .object([:]), "seq": .array([])])
        }
        let gaps = result.objects("gaps").map { (t0: num($0, "t0") ?? 0, t1: num($0, "t1") ?? 0) }
        if let a = num(result, "start"), let b = num(result, "end") { health["rec_s"] = span(a, b) }
        health["points"] = whole(num(result, "points") ?? 0, seconds)
        let coverage = num(result, "coverage").map { min(max(($0 * 100 + 0.5).rounded(.down) / 100, 0), 1) }
        if let coverage { health["coverage"] = .number(coverage) }
        let lengths = gaps.map { $0.t1 - $0.t0 }
        health["gaps"] = .obj(["n": whole(Double(gaps.count), counts), "total_s": whole(lengths.reduce(0, +) / 1000, seconds),
                               "max_s": whole((lengths.max() ?? 0) / 1000, seconds)])
        health["baro"] = .bool(result["baro"] == .bool(true))
        health["analysis"] = "ok"
        if let m = result.str("mode"), m == "day" || m == "run" { health["mode"] = .string(m) }

        let all = items(result)
        var seq: [JSON] = []
        for (i, it) in all.enumerated() {
            var o: [String: JSON] = ["k": .string(it.kind), "n": .array(it.keys.map { .string($0) }), "s": span(it.t0, it.t1)]
            let last = i == all.count - 1
            if gaps.contains(where: { $0.t0 <= it.t1 && $0.t1 >= it.t0 }) || (last && !cleanEnds.contains(end)) { o["cut"] = true }
            seq.append(.object(o))
        }
        var out: [String: JSON] = ["v": 1, "health": .object(health), "totals": totals(result),
                                   "seq": .array(Array(seq.suffix(maxItems)))]
        if seq.count > maxItems { out["seq_more"] = true }
        var kept = Array(seq.suffix(maxItems))
        while !kept.isEmpty, size(out, health: health, coverage: coverage) > maxBytes {
            kept.removeFirst()
            out["seq"] = .array(kept)
            out["seq_more"] = true
        }
        return .object(out)
    }

    /// The date the recording began, in the day file's own time zone (the mountain's).
    public static func day(start: Int64, tz: String?) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz.flatMap { TimeZone(identifier: $0) } ?? TimeZone(identifier: "Asia/Tbilisi")
            ?? TimeZone(secondsFromGMT: 4 * 3600)!
        let d = cal.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: Double(start) / 1000))
        return String(format: "%04d-%02d-%02d", d.year!, d.month!, d.day!)
    }

    // MARK: the parts

    /// The size as the reference counts it: compact JSON, where a whole coverage is written `1.0` and not `1`.
    private static func size(_ out: [String: JSON], health: [String: JSON], coverage: Double?) -> Int {
        guard let coverage else { return JSON.object(out).data.count }
        var h = health, o = out
        h["coverage"] = 0
        o["health"] = .object(h)
        return JSON.object(o).data.count - 1 + "\(coverage)".utf8.count
    }

    private static func num(_ j: JSON, _ key: String) -> Double? {
        if case .number(let n)? = j[key] { return n }
        return nil
    }

    private static func whole(_ x: Double, _ top: Int) -> JSON {
        .number(min(max((x + 0.5).rounded(.down), 0), Double(top)))
    }

    private static func span(_ t0: Double, _ t1: Double) -> JSON { whole((t1 - t0) / 1000, seconds) }

    /// The server's own patterns (`dayrec_allow.mjs`): a key it would refuse is left out, so the rest still arrives.
    private static let lift = "[0-9]{1,12}"
    private static let piste = "u[0-9]{1,12}|[A-Z][a-z]{1,15}( [A-Z][a-z]{1,15})?( [0-9]{1,2})?"

    private static func keys(_ names: [JSON], _ pattern: String) -> [String] {
        Array(names.compactMap { v -> String? in
            guard case .string(let s) = v,
                  s.range(of: "^(\(pattern))$", options: .regularExpression) == s.startIndex..<s.endIndex else { return nil }
            return s
        }.prefix(maxKeys))
    }

    private struct Item { var kind: String, keys: [String], t0: Double, t1: Double }

    /// The whole day, in order: one item per segment, one per leg of a descent.
    private static func items(_ result: JSON) -> [Item] {
        result.objects("segments").flatMap { s -> [Item] in
            func item(_ kind: String, _ names: [JSON], _ of: JSON) -> Item {
                Item(kind: kind, keys: keys(names, kind == "lift" ? lift : piste), t0: num(of, "t0") ?? 0, t1: num(of, "t1") ?? 0)
            }
            switch s.string("type") {
            case "lift": return [item("lift", s["lift"].map { [$0] } ?? [], s)]
            case "descent":
                let legs = s.objects("legs")
                return legs.isEmpty ? [item("run", [], s)] : legs.map { item("run", $0["runs"]?.array ?? [], $0) }
            case "stop":
                let k = s.string("kind")
                return [item(["rest", "queue", "long"].contains(k) ? k : "rest", [], s)]
            case "walk", "ascent", "drive": return [item(s.string("type"), [], s)]
            default: return []
            }
        }
    }

    private static func totals(_ result: JSON) -> JSON {
        var out: [String: JSON] = [:]
        if let stats = result["stats"] {
            let fields = [("descents", "descents", counts), ("lifts", "lifts", counts), ("ski_dist_m", "ski_dist_m", metres),
                          ("drop_m", "drop_m", metres), ("ski_s", "ski_s", seconds), ("lift_s", "lift_s", seconds),
                          ("lift_rise_m", "lift_rise_m", metres)]
            for (from, to, top) in fields {
                if let n = num(stats, from) { out[to] = whole(n, top) }
            }
            // the phone's analysis file leaves an unknown top speed out, the reference's writes null: both say null
            if let n = num(stats, "max_kmh") { out["max_kmh"] = whole(n, kmh) }
            else if stats.object?.keys.contains(where: { $0 == "max_kmh" || $0 == "descents" }) == true { out["max_kmh"] = .null }
        }
        let segments = result.objects("segments")
        out["falls"] = whole(Double(result["falls"]?.array?.count ?? 0), counts)
        var stops: [String: JSON] = [:]
        for kind in ["rest", "queue", "long"] {
            stops[kind] = whole(Double(segments.filter { $0.string("type") == "stop" && $0.string("kind") == kind }.count), counts)
        }
        out["stops"] = .object(stops)
        let off = segments.filter { $0.string("type") == "descent" }.flatMap { $0.objects("offpiste") }
        out["offpiste"] = .obj(["n": whole(Double(off.count), counts),
                                "drop_m": whole(off.reduce(0) { $0 + (num($1, "drop_m") ?? 0) }, metres),
                                "dist_m": whole(off.reduce(0) { $0 + (num($1, "dist_m") ?? 0) }, metres)])
        return .object(out)
    }
}
