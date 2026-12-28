import Foundation
import Sentry
import GudiDomain

/// Crash reports (Sentry, project gudi-ios; decision 91, the architect's I11 ruling, docs/GROWTH.md). The iPhone side of
/// Android's Telemetry.kt, with the same contract:
/// - The address (DSN) comes from the Info.plist key `SentryDSN` (the build setting SENTRY_DSN); empty means off.
/// - The settings switch (`Telemetry.enabled`) is read before the start and again on every change: off means the SDK
///   is closed and nothing is queued.
/// - Nothing is sent from the simulator, a screenshot run (`-qaRoute`) or a test.
/// - `sendDefaultPii` off, no user, no screenshot, no view hierarchy, no replay, no tracing (so no performance data),
///   no profiling, no network breadcrumbs. Every event and breadcrumb passes `CrashScrub` (coordinates and invite
///   codes removed, addresses cut to host and path).
/// Not `@MainActor` on purpose: it starts first in `GudiApp.init`, and Sentry calls the two hooks on its own queue.
enum CrashReporting {
    /// `debug`, `test` (TestFlight) or `store`, as `Telemetry` names `build`.
    private static let build: String = {
        #if DEBUG
        return "debug"
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? "test" : "store"
        #endif
    }()

    private static let silent: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-qaRoute") || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #endif
    }()

    /// The DSN of the build, or nil when it is empty or still an unreplaced `$(SENTRY_DSN)`.
    private static var dsn: String? {
        guard let v = Bundle.main.object(forInfoDictionaryKey: "SentryDSN") as? String, v.hasPrefix("https://") else { return nil }
        return v
    }

    /// A short note kept with the next crash report (no identifying data; it passes `CrashScrub` like every breadcrumb).
    /// Safe from any thread; nothing when the reports are off.
    static func breadcrumb(_ category: String, _ message: String) {
        guard SentrySDK.isEnabled else { return }
        let b = Breadcrumb(level: .warning, category: category)
        b.message = message
        SentrySDK.addBreadcrumb(b)
    }

    /// The ski-day upload failed: one grouped error per reason code, with no file content. Safe from any thread.
    static func dayUploadError(_ reason: String) {
        guard SentrySDK.isEnabled else { return }
        SentrySDK.capture(message: "dayrec_upload \(reason)") { $0.setFingerprint(["dayrec_upload", reason]) }
    }

    /// The run before this one ended with a crash; false also when the reports are off.
    static var lastRunCrashed: Bool { SentrySDK.isEnabled && SentrySDK.lastRunStatus == .didCrash }

    /// Called first in `GudiApp.init`, and again when the settings switch changes.
    static func apply(enabled: Bool = UserDefaults.standard.object(forKey: "telemetry.on") as? Bool ?? true) {
        guard !silent, let dsn else { return }
        if !enabled {
            if SentrySDK.isEnabled { SentrySDK.close() }
            return
        }
        guard !SentrySDK.isEnabled else { return }
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "0"
        let number = info?["CFBundleVersion"] as? String ?? "0"
        SentrySDK.start { options in
            options.dsn = dsn
            options.environment = build
            options.releaseName = "\(version)+\(number)"
            options.sendDefaultPii = false
            options.attachScreenshot = false
            options.attachViewHierarchy = false
            options.tracesSampleRate = 0
            options.enableAutoPerformanceTracing = false
            options.enableUserInteractionTracing = false
            options.enableNetworkBreadcrumbs = false
            options.enableNetworkTracking = false
            options.enableCaptureFailedRequests = false
            options.enableAutoSessionTracking = false
            // how the last run ended (docs/ARCHITECTURE.md, follow-up 29): gone with no crash while in front (already the SDK's default),
            // and the system's own reports of hangs, CPU and disk writes. No raw payload, no metric reports
            options.enableWatchdogTerminationTracking = true
            options.enableMetricKit = true
            options.beforeBreadcrumb = Self.scrubBreadcrumb()
            options.beforeSend = Self.scrubEvent()
        }
    }

    private static func scrubBreadcrumb() -> @Sendable (Breadcrumb) -> Breadcrumb? {
        { crumb in
            crumb.message = crumb.message.map(CrashScrub.text)
            // keep only plain text and whole numbers: a decimal could be a coordinate
            crumb.data = crumb.data?.compactMapValues { v -> Any? in
                if let s = v as? String { return CrashScrub.text(s) }
                if v is Bool || v is Int { return v }
                return nil
            }
            return crumb
        }
    }

    private static func scrubEvent() -> @Sendable (Event) -> Event? {
        { event in
            event.user = nil
            event.request = nil
            event.extra = nil
            event.serverName = nil
            event.transaction = event.transaction.map(CrashScrub.text)
            if let m = event.message { event.message = SentryMessage(formatted: CrashScrub.text(m.formatted)) }
            for e in event.exceptions ?? [] { e.value = e.value.map(CrashScrub.text) }
            for b in event.breadcrumbs ?? [] {
                b.message = b.message.map(CrashScrub.text)
                b.data = nil
            }
            return event
        }
    }
}
