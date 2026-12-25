import Foundation

/// The film, the story and the share picture of a date, from its recordings as read (`DateDay`), to the screens that show them for one
/// recording. The rules are `DateMedia`; here is only what they are given. The moments that were saved with each recording are read
/// as they are: nothing is written, nothing is counted, and a recording is never analysed here.
extension DateDay {
    /// `saved`: `MomentsBook.saved`.
    public func media(saved: [String: [DayRec.Moment]], _ M: DayRec.MomentConfig) -> DateMedia.Media {
        guard page == .merged else { return .init(ready: false) }
        return DateMedia.media(recs, results, saved: saved, M)
    }

    /// The film alone, which needs no moments. Nil while it is not offered.
    public var film: DateMedia.Film? { page == .merged && ready ? DateMedia.Film(pieces, results, maxAt: numbers?.maxAt) : nil }

    private var results: [String: DayRec.Analysis] { Dictionary(uniqueKeysWithValues: read.compactMap { p in p.result.map { (p.rec.id, $0) } }) }

    /// The date's numbers as the story and the share picture read those of one recording: the sums, and one top speed.
    public var summary: DayRec.DayModel.Summary {
        let top = numbers?.maxId.flatMap { part($0) }?.day?.summary, spans = recs.map(DayScreen.span)
        return .init(start: spans.first?.from ?? 0, end: spans.map(\.to).max() ?? 0, descents: numbers?.descents ?? 0,
                     lifts: read.reduce(0) { $0 + ($1.day?.summary.lifts ?? 0) }, dropM: numbers?.dropM ?? 0, distM: numbers?.distM ?? 0,
                     maxKmh: numbers?.maxKmh, maxAt: numbers?.maxAt, maxLat: top?.maxLat, maxLon: top?.maxLon)
    }

    /// The descents that have begun and the metres down by the film's moment `t`, over all the recordings (board DD51): a descent that is
    /// going on gives its part of the metres by its time, as on Android (`DateFilmPanel`).
    public func soFar(_ t: Int64) -> (descents: Int, dropM: Double) {
        var n = 0, drop = 0.0
        for case .descent(let d) in read.flatMap({ $0.day?.chapters.flatMap(\.items) ?? [] }) where d.t0 <= t {
            n += 1
            drop += t >= d.t1 ? d.dropM : d.dropM * Double(t - d.t0) / Double(max(d.t1 - d.t0, 1))
        }
        return (n, drop)
    }

    /// The time zone of the recording that `t` is in, else of the one before it.
    public func zone(_ t: Int64) -> TimeZone {
        let r = recs.first { let s = DayScreen.span($0); return s.from <= t && t <= s.to } ?? recs.last { DayScreen.span($0).from <= t } ?? recs.first
        return r?.tz.flatMap { TimeZone(identifier: $0) } ?? TimeZone(identifier: "Asia/Tbilisi") ?? TimeZone(secondsFromGMT: 4 * 3600)!
    }
}

extension DateMedia.Story {
    /// As the story page and the share sheet read the moments of one recording. It has no history of its own, and is never saved.
    public var shown: DayRec.Moments { .init(moments: 0, items: items, story: story, share: share, theme: theme, history: .init()) }
}

extension MomentsBook {
    /// What was saved with the recordings that are in the day, by recording id; one with no saved moments has no entry.
    public static func saved(_ dir: URL, _ d: DateDay) -> [String: [DayRec.Moment]] {
        Dictionary(uniqueKeysWithValues: d.read.compactMap { p in
            guard let data = try? Data(contentsOf: momentsURL(dir, p.entry.start)), let m = try? JSONDecoder().decode(DayRec.Moments.self, from: data) else { return nil }
            return (p.rec.id, m.items)
        })
    }
}

/// What a video of `total` milliseconds shows at `ms` of it: the film of one recording (`DayPaint.film`) or of a date (`DateMedia.Film`).
public protocol DayClock: Sendable {
    func at(_ ms: Float, of total: Float) -> Int64
}
extension DayPaint.Film: DayClock {
    public func at(_ ms: Float, of total: Float) -> Int64 { at(ms * (length / total)) }
}
extension DateMedia.Film: DayClock {
    public func at(_ ms: Float, of total: Float) -> Int64 { at(Int64(ms * (Float(length) / total))) }
}
