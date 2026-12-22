import SwiftUI
import GudiData
import GudiDomain

#if DEBUG
/// The people part's QA screen (qaRoute `people:<group>:<tab>`, `app/ios/qa/shots/people.txt`): the group sheet over a
/// plain background, with the pretend server's made-up people ("+group=<seed>"). DEBUG only.
struct PeopleQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski
    var body: some View {
        let p = arg.split(separator: ":").map(String.init)
        ZStack(alignment: .bottom) {
            ski.colors.snow.ignoresSafeArea()
            GroupSheet(groupId: p.first ?? "g1", initialTab: GroupTab(rawValue: p.count > 1 ? p[1] : ""))
                .padding(.top, 254)
        }
        // push (PU1, PU5): "+push=ask" opens the ask sheet, "+push=ring" plays a tapped alert's ring on the requests box
        .task {
            switch UserDefaults.standard.string(forKey: "qa.push") {
            case "ask": try? await Task.sleep(for: .milliseconds(800)); PushCenter.shared.asking = true
            case "ring": PushCenter.shared.ringGroup = p.first ?? "g1"
            default: break
            }
        }
    }
}

/// The lifts' QA screens (`people-lifts:<fresh|none>`, `people-lift:<fresh|none>`, `people-station`): the real lifts and runs,
/// a made-up report (the first lifts open, one closed for wind) or none.
struct PeopleLiftsQAScreen: View {
    let kind: String
    let arg: String
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var forMe = false

    var body: some View {
        let lifts = LiftRules.board(model.runs?.lifts ?? [])
        let status = arg == "fresh" ? Self.report(lifts) : nil
        let shown = LiftRules.shown(lifts, status: status)
        ZStack(alignment: .bottom) {
            ski.colors.snow.ignoresSafeArea()
            Group {
                if kind == "lifts" {
                    EnamelSheet(section: .lifts, title: S.appMtnNowTitle) { LiftsSheetView(lifts: shown, status: status, rise: { Int($0.rise ?? "") }, forMe: $forMe).padding(.top, 8) }
                } else if kind == "lift", let l = lifts.first {
                    let runs = LiftRules.runsFrom(l.name, pistes: model.runs?.pistes ?? []).map { LiftRunItem(key: $0.key, title: $0.name, color: runPlate($0.color)) }
                    LiftPanelView(l: l, status: status, heights: nil, rise: Int(l.rise ?? ""), runs: runs, onMeet: {})
                } else if let l = lifts.first {
                    let rows = LiftRules.runsFrom(l.name, pistes: model.runs?.pistes ?? []).prefix(5).map { ShelfRun(key: $0.key, title: $0.name, color: $0.color, kind: $0.kind, len: Int($0.len), drop: 0, steep: 0, lift: l.name, back: nil, backMin: nil) }
                    StationSheet(liftName: l.name, height: 2400, runs: Array(rows), onMeet: {}).padding(.bottom, 12)
                }
            }
            .gudiColors(night: ski.colors.dark)
        }
    }

    static func report(_ lifts: [Lift]) -> LiftStatus {
        var m: [String: Any] = [:]
        for (i, l) in lifts.enumerated() { m[l.name] = i == 1 ? ["open": false, "reason": "wind"] : ["open": i != 2] }
        let iso = ISO8601DateFormatter().string(from: Date())
        let data = (try? JSONSerialization.data(withJSONObject: ["updated": iso, "lifts": m])) ?? Data()
        return LiftStatus(names: lifts.map(\.name), report: Report.parse(data), now: Int64(Date().timeIntervalSince1970 * 1000))
    }
}
#else
struct PeopleLiftsQAScreen: View { let kind: String; let arg: String; var body: some View { EmptyView() } }
struct PeopleQAScreen: View { let arg: String; var body: some View { EmptyView() } }
#endif
