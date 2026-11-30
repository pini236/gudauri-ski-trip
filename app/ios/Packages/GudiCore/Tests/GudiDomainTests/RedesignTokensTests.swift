import XCTest
@testable import GudiDomain

final class RedesignTokensTests: XCTestCase {
    func testMatchesAndroidSheetInk() throws {
        let whole = try String(contentsOf: Repo.root.appendingPathComponent("app/android/app/src/main/java/io/github/pini236/skiapp/redesign/LiveSheets.kt"), encoding: .utf8)
        let from = try XCTUnwrap(whole.range(of: "class SheetInk"))
        let kt = String(whole[from.lowerBound...].prefix(upTo: whole[from.lowerBound...].range(of: "\n}")!.lowerBound))
        let re = try NSRegularExpression(pattern: #"val (\w+) = if \(night\) Color\(0x([0-9A-Fa-f]{8})\) else Color\(0x([0-9A-Fa-f]{8})\)"#)
        var found: [String: (UInt32, UInt32)] = [:]
        let ns = kt as NSString
        for m in re.matches(in: kt, range: NSRange(location: 0, length: ns.length)) {
            found[ns.substring(with: m.range(at: 1))] = (UInt32(ns.substring(with: m.range(at: 2)), radix: 16)!, UInt32(ns.substring(with: m.range(at: 3)), radix: 16)!)
        }
        let d = RedesignTokens.day, n = RedesignTokens.night
        let ours: [String: (UInt32, UInt32)] = ["ink": (n.ink, d.ink), "ink2": (n.ink2, d.ink2), "line": (n.line, d.line), "surf": (n.surf, d.surf),
            "good": (n.good, d.good), "acc": (n.acc, d.acc), "onAcc": (n.onAcc, d.onAcc), "veil": (n.veil, d.veil), "halo": (n.halo, d.halo)]
        for (k, v) in ours {
            let f = try XCTUnwrap(found[k], k)
            XCTAssertEqual(f.0, v.0, "\(k) night"); XCTAssertEqual(f.1, v.1, "\(k) day")
        }
    }
}
