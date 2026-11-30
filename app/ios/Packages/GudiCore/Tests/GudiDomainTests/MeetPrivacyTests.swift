import XCTest
@testable import GudiDomain

final class MeetPrivacyTests: XCTestCase {
    private func chunk(_ type: String, _ body: [UInt8] = []) -> [UInt8] {
        let n = body.count
        return [UInt8(n >> 24 & 255), UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)] + Array(type.utf8) + body + [0, 0, 0, 0]
    }
    private let sig: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

    func testAPlainPngHasNoPlace() {
        XCTAssertFalse(MeetPrivacy.hasPlace(png: Data(sig + chunk("IHDR", Array(repeating: 0, count: 13)) + chunk("IDAT", [1, 2, 3]) + chunk("IEND"))))
    }
    func testAnExifChunkOrAGpsTextChunkIsAPlace() {
        XCTAssertTrue(MeetPrivacy.hasPlace(png: Data(sig + chunk("IHDR", Array(repeating: 0, count: 13)) + chunk("eXIf", [1]) + chunk("IEND"))))
        XCTAssertTrue(MeetPrivacy.hasPlace(png: Data(sig + chunk("tEXt", Array("Comment\0GPS 41.5".utf8)) + chunk("IEND"))))
        XCTAssertFalse(MeetPrivacy.hasPlace(png: Data(sig + chunk("tEXt", Array("Software\0Gudi".utf8)) + chunk("IEND"))))
    }
    func testTooShortIsNotAPlace() { XCTAssertFalse(MeetPrivacy.hasPlace(png: Data([1, 2, 3]))) }
}
