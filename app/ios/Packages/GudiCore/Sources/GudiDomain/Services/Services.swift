import Foundation
import GudiData

/// Useful places and MTA's live cameras (canvas page `svc`, round 3, approved 14.12.2026): `site/data/services.json`, built by
/// `tools/build-services.py` from OpenStreetMap (ODbL). Android's `services/Services.kt`, the same rules. Positions only from OSM;
/// the cameras claim no position, each is tied to a place of ours (a lift's end or a cafe) and only ever said to be "near" it.
/// A file with a higher `schema` is not used; a kind this app does not know is left out.
public struct Service: Sendable, Equatable {
    public let id: String, kind: String
    public let name: String?
    public let lat: Double, lon: Double
    /// the nearest station's lift and end ("top" / "bottom") within 600 m, and how far (m, rounded to 10)
    public let lift: String?, end: String?, nearM: Int?
    /// only what OSM tags: opening_hours, fee, operator (`op`), and the object's own edit date
    public let hours: String?, fee: Bool?, op: String?, date: String?

    public init(id: String, kind: String, name: String?, lat: Double, lon: Double, lift: String? = nil, end: String? = nil, nearM: Int? = nil,
                hours: String? = nil, fee: Bool? = nil, op: String? = nil, date: String? = nil) {
        self.id = id; self.kind = kind; self.name = name; self.lat = lat; self.lon = lon; self.lift = lift; self.end = end; self.nearM = nearM
        self.hours = hours; self.fee = fee; self.op = op; self.date = date
    }

    /// Model metres (x east, y south), the site's projection.
    public var x: Double { Geo.x(lon: lon) }
    public var y: Double { Geo.y(lat: lat) }
    public var help: Bool { Services.help.contains(kind) }
}

/// One of MTA's cameras as the file has it: an anchor of ours, never a coordinate (architect, 14.12.2026): a lift's end of
/// runs-and-lifts.json, or a place id of places.json.
public struct CamAnchor: Sendable, Equatable {
    public let id: String, name: String
    public let lift: String?, end: String?, placeId: String?, place: String?
    /// optional (Pini, 14.12.2026): a public YouTube live stream opened outside the app, and who runs it (a proper name); else `Services.camsURL`
    public var url: String? = nil, source: String? = nil
}

/// A camera placed "about here" at its anchor (model metres): what the cameras mode draws.
public struct Cam: Sendable, Equatable, Identifiable {
    public let id: String, name: String
    public let x: Double, y: Double
    public let lift: String?, end: String?, place: String?
    public var url: String? = nil, source: String? = nil
}

/// What we know of the cameras' state. Only a server reading of MTA's page may say live; none exists yet (no `/api/status` field).
public enum CamsState: Sendable, Equatable {
    case noReading
    case noneLive
    case someLive(Set<String>)

    public var live: Set<String> { if case .someLive(let s) = self { return s } else { return [] } }
}

