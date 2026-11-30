import Foundation

/// The mountain-first shell (I3) is behind a flag until Pini sees it on his iPhone (G0.3): off in the store build, on in the
/// debug/QA build when the screenshots' route is a `shell` one (or `shell.on` is set). `main` stays shippable.
enum ShellFlag {
    static var on: Bool {
        #if DEBUG
        let route = UserDefaults.standard.string(forKey: "qaRoute") ?? ""
        return route.hasPrefix("shell") || UserDefaults.standard.bool(forKey: "shell.on")
        #else
        return false
        #endif
    }

    /// The QA route's name and argument: `shell`, `shell:menu`, `shell:far`, `shell:hint`, `shell:me`.
    static var qa: (name: String, arg: String) {
        let first = (UserDefaults.standard.string(forKey: "qaRoute") ?? "").split(separator: "+").first.map(String.init) ?? ""
        let p = first.split(separator: ":", maxSplits: 1).map(String.init)
        return (p.first ?? "", p.count > 1 ? p[1] : "")
    }
}
