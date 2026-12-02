import XCTest

/// The accessibility audit of the QA screens, report only (architect 88a531a7, 2.12.2026): the iPhone's `app/android/qa/a11y.py`.
/// It launches the app the way the screenshots run does (`-lang -dayNight -qaTrip -qaRoute`), walks the accessibility tree of the
/// running app (XCUITest sees what VoiceOver sees, which the in-app hook `QAAudit` could not) and writes one line per finding:
///   small      an actionable element under 44 pt on one side
///   unlabeled  an actionable element with no label and no identifier (VoiceOver says "button" and nothing else)
///   not measured   the screen exposed no actionable element at all (never reported as "clean")
/// Input: TEST_RUNNER_A11Y_SCREENS (a shot list file, same columns as app/ios/qa/shots/*.txt), output: TEST_RUNNER_A11Y_OUT.
/// This test never fails on a finding; it only fails if it cannot read its list. Never part of a release build.
final class A11yAuditTests: XCTestCase {
    private let kinds: [XCUIElement.ElementType] = [.button, .link, .switch, .toggle, .cell, .textField, .secureTextField, .slider, .stepper, .segmentedControl, .tab]

    @MainActor func testAudit() throws {
        let env = ProcessInfo.processInfo.environment
        let listPath = try XCTUnwrap(env["A11Y_SCREENS"], "A11Y_SCREENS is not set")
        let outPath = env["A11Y_OUT"] ?? NSTemporaryDirectory() + "a11y-uitest.txt"
        let text = try String(contentsOfFile: listPath, encoding: .utf8)
        var out: [String] = []
        for raw in text.split(separator: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let f = line.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
            guard f.count >= 5 else { continue }
            let (name, lang, dn, trip, route) = (f[0], f[1], f[2], f[3], f[4])
            let app = XCUIApplication()
            app.launchArguments = ["-lang", lang, "-dayNight", dn, "-qaTrip", trip, "-qaRoute", route]
            app.launch()
            _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: 5)
            var count = 0
            var seen = Set<String>()
            for kind in kinds {
                let q = app.descendants(matching: kind)
                let n = min(q.count, 120)
                for i in 0..<n {
                    let e = q.element(boundBy: i)
                    guard e.exists else { continue }
                    let fr = e.frame
                    if fr.isEmpty || fr.width < 1 || fr.height < 1 { continue }
                    count += 1
                    let words = e.label.isEmpty ? e.identifier : e.label
                    let key = "\(Int(fr.minX)),\(Int(fr.minY)),\(Int(fr.width)),\(Int(fr.height)),\(words)"
                    if !seen.insert(key).inserted { continue }
                    let size = "\(Int(fr.width))x\(Int(fr.height))"
                    if fr.width < 44 || fr.height < 44 { out.append("small\t\(name)\t\(size)\t\(key)\t\(words)") }
                    if e.label.isEmpty && e.identifier.isEmpty { out.append("unlabeled\t\(name)\t\(size)\t\(key)\t") }
                }
            }
            out.append(count == 0 ? "not measured\t\(name)" : "scanned\t\(name)\t\(count) actionable elements")
            app.terminate()
        }
        let body = out.joined(separator: "\n") + "\n"
        try? body.write(toFile: outPath, atomically: true, encoding: .utf8)
        for l in out { print("A11Y|" + l) }
    }
}
