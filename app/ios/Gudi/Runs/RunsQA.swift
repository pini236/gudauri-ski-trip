import SwiftUI
import GudiData
import GudiDomain

#if DEBUG
/// The I4 QA screens (DEBUG only, reached from `QARoutes`): `runs:shelf[:<sort>]`, `runs:card[:<run>]`, `runs:cardfull[:<run>]`,
/// `runs:ride[:<run>]` (the flight strip), `runs:button`, `runs:station`. They run on the real packaged data and a fixed fake sun, report and snow, so every chip shows.
struct RunsQAScreen: View {
    let arg: String
    @Environment(AppModel.self) private var model
    @State private var data: RunsData?
    @State private var full = false
    @State private var key = "Tatra 2"
    @State private var hero: CGImage?

    /// The shelf's chip is saved in `UserDefaults`; a shot sets it before the shelf is built (the default is by lift).
    init(arg: String) {
        self.arg = arg
        let p = arg.split(separator: ":", maxSplits: 1).map(String.init)
        if p.first == "shelf" { UserDefaults.standard.set(p.count > 1 ? (p[1] == "closed" ? "open" : p[1]) : "easy", forKey: "shelf_sort") }
    }
    /// The packaged videos file, as the map's model reads it (the card gets the whole list and picks its run's by key).
    private static let seedVideos: [Video] = {
        guard let url = Bundle.main.url(forResource: "videos-seed", withExtension: "json", subdirectory: "Data"),
              let d = try? Data(contentsOf: url) else { return [] }
        return Video.parse(d)
    }()
    /// A fixed forecast (the village -4, upper Goodaura -9, Sadzele -13) at a fixed hour, so the conditions block always has numbers.
    private static let weather: WeatherNow = {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        return WeatherNow(forecast: WeatherSource.sample(now: now), now: now)
    }()
    @Environment(\.ski) private var ski
    private var night: Bool { ski.colors.dark }

    var body: some View {
        let parts = arg.split(separator: ":", maxSplits: 1).map(String.init)
        let what = parts.first ?? "shelf", more = parts.count > 1 ? parts[1] : nil
        ZStack(alignment: .bottom) {
            (night ? Color(red: 0.05, green: 0.08, blue: 0.13) : Color(red: 0.78, green: 0.86, blue: 0.93)).ignoresSafeArea()
            if let d = data {
                switch what {
                case "card", "cardfull":
                    RunCardView(data: d, key: more.map({ $0.replacingOccurrences(of: "_", with: " ") }).flatMap { d.byKey[$0] != nil ? $0 : nil } ?? firstKey(d), order: RunFacts.order(d.runs.pistes),
                                videos: Self.seedVideos, full: $full, weather: Self.weather)
                        .onAppear { full = what == "cardfull" }
                case "ride":
                    // the strip over a fake stage: the dot stands 45% of the way down the run's film line
                    if let line = d.filmLine(more.map({ $0.replacingOccurrences(of: "_", with: " ") }) ?? "") ?? d.filmLine(firstKey(d)) {
                        let k = more.map({ $0.replacingOccurrences(of: "_", with: " ") }).flatMap { d.byKey[$0] != nil ? $0 : nil } ?? firstKey(d)
                        RunRideStrip(title: d.byKey[k]?.title ?? k, ref: d.piste(k)?.refs.first, color: d.byKey[k]?.color ?? "blue",
                                     line: line, d: line.length * 0.45, onScrub: { _ in }, onStop: {}).padding(.bottom, 28)
                    }
                case "button":
                    RunsButton(count: d.shelfRuns.count, image: hero, light: night ? "night" : "noon", night: night) {}.padding(.horizontal, 60).padding(.bottom, 80)
                case "station":
                    let lift = d.runs.lifts.first { !d.fromStation(topOf: [$0.name]).isEmpty }
                    StationSheet(liftName: lift?.name ?? "", height: lift.flatMap { d.top(of: $0) }.map { Int(d.terrain.elev(Double($0.x), Double($0.y))) } ?? 0,
                                 runs: lift.map { d.fromStation(topOf: [$0.name]) } ?? []).padding(.bottom, 40)
                default:
                    RunShelfView(data: d, sunShares: d.shelfRuns.reduce(into: [:]) { $0[$1.key] = Double(abs($1.key.hashValue % 100)) / 100 },
                                 runOpen: { k in more == "closed" ? false : (k.hashValue % 5 == 0 ? nil : (k.hashValue % 3 != 0)) },
                                 snowCm: { k in Double(abs(k.hashValue % 14)) })
                }
            }
        }
        .gudiColors(night: night)
        .task {
            guard data == nil, let r = model.runs, let url = model.terrainURL else { return }
            let t = await Task.detached { (try? Data(contentsOf: url)).flatMap { try? Terrain.parse($0) } }.value
            if let t { data = RunsData(runs: r, terrain: t) }
            if what0 == "button", let u = StagePictures.url(night ? "hero-night.webp" : "hero-noon.webp") { hero = StagePictures.decode(u) }
        }
    }
    private var what0: String { arg.split(separator: ":").first.map(String.init) ?? "" }
    private func firstKey(_ d: RunsData) -> String { d.byKey[key] != nil ? key : (d.shelfRuns.first?.key ?? "") }
}
#endif
