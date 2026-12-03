import SwiftUI
import GudiData
import GudiDomain

/// Which live screen of the ski day is up, as a pure function of the recorder's feed (I8b `DayRec.Feed.stage(now:nearLift:)`), with
/// the near-lift test through `LiveStageRules.nearBoarding` (A-118 and the day-gaps handoff, section 2). Only the break card is
/// drawn today: the standing, walking and near-lift sheets need the day's four numbers (descents, drop, distance, top speed), and
/// the recorder does not hand them out yet; `sheet` already says which of them the stage calls for.
enum ShellDayLive {
    enum Sheet: Equatable { case none, standing, walking, nearLift(String), pause(minutes: Int), descent }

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
        case .descent: .descent
        case .lift: .none
        }
    }
}

/// The live sheets of the ski day over the mountain while a day records (I3 session 6): the standing, walking and near-lift sheets with the
/// day's four numbers (`DayRecorder.numbers`), the break card (and, near the auto-stop, the notice over it) and the quiet descent screen.
/// Not here yet: the run-done card and the no-descent end (they need the finished descent / the end of the day).
struct ShellDayLiveLayer: View {
    let recorder: DayRecorder
    let data: RunsData?
    /// "See the day": opens the day being recorded (its start, ms).
    var onSee: (Int64) -> Void = { _ in }
    var onFinish: () -> Void = {}
    @State private var kept = false
    @State private var notifOff = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { t in
            let now = Int64(t.date.timeIntervalSince1970 * 1000)
            let near = ShellDayLive.nearLift(last: recorder.last, data: data)
            let see: () -> Void = { if case .recording(let s, _) = recorder.state { onSee(DayRecorder.ms(s)) } }
            Group {
                switch ShellDayLive.sheet(feed: recorder.feed, now: now, nearLift: near) {
                case .pause(let m):
                    if let left = recorder.idleWarnMin, !kept {
                        StopWarningOverBreak(notMovedMin: m, leftMin: left) { kept = true }
                    } else {
                        VStack { Spacer(minLength: 0); BreakCard(minutes: m).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).padding(.horizontal, 8).padding(.bottom, 80) }
                    }
                case .standing: bottom { StandingSheet(numbers: recorder.numbers, onSee: see, onFinish: onFinish) }
                case .walking: bottom { StandingSheet(walking: true, numbers: recorder.numbers, onSee: see, onFinish: onFinish) }
                case .nearLift(let name):
                    bottom {
                        NearLiftSheet(liftName: name, standMin: Int(max(0, now - recorder.feed.since) / 60_000), rideMin: nil,
                                      riseM: data?.runs.lifts.first { $0.name == name }?.rise.flatMap { Int($0) }, open: nil,
                                      numbers: recorder.numbers, onSee: see, onFinish: onFinish)
                    }
                case .descent:
                    speedPage(now: now, onLift: false)
                case .none:
                    if recorder.feed.act == "lift" { liftCard(see: see) } else { speedPage(now: now, onLift: false) }
                }
            }
            .overlay(alignment: .top) {
                if case .recording(let since, _) = recorder.state {
                    DayTopRow(since: since, oneDescent: recorder.runMode == "run").padding(.horizontal, 12).padding(.top, 8)
                }
            }
            .overlay(alignment: .bottom) {
                if notifOff, hasSheet(ShellDayLive.sheet(feed: recorder.feed, now: now, nearLift: near)) {
                    GudiText(S.appRecNoNotif, 13).foregroundStyle(.secondary).padding(.bottom, 240).padding(.horizontal, 16).multilineTextAlignment(.center)
                }
            }
            .task { notifOff = await ReminderPermission.isOff() }
            .transition(.opacity)
            .onChange(of: recorder.idleWarnMin == nil) { _, none in if none { kept = false } }
        }
    }

    /// The sheets that carry the notifications-off line (standing, walking, near a lift, a break), never a descent.
    private func hasSheet(_ s: ShellDayLive.Sheet) -> Bool {
        switch s { case .standing, .walking, .nearLift, .pause: true; default: false }
    }

    private func speedPage(now: Int64, onLift: Bool) -> some View {
        let key = recorder.feed.runs?.first
        let piste = key.flatMap { k in data?.runs.pistes.first { $0.key == k } }
        let act = recorder.feed.act
        let place: String = {
            switch act {
            case "ski": return (recorder.feed.runs ?? []).isEmpty ? S.appRecOff : (recorder.feed.runs ?? []).map { k in data?.runs.pistes.first { $0.key == k }?.name ?? k }.joined(separator: " · ")
            case "walk", "up": return S.appRecWalking
            case nil: return ""
            default: return S.appRecStanding
            }
        }()
        let started: Int64 = { if case .recording(let s, _) = recorder.state { return DayRecorder.ms(s) } else { return 0 } }()
        let weak = DayRec.LiveNumbers.weakGps(now: now, lastFix: recorder.last?.t ?? 0, startedAt: started)
        return DaySpeedPage(kmh: recorder.liveSpeed.map { $0 * 3.6 }, dayBest: recorder.numbers.topKmh, placeText: place,
                            runRef: act == "ski" ? piste?.refs.first : nil, runColor: act == "ski" ? piste.map { runPlate($0.color) } : nil,
                            probably: act == "ski" && !(recorder.feed.runs ?? []).isEmpty, outside: false, weak: weak, onFinish: onFinish)
    }

    private func liftCard(see: @escaping () -> Void) -> some View {
        DayLiftCard(head: S.appRecOnLift(lift: recorder.feed.lift ?? ""), numbers: recorder.numbers, onSee: see, onFinish: onFinish)
    }

    private func bottom<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack { Spacer(minLength: 0); c().padding(.horizontal, 8).padding(.bottom, 80) }
    }
}
