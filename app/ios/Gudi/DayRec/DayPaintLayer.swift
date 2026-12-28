import SwiftUI
import GudiData
import GudiDomain

/// The day so far painted over the mountain while it records (Android's `LiveDay`: `view.showDay` and the dot): the descents in the
/// speed light over a case, and the dot on the last reading. Drawn as a canvas over the stage, projected with the stage's own
/// `toScreen` every frame, so it follows the camera on the live model and on the painted mountain alike. Only while the recording
/// page is up; nothing is kept or sent.
@MainActor
@Observable
final class LivePaint {
    private(set) var day: DayPaint.Day?
    private(set) var last: (x: Float, y: Float)?
    @ObservationIgnored private var busy = false
    /// What `day` was built from: with no new reading it would be the same.
    @ObservationIgnored private var seen: (start: Int64, points: Int, events: Int, skiing: Bool)?

    /// Reads the open journal and the analysis' segments so far, builds the painted day (off the main actor), and keeps it.
    func refresh(recorder: DayRecorder, skiing: Bool) async {
        guard !busy, let e = DayStore.latest() else { return }
        busy = true; defer { busy = false }
        // the journal first: a reading that comes between the two then makes a new picture the next time
        guard let j = await DayEngine.shared.journal(e) else { return }
        let segs = await DayEngine.shared.sofar(e)?.segments ?? []
        let key = (e.start, j.points.count, j.events.count, skiing)
        if let seen, seen == key { return }
        let built: (DayPaint.Day, (Float, Float))? = await Task.detached {
            // only what is inside the height model is painted: a point outside would land on its rim (Android's bug B2)
            let pts = j.points.map { DayPaint.Pt(t: $0.t, x: Float(Geo.x($0.lon)), y: Float(Geo.y($0.lat)), kmh: $0.spd.map { $0 * 3.6 }) }
                .filter { DayRec.IdleWatch.inside(Double($0.x), Double($0.y)) }
            guard let end = pts.last else { return nil }
            var s = segs.map { DayPaint.Seg(type: $0.type, t0: $0.t0, t1: $0.t1) }
            let tail = segs.last?.t1 ?? pts[0].t
            if skiing, end.t > tail { s.append(DayPaint.Seg(type: "descent", t0: tail, t1: end.t)) }
            return (DayPaint.build(pts, s), (end.x, end.y))
        }.value
        if let built { day = built.0; last = built.1; seen = key }
    }
}

struct DayPaintLayer: View {
    let stage: (any MountainStage)?
    let paint: LivePaint
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let night = scheme == .dark
        let ramp = night ? DayPaint.night : DayPaint.day
        let caseColor = Color(rgb: night ? DayPaint.caseNight : DayPaint.caseDay)
        // 20 frames a second is enough for a path that moves with the camera, and it is drawn only while the page is up
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
            Canvas { ctx, _ in
                guard let stage else { return }
                if let day = paint.day {
                    for l in day.lines where l.xy.count >= 4 {
                        var pts: [CGPoint?] = []
                        for i in 0..<(l.xy.count / 2) { pts.append(stage.toScreen(x: Double(l.xy[i * 2]), y: Double(l.xy[i * 2 + 1]), up: 2)) }
                        for pass in 0..<2 {
                            for i in 0..<(pts.count - 1) {
                                guard let a = pts[i], let b = pts[i + 1] else { continue }
                                var p = Path(); p.move(to: a); p.addLine(to: b)
                                if pass == 0 { ctx.stroke(p, with: .color(caseColor), style: StrokeStyle(lineWidth: 5, lineCap: .round)) }
                                else { ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(l.band[min(i, l.band.count - 1)], 0), ramp.count - 1)])), style: StrokeStyle(lineWidth: 3, lineCap: .round)) }
                            }
                        }
                    }
                }
                if let q = paint.last, let d = stage.toScreen(x: Double(q.x), y: Double(q.y), up: 4) {
                    ctx.fill(Path(ellipseIn: CGRect(x: d.x - 13, y: d.y - 13, width: 26, height: 26)), with: .color(Color(red: 0.23, green: 0.48, blue: 0.94).opacity(0.33)))
                    ctx.fill(Path(ellipseIn: CGRect(x: d.x - 7.5, y: d.y - 7.5, width: 15, height: 15)), with: .color(.white))
                    ctx.fill(Path(ellipseIn: CGRect(x: d.x - 5.2, y: d.y - 5.2, width: 10.4, height: 10.4)), with: .color(Color(red: 0.18, green: 0.44, blue: 0.89)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// QA only: a made-up painted line and dot for the shots (no stage, no journal).
struct DayPaintLayerQA: View {
    var body: some View {
        Canvas { ctx, size in
            var p = Path(); p.move(to: CGPoint(x: size.width * 0.3, y: size.height * 0.28))
            p.addCurve(to: CGPoint(x: size.width * 0.62, y: size.height * 0.5), control1: CGPoint(x: size.width * 0.5, y: size.height * 0.3), control2: CGPoint(x: size.width * 0.4, y: size.height * 0.45))
            ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            ctx.stroke(p, with: .color(Color(rgb: DayPaint.day[3])), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            let d = CGPoint(x: size.width * 0.62, y: size.height * 0.5)
            ctx.fill(Path(ellipseIn: CGRect(x: d.x - 13, y: d.y - 13, width: 26, height: 26)), with: .color(Color(red: 0.23, green: 0.48, blue: 0.94).opacity(0.33)))
            ctx.fill(Path(ellipseIn: CGRect(x: d.x - 7.5, y: d.y - 7.5, width: 15, height: 15)), with: .color(.white))
            ctx.fill(Path(ellipseIn: CGRect(x: d.x - 5.2, y: d.y - 5.2, width: 10.4, height: 10.4)), with: .color(Color(red: 0.18, green: 0.44, blue: 0.89)))
        }
        .allowsHitTesting(false)
    }
}
