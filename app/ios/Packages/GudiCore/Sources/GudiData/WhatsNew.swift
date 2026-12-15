import Foundation

/// "New this season" (WN, 14.12.2026): the reader of site/data/whats-new.json and site/data/new-routes.json, a port of
/// Android's `whatsnew/WhatsNew.kt` (same files, same rules, same test cases). It lives in GudiData so the site-data
/// refresh can check a downloaded copy with the very parser the app uses.
///
/// Accuracy (decision 110): a `Route` is approximate: our own coarse line, never measured. Nothing may compute a length,
/// drop, slope or profile from `Route.g`; the only number shown is MTA's (`Route.mtaLenM`). A route whose `replacedBy`
/// names a piste is not drawn (the real line in runs-and-lifts.json wins).
public enum WhatsNew {
    public static let schema = 1

    public enum Kind: String, Sendable { case run, lift, night, snow, info }

    public struct Item: Sendable {
        public let id: String
        public let kind: Kind
        public let sec: String
        public let announced: Bool
        /// piste key, route id or nil
        public let ref: String?
        public let map: String
        public let routes: [String]
        public let refs: [String]
        public let mtaLenM: Int?
        /// "kobi" when the item sits on the Kobi face
        public let side: String?
        public let count: Int?
        public let srcURL: String
        public let titles: [String: String]
        public let subs: [String: String]
        /// extra numbers of the night, snow and before-you-go items, as published (never computed)
        public let extra: [String: Double]
        public let opening: String?
        /// the night item's lit lines (ids in `Data.litLineList`, architect 15.12.2026); `refs` stay the fallback
        public var litLines: [String] = []
        /// the night card's facts row: a proper name from the data, not translated (`New Goodaura 3`)
        public var place: String? = nil

        public func title(_ lang: String) -> String { titles[lang] ?? titles["en"] ?? id }
        public func sub(_ lang: String) -> String? { subs[lang] ?? subs["en"] }
    }

    /// What an approximate route may be used for (architect 14.12.2026, condition 4; the shared cases are in
    /// tools/fixtures/approx-routes-use.json). Every caller that would compute something from a line asks first.
    public static let allowed: Set<String> = ["draw", "frame", "tap", "mark", "mta_length"]
    public static func allows(_ use: String) -> Bool { allowed.contains(use) }
    /// What a lit line may be used for (architect 15.12.2026, condition 3; `litCases` of the same fixture): only the light.
    public static let litAllowed: Set<String> = ["light"]
    public static func allowsLit(_ use: String) -> Bool { litAllowed.contains(use) }

    public struct Route: Sendable {
        public let id: String
        /// the missing[] run name for a run (architect), nil for a lift
        public let key: String?
        public let name: String
        public let kind: String
        public let color: String?
        public let confidence: String
        public let mtaLenM: Int?
        public let replacedBy: String?
        /// lat, lon pairs; empty for a tag on an existing lift (`onLift`)
        public let g: [[Double]]
        public let onLift: Int64?
        public let lit: Bool
        public let snow: Bool

        public var isRun: Bool { kind == "run" }
        /// drawn only while no real line replaced it, and only when it has a line of its own
        public var drawable: Bool { replacedBy == nil && g.count >= 2 }
    }

    /// A lit line (new-routes.json `litLines[]`, architect 15.12.2026): only the glow, the lamps and the night stop's framing use
    /// it. It is never a drawn line, a star, a tap, the "new" lens, run facts, share, run detection, film or profile, so it is
    /// kept apart from `routeList`, which every one of those reads.
    public struct LitLine: Sendable {
        public let id: String
        public let name: String
        /// lat, lon pairs
        public let g: [[Double]]
    }

    public struct Data: Sendable {
        public let rev: Int
        public let mtaURL: String
        public let items: [Item]
        /// in the file's order
        public let routeList: [Route]
        /// the season, "2026-27" (the discovery card's pill: "26/27")
        public var season: String = ""
        /// the lit lines, in the file's order (empty for a file without them)
        public var litLineList: [LitLine] = []

        /// The lit lines of a night item when it names some and every id resolves; nil otherwise (then its `refs`, as before).
        public func litLines(of item: Item) -> [LitLine]? {
            guard item.kind == .night, !item.litLines.isEmpty else { return nil }
            let found = item.litLines.compactMap { id in litLineList.first { $0.id == id } }
            return found.count == item.litLines.count && found.allSatisfy { $0.g.count >= 2 } ? found : nil
        }

        /// "26/27" from "2026-27"; nil when the file has no season of that shape
        public var seasonShort: String? {
            let p = season.split(separator: "-")
            guard p.count == 2, p[0].count == 4, p[1].count == 2 else { return nil }
            return "\(p[0].suffix(2))/\(p[1])"
        }

        public func route(_ id: String) -> Route? { routeList.first { $0.id == id } }
        /// the number on the mark and the menu tile: only MTA-announced items (WN00)
        public var announcedCount: Int { items.filter(\.announced).count }
        public var announced: [Item] { items.filter(\.announced) }
        public func drawableRoutes() -> [Route] { routeList.filter(\.drawable) }
        public func item(_ id: String) -> Item? { items.first { $0.id == id } }
        /// the item that owns a route (the card to open when its line is tapped)
        public func itemForRoute(_ routeId: String) -> Item? {
            items.first { $0.routes.contains(routeId) && ($0.kind == .run || $0.kind == .lift) }
        }
        /// the night refs as lit pistes: none from an item whose lit lines resolve (it shows its own card instead)
        public func nightRefs() -> [String] { items.filter { $0.kind == .night && litLines(of: $0) == nil }.flatMap(\.refs) }
        public func snowRefs() -> [String] { items.filter { $0.kind == .snow }.flatMap(\.refs) }
        public func nightRoutes() -> [Route] { routeList.filter { $0.lit && $0.drawable } }
        public func snowRoutes() -> [Route] { routeList.filter { $0.snow && $0.drawable } }
    }

