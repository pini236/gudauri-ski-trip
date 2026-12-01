import SwiftUI
import GudiData
import GudiDomain

/// The floating layers of the runs part over the mountain (I3 session 3): the shelf, a chosen run's card, a station's low sheet. They sit
/// at the bottom with no veil (the mountain stays touchable); only one is up at a time, and the dock gives way to them.
struct ShellRunLayer: View {
    let data: RunsData
    @Bindable var shell: ShellState
    let videos: [Video]
    let topTemp: Int?
    let stage: MountainStage?
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let key = shell.run {
                RunCardView(data: data, key: key, order: RunFacts.order(data.runs.pistes), videos: videos, full: $shell.runFull, topTemp: topTemp,
                            onPick: pick, onClose: closeRun)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let st = shell.station, let lift = data.runs.lifts.first(where: { $0.name == st }) {
                StationSheet(liftName: lift.name, height: data.top(of: lift).map { Int(data.terrain.elev(Double($0.x), Double($0.y))) } ?? 0,
                             runs: data.fromStation(topOf: [lift.name]), onPick: pick, onClose: { shell.station = nil })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if shell.shelf {
                RunShelfView(data: data, onCenter: { stage?.pickKey($0.key) }, onPick: pick, onClose: { shell.shelf = false })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: shell.run)
        .animation(.easeInOut(duration: 0.22), value: shell.shelf)
        .accessibilityElement(children: .contain)
    }

    /// A run chosen in the shelf, the card's neighbours or the station: the card shows it and the stage plays its moment.
    private func pick(_ key: String) {
        shell.shelf = false; shell.station = nil
        shell.run = key
        stage?.pickKey(key)
    }

    private func closeRun() {
        shell.run = nil; shell.runFull = false
        stage?.choose(nil)
    }
}
