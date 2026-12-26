import SwiftUI
import GudiData
import GudiDomain

#if DEBUG
/// `dayrec3:ridge-somehole` (board DD104, `qa/shots/daymtn.txt`): the example day with its third descent lost in a hole of the recording.
/// The hole is put in the result and its readings are taken out; the page is the real one.
struct SomeHoleQA: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var data: RidgeData?

    var body: some View {
        ZStack {
            ski.colors.snow.ignoresSafeArea()
            if let data { DayRidgePage(data: data, sample: false, runs: model.runs, onFilm: {}, onBack: {}) }
        }
        .task {
            guard let e = SampleDay.entry(), var r = await DayEngine.shared.final(e, dir: SampleDay.folder) else { return }
            let downs = r.segments.indices.filter { r.segments[$0].type == "descent" }
            guard downs.count > 3 else { return }
            let i = downs[2]
            r.segments[i].gap = true; r.segments[i].legs = []; r.segments[i].stops = []; r.segments[i].offpiste = []
            r.segments[i].distM = 0; r.segments[i].movingS = 0; r.segments[i].maxKmh = nil; r.segments[i].avgKmh = nil; r.segments[i].maxAt = nil
            let hole = r.segments[i], result = r, url = e.url, terrain = model.terrainURL
            data = await Task.detached { () -> RidgeData? in
                guard var day = (try? Data(contentsOf: url)).flatMap(DayJournal.read) else { return nil }
                day.points.removeAll { $0.t > hole.t0 && $0.t < hole.t1 }
                let t = terrain.flatMap { try? Data(contentsOf: $0) }.flatMap { try? Terrain.parse($0) }
                let paint = WinData.paint(day, segments: result.segments), tr = paint.track
                return RidgeData(paint: paint, elev: tr.t.indices.map { i in t.map { Float($0.elev(Double(tr.x[i]), Double(tr.y[i]))) } ?? 0 },
                                 day: DayRec.DayModel.build(result, zone: tbilisi), segs: result.segments)
            }.value
        }
    }
}
#endif
