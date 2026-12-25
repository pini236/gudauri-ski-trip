import SwiftUI
import XCTest
@testable import Gudi

/// The numbers of the list by date: no word of a label is broken, in four languages, at every size the app draws, on the narrowest
/// iPhone (375) and on the one of the screenshots (402). The widths are the card's own: beside the picture, and under it from AX1.
final class StatColumnsTests: XCTestCase {
    private let sizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility2]

    func testNoWordIsBroken() {
        let labels = [["ירידות", "מ׳ למטה", "קמ״ש, מרבית"], ["runs", "m down", "km/h, top"], ["спусков", "м вниз", "км/ч, максимум"], ["დაშვება", "მ დაღმართი", "კმ/სთ, მაქსიმუმი"]]
        for l in labels { for s in sizes { for screen in [CGFloat(375), 402] {
            let width = screen - 32 - 20 - (s.isAccessibilitySize ? 0 : 104 + 24 + 12)
            let words = l.map { StatColumns.widest($0, 11, s) }
            for r in StatColumns.rows(words, s >= .xxxLarge ? [2, 1] : [3, 2, 1], width) {
                for i in r { XCTAssertLessThanOrEqual(words[i], StatColumns.cell(r.count, width), "\(l[i]) \(s) \(screen)") }
            }
        } } }
    }

    /// At the normal size on the screenshots' phone nothing moves: three in a row.
    func testNormalSizeStaysInOneRow() {
        for l in [["ירידות", "מ׳ למטה", "קמ״ש, מרבית"], ["runs", "m down", "km/h, top"], ["спусков", "м вниз", "км/ч, максимум"], ["დაშვება", "მ დაღმართი", "კმ/სთ, მაქსიმუმი"]] {
            XCTAssertEqual(StatColumns.rows(l.map { StatColumns.widest($0, 11, .large) }, [3, 2, 1], 209), [0..<3], l[0])
        }
    }

    func testTheTripCard() {
        let ka = ["დღე", "დაშვება", "მ დაღმართი", "კმ სრიალი"]
        for l in [["ימים", "ירידות", "מ׳ למטה", "ק״מ גלישה"], ["days", "runs", "m down", "km skied"], ["дня", "спусков", "м вниз", "км катания"], ka] {
            XCTAssertFalse(StatColumns.tripInTwoRows(l, .large), l[0])
            XCTAssertTrue(StatColumns.tripInTwoRows(l, .xxxLarge), l[0])
        }
        XCTAssertTrue(StatColumns.tripInTwoRows(ka, .xLarge))
    }

    func testRows() {
        XCTAssertEqual(StatColumns.rows([50, 50, 50], [3, 2, 1], 166), [0..<3])
        XCTAssertEqual(StatColumns.rows([50, 50, 60], [3, 2, 1], 166), [0..<2, 2..<3])
        XCTAssertEqual(StatColumns.rows([50, 90, 60], [3, 2, 1], 166), [0..<1, 1..<2, 2..<3])
        XCTAssertEqual(StatColumns.rows([50, 90], [2, 1], 166), [0..<1, 1..<2])
        XCTAssertEqual(StatColumns.rows([500], [3, 2, 1], 166), [0..<1])
        XCTAssertEqual(StatColumns.rows([], [4, 2, 1], 166), [])
    }
}
