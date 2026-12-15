import XCTest
import GudiData
import GudiDomain
@testable import Gudi

/// C-2 (README "Text fit"): every "new this season" tour card string, set in the app's own faces at the card's own sizes, fits its
/// slot in he, en, ru and ka after the fit rules (17 or 14, the short titles); nothing may ever need an ellipsis. Measured with the
/// fonts `GudiText` uses, at the default text size (larger system sizes are not covered, as on Android).
@MainActor
final class WnTextFitTests: XCTestCase {
    private func bundled(_ n: String) -> Data? {
        Bundle.main.url(forResource: n, withExtension: "json", subdirectory: "Data").flatMap { try? Data(contentsOf: $0) }
    }

    override func setUp() async throws {
        let s = try XCTUnwrap(bundled("strings"), "strings.json is packaged")
        try Strings.shared.load(s)
    }

    override func tearDown() async throws { Strings.shared.lang = .he }

    func testEveryCardStringFitsInFourLanguages() throws {
        let d = try XCTUnwrap(WhatsNew.parse(try XCTUnwrap(bundled("whats-new")), bundled("new-routes")))
        let col = CGFloat(WnTour.column), room = CGFloat(WnTour.titleRoom)
        for lang in [Lang.he, .en, .ru, .ka] {
            Strings.shared.lang = lang
            var cards = [("cover", WnCardText.cover(d))]
            for id in WnTour.stops(d) { if let it = d.item(id) { cards.append((id, WnCardText.of(d, it, lang: lang.rawValue))) } }
            for (id, c) in cards {
                let tag = "\(lang.rawValue) \(id)"
                let (title, size) = c.fitted()
                XCTAssertLessThanOrEqual(wnWidth(title, size, 700), room, "\(tag) title '\(title)' at \(size)")
                switch c.num {
                case .one(let v, let u):
                    XCTAssertLessThanOrEqual(wnWidth(v, 42, 300) + 4 + wnWidth(u, 13, 500), col, "\(tag) number")
                case .rows(let rows):
                    for r in rows {
                        let unit = r.unit == .m ? S.appShelfMCap : r.unit == .km ? S.appShelfKmCap : S.appWnGunsUnit(count: Int(r.value) ?? 2)
                        let name = r.name ?? (r.unit == .km ? S.appWnSnowNewW : "")
                        XCTAssertLessThanOrEqual(wnWidth(r.value, 26, 300) + 4 + wnWidth(unit, 13, 500) + 4 + wnWidth(name, 13, 700), col, "\(tag) row \(r.value)")
                    }
                case .facts(let f):
                    XCTAssertLessThanOrEqual(20 + wnWidth(f, wnFactsSize(f), 700), col, "\(tag) facts at \(wnFactsSize(f))")
                    XCTAssertGreaterThanOrEqual(wnFactsSize(f), 13, "\(tag) facts size")
                case .empty: break
                }
                // the caption takes one line where it fits; the card wraps one that does not (never an ellipsis); more than two is a
                // failure. Measured 14.12.2026: ka `ახალი ლურჯი ტრასა` is 141 in the iPhone's Georgian face (136 column), so it wraps.
                if let cap = c.cap { XCTAssertLessThanOrEqual(wnWidth(cap, 12.5, 700), col * 2, "\(tag) caption '\(cap)'") }
                // 12b (15.12.2026): a stop's caption fits one line at its stepped size (ka included), never under 10.5
                if let cap = c.cap, id != "cover" {
                    let cs = wnCapSize(cap)
                    XCTAssertLessThanOrEqual(wnWidth(cap, cs, 700), col, "\(tag) caption one line '\(cap)' at \(cs)")
                    XCTAssertGreaterThanOrEqual(cs, 10.5, "\(tag) caption size")
                }
                if let foot = c.foot { XCTAssertLessThanOrEqual(wnWidth(foot, 12, 400), col * 2, "\(tag) foot '\(foot)'") }
            }
            for label in [S.appWnTourPlay, S.appWnTourAgain] { XCTAssertLessThanOrEqual(wnWidth(label, 13, 700), 48, "\(lang.rawValue) panel '\(label)'") }
        }
    }
}
