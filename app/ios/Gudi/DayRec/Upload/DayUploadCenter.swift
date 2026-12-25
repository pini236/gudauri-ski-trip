import Foundation
import Network
import SwiftUI
import UIKit
import GudiDomain

/// The app's side of the ski-day summary (GudiDomain's `DayUploader`): run on app open and on a connection change, with a
/// little background time to finish. It only reads the recorder's `recording` flag and the finished files; nothing here
/// runs inside the recorder, and no recording screen waits for it. Silent in the simulator, screenshot runs and tests.
///
/// The checkpoints during a recording (GudiDomain's `DayCheckpointer`) have a clock of their own, made only when
/// `DayCheckpointRules.live` is on.
@MainActor
final class DayUploadCenter {
    static let shared = DayUploadCenter()

    private var uploader: DayUploader?
    private var clock: DayCheckpointClock?
    private weak var recorder: DayRecorder?
    private var monitor: NWPathMonitor?
    private let net = DayUploadNetwork()
    private var task = UIBackgroundTaskIdentifier.invalid

    private nonisolated static let sinceKey = "dayrec.summary.since"

    /// At launch, before any recording can start: days that began before the first version with the upload are never sent.
    nonisolated static func markSince() {
        if UserDefaults.standard.object(forKey: sinceKey) == nil {
            UserDefaults.standard.set(Int64(Date().timeIntervalSince1970 * 1000), forKey: sinceKey)
        }
    }

