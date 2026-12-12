import XCTest
@testable import GudiDomain

final class Mp4MetaTests: XCTestCase {
    private func box(_ type: String, _ body: [UInt8]) -> [UInt8] {
        let n = UInt32(8 + body.count)
        return [UInt8(n >> 24), UInt8((n >> 16) & 255), UInt8((n >> 8) & 255), UInt8(n & 255)] + Array(type.utf8) + body
    }
    func testAFileWithoutAPlaceIsClean() {
        let f = box("ftyp", Array("isom".utf8)) + box("moov", Array("trak".utf8)) + box("mdat", [1, 2, 3])
        XCTAssertFalse(Mp4Meta.hasPlace(file: Data(f)))
    }
    func testAPlaceInMoovIsFound() {
        XCTAssertTrue(Mp4Meta.hasPlace(file: Data(box("moov", box("udta", [0xA9, 0x78, 0x79, 0x7A, 1])))))
        XCTAssertTrue(Mp4Meta.hasPlace(file: Data(box("moov", box("loci", [0, 0])))))
        XCTAssertTrue(Mp4Meta.hasPlace(file: Data(box("moov", Array("com.apple.quicktime.model".utf8)))))
    }
    func testBytesInsideMdatAreNotLooked() {
        XCTAssertFalse(Mp4Meta.hasPlace(file: Data(box("mdat", Array("loci".utf8)))))
    }
    func testABrokenFileIsNotShared() {
        XCTAssertTrue(Mp4Meta.hasPlace(file: Data([0, 0, 0, 4, 0x6D, 0x6F, 0x6F, 0x76])))
    }
}
