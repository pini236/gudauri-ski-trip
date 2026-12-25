import SwiftUI
import UIKit
import GudiDomain

/// The skier's history and the moments of each day, on the phone only (decision 76; the architect, 30.10.2026):
/// beside the day's journal, never sent anywhere. Android's `dayrec/MomentsStore.kt`.
///
/// - `<start>.moments.json`: what the engine chose for that day (items, story, share, theme).
/// - `moments-history.json`: the skier's own history (numbers only, never a position).
/// - `moments-applied.json`: the days already counted in it, so a day is counted once even when it is worked out again.
///   The history also names the day it counted last (`counted`), for an app stopped between the two files.
///
/// The example day is read against an empty history and leaves nothing in the real one.
enum MomentsStore {
    static func momentsURL(_ dir: URL, _ start: Int64) -> URL { MomentsBook.momentsURL(dir, start) }

    static func history(_ dir: URL) -> DayRec.History? { MomentsBook.history(dir) }

    static func clear(_ dir: URL) {
        for f in [MomentsBook.historyFile, MomentsBook.appliedFile] { try? FileManager.default.removeItem(at: dir.appendingPathComponent(f)) }
    }
}

extension DayEngine {
    private func book(_ dir: URL) -> MomentsBook? {
        guard let a = ready(), let config = a.params.moments else { return nil }
        return MomentsBook(dir: dir, runs: a.net.runs, config: config, result: { self.final($0, dir: dir) })
    }

    /// The story of a day as it is shown (`MomentsBook`): what the engine chose, worked out once and kept beside the
    /// journal. The example day never touches the real history, and nothing is counted while a day is being recorded.
    func story(_ e: DayStore.Entry, dir: URL, sample: Bool, trip: Trip?, recording: Bool) -> DayRec.Moments? {
        book(dir)?.story(e, sample: sample, skiDays: trip?.skiDays(), recording: recording)
    }

    /// The film, the story and the share of a date with several recordings: from what is saved, with nothing counted or written.
    func media(_ d: DateDay, dir: URL) -> DateMedia.Media? {
        guard let config = ready()?.params.moments else { return nil }
        return d.media(saved: MomentsBook.saved(dir, d), config)
    }

    /// The recordings that are not in the history yet, oldest first (an old one costs nothing: no journal is read here).
    func uncounted(dir: URL) -> [DayStore.Entry] { book(dir)?.uncounted() ?? [] }

    /// Adds one recording that ended to the history, once.
    func count(_ e: DayStore.Entry, dir: URL, trip: Trip?) -> Bool { book(dir)?.count(e, skiDays: trip?.skiDays()) ?? false }
}

/// Counts every finished ski day in the skier's history by itself (Pini, 24.12.2026), as Android does when a recording ends,
/// and not only when its story is opened. It runs from the app, never from the recorder: when a recording ended or a cut one
/// was closed, and when the app opens or leaves the screen (a day that ended in the pocket, and the days already on the
/// phone). The work is the day engine's, off the main thread, one recording at a time, and none while a day is recorded.
@MainActor
enum DayCounter {
    private static var running = false, again = false
    private static var task = UIBackgroundTaskIdentifier.invalid

    /// Silent in the screenshot runs and the tests, whose folders are their own.
    private static let silent = ProcessInfo.processInfo.arguments.contains("-qaRoute")
        || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

    static func kick(_ model: AppModel) {
        guard !silent, let recorder = model.dayRecorder else { return }
        if running { again = true; return }
        running = true
        // the system calls the expiry on the main thread (the SDK marks it @MainActor)
        task = UIApplication.shared.beginBackgroundTask(withName: "dayCount") { endTask() }
        Task(priority: .utility) {
            repeat {
                again = false
                await pass(model, recorder)
            } while again
            running = false
            endTask()
        }
    }

    private static func pass(_ model: AppModel, _ recorder: DayRecorder) async {
        guard !recorder.recording else { return }
        let dir = DayRecorder.folder
        for e in await DayEngine.shared.uncounted(dir: dir) {
            guard !recorder.recording, await DayEngine.shared.count(e, dir: dir, trip: model.trip) else { return }
        }
    }

    private static func endTask() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}

/// When the finished days are counted (`DayCounter`): put once, at the root of the app.
struct DayCounting: ViewModifier {
    let model: AppModel
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        // a day that is recording, or was cut and waits for an answer: when neither is true any more, a day ended
        let open = model.dayRecorder.map { $0.recording || $0.isCut } ?? false
        content
            .onChange(of: open) { was, now in if was && !now { DayCounter.kick(model) } }
            .onChange(of: phase, initial: true) { _, p in if p != .inactive { DayCounter.kick(model) } }
    }
}