    private static let silent: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-qaRoute") || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #endif
    }()

    func start(recorder: DayRecorder?) {
        Self.markSince()
        guard !Self.silent, uploader == nil, let server = GroupService.shared.serverClient else { return }
        let env = Self.env(client: ServerDayUploadClient(server), server: server, recorder: recorder, net: net,
                           since: (UserDefaults.standard.object(forKey: Self.sinceKey) as? NSNumber)?.int64Value ?? Int64.max)
        let book = DayCheckpointBook(dir: Self.checkpoints), turn = DayUploadTurn()
        uploader = DayUploader(dir: DayRecorder.folder, env: env, book: book, turn: turn)
        self.recorder = recorder
        if DayCheckpointRules.live {
            let c = DayCheckpointer(dir: DayRecorder.folder, book: book, turn: turn, env: Self.checkpointEnv(env, recorder: recorder))
            clock = Self.clock(c, isRecording: env.isRecording)
        }
        let m = NWPathMonitor()
        // the first answer is the launch's pass
        m.pathUpdateHandler = Self.pathHandler(net)
        m.start(queue: DispatchQueue(label: "dayupload.network"))
        monitor = m
    }

    /// Built outside the main actor: these run on the uploader's own executor.
    private nonisolated static func env(client: ServerDayUploadClient, server: ServerClient, recorder: DayRecorder?,
                                        net: DayUploadNetwork, since: Int64) -> DayUploader.Env {
        var env = DayUploader.Env(
            client: client,
            accepted: { RecordStart.store.accepted() },
            isRecording: { await MainActor.run { recorder?.recording ?? false } },
            identity: identity(server),
            network: { net.value ?? DayUploadRules.Network.offline },
            summarize: { DayUploadSummary.make($0, analysis: $1) },
            event: { props in await send(props) },
            report: { CrashReporting.dayUploadError($0) },
            now: { Int64(Date().timeIntervalSince1970 * 1000) },
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
            since: since)
        env.analyse = { e in _ = await DayEngine.shared.final(e, dir: DayRecorder.folder) }
        return env
    }

    /// The checkpoints' own folder, never the recorder's.
    private nonisolated static var checkpoints: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DayCheckpoints", isDirectory: true)
    }

    /// The uploader's server, identity, connection and events, with the day being recorded and the analysis.
    private nonisolated static func checkpointEnv(_ e: DayUploader.Env, recorder: DayRecorder?) -> DayCheckpointer.Env {
        DayCheckpointer.Env(
            client: e.client, accepted: e.accepted, current: { await current(recorder) }, identity: e.identity, network: e.network,
            analyser: {
                // only the loaded data is taken from the engine: the analysis runs on the checkpoints' queue, so the
                // recorder's live view never waits behind it, and unlike `DayEngine.final` nothing is saved.
                guard let a = await DayEngine.shared.ready() else { return nil }
                return { a.final($0, holes: true) } // the rule of the saved result, so of the final summary
            },
            event: e.event, report: e.report, now: e.now, appVersion: e.appVersion, since: e.since)
    }

    /// The start of the day being recorded, as its file is named.
    private static func current(_ recorder: DayRecorder?) -> Int64? {
        guard case .recording(let since, _)? = recorder?.state else { return nil }
        return DayRecorder.ms(since)
    }

    /// Built outside the main actor: the clock calls these from its own queue.
    private nonisolated static func clock(_ c: DayCheckpointer, isRecording: @escaping @Sendable () async -> Bool) -> DayCheckpointClock {
        DayCheckpointClock(recording: isRecording, tick: { await c.tick() },
                           ended: { await MainActor.run { DayUploadCenter.shared.kick() } })
    }

    /// The recorder's state as the app's root view saw it change (`DayCheckpointing`), after the recorder is done with it.
    func recordingChanged(_ on: Bool) {
        guard let clock else { return }
        if on { clock.start() } else { clock.stop(); kick() } // the final summary, now
    }

    /// The ONE place the upload's identity comes from. The stored session (in the Keychain) is used; with none, an
    /// anonymous one is made by the app's own guest path, once per install, and the groups use that same one later. A
    /// session that was there and is gone (signed out, deleted, dropped by the server) is never replaced. Called only
    /// when a finished day or a due checkpoint is about to be sent (architect follow-up 13), never by the recorder.
    private nonisolated static func identity(_ server: ServerClient) -> @Sendable () async throws -> String? {
        {
            let made = "dayrec.upload.identity"
            if let id = server.userId() {
                UserDefaults.standard.set(true, forKey: made)
                return id
            }
            if UserDefaults.standard.bool(forKey: made) { return nil }
            let s = try await server.currentOrGuest()
            UserDefaults.standard.set(true, forKey: made)
            return s.userId
        }
    }

    private static func send(_ props: [String: DayUploader.Value]) {
        Telemetry.shared.event("dayrec_upload", props.mapValues { v -> Any in
            switch v {
            case .int(let n): n
            case .string(let s): s
            }
        })
    }

    /// Called by Network on its own queue.
    nonisolated static func pathHandler(_ net: DayUploadNetwork) -> @Sendable (NWPath) -> Void {
        { path in
            let now: DayUploadRules.Network = path.status != .satisfied ? .offline
                : path.isExpensive || path.isConstrained ? .mobile : .wifi
            guard net.set(now) else { return }
            Task { @MainActor in DayUploadCenter.shared.kick() }
        }
    }

    /// One pass, with background time so a send already going can finish.
    func kick() {
        if recorder?.recording == true { clock?.start() }
        guard let uploader, net.value != nil else { return }
        if task == .invalid {
            // the system calls the expiry on the main thread (the SDK marks it @MainActor)
            task = UIApplication.shared.beginBackgroundTask(withName: "dayUpload") { [weak self] in self?.endTask() }
        }
        Task {
            await uploader.pass()
            endTask()
        }
    }

    private func endTask() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}

/// Starts the checkpoints' clock when a recording begins and sends the final summary when it ends: put once, at the root of
/// the app. While the checkpoints are off it does not even look at the recorder.
struct DayCheckpointing: ViewModifier {
    let model: AppModel

    func body(content: Content) -> some View {
        let on = DayCheckpointRules.live && model.dayRecorder?.recording == true
        content.onChange(of: on) { _, now in DayUploadCenter.shared.recordingChanged(now) }
    }
}

/// The last connection the system reported; nil until its first answer.
final class DayUploadNetwork: @unchecked Sendable {
    private let lock = NSLock()
    private var current: DayUploadRules.Network?
    var value: DayUploadRules.Network? { lock.withLock { current } }
    /// True when it changed.
    func set(_ v: DayUploadRules.Network) -> Bool {
        lock.withLock {
            let changed = current != v
            current = v
            return changed
        }
    }
}
