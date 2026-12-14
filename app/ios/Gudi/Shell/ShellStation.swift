import SwiftUI
import GudiData

/// K06 / A-137: which upper station a tap on the mountain is on (22 points around it, the same as Android's 44 to touch), when at
/// least one run goes down from it. The lift's name stands for its station.
enum ShellStationTap {
    @MainActor
    static func at(_ p: CGPoint, data: RunsData, stage: MountainStage) -> String? { hit(p, data: data, stage: stage)?.name }

    /// `at` with the station's distance from the tap (WN tap rule, `WnRules.approxWins`).
    @MainActor
    static func hit(_ p: CGPoint, data: RunsData, stage: MountainStage) -> (name: String, d: CGFloat)? {
        var best: (name: String, d: CGFloat)?
        for lift in data.runs.lifts {
            guard let top = data.top(of: lift), !data.fromStation(topOf: [lift.name]).isEmpty,
                  let s = stage.toScreen(x: Double(top.x), y: Double(top.y), up: 0) else { continue }
            let d = hypot(s.x - p.x, s.y - p.y)
            if d <= 22, d < (best?.d ?? .infinity) { best = (lift.name, d) }
        }
        return best
    }
}

/// The ring around the chosen station on the mountain, following the view (the station handoff, section 3).
struct ShellStationRing: View {
    let data: RunsData
    let liftName: String
    let stage: MountainStage?
    @Environment(\.gudi) private var g

    var body: some View {
        if let lift = data.runs.lifts.first(where: { $0.name == liftName }), let top = data.top(of: lift), let stage {
            TimelineView(.animation) { _ in
                let p = stage.toScreen(x: Double(top.x), y: Double(top.y), up: 0)
                ZStack {
                    if let p {
                        Circle().stroke(g.halo, lineWidth: 5).frame(width: 26, height: 26).position(p)
                        Circle().stroke(g.ink, lineWidth: 2).frame(width: 26, height: 26).position(p)
                    }
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
