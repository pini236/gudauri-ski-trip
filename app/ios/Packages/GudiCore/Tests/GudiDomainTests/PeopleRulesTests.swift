import XCTest
@testable import GudiDomain

/// The people rules (tools/fixtures/people-rules.json, the file the Android suite reads too).
final class PeopleRulesTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("people-rules")
        let hex = (f["colors"] as! [String]).map { UInt32($0.dropFirst(), radix: 16)! }
        XCTAssertEqual(PeopleRules.colors, hex)
        XCTAssertEqual(PeopleRules.groupColor, UInt32((f["group_color"] as! String).dropFirst(), radix: 16)!)
        for c in FX.arr(f["color_index"]) { XCTAssertEqual(PeopleRules.colorIndex(c["id"] as! String), FX.i(c["index"]), "\(c)") }
        for c in FX.arr(f["initial"]) { XCTAssertEqual(PeopleRules.initial(FX.s(c["name"])), FX.s(c["expect"]), "\(c)") }
        for c in FX.arr(f["me_kind"]) {
            let me: Me? = FX.b(c["has_me"]) ? Me(userId: "u", registered: FX.b(c["registered"]), name: nil) : nil
            XCTAssertEqual(PeopleRules.meKind(me, groups: FX.i(c["groups"])!).rawValue, FX.s(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["opening_tab"]) {
            let start = FX.s(c["start"]).flatMap { Day(iso: $0) }, end = FX.s(c["end"]).flatMap { Day(iso: $0) }
            XCTAssertEqual(PeopleRules.openingTab(start: start, end: end, today: Day(iso: FX.s(c["today"])!)!), FX.s(c["expect"]), "\(c)")
        }
        XCTAssertEqual(PeopleRules.sheetTop, FX.d(f["sheet_top_pt"]))
        let up = f["upcoming"] as! [String: Any]
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let offs = (up["offsets"] as! [Any]).map { FX.d($0) }
        let meetups = offs.enumerated().map { GroupMeetup(id: "\($0.offset)", station: "s", at: now.addingTimeInterval($0.element)) }
        let kept = PeopleRules.upcoming(meetups, now: now).map { $0.at.timeIntervalSince(now) }
        XCTAssertEqual(kept, (up["expect_kept_sorted"] as! [Any]).map { FX.d($0) })
        for c in FX.arr(f["places"]) { XCTAssertEqual(PeopleRules.places((c["bests"] as! [Any]).map { FX.i($0)! }), (c["expect"] as! [Any]).map { FX.i($0)! }, "\(c)") }
        for c in FX.arr(f["circles"]) {
            let r = PeopleRules.circles(FX.i(c["n"])!)
            XCTAssertEqual(r.shown, FX.i(c["shown"])); XCTAssertEqual(r.more, FX.i(c["more"]))
        }
        for c in FX.arr(f["code_from"]) { XCTAssertEqual(PeopleRules.codeFrom(FX.s(c["text"])!), FX.s(c["expect"]), "\(c)") }
    }
}