    private static func obj(_ data: Foundation.Data) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }
    private static func str(_ o: [String: Any], _ k: String) -> String? {
        guard let s = o[k] as? String, !s.isEmpty else { return nil }
        return s
    }
    private static func int(_ o: [String: Any], _ k: String) -> Int? { (o[k] as? NSNumber)?.intValue }

    /// Routes from new-routes.json, in order; nil when this version cannot read the file (another schema, a bad shape,
    /// or a route not marked approximate: an unmarked line is never drawn in the approximate look).
    public static func parseRoutes(_ data: Foundation.Data) -> [Route]? {
        guard let o = obj(data), int(o, "schema") == schema, let a = o["routes"] as? [[String: Any]] else { return nil }
        var out: [Route] = []
        for r in a {
            guard r["approximate"] as? Bool == true, let id = str(r, "id"), let name = r["name"] as? String,
                  let kind = r["kind"] as? String, let conf = r["confidence"] as? String else { return nil }
            var g: [[Double]] = []
            if let ga = r["g"] as? [[Any]] {
                for p in ga {
                    guard p.count >= 2, let la = (p[0] as? NSNumber)?.doubleValue, let lo = (p[1] as? NSNumber)?.doubleValue else { return nil }
                    g.append([la, lo])
                }
            }
            out.append(Route(id: id, key: str(r, "key"), name: name, kind: kind, color: str(r, "color"), confidence: conf,
                             mtaLenM: int(r, "mtaLenM"), replacedBy: str(r, "replacedBy"), g: g,
                             onLift: (r["onLift"] as? NSNumber)?.int64Value,
                             lit: r["lit"] as? Bool ?? false, snow: r["snow"] as? Bool ?? false))
        }
        return out
    }

    /// The lit lines of new-routes.json (`litLines[]`); empty when there are none or this version cannot read them. A bad entry
    /// drops only the lit lines, never the routes (a reader that does not know the key keeps today's behaviour).
    public static func parseLitLines(_ data: Foundation.Data) -> [LitLine] {
        guard let o = obj(data), int(o, "schema") == schema, let a = o["litLines"] as? [[String: Any]] else { return [] }
        var out: [LitLine] = []
        for r in a {
            guard let id = str(r, "id"), let name = r["name"] as? String, let ga = r["g"] as? [[Any]] else { return [] }
            var g: [[Double]] = []
            for p in ga {
                guard p.count >= 2, let la = (p[0] as? NSNumber)?.doubleValue, let lo = (p[1] as? NSNumber)?.doubleValue else { return [] }
                g.append([la, lo])
            }
            out.append(LitLine(id: id, name: name, g: g))
        }
        return out
    }

    /// The list from whats-new.json joined with the routes; nil when this version cannot read it.
    public static func parse(_ whatsNew: Foundation.Data, _ newRoutes: Foundation.Data?) -> Data? {
        guard let o = obj(whatsNew), int(o, "schema") == schema, let a = o["items"] as? [[String: Any]] else { return nil }
        let routes = newRoutes.flatMap(parseRoutes) ?? []
        var items: [Item] = []
        for it in a {
            // a kind this version does not know is skipped
            guard let ks = it["kind"] as? String else { return nil }
            let kind: Kind
            switch ks {
            case "run": kind = .run
            case "lift": kind = .lift
            case "night": kind = .night
            case "snow": kind = .snow
            case "service-info": kind = .info
            default: continue
            }
            guard let id = str(it, "id"), let announced = it["announced"] as? Bool, let text = it["text"] as? [String: Any] else { return nil }
            var titles: [String: String] = [:], subs: [String: String] = [:]
            for (l, v) in text {
                guard let t = v as? [String: Any], let title = t["title"] as? String else { return nil }
                titles[l] = title
                if let s = t["sub"] as? String { subs[l] = s }
            }
            var extra: [String: Double] = [:]
            for k in ["snowKm", "snowNewKm", "guns", "runs", "insuranceGel", "cams"] {
                if let n = it[k] as? NSNumber { extra[k] = n.doubleValue }
            }
            // a true/false field: only its own key is read as one (a JSON number must never pass as true)
            if let b = it["fastTrack"] as? Bool { extra["fastTrack"] = b ? 1 : 0 }
            items.append(Item(id: id, kind: kind, sec: str(it, "sec") ?? "more", announced: announced, ref: str(it, "ref"),
                              map: str(it, "map") ?? "none", routes: it["routes"] as? [String] ?? [], refs: it["refs"] as? [String] ?? [],
                              mtaLenM: int(it, "mtaLenM"), side: str(it, "side"), count: int(it, "count"),
                              srcURL: (it["src"] as? [String: Any]).flatMap { $0["url"] as? String } ?? "",
                              titles: titles, subs: subs, extra: extra, opening: str(it, "opening"),
                              litLines: it["litLines"] as? [String] ?? [], place: str(it, "place")))
        }
        var data = Data(rev: int(o, "rev") ?? 0, mtaURL: (o["mta"] as? [String: Any]).flatMap { $0["url"] as? String } ?? "",
                        items: items, routeList: routes)
        data.season = str(o, "season") ?? ""
        data.litLineList = newRoutes.map(parseLitLines) ?? []
        return data
    }

    /// MTA's length as the card shows it: "3.0" km; nil when MTA published none.
    public static func mtaKm(_ m: Int?) -> String? { m.map { String(format: "%.1f", Double($0) / 1000) } }
}
