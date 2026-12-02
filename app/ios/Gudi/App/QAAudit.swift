import SwiftUI
import UIKit

/// The accessibility audit of the screenshots run (DEBUG builds only), the iPhone's `app/android/qa/a11y.py`.
/// Launched with `-qaAudit <screen name>` it waits for the screen to settle, walks the accessibility tree and writes one line
/// per finding to Documents/a11y.txt (tab separated: kind, screen, size in pt, frame, words); `app/ios/qa/a11y-collect.sh`
/// reads it after each shot. Report only, like Android: nothing fails on it.
///   small      an actionable element under 44 pt on one side
///   unlabeled  an actionable element with no label and no value (VoiceOver says "button" and nothing else)
enum QAAudit {
    #if DEBUG
    @MainActor static func runIfAsked() {
        guard let screen = UserDefaults.standard.string(forKey: "qaAudit"), !screen.isEmpty else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            let roots = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
            var lines: [String] = []
            var seen = Set<String>()
            var count = 0
            for w in roots { walk(w, screen: screen, lines: &lines, seen: &seen, count: &count, depth: 0) }
            lines.append(count == 0 ? "not measured\t\(screen)" : "scanned\t\(screen)\t\(count) actionable elements")
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("a11y.txt")
            try? (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        }
    }

    @MainActor private static func walk(_ o: Any, screen: String, lines: inout [String], seen: inout Set<String>, count: inout Int, depth: Int) {
        guard depth < 60 else { return }
        if let v = o as? UIView, v.isHidden || v.alpha < 0.01 { return }
        if let e = o as? NSObject, e.isAccessibilityElement {
            let traits = e.accessibilityTraits
            let actionable = traits.contains(.button) || traits.contains(.link) || traits.contains(.adjustable) || traits.contains(.keyboardKey)
            let f = e.accessibilityFrame
            if actionable, f.width > 8, f.height > 8, f.width < 700 || f.height < 700 {
                count += 1
                let label = (e.accessibilityLabel ?? "").trimmingCharacters(in: .whitespaces)
                let value = (e.accessibilityValue ?? "").trimmingCharacters(in: .whitespaces)
                let frame = "\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))"
                let words = String((label.isEmpty ? value : label).prefix(60))
                if seen.insert(frame + words).inserted {
                    if f.width < 44 || f.height < 44 { lines.append("small\t\(screen)\t\(Int(f.width))x\(Int(f.height))\t\(frame)\t\(words)") }
                    if label.isEmpty && value.isEmpty { lines.append("unlabeled\t\(screen)\t\(Int(f.width))x\(Int(f.height))\t\(frame)\t") }
                }
            }
            return
        }
        if let c = o as? NSObject, let els = c.accessibilityElements, !els.isEmpty {
            for e in els { walk(e, screen: screen, lines: &lines, seen: &seen, count: &count, depth: depth + 1) }
            return
        }
        if let c = o as? NSObject, c.accessibilityElementCount() != NSNotFound, c.accessibilityElementCount() > 0 {
            for i in 0..<c.accessibilityElementCount() { if let e = c.accessibilityElement(at: i) { walk(e, screen: screen, lines: &lines, seen: &seen, count: &count, depth: depth + 1) } }
            return
        }
        if let v = o as? UIView { for s in v.subviews { walk(s, screen: screen, lines: &lines, seen: &seen, count: &count, depth: depth + 1) } }
    }
    #else
    @MainActor static func runIfAsked() {}
    #endif
}
