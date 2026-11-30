import SwiftUI
import GudiData
import GudiDomain

#if DEBUG
/// The picture stage behind a QA route (`-qaRoute stage:<light>[+run=<key>][+z=<zoom>]`), compiled in DEBUG builds only;
/// it does not replace the opening screen until the shell (I3) exists.
struct StageQAScreen: View {
    let light: String
    @Environment(AppModel.self) private var app
    @State private var model: PictureStageModel?
    @State private var failed = false

    var body: some View {
        ZStack {
            if let m = model { PictureStageView(model: m) } else { Color(red: 0.62, green: 0.71, blue: 0.85).ignoresSafeArea() }
            if failed { Text(verbatim: "stage: no data").font(StageType.label(size: 17, weight: .medium)) }
        }
        .task {
            guard let url = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
                  let c = (try? Data(contentsOf: url)).flatMap({ try? PeakContract.parse($0) }) else { failed = true; return }
            let meta = Dictionary(uniqueKeysWithValues: (app.runs?.pistes ?? []).map { ($0.key, $0) })
            let ud = UserDefaults.standard
            guard let m = PictureStageModel(contract: c, meta: meta, forcedLight: light) else { failed = true; return }
            if let z = ud.string(forKey: "qa.z").flatMap(Double.init) { m.z = min(max(z, 1), StageGeo.zoomMax) }
            if let r = ud.string(forKey: "qa.run") { m.pickKey(r.replacingOccurrences(of: "_", with: " ")) }
            model = m
        }
    }
}
#endif
