import SwiftUI
import GudiData
import GudiDomain

#if DAYREC
/// Which live screen of the ski day is up, as a pure function of the recorder's feed (I8b `DayRec.Feed.stage(now:nearLift:)`), with
/// the near-lift test through `LiveStageRules.nearBoarding` (A-118 and the day-gaps handoff, section 2). Only the break card is
/// drawn today: the standing, walking and near-lift sheets need the day's four numbers (descents, drop, distance, top speed), and
/// the recorder does not hand them out yet; `sheet` already says which of them the stage calls for.
enum ShellDayLive {
    enum Sheet: Equatable { case none, standing, walking, nearLift(String), pause(minutes: Int) }

    /// The lift whose boarding is within 80 m of the last fix, if any.
    static func nearLift(last: DayJournal.Point?, data: RunsData?) -> String? {
        guard let p = last, let d = data else { return nil }
        let lifts = d.runs.lifts.map { l in (id: l.name, pts: l.line.flatMap { [Float($0.x), Float($0.y)] }) }
        return LiveStageRules.nearBoarding(lifts: lifts, elev: { Float(d.terrain.elev(Double($0), Double($1))) },
                                           x: Float(Geo.x(p.lon)), y: Float(Geo.y(p.lat)))
    }

    static func sheet(feed: DayRec.Feed, now: Int64, nearLift: String?) -> Sheet {
        switch feed.stage(now: now, nearLift: nearLift != nil) {
        case .pause: .pause(minutes: feed.breakMinutes(now: now) ?? 5)
        case .standing: .standing
        case .walking: .walking
        case .nearLift: nearLift.map { .nearLift($0) } ?? .standing
        case .descent, .lift: .none
        }
    }
}

/// The break card at the bottom of the mountain while the recording stands still for five minutes.
struct ShellDayLiveLayer: View {
    let recorder: DayRecorder
    let data: RunsData?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { t in
            let near = ShellDayLive.nearLift(last: recorder.last, data: data)
            if case .pause(let m) = ShellDayLive.sheet(feed: recorder.feed, now: Int64(t.date.timeIntervalSince1970 * 1000), nearLift: near) {
                VStack { Spacer(minLength: 0); BreakCard(minutes: m).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).padding(.horizontal, 8).padding(.bottom, 80) }
                    .transition(.opacity)
            }
        }
    }
}
#endif
