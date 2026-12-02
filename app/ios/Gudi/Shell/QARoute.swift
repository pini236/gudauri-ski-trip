import Foundation

/// The screenshots' route (DEBUG builds only; Release has none): the `-qaRoute` launch argument's first part, `<name>[:<arg>]`,
/// for example `shell:menu`, `shell:far`, `shell:hint`, `shell:live`, `shell:food`.
enum QARoute {
    static var qa: (name: String, arg: String) {
        #if DEBUG
        let first = (UserDefaults.standard.string(forKey: "qaRoute") ?? "").split(separator: "+").first.map(String.init) ?? ""
        let p = first.split(separator: ":", maxSplits: 1).map(String.init)
        return (p.first ?? "", p.count > 1 ? p[1] : "")
        #else
        return ("", "")
        #endif
    }
}
