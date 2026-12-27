import XCTest
import CoreLocation

/// The ski day's recording in the running app (27.12.2026, docs/handoff/2026-12-27-ios-recording-check/REPORT.md): the real
/// buttons, the system's own location question, a simulated walk, the background, a kill, a reopen and an eight hour day.
/// By hand only: it runs when the list of the accessibility audit (app/ios/qa/a11y-screens.txt) has the line `# recording-check`.
/// It reports and never fails on a finding: every line goes to shots/recording-ui.txt, next to the pictures.
final class RecordingCheckUITests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private var out: [String] = []
    private var walk: [(Double, Double)] = []
    private var step = 0
    private let born = Date()

    private func say(_ s: String) {
        out.append(String(format: "%5.0f s ", Date().timeIntervalSince(born)) + s); print("RECCHECK|" + s)
        log("scanned\trecording\t" + (out.last ?? ""))
        try? (out.joined(separator: "\n") + "\n").write(to: root.appendingPathComponent("shots/recording-ui.txt"), atomically: true, encoding: .utf8)
    }

    /// Into the audit's own report, which the workflow prints (its "scanned" lines), so the result is read from the log.
    private func log(_ line: String) {
        guard let p = ProcessInfo.processInfo.environment["A11Y_OUT"], let h = FileHandle(forWritingAtPath: p) else { return }
        _ = try? h.seekToEnd(); try? h.write(contentsOf: Data((line + "\n").utf8)); try? h.close()
    }

    /// The picture next to the others, and a small one in the log.
    @MainActor private func shot(_ n: String) {
        let s = XCUIScreen.main.screenshot()
        try? s.pngRepresentation.write(to: root.appendingPathComponent("shots/rec-\(n).png"))
        let size = CGSize(width: 240, height: 240 * s.image.size.height / max(s.image.size.width, 1)), f = UIGraphicsImageRendererFormat(); f.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: f).image { _ in s.image.draw(in: CGRect(origin: .zero, size: size)) }
        if let j = small.jpegData(compressionQuality: 0.45) { log("scanned\tPIC\t\(n)\t" + j.base64EncodedString()) }
    }

    // MARK: the app's files, seen from the test's side (the simulator's folders are the Mac's)

    private var days: URL? {
        // .../data/Containers/Data/Application/<ours>; the app is one of its neighbours
        let all = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent()
        let dirs = (try? FileManager.default.contentsOfDirectory(at: all, includingPropertiesForKeys: nil)) ?? []
        return dirs.first { d in
            let m = NSDictionary(contentsOf: d.appendingPathComponent(".com.apple.mobile_container_manager.metadata.plist"))
            return m?["MCMMetadataIdentifier"] as? String == "io.github.pini236.skiapp"
        }?.appendingPathComponent("Library/Application Support/Days")
    }

    private func journals() -> [URL] {
        guard let d = days else { return [] }
        return ((try? FileManager.default.contentsOfDirectory(at: d, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "jsonl" }.sorted { $0.path < $1.path }
    }

    private func state(_ u: URL?) -> String {
        guard let u, let s = try? String(contentsOf: u, encoding: .utf8) else { return "no file" }
        let l = s.split(separator: "\n")
        return "\(l.filter { $0.contains("\"la\"") }.count) readings, events: \(l.filter { $0.contains("\"ev\"") }.map { $0.contains("stop") ? "stop" : $0.contains("resume") ? "resume" : "other" }.joined(separator: ","))"
    }

    private func count(_ u: URL?) -> Int { u.flatMap { try? String(contentsOf: $0, encoding: .utf8) }?.split(separator: "\n").filter { $0.contains("\"la\"") }.count ?? -1 }

    // MARK: driving

    @MainActor private func launch(_ app: XCUIApplication, live: Bool = false) {
        app.launchArguments = ["-lang", "en", "-dayNight", "day", "-qaTrip", "0", "-qaRoute", "shell", "-hints_mountain", "<integer>-1</integer>",
                               "-stage.live", live ? "YES" : "NO"]
        app.launch()
    }

    /// Walks the fixture's skier, one place a second.
    @MainActor private func move(_ seconds: Int) {
        for _ in 0..<seconds {
            if !walk.isEmpty {
                let p = walk[step % walk.count]; step += 1
                XCUIDevice.shared.location = XCUILocation(location: CLLocation(coordinate: .init(latitude: p.0, longitude: p.1), altitude: 2400, horizontalAccuracy: 5, verticalAccuracy: 5, timestamp: Date()))
            }
            Thread.sleep(forTimeInterval: 1)
        }
    }

    @MainActor private func answerSystem() {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for name in ["Allow While Using App", "Allow", "Don\u{2019}t Allow"] {
            let b = sb.buttons[name]
            if b.exists { say("system asks: tapped \(name)"); b.tap(); return }
        }
    }

    @MainActor private func tap(_ app: XCUIApplication, _ label: String, wait: Double = 8) -> Bool {
        let q = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", label, label)).firstMatch
        guard q.waitForExistence(timeout: wait) else { return false }
        if q.isHittable { q.tap() } else { q.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap() }
        return true
    }

    // MARK: the app's memory and processor time, from the kernel

    private func usage() -> (mb: Double, cpu: Double)? {
        guard let h = dlopen(nil, RTLD_NOW), let ls = dlsym(h, "proc_listallpids"), let nm = dlsym(h, "proc_name"), let ru = dlsym(h, "proc_pid_rusage") else { return nil }
        typealias L = @convention(c) (UnsafeMutableRawPointer?, Int32) -> Int32
        typealias N = @convention(c) (Int32, UnsafeMutableRawPointer, UInt32) -> Int32
        typealias R = @convention(c) (Int32, Int32, UnsafeMutableRawPointer) -> Int32
        var pids = [Int32](repeating: 0, count: 8192)
        let n = pids.withUnsafeMutableBytes { unsafeBitCast(ls, to: L.self)($0.baseAddress, Int32($0.count)) }
        for p in pids.prefix(Int(max(n, 0))) where p > 0 {
            var name = [CChar](repeating: 0, count: 256)
            _ = unsafeBitCast(nm, to: N.self)(p, &name, 256)
            guard String(cString: name) == "Gudi" else { continue }
            var b = [UInt64](repeating: 0, count: 128)
            guard unsafeBitCast(ru, to: R.self)(p, 2, &b) == 0 else { return nil }
            // rusage_info_v2: uuid (2 words), user, system, idle wakeups, interrupts, pageins, wired, resident, footprint
            var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
            return (Double(b[9]) / 1e6, Double(b[2] + b[3]) * Double(tb.numer) / Double(tb.denom) / 1e9)
        }
        return nil
    }

    @MainActor private func measure(_ name: String, seconds: Int) {
        guard let a = usage() else { return say("\(name): the process was not found") }
        var peak = a.mb; let t = Date(); var last = a
        for _ in 0..<(seconds / 5) { move(5); if let u = usage() { peak = max(peak, u.mb); last = u } else { say("\(name): THE APP IS GONE"); return } }
        let s = Date().timeIntervalSince(t)
        say(String(format: "%@: %.0f s, memory %.0f MB, peak %.0f, end %.0f; processor %.0f%% of one core", name, s, a.mb, peak, last.mb, (last.cpu - a.cpu) / s * 100))
    }

    /// A day of this many hours that never got its stop, ending a minute ago.
    private func seed(hours: Int) throws -> URL {
        let d = try XCTUnwrap(days)
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        let text = try String(contentsOf: root.appendingPathComponent("tools/fixtures/dayrec-logs/full_day.jsonl"), encoding: .utf8)
        let rows = text.split(separator: "\n").compactMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] }.filter { $0["la"] != nil }
        let end = Int64(Date().timeIntervalSince1970 * 1000) - 60_000, start = end - Int64(hours) * 3_600_000
        var head = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.prefix { $0 != "\n" }.utf8)) as? [String: Any])
        head["start"] = start
        var o = try JSONSerialization.data(withJSONObject: head); o.append(0x0A)
        for i in 0..<(hours * 3600) {
            var r = rows[i % rows.count]; r["t"] = start + Int64(i) * 1000
            o.append(try JSONSerialization.data(withJSONObject: r)); o.append(0x0A)
        }
        let u = d.appendingPathComponent("\(start).jsonl")
        try o.write(to: u)
        return u
    }

    @MainActor func testRecording() throws {
        guard let list = ProcessInfo.processInfo.environment["A11Y_SCREENS"], let t = try? String(contentsOfFile: list, encoding: .utf8), t.contains("# recording-check") else { throw XCTSkip("by hand only") }
        continueAfterFailure = true
        let text = try String(contentsOf: root.appendingPathComponent("tools/fixtures/dayrec-logs/full_day.jsonl"), encoding: .utf8)
        walk = text.split(separator: "\n").compactMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] }
            .compactMap { r in (r["la"] as? Double).flatMap { la in (r["lo"] as? Double).map { (la, $0) } } }
        let app = XCUIApplication(), began = Date()
        move(1)

        // 1. the first recording, by the buttons
        launch(app); move(3); shot("1-open")
        // the dock's red button: by its place, the dock's end (its name is also a sign's elsewhere)
        app.coordinate(withNormalizedOffset: .init(dx: 0.917, dy: 0.917)).tap()
        for _ in 0..<6 { answerSystem(); move(1); if app.staticTexts["Record on this phone only"].exists || app.buttons["Record on this phone only"].exists { break } }
        shot("2-card")
        say("1 card, this phone only: \(tap(app, "Record on this phone only"))")
        for _ in 0..<8 { move(1); answerSystem() }
        move(10); shot("3-recording")
        var j = journals().last
        say("1 recording: \(journals().count) file, \(state(j))")
        measure("1 a new recording, page up", seconds: 20)

        // 2. twelve trips to the background, the lock button, a minute away
        for _ in 0..<6 { XCUIDevice.shared.press(.home); move(1); app.activate(); move(1) }
        say("2 after 6 trips to the background: \(app.state == .runningForeground ? "in front" : "state \(app.state.rawValue)"), \(state(j))")
        XCUIDevice.shared.press(.home); move(5)
        let a = count(j); measure("2 a minute in the background", seconds: 45)
        say("2 readings written in that time (synced each 30 s): \(count(j) - a)")
        app.activate(); move(2)
        let lock = NSSelectorFromString("pressLockButton")
        if XCUIDevice.shared.responds(to: lock) {
            XCUIDevice.shared.perform(lock); move(3); let b = count(j); move(40)
            say("2 readings written in 40 s with the screen locked: \(count(j) - b)"); shot("4-locked")
            XCUIDevice.shared.perform(lock); XCUIDevice.shared.press(.home); app.activate(); move(3)
        } else { say("2 lock button: not available here") }

        // 3. killed in front, opened again
        let k0 = count(j); app.terminate(); move(2)
        say("3 killed: on the disk \(k0) before, \(state(j)) after")
        shot("5-killed")
        launch(app); move(4); shot("6-reopened")
        let k1 = count(j)
        say("3 reopened: \(state(j)); Go on: \(tap(app, "Go on"))")
        for _ in 0..<5 { move(1); answerSystem() }
        move(35); shot("7-resumed")
        say("3 went on: \(journals().count) file, \(count(j) - k1) more readings, \(state(j))")

        app.terminate()

        // 5. a long day that was cut, opened and gone on with; the picture and then the live model
        for (h, live) in [(8, false), (1, false), (8, true)] {
            // the workflow's step has 15 minutes, and prints nothing if it is cut
            guard Date().timeIntervalSince(began) < 480 else { say("5 no time left for \(h) h, live \(live)"); continue }
            for u in journals() { try? FileManager.default.removeItem(at: u) }
            j = try seed(hours: h)
            let c = Date(); launch(app, live: live)
            let up = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Go on")).firstMatch.waitForExistence(timeout: 40)
            say(String(format: "5 cut day of %d h, live model %@: the sheet is up %@ after %.1f s", h, live ? "on" : "off", up ? "yes" : "NO", Date().timeIntervalSince(c)))
            guard tap(app, "Go on") else { shot("12-\(h)h-\(live)-fail"); continue }
            for _ in 0..<6 { move(1); answerSystem() }
            shot("12-\(h)h-\(live)")
            measure("5 the page of a \(h) h day, live model \(live ? "on" : "off")", seconds: 30)
            let q = Date(); let ok = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Hold to finish")).firstMatch.exists
            say(String(format: "5 one question to the screen took %.1f s (%@)", Date().timeIntervalSince(q), ok ? "answered" : "no finish button"))
            shot("13-\(h)h-\(live)-end")
            say("5 \(state(j))")
            app.terminate()
        }

        // 4. the location permission is taken away in the middle
        for u in journals() { try? FileManager.default.removeItem(at: u) }
        j = try seed(hours: 1); launch(app); say("4 a recording first; Go on: \(tap(app, "Go on"))"); move(8)
        app.resetAuthorizationStatus(for: .location); move(3)
        say("4 permission reset while recording: app state \(app.state.rawValue) (4 = in front, 1 = not running), \(state(j))"); shot("8-permission")
        let p0 = count(j); move(35)
        say("4 readings in 35 s after it: \(count(j) - p0)"); shot("9-permission-later")
        app.terminate(); launch(app); move(4)
        say("4 reopened without the permission; Go on: \(tap(app, "Go on"))"); move(2); shot("10-goon-no-permission")
        say("4 the cut day: \(state(j)); files \(journals().count)")
        for _ in 0..<3 { answerSystem(); _ = tap(app, "Record on this phone only", wait: 2); move(2); answerSystem() }
        move(5); say("4 after answering: files \(journals().count), newest \(state(journals().last))"); shot("11-after-permission")
        app.terminate()

        for l in ((try? String(contentsOf: root.appendingPathComponent("shots/recording-app-tests.txt"), encoding: .utf8)) ?? "no app test numbers").split(separator: "\n") { say("app tests: " + l) }
        say("done")
    }
}
