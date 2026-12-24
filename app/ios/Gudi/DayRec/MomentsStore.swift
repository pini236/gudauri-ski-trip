import Foundation
import GudiDomain

/// The skier's history and the moments of each day, on the phone only (decision 76; the architect, 30.10.2026):
/// beside the day's journal, never sent anywhere. Android's `dayrec/MomentsStore.kt`.
///
/// - `<start>.moments.json`: what the engine chose for that day (items, story, share, theme).
/// - `moments-history.json`: the skier's own history (numbers only, never a position).
/// - `moments-applied.json`: the days already counted in it, so a day is counted once even when it is worked out again.
///
/// The example day is read against an empty history and leaves nothing in the real one.
enum MomentsStore {
    static func momentsURL(_ dir: URL, _ start: Int64) -> URL { MomentsBook.momentsURL(dir, start) }

    static func history(_ dir: URL) -> DayRec.History? { MomentsBook.history(dir) }

    static func clear(_ dir: URL) {
        for f in [MomentsBook.historyFile, MomentsBook.appliedFile] { try? FileManager.default.removeItem(at: dir.appendingPathComponent(f)) }
    }

    /// "Your trip" for the moments: the key of the trip (its first ski day) and whether this day is its last ski day.
    /// Nil when there is no trip, or the day falls outside its ski days (the trip's moments then do not appear).
    /// The recorder always writes the resort's zone in the header, so the callers have nothing else to pass.
    static func tripKey(_ trip: Trip?, start: Int64) -> DayRec.TripKey? {
        DayRec.tripKey(trip?.skiDays(), start: start, tz: tbilisi.identifier)
    }
}

extension DayEngine {
    /// The story of a day as it is shown (`MomentsBook`): what the engine chose, worked out once and kept beside the
    /// journal. The example day never touches the real history.
    func story(_ e: DayStore.Entry, dir: URL, sample: Bool, trip: DayRec.TripKey?) -> DayRec.Moments? {
        guard let a = ready(), let config = a.params.moments else { return nil }
        return MomentsBook(dir: dir, runs: a.net.runs, config: config, result: { self.final($0, dir: dir) })
            .story(e, sample: sample, trip: trip)
    }
}
