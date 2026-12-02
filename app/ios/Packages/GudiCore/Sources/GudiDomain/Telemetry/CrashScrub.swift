import Foundation

/// What a crash report or breadcrumb may carry out of the phone (docs/GROWTH.md, the architect's I11 ruling): no
/// coordinates, no address with a query or an invite code, no names. Pure text rules, so they are tested on Linux;
/// `CrashReporting.swift` runs every Sentry event and breadcrumb through them.
public enum CrashScrub {
    public static let coordsMark = "[coords]"

    // a lat/lon pair written as two decimals with three digits or more after the point ("41.6511, 44.4813")
    private static let pair = try! NSRegularExpression(pattern: #"-?\d{1,3}\.\d{3,}\s*[,;/]\s*-?\d{1,3}\.\d{3,}"#)
    // lat=41.65, longitude: 44.48, "lon":44.48
    private static let named = try! NSRegularExpression(
        pattern: #"(?i)\b(lat|latitude|lon|lng|long|longitude)\b(["']?\s*[:=]\s*)-?\d{1,3}(\.\d+)?"#)
    private static let urlRe = try! NSRegularExpression(pattern: #"[A-Za-z][A-Za-z0-9+.\-]*://[^\s"'<>)\]]+"#)
    // an invite outside a full address: /j/<code>, /join/<code>, #join/<code>, code=<code>
    private static let invite = try! NSRegularExpression(pattern: #"(?i)(/j/|/join/|#join/)[A-Za-z0-9_\-]+"#)
    private static let codeParam = try! NSRegularExpression(pattern: #"(?i)([?&]|\b)(code|token|invite)=[^\s&#"']+"#)

    /// Any text: coordinates and addresses removed.
    public static func text(_ s: String) -> String {
        var out = replace(urlRe, in: s) { Self.url($0) }
        out = invite.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: "$1")
        out = codeParam.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: "")
        out = pair.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: coordsMark)
        out = named.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: "$1$2" + coordsMark)
        return out
    }

    /// An address reduced to scheme, host and path: no query, no fragment, and no code after `/j/`, `/join/`.
    public static func url(_ s: String) -> String {
        guard var c = URLComponents(string: s) else { return text(stripTail(s)) }
        c.query = nil
        c.fragment = nil
        c.user = nil
        c.password = nil
        c.path = path(c.path)
        return c.string ?? ""
    }

    private static func path(_ p: String) -> String {
        var parts = p.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        for i in parts.indices.dropLast() where parts[i] == "j" || parts[i] == "join" { parts[i + 1] = "" }
        // the empty segment after /j/ stays, so "/j/<code>" becomes "/j/"
        return parts.joined(separator: "/")
    }

    private static func stripTail(_ s: String) -> String {
        String(s.prefix { $0 != "?" && $0 != "#" })
    }

    private static func replace(_ re: NSRegularExpression, in s: String, with f: (String) -> String) -> String {
        let ns = s as NSString
        var out = "", last = 0
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
            out += f(ns.substring(with: m.range))
            last = m.range.location + m.range.length
        }
        return out + ns.substring(from: last)
    }
}
