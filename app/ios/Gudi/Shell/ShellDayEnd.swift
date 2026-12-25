import SwiftUI
import GudiData
import GudiDomain

/// The end of a day on the shell (I3g). The app never deletes a recording (Pini, 24.12.2026): a day that just ended with no real
/// descent inside the resort (the shared `min_descent_drop_m` rule through `KeepRules`) stays in the store like any other day, and the
/// end sheet says no skiing was recorded. A day with a descent is left as it is.
enum ShellDayEnd {
    struct NoDescent: Equatable { let elapsed: String, endClock: String, located: Bool, inResort: Bool
        /// By date (part A2): the recording, for its delete, and its numbers when it was outside Gudauri with descents.
        var start: Int64 = 0
        var away: OtherEnd.Away? = nil
    }

    /// The finished one-descent measurement (the run-done card): the numbers of its last descent.
    struct RunDone: Equatable { let start: Int64, name: String, kmh: Int, minutes: Int, km: Double, avgKmh: Int, dropM: Int, why: RunStopReason?
        /// The descent was in a hole of the recording (board DD66): its minutes with no signal. nil: a recorded descent.
        var gapMinutes: Int? = nil
    }
    enum End: Equatable { case noDescent(NoDescent), runDone(RunDone) }

    /// The "why it stopped" line (Android `RunDoneCard`, by hand: no line). The lift is the one the day goes on to ride after the descent, by its
    /// name; with no named lift, the lift and station lines are left out (nothing is guessed). Still needs no name.
    static func stopReason(_ reason: String?, after d: DayRec.Segment, in segs: [DayRec.Segment]) -> RunStopReason? {
        switch reason {
        case "still": return .still
        case "lift", "station":
            let name = segs.first(where: { $0.type == "lift" && $0.t0 >= d.t0 && !($0.name ?? "").isEmpty })?.name
            guard let name else { return nil }
            return reason == "lift" ? .lift(name) : .station(name)
        default: return nil
        }
    }

    /// Judges the newest day after the recorder stopped. Every day is kept; nil means there is no end sheet to show.
    @MainActor static func settle(oneDescent: Bool = false, autoReason: String? = nil, now: Date = Date()) async -> End? {
        guard let e = DayStore.latest(), let a = await DayEngine.shared.final(e, dir: DayRecorder.folder),
              let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read) else { return nil }
        // by date, what the list puts behind "Other recordings" is what gets the end screen that says so
        let rec = DaysByDate.on ? DaysByDate.rec(e, day, a, running: false) : nil
        let end = a.end ?? day.points.last?.t ?? rec?.stopAt ?? e.start
        guard KeepRules.fresh(endMs: end, nowMs: Int64(now.timeIntervalSince1970 * 1000)) else { return nil }
        let xs = day.points.map { Float(Geo.x($0.lon)) }, ys = day.points.map { Float(Geo.y($0.lat)) }
        let a0 = DayRec.IdleWatch.area
        let box = [Float(a0.x0), Float(a0.y0), Float(a0.x1), Float(a0.y1)]
        let segs = a.segments.map { KeepRules.Seg(type: $0.type, t0: $0.t0, t1: $0.t1, dropM: $0.dropM ?? 0) }
        if KeepRules.hasRealDescent(segs: segs, t: day.points.map(\.t), x: xs, y: ys, box: box) {
            guard oneDescent, let d = DayRec.DayModel.oneDescent(a.segments) else { return nil }
            let km = (d.distM ?? 0) / 1000
            return .runDone(RunDone(start: e.start, name: d.legs?.first(where: { $0.kind == "run" })?.runs.first ?? "", kmh: Int((d.maxKmh ?? 0).rounded()),
                                    minutes: Int((Double(d.t1 - d.t0) / 60_000).rounded()), km: km,
                                    avgKmh: Int((d.avgKmh ?? 0).rounded()), dropM: Int((d.dropM ?? 0).rounded()),
                                    why: stopReason(autoReason, after: d, in: a.segments), gapMinutes: DayRec.DayModel.gapMinutes(d)))
        }
        if let rec, !DaysByDate.hidden(rec) { return nil }
        let start = a.start ?? e.start
        return .noDescent(NoDescent(elapsed: DaysByDate.on ? DaysByDate.length(ms: end - start) : DayRec.LiveNumbers.elapsed(ms: max(0, end - start)), endClock: clock(end),
                       located: !day.points.isEmpty, inResort: xs.indices.contains { DayRec.IdleWatch.inside(Double(xs[$0]), Double(ys[$0])) },
                       start: e.start, away: rec.flatMap { $0.descents > 0 ? OtherEnd.Away(descents: $0.descents, dropM: $0.dropM) : nil }))
    }
}
