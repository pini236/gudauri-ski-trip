import SwiftUI
import GudiData
import GudiDomain

#if DAYREC
/// The day drawn on the painted mountain (L06, A-242/A-243): the descents in the speed light over the faint runs, day or
/// night by the screen's palette. One window, loaded in the background; the picture is decoded once and dropped with the view.
struct DayMapCard: View {
    let journal: URL
    let segments: [DayRec.Segment]
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var mountain: PaintedMountain?
    @State private var win: WinData?
    @State private var done = false

    var body: some View {
        let c = ski.colors
        MountainWindow(mountain: mountain, win: win, night: c.dark)
            .frame(maxWidth: .infinity).aspectRatio(4.0 / 5.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay { if !done { ProgressView() } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(S.appDayTitle)
            .task(id: c.dark) {
                let url = journal, segs = segments, night = c.dark, terrain = model.terrainURL
                let paint = await Task.detached { WinData.paint(journal: url, segments: segs) }.value
                let m = await PaintedMountain.load(night: night, terrainURL: terrain)
                if let m { win = WinData.make(m, day: paint) }
                mountain = m; done = true
            }
    }
}
#endif
