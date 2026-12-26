import Foundation
import GudiData

/// What the mountain picture on the day screen shows (boards DD98 to DD105): of one recording, or of all the analysed ones of a
/// date. Pure; the drawing is `DayPictureCard`.
///
/// The picture is Gudauri's side of the mountain. A descent on the Kobi side is behind the ridge: it has no line, and is counted
/// under the picture. A descent only a hole in the recording shows has no line either: where it went is not known.
public struct DayPicture: Sendable {
    /// One analysed recording.
    public struct Part: Sendable {
        public var id: String, day: DayRec.DayModel.Day, paint: DayPaint.Day
        public init(id: String, day: DayRec.DayModel.Day, paint: DayPaint.Day) { self.id = id; self.day = day; self.paint = paint }
    }
    /// The top speed and its place, in site metres.
    public struct Top: Equatable, Sendable { public var x: Float, y: Float, kmh: Double }

    /// The lines that can be seen, none joining two recordings.
    public let lines: [DayPaint.Line]
    /// Nil: there is no speed, or it was behind the ridge.
    public let top: Top?
    /// The descents behind the ridge.
    public let kobi: Int
    /// Every descent was in a hole (DD101): the mountain alone, with no runs, pin or film.
    public let bare: Bool

    /// Nil: no descents, so no picture. `topId`: whose the day's top speed is. `name`: a run's name by its key.
    public init?(_ parts: [Part], topId: String?, name: (String) -> String?) {
        var lines: [DayPaint.Line] = [], top: Top?, kobi = 0, all = 0, holes = 0
        for p in parts {
            let ds = p.day.chapters.flatMap(\.items).compactMap { i -> DayRec.DayModel.Descent? in if case .descent(let d) = i { return d }; return nil }
            let behind = ds.filter { !$0.gap && Self.onKobi($0, name: name) }
            let hidden = behind + ds.filter(\.gap)
            all += ds.count; holes += ds.filter(\.gap).count; kobi += behind.count
            // by the recording's own times: two recordings can overlap when the phone's clock was changed
            lines += p.paint.lines.filter { l in
                guard let a = l.t.first, let b = l.t.last else { return false }
                return !hidden.contains { a >= $0.t0 && b <= $0.t1 }
            }
            let s = p.day.summary
            if p.id == topId, let v = s.maxKmh, let lat = s.maxLat, let lon = s.maxLon,
               !behind.contains(where: { d in s.maxAt.map { $0 >= d.t0 && $0 <= d.t1 } ?? false }) {
                top = Top(x: Float(Geo.x(lon)), y: Float(Geo.y(lat)), kmh: v)
            }
        }
        guard all > 0 else { return nil }
        self.lines = lines; self.kobi = kobi; bare = holes == all
        self.top = holes == all ? nil : top
    }

    /// The board's rule, as Android's: a descent with Kobi in the name of one of its runs.
    static func onKobi(_ d: DayRec.DayModel.Descent, name: (String) -> String?) -> Bool {
        d.runs.flatMap { $0.components(separatedBy: " \u{00B7} ") }.contains { $0.contains("Kobi") || name($0)?.contains("Kobi") == true }
    }

    /// Changes when what is drawn changes.
    public var stamp: [Int64] {
        let from: Int64 = lines.first?.t.first ?? 0, to: Int64 = lines.last?.t.last ?? 0
        let points: Int = lines.reduce(0) { $0 + $1.t.count }
        let x: Float = top?.x ?? 0, y: Float = top?.y ?? 0
        return [Int64(lines.count), from, to, Int64(points), Int64(x), Int64(y), bare ? 1 : 0]
    }

    // MARK: the pin

    /// The pin's label and the stem to its point, in window points from the top left.
    public struct Pin: Equatable, Sendable {
        public var labelX: Double, labelY: Double, stemY: Double
        public var below: Bool
    }
    public static let pinDot = 11.0, pinStem = 8.0

    /// The label over the point and centred on it, inside the window by `edge` at each side; under the point when there is no room above.
    public static func pin(x: Double, y: Double, labelW w: Double, labelH h: Double, width: Double, edge: Double = 4) -> Pin {
        let left = max(min(x - w / 2, width - edge - w), edge)
        let above = y - pinDot / 2 - pinStem - h
        if above >= edge { return Pin(labelX: left, labelY: above, stemY: above + h, below: false) }
        let stem = y + pinDot / 2
        return Pin(labelX: left, labelY: stem + pinStem, stemY: stem, below: true)
    }
}
