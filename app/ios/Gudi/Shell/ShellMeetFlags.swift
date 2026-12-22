import SwiftUI
import GudiData
import GudiDomain

/// The meetup flags of my groups on the mountain (Q05 on the plain mountain; design/handoff/2026-11-21-redesign-around, section 1):
/// a pole 3 by 50 with its foot on the station, a cloth 26 high in the accent with the time and a swallowtail, always left to
/// right. The rule (which meetups show now) is `MeetFlags.pick` with the shared fixture; the place of a station is its lift's end.
enum ShellMeetFlags {
    /// A station id as the meeting point makes it: the first lift's id and "b" (bottom) or "t" (top).
    static func place(_ station: String, data: RunsData) -> CGPoint? {
        guard let last = station.last, last == "b" || last == "t", let lift = data.runs.lifts.first(where: { $0.id == String(station.dropLast()) }),
              let (a, z) = RunsData.ends(lift, data.terrain) else { return nil }
        let aHigher = data.terrain.elev(a.x, a.y) >= data.terrain.elev(z.x, z.y)
        return (last == "t") == aHigher ? a : z
    }

    static func known(_ ids: [String], data: RunsData) -> Set<String> { Set(ids.filter { place($0, data: data) != nil }) }

    /// The time on the cloth, in the resort's time zone (UTC+4), never the phone's.
    static func hm(_ d: Date) -> String {
        let s = Int(d.timeIntervalSince1970) + Meet.gudauriOffsetS
        let m = ((s % 86_400) + 86_400) % 86_400 / 60
        return String(format: "%02d:%02d", m / 60, m % 60)
    }
}

struct MeetFlagShape: Shape {
    let width: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX + width, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + width - 7, y: r.midY)); p.addLine(to: CGPoint(x: r.minX + width, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath()
        return p
    }
}

/// One flag, its foot at the origin of its own frame; the cloth is always left to right, the pole on the left.
struct MeetFlagView: View {
    let time: String
    private let pole = Enamel.ink

    var body: some View {
        let w = CGFloat(time.count) * 8.2 + 22
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 2).fill(pole).frame(width: 3, height: 50)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(.white.opacity(0.7), lineWidth: 1))
                .offset(x: -1.5, y: -50)
            MeetFlagShape(width: w).fill(Enamel.record).overlay(MeetFlagShape(width: w).stroke(Enamel.wire, lineWidth: 1.5)).frame(width: w, height: 26).offset(x: 1.5, y: -50)
            GudiNumber(time, 13.5, weight: 700).foregroundStyle(.white).offset(x: 9.5, y: -50 + 4.5)
            Circle().fill(.white).overlay(Circle().stroke(pole, lineWidth: 3)).frame(width: 14, height: 14).offset(x: -7, y: -7)
        }
        .frame(width: 0, height: 0)
    }
}

/// The layer: the flags that show now, following the view; a tap opens the meeting-point screen on that meetup.
struct ShellMeetFlagLayer: View {
    let data: RunsData
    let flags: [MeetFlags.In]
    let stage: MountainStage?
    let onTap: (MeetFlags.In) -> Void

    var body: some View {
        if let stage, !flags.isEmpty {
            TimelineView(.animation) { _ in
                // WN round 4: a "new" mark keeps clear of the meeting pins (the flag and its 76 by 64 touch area)
                let _ = WnBlockers.clear(prefix: "meet:")
                ZStack {
                    ForEach(flags, id: \.id) { f in
                        if let m = ShellMeetFlags.place(f.station, data: data), let p = stage.toScreen(x: Double(m.x), y: Double(m.y), up: 4) {
                            let _ = WnBlockers.set("meet:\(f.id)", MapLabels.Box(x: Double(p.x) - 12, y: Double(p.y) - 58, w: 76, h: 64))
                            MeetFlagView(time: ShellMeetFlags.hm(f.at)).position(p)
                            Button { onTap(f) } label: { Color.clear.frame(width: 76, height: 64) }
                                .buttonStyle(.press)
                                .position(x: p.x + 26, y: p.y - 26)
                                .accessibilityLabel(S.appMeetFlagA11y(time: ShellMeetFlags.hm(f.at), place: GroupService.stationName(f.station, data.runs)))
                        }
                    }
                }
            }
            .onDisappear { WnBlockers.clear(prefix: "meet:") }
        }
    }
}
