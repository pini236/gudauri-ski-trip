import SwiftUI
import GudiData
import GudiDomain

#if DEBUG
/// The picture stage behind a QA route (`-qaRoute stage:<light>[+run=<key>][+z=<zoom>]`), compiled in DEBUG builds only;
/// it does not replace the opening screen until the shell (I3) exists. `+wide=1` hosts the same stage in a fixed
/// 1200x630 pt frame (the share image's size), scaled to the screen width, with no UI (round 41, share preview only).
struct StageQAScreen: View {
    let light: String
    @Environment(AppModel.self) private var app
    @State private var model: PictureStageModel?
    @State private var failed = false

    var body: some View {
        if UserDefaults.standard.string(forKey: "qa.wide") != nil {
            GeometryReader { geo in
                stage.frame(width: 1200, height: 630).clipped()
                    .scaleEffect(geo.size.width / 1200)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .background(Color.black)
            .ignoresSafeArea()
        } else {
            stage
        }
    }

    private var stage: some View {
        ZStack {
            if let m = model { PictureStageView(model: m) } else { Color(red: 0.62, green: 0.71, blue: 0.85).ignoresSafeArea() }
            if failed { GudiText("stage: no data", 17, 500) }
        }
        .task {
            guard let url = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
                  let c = (try? Data(contentsOf: url)).flatMap({ try? PeakContract.parse($0) }) else { failed = true; return }
            let meta = Dictionary(uniqueKeysWithValues: (app.runs?.pistes ?? []).map { ($0.key, $0) })
            let gondolas = Set((app.runs?.lifts ?? []).filter { StageMoment.isGondola(kind: $0.kind) }.map(\.name))
            let ud = UserDefaults.standard
            guard let m = PictureStageModel(contract: c, meta: meta, gondolas: gondolas, forcedLight: light) else { failed = true; return }
            if let t = app.terrainURL.flatMap({ try? Data(contentsOf: $0) }).flatMap({ try? Terrain.parse($0) }) { m.setTerrain(t) }
            if let z = ud.string(forKey: "qa.z").flatMap(Double.init) { m.z = min(max(z, 1), StageGeo.zoomMax) }
            // `+run=<key>` holds the chosen run's moment at `+ms=` (2000 = settled), the same frames Android's qa.redesign "frame" takes
            if let r = ud.string(forKey: "qa.run") { m.moment(r.replacingOccurrences(of: "_", with: " "), ms: ud.string(forKey: "qa.ms").flatMap(Double.init) ?? StageMoment.momentMs) }
            model = m
        }
    }
}
#endif