public struct Services: Sendable {
    public static let kinds = ["wc", "atm", "parking", "fuel", "rental", "tickets", "kids", "view", "rescue", "pharmacy", "police"]
    public static let help: Set<String> = ["rescue", "pharmacy", "police"]
    public static let camsURL = "https://mta.ski/en/resorts/gudauri-kobi#webcams"
    /// architect (14.12.2026): a camera's own url only as https on these hosts; any other is dropped and the camera opens `camsURL`
    static let camHosts: Set<String> = ["www.youtube.com", "youtube.com", "youtu.be", "mta.ski"]
    public static func camURL(_ u: String?) -> String? {
        guard let u, let r = u.range(of: #"^https://([^/?#:@]+)([/?#].*)?$"#, options: .regularExpression), r.lowerBound == u.startIndex else { return nil }
        let rest = u.dropFirst("https://".count)
        let host = String(rest.prefix { !"/?#".contains($0) })
        return camHosts.contains(host) ? u : nil
    }

    /// The YouTube video id of a camera's url (`watch?v=<id>`, `youtu.be/<id>`, `live/<id>`), or nil: only a camera with one is shown
    /// (Pini, 14.12.2026: "do not show the cameras that have no live stream on YouTube"). The url must already pass `camURL`.
    public static func youTubeId(_ u: String?) -> String? {
        guard let u = camURL(u) else { return nil }
        let pats = [#"^https://(www\.)?youtube\.com/watch\?(?:[^#]*&)?v=([A-Za-z0-9_-]{11})(?:[&#].*)?$"#,
                    #"^https://youtu\.be/()([A-Za-z0-9_-]{11})(?:[?#].*)?$"#,
                    #"^https://(www\.)?youtube\.com/live/([A-Za-z0-9_-]{11})(?:[?#].*)?$"#]
        for p in pats {
            guard let re = try? NSRegularExpression(pattern: p),
                  let m = re.firstMatch(in: u, range: NSRange(u.startIndex..., in: u)),
                  let r = Range(m.range(at: 2), in: u) else { continue }
            return String(u[r])
        }
        return nil
    }

    /// The cameras the app shows: only those with a YouTube live stream id, in the file's order. Everything about a hidden camera
    /// (marker, thumbnail, counts, the chip and the menu tile when none is left) goes with it.
    public static func shown(_ cams: [CamAnchor]) -> [CamAnchor] { cams.filter { youTubeId($0.url) != nil } }
    public var shownCams: [CamAnchor] { Services.shown(cams) }

    public let items: [Service]
    public let cams: [CamAnchor]
    public let camsURL: String
    public let attribution: String
    public let fetched: String

    /// The file, or nil when it is broken or of a higher schema.
    public static func parse(_ data: Data) -> Services? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        if let s = o["schema"] as? Int, s > 1 { return nil }
        guard let a = o["items"] as? [[String: Any]] else { return nil }
        func str(_ d: [String: Any], _ k: String) -> String? {
            (d[k] as? String).flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
        }
        var items: [Service] = []
        for s in a {
            guard let kind = s["kind"] as? String, kinds.contains(kind) else { continue }
            guard let id = s["id"] as? String, let ll = s["ll"] as? [Double], ll.count == 2 else { return nil }
            items.append(Service(id: id, kind: kind, name: str(s, "name"), lat: ll[0], lon: ll[1], lift: str(s, "lift"), end: str(s, "end"),
                                 nearM: (s["nearM"] as? NSNumber)?.intValue, hours: str(s, "hours"), fee: s["fee"] as? Bool,
                                 op: str(s, "operator"), date: str(s, "date")))
        }
        let cams = ((o["cams"] as? [[String: Any]]) ?? []).compactMap { m -> CamAnchor? in
            guard let id = m["id"] as? String, let name = m["name"] as? String else { return nil }
            let c = CamAnchor(id: id, name: name, lift: str(m, "lift"), end: str(m, "end"), placeId: str(m, "placeId"), place: str(m, "place"),
                              url: camURL(str(m, "url")), source: str(m, "source"))
            return c.lift != nil || c.placeId != nil ? c : nil
        }
        return Services(items: items, cams: cams, camsURL: str(o, "camsUrl") ?? camsURL, attribution: str(o, "attribution") ?? "", fetched: str(o, "fetched") ?? "")
    }
}

/// The places screen's chips (round 3: "all" first, then help in red, then the kinds); fuel rides with parking, help is rescue,
/// pharmacy, police.
public enum UsefulChip: String, CaseIterable, Sendable {
    case all, help, wc, atm, parking, rental, tickets, kids, view

    public var kinds: Set<String> {
        switch self {
        case .all: return []
        case .help: return Services.help
        case .parking: return ["parking", "fuel"]
        default: return [rawValue]
        }
    }
    public func has(_ kind: String) -> Bool { self == .all || kinds.contains(kind) }
    /// QA: a chip by its name, "all" otherwise.
    public static func qa(_ s: String?) -> UsefulChip { UsefulChip(rawValue: s ?? "") ?? .all }
}

/// Pure rules of the places screen and the cameras mode (Android's `UsefulRules`, the same tests).
public enum UsefulRules {
    /// The chips shown: "all" always, then the others that have places.
    public static func chips(_ items: [Service]) -> [UsefulChip] {
        UsefulChip.allCases.filter { c in c == .all || items.contains { c.has($0.kind) } }
    }

    /// A chip's count (help shows none on its chip; the caller leaves it out).
    public static func count(_ items: [Service], _ chip: UsefulChip) -> Int { items.filter { chip.has($0.kind) }.count }

    /// Metres on the ground between a place and a model point.
    public static func dist(_ s: Service, x: Double, y: Double) -> Double { hypot(s.x - x, s.y - y) }

