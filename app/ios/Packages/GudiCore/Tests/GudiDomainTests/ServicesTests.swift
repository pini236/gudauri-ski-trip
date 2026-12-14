import XCTest
import GudiData
@testable import GudiDomain

/// Useful places and live cameras (canvas page `svc`): the same cases as Android's `ServicesTest`, over the real `site/data` files.
final class ServicesTests: XCTestCase {
    private func site(_ n: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent("site/data/\(n)")) }
    private func svc() throws -> Services { try XCTUnwrap(Services.parse(site("services.json"))) }

    func testReadsTheSiteFile() throws {
        let s = try svc()
        XCTAssertGreaterThanOrEqual(s.items.count, 50)
        XCTAssertEqual(s.cams.map(\.id), ["soliko", "goodaura", "vitamin", "kudebi"])
        XCTAssertTrue(s.cams.allSatisfy { $0.lift != nil || $0.placeId != nil })
        XCTAssertEqual(s.cams.filter { $0.url != nil }.map(\.id), ["soliko", "kudebi"])
        XCTAssertTrue(s.cams.filter { $0.url != nil }.allSatisfy {
            $0.url!.range(of: #"^https://www\.youtube\.com/watch\?v=[A-Za-z0-9_-]{11}$"#, options: .regularExpression) != nil && $0.source == "Vitamin Cafe" })
        XCTAssertTrue(s.attribution.contains("OpenStreetMap"))
        XCTAssertTrue(s.items.contains { $0.help })
        XCTAssertEqual(s.camsURL, "https://mta.ski/en/resorts/gudauri-kobi#webcams")
    }

    func testHigherSchemaOrBrokenIsNotUsed() {
        XCTAssertNil(Services.parse(Data(#"{"schema":2,"items":[]}"#.utf8)))
        XCTAssertNil(Services.parse(Data("{".utf8)))
    }

    func testUnknownKindIsLeftOut() throws {
        let p = try XCTUnwrap(Services.parse(Data(#"{"schema":1,"items":[{"id":"a","kind":"wc","ll":[42.47,44.49]},{"id":"b","kind":"spa","ll":[42.47,44.49]}]}"#.utf8)))
        XCTAssertEqual(p.items.map(\.id), ["a"])
        XCTAssertNil(p.items[0].name)
        XCTAssertTrue(p.cams.isEmpty)
        XCTAssertEqual(p.camsURL, Services.camsURL)
    }

    /// Part A (Pini, 14.12.2026): only a camera with a YouTube live stream is shown; the rest disappear everywhere.
    func testOnlyCamsWithAYouTubeStreamAreShown() throws {
        let s = try svc()
        XCTAssertEqual(s.shownCams.map(\.id), ["soliko", "kudebi"])
        XCTAssertEqual(Services.shown(s.cams).count, 2)
        XCTAssertTrue(s.shownCams.allSatisfy { Services.youTubeId($0.url)?.count == 11 })
        let runs = try RunsAndLifts.decode(site("runs-and-lifts.json"))
        XCTAssertEqual(UsefulRules.cams(s.shownCams, lifts: runs.lifts, places: nil).map(\.id), ["soliko", "kudebi"])
        XCTAssertEqual(Services.youTubeId("https://www.youtube.com/watch?v=vBVWcSjPAZM"), "vBVWcSjPAZM")
        XCTAssertEqual(Services.youTubeId("https://youtube.com/watch?feature=share&v=vBVWcSjPAZM&t=1"), "vBVWcSjPAZM")
        XCTAssertEqual(Services.youTubeId("https://youtu.be/vBVWcSjPAZM?si=x"), "vBVWcSjPAZM")
        XCTAssertEqual(Services.youTubeId("https://www.youtube.com/live/vBVWcSjPAZM"), "vBVWcSjPAZM")
        XCTAssertNil(Services.youTubeId(nil))
        XCTAssertNil(Services.youTubeId("https://mta.ski/en/resorts/gudauri-kobi#webcams"))
        XCTAssertNil(Services.youTubeId("https://www.youtube.com/watch?v=short"))
        XCTAssertNil(Services.youTubeId("https://www.youtube.com/watch?v=vBVWcSjPAZM<x>"))
        XCTAssertNil(Services.youTubeId("http://www.youtube.com/watch?v=vBVWcSjPAZM"))
        XCTAssertNil(Services.youTubeId("https://www.youtube.com/@Cafe_Vitamin_Gudauri/live"))
        let p = try XCTUnwrap(Services.parse(Data(#"{"schema":1,"items":[],"cams":[{"id":"a","name":"A","lift":"X","end":"top"},{"id":"b","name":"B","lift":"X","end":"top","url":"https://mta.ski/en/x"},{"id":"c","name":"C","lift":"X","end":"top","url":"https://youtu.be/bad"}]}"#.utf8)))
        XCTAssertEqual(p.cams.count, 3)
        XCTAssertTrue(p.shownCams.isEmpty)
    }

    func testCamUrlIsOptionalAndOnlyHttps() throws {
        let p = try XCTUnwrap(Services.parse(Data(#"{"schema":1,"items":[],"cams":[{"id":"a","name":"A","lift":"X","end":"top","url":"https://www.youtube.com/watch?v=vBVWcSjPAZM","source":"Vitamin Cafe"},{"id":"b","name":"B","lift":"X","end":"top"},{"id":"c","name":"C","lift":"X","end":"top","url":"http://example.com"}]}"#.utf8)))
        XCTAssertEqual(p.cams[0].url, "https://www.youtube.com/watch?v=vBVWcSjPAZM")
        XCTAssertEqual(p.cams[0].source, "Vitamin Cafe")
        XCTAssertNil(p.cams[1].url)
        XCTAssertNil(p.cams[2].url)
        XCTAssertEqual(Services.camURL("https://youtu.be/vBVWcSjPAZM"), "https://youtu.be/vBVWcSjPAZM")
        XCTAssertEqual(Services.camURL("https://mta.ski/en/x"), "https://mta.ski/en/x")
        XCTAssertNil(Services.camURL("https://evil.com/?https://www.youtube.com/"))
        XCTAssertNil(Services.camURL("https://www.youtube.com.evil.com/watch"))
        XCTAssertNil(Services.camURL("https://user@evil.com/"))
        XCTAssertNil(Services.camURL("http://www.youtube.com/watch?v=vBVWcSjPAZM"))
        XCTAssertNil(Services.camURL(nil))
    }

    func testChipsAndCounts() throws {
        let s = try svc()
        let chips = UsefulRules.chips(s.items)
        XCTAssertEqual(chips[0], .all); XCTAssertEqual(chips[1], .help)
        XCTAssertEqual(UsefulRules.count(s.items, .all), s.items.count)
        XCTAssertEqual(UsefulRules.count(s.items, .parking), s.items.filter { $0.kind == "parking" || $0.kind == "fuel" }.count)
        XCTAssertTrue(UsefulChip.help.has("pharmacy") && UsefulChip.help.has("police") && UsefulChip.help.has("rescue"))
        XCTAssertFalse(UsefulChip.help.has("wc"))
        XCTAssertEqual(UsefulChip.qa("atm"), .atm); XCTAssertEqual(UsefulChip.qa(nil), .all)
    }

    func testListByDistanceAndWithout() throws {
        let s = try svc()
        let me = try XCTUnwrap(s.items.first { $0.kind == "wc" })
        let l = UsefulRules.list(s.items, .wc, x: me.x, y: me.y)
        XCTAssertEqual(l[0].id, me.id)
        for i in 1..<l.count { XCTAssertLessThanOrEqual(UsefulRules.dist(l[i - 1], x: me.x, y: me.y), UsefulRules.dist(l[i], x: me.x, y: me.y)) }
        XCTAssertTrue(UsefulRules.list(s.items, .all, x: nil, y: nil).first!.help)
        XCTAssertEqual(UsefulRules.nearest(s.items, kind: "wc", x: me.x, y: me.y)?.id, me.id)
    }

    func testAnotherOfTheKind() throws {
        let s = try svc()
        let a = try XCTUnwrap(s.items.first { $0.kind == "atm" })
        if let b = UsefulRules.another(s.items, a) { XCTAssertEqual(b.kind, "atm"); XCTAssertNotEqual(b.id, a.id) }
        let one = s.items.filter { $0.kind == "police" }
        if one.count == 1 { XCTAssertNil(UsefulRules.another(s.items, one[0])) }
    }

    func testCamsSitAtTheirAnchorsAndStationPlacesJoin() throws {
        let s = try svc()
        let runs = try RunsAndLifts.decode(site("runs-and-lifts.json"))
        let places = Places.parse(try site("places.json"))
        let cams = UsefulRules.cams(s.cams, lifts: runs.lifts, places: places)
        XCTAssertEqual(cams.count, 4)
        let soliko = try XCTUnwrap(runs.lifts.first { $0.name == "Soliko" })
        let c = try XCTUnwrap(cams.first { $0.id == "soliko" })
        XCTAssertEqual(c.x, Geo.x(lon: soliko.g[0][1]), accuracy: 0.01); XCTAssertEqual(c.y, Geo.y(lat: soliko.g[0][0]), accuracy: 0.01)
        let kp = try XCTUnwrap(runs.lifts.first { $0.name == "Kudebi" }).g
        XCTAssertEqual(try XCTUnwrap(cams.first { $0.id == "kudebi" }).x, Geo.x(lon: kp[kp.count - 1][1]), accuracy: 0.01)
        XCTAssertEqual(cams.first { $0.id == "vitamin" }?.place, "Vitamin Cafe")
        XCTAssertEqual(c.url, "https://www.youtube.com/watch?v=vBVWcSjPAZM")
        XCTAssertNil(cams.first { $0.id == "goodaura" }?.url)
        XCTAssertTrue(UsefulRules.cams(s.cams, lifts: [], places: nil).isEmpty)
        let all = UsefulRules.withStationPlaces(s.items, places)
        XCTAssertTrue(all.contains { $0.kind == "rescue" })
        XCTAssertEqual(all.count, Set(all.map(\.id)).count)
        XCTAssertEqual(UsefulRules.withStationPlaces(s.items, nil).count, s.items.count)
        XCTAssertFalse(UsefulRules.village(all).isEmpty)
    }

    func testDistanceText() {
        XCTAssertTrue(UsefulRules.distText(347) == ("350", false))
        XCTAssertTrue(UsefulRules.distText(6) == ("10", false))
        XCTAssertTrue(UsefulRules.distText(996) == ("1.0", true))
        XCTAssertTrue(UsefulRules.distText(2340) == ("2.3", true))
    }

    func testHoursAndCams() {
        XCTAssertTrue(UsefulRules.alwaysOpen("24/7")); XCTAssertFalse(UsefulRules.alwaysOpen("Mo-Fr 09:00-18:00")); XCTAssertFalse(UsefulRules.alwaysOpen(nil))
        XCTAssertEqual(UsefulRules.camsLive(.noReading), 0)
        XCTAssertEqual(UsefulRules.camsLive(.noneLive), 0)
        XCTAssertEqual(UsefulRules.camsLive(.someLive(["soliko", "kudebi"])), 2)
    }
}
