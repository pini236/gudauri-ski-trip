import SwiftUI
import GudiData
import GudiDomain

#if DAYREC
/// The end of a day on the shell (I3g): a day that just ended with no real descent inside the resort is never saved (P.23, the shared
/// `min_descent_drop_m` rule through `KeepRules`), its journal goes, and the end sheet says so. A day with a descent is left as it is.
enum ShellDayEnd {
    struct Unsaved: Equatable { let elapsed: String, endClock: String, located: Bool, inResort: Bool }

    /// The finished one-descent measurement (the run-done card): the numbers of its last descent.
    struct RunDone: Equatable { let start: Int64, name: String, kmh: Int, minutes: Int, km: Double, avgKmh: Int, dropM: Int }
    enum End: Equatable { case unsaved(Unsaved), runDone(RunDone) }

    /// Judges the newest day after the recorder stopped. nil: kept (or nothing to judge).
    @MainActor static func settle(oneDescent: Bool = false, now: Date = Date()) async -> End? {
        guard let e = DayStore.latest(), let a = await DayEngine.shared.final(e, dir: DayRecorder.folder),
              let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read) else { return nil }
        let end = a.end ?? day.points.last?.t ?? e.start
        guard KeepRules.fresh(endMs: end, nowMs: Int64(now.timeIntervalSince1970 * 1000)) else { return nil }
        let xs = day.points.map { Float(Geo.x($0.lon)) }, ys = day.points.map { Float(Geo.y($0.lat)) }
        let a0 = DayRec.IdleWatch.area
        let box = [Float(a0.x0), Float(a0.y0), Float(a0.x1), Float(a0.y1)]
        let segs = a.segments.map { KeepRules.Seg(type: $0.type, t0: $0.t0, t1: $0.t1, dropM: $0.dropM ?? 0) }
        if KeepRules.hasRealDescent(segs: segs, t: day.points.map(\.t), x: xs, y: ys, box: box) {
            guard oneDescent, let d = a.segments.last(where: { $0.type == "descent" }) else { return nil }
            let km = (d.distM ?? 0) / 1000
            return .runDone(RunDone(start: e.start, name: d.legs?.first(where: { $0.kind == "run" })?.runs.first ?? "", kmh: Int((d.maxKmh ?? 0).rounded()),
                                    minutes: Int((Double(d.t1 - d.t0) / 60_000).rounded()), km: km,
                                    avgKmh: Int((d.avgKmh ?? 0).rounded()), dropM: Int((d.dropM ?? 0).rounded())))
        }
        DayStore.deleteDay(e)
        let start = a.start ?? e.start
        return .unsaved(Unsaved(elapsed: DayRec.LiveNumbers.elapsed(ms: max(0, end - start)), endClock: clock(end),
                       located: !day.points.isEmpty, inResort: xs.indices.contains { DayRec.IdleWatch.inside(Double(xs[$0]), Double(ys[$0])) }))
    }
}
#endif