    /// The chip's places: nearest first with a location; without, help first, then by kind order, then by id.
    public static func list(_ items: [Service], _ chip: UsefulChip, x: Double?, y: Double?) -> [Service] {
        let f = items.filter { chip.has($0.kind) }
        if let x, let y {
            return f.sorted { a, b in
                let da = dist(a, x: x, y: y), db = dist(b, x: x, y: y)
                return da != db ? da < db : a.id < b.id
            }
        }
        func ki(_ k: String) -> Int { Services.kinds.firstIndex(of: k) ?? Services.kinds.count }
        return f.sorted { a, b in
            if a.help != b.help { return a.help }
            if ki(a.kind) != ki(b.kind) { return ki(a.kind) < ki(b.kind) }
            return a.id < b.id
        }
    }

    /// The nearest place of `kind` to a model point.
    public static func nearest(_ items: [Service], kind: String, x: Double, y: Double) -> Service? {
        items.filter { $0.kind == kind }.min { dist($0, x: x, y: y) < dist($1, x: x, y: y) }
    }

    /// "One more of the kind nearby" in the card: the nearest other place of the same kind, within 1.5 km.
    public static func another(_ items: [Service], _ s: Service) -> Service? {
        guard let o = items.filter({ $0.kind == s.kind && $0.id != s.id }).min(by: { dist($0, x: s.x, y: s.y) < dist($1, x: s.x, y: s.y) }),
              dist(o, x: s.x, y: s.y) <= 1500 else { return nil }
        return o
    }

    /// A distance as the app writes it: metres to the next 10 under 1 km (the text and false), else km with one decimal (true).
    public static func distText(_ m: Double) -> (String, Bool) {
        if m < 995 { return (String(Int((m + 5) / 10) * 10), false) }
        return (String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), m / 1000), true)
    }

    /// OSM opening_hours: "24/7" is always open; anything else is shown as OSM writes it.
    public static func alwaysOpen(_ hours: String?) -> Bool { hours?.trimmingCharacters(in: .whitespaces) == "24/7" }

    /// The cameras at their anchors: a lift's bottom or top end (by name; its first or last point) or a place of places.json.
    /// A camera whose anchor is not found is left out (never guessed).
    public static func cams(_ anchors: [CamAnchor], lifts: [Lift], places: Places?) -> [Cam] {
        anchors.compactMap { a in
            if let ln = a.lift {
                guard let l = lifts.first(where: { $0.name == ln }), l.g.count >= 2 else { return nil }
                let p = a.end == "top" ? l.g[l.g.count - 1] : l.g[0]
                guard p.count >= 2 else { return nil }
                return Cam(id: a.id, name: a.name, x: Geo.x(lon: p[1]), y: Geo.y(lat: p[0]), lift: ln, end: a.end, place: nil, url: a.url, source: a.source)
            }
            guard let pl = places?.places.first(where: { $0.id == a.placeId }) else { return nil }
            return Cam(id: a.id, name: a.name, x: Geo.x(lon: pl.lon), y: Geo.y(lat: pl.lat), lift: nil, end: nil, place: pl.name ?? a.place, url: a.url, source: a.source)
        }
    }

    /// The places screen's list: services.json and, from places.json, the station sheet's toilets and rescue posts (architect: no
    /// place sits in both files; those kinds stay there). An id already present is not added twice.
    public static func withStationPlaces(_ items: [Service], _ places: Places?) -> [Service] {
        guard let places else { return items }
        var have = Set(items.map(\.id))
        var out = items
        for p in places.places where (p.kind == "wc" || p.kind == "aid") && !have.contains(p.id) {
            have.insert(p.id)
            out.append(Service(id: p.id, kind: p.kind == "aid" ? "rescue" : "wc", name: p.name, lat: p.lat, lon: p.lon))
        }
        return out
    }

    /// How many cameras are live (the chip's red dot, the sheet's line).
    public static func camsLive(_ state: CamsState) -> Int { state.live.count }

    /// The places screen's "all" without a location frames the village: the places within 1.5 km of the hub (Goodaura's bottom station).
    public static let hubLat = 42.471213, hubLon = 44.492689, villageM = 1500.0
    public static func village(_ items: [Service]) -> [Service] {
        let hx = Geo.x(lon: hubLon), hy = Geo.y(lat: hubLat)
        let v = items.filter { dist($0, x: hx, y: hy) <= villageM }
        return v.isEmpty ? items : v
    }
}
