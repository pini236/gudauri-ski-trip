import XCTest
@testable import GudiDomain

/// The run card's profile, the film and the runs button's crop: the shared values are tools/fixtures/run-card.json, film.json and runs-crop.json.
final class RunCardRulesTests: XCTestCase {
    typealias X = RulesFixture

    func testSlopeClassesFollowTheThresholds() throws {
        for c in X.objs(try X.load("run-card.json")["slopeClass"]) { XCTAssertEqual(RunCardRules.slopeClass(X.num(c["deg"])), X.int(c["expect"]), "\(c)") }
    }

    func testSegmentsShareEndPointsAndCoverTheRun() throws {
        for c in X.objs(try X.load("run-card.json")["segments"]) {
            let got = RunCardRules.segments(angles: (c["angles"] as! [Any]).map { X.num($0) })
            XCTAssertEqual(got.map { [$0.from, $0.to, $0.cls] }, (c["expect"] as! [[Any]]).map { $0.map { X.int($0) } }, "\(c)")
            for i in got.indices.dropFirst() { XCTAssertEqual(got[i - 1].to, got[i].from) }
        }
    }

    func testSteepestIsTheHighestSlope() throws {
        for c in X.objs(try X.load("run-card.json")["steepest"]) {
            XCTAssertEqual(RunCardRules.steepestAt(angles: (c["angles"] as! [Any]).map { X.num($0) }), X.int(c["expect"]), "\(c)")
        }
    }

    func testTicksEvery500mNotAtTheEnds() throws {
        for c in X.objs(try X.load("run-card.json")["ticks"]) {
            XCTAssertEqual(RunCardRules.ticks(length: X.num(c["length"])), (c["expect"] as! [Any]).map { X.num($0) }, "\(c)")
        }
    }

    func testFootRowAndFrames() throws {
        let f = try X.load("run-card.json")
        for c in X.objs(f["frames"]) { XCTAssertEqual(RunCardRules.frames(videos: X.int(c["videos"])), X.int(c["expect"]), "\(c)") }
        for c in X.objs(f["footRow"]) { XCTAssertEqual(RunCardRules.footRow(videos: X.int(c["videos"]), hasForecast: c["forecast"] as! Bool), c["expect"] as! Bool, "\(c)") }
    }

    func testTheRunsButtonCropIsTheWindowAtHalfScaleCentredOnThePeak() throws {
        let f = try X.load("runs-crop.json")
        for c in X.objs(f["rect"]) {
            let got = RunsCrop.rect(fullW: X.int(c["fullW"]), fullH: X.int(c["fullH"]), viewW: X.f(f["viewW"]), endOnLeft: c["endOnLeft"] as! Bool)
            XCTAssertEqual(got, (c["expect"] as! [Any]).map { X.int($0) }, "\(c)")
        }
        let a = f["fullAspect"] as! [Any]
        for end in [true, false] {
            for w in (f["insideWidths"] as! [Any]).map({ X.int($0) }) {
                let h = w * X.int(a[0]) / X.int(a[1])
                let r = RunsCrop.rect(fullW: w, fullH: h, viewW: X.f(f["viewW"]), endOnLeft: end)
                XCTAssertTrue(r[0] >= 0 && r[1] >= 0 && r[0] + r[2] <= w && r[1] + r[3] <= h, "crop outside for \(w) \(end)")
            }
        }
    }

    func testTheWindowCoversWithoutStretching() throws {
        for c in X.objs(try X.load("runs-crop.json")["cover"]) {
            let got = RunsCrop.cover(imgW: X.int(c["imgW"]), imgH: X.int(c["imgH"]), aspect: X.f(c["aspect"]))
            if let e = c["expect"] as? [Any] { XCTAssertEqual(got, e.map { X.int($0) }, "\(c)") }
            if c["fullWidth"] != nil { XCTAssertEqual(got[2], X.int(c["imgW"])); XCTAssertEqual(got[0], 0); XCTAssertLessThan(got[3], X.int(c["imgH"])) }
        }
    }

    // MARK: the film

    private func line(_ v: Any?) -> FilmLine { FilmLine(path: (v as! [[Any]]).flatMap { $0.map { X.f($0) } }) }

    func testTheFilmLineIsMeasuredAlongTheGround() throws {
        let f = try X.load("film.json")
        let l = line(f["line"])
        XCTAssertEqual(l.length, X.f(f["length"]), accuracy: 0.01)
        for c in X.objs(f["at"]) {
            let got = l.at(X.f(c["d"])), want = X.floats(c["expect"])
            for j in 0..<3 { XCTAssertEqual(got[j], want[j], accuracy: 0.01, "\(c)") }
        }
    }

    func testHeightAndSlopeAsTheFlightReadsThem() throws {
        let f = try X.load("film.json")
        let l = line(f["line"])
        for c in X.objs(f["altAt"]) { XCTAssertEqual(l.altAt(X.f(c["d"])), X.int(c["expect"])) }
        for c in X.objs(f["slopeAt"]) { XCTAssertEqual(l.slopeAt(X.f(c["d"])), X.int(c["expect"])) }
        for c in X.objs(f["strong"]) { XCTAssertEqual(FilmRules.strong(line: l, d: X.f(c["d"])), c["expect"] as! Bool) }
        let up = f["climb"] as! [String: Any]
        XCTAssertEqual(line(up["line"]).slopeAt(X.f(up["d"])), X.int(up["expect"]))
    }

    func testTheNearestPointOnTheLine() throws {
        let f = try X.load("film.json")
        let n = f["nearest"] as! [String: Any]
        let (at, off) = line(f["line"]).nearest(x: X.f(n["x"]), y: X.f(n["y"]))
        XCTAssertEqual(at, X.f(n["expectAt"]), accuracy: 0.01)
        XCTAssertEqual(off, X.f(n["expectOff"]), accuracy: 0.01)
    }

    func testARunMeetsTheLineOnlyWithinSixtyMetres() throws {
        let f = try X.load("film.json")
        let j = f["joins"] as! [String: Any]
        let ends = X.objs(j["ends"]).map { (name: $0["name"] as! String, pts: ($0["pts"] as! [[Any]]).map { $0.map { X.f($0) } }) }
        let got = FilmRules.joins(line: line(f["line"]), selfName: j["self"] as! String, ends: ends)
        let want = X.objs(j["expect"])
        XCTAssertEqual(got.map(\.run), want.map { $0["run"] as! String })
        for (g, w) in zip(got, want) { XCTAssertEqual(g.at, X.f(w["at"]), accuracy: 0.01) }
    }

    func testTheNextMeetingIsAheadRoundedToTenMetres() throws {
        let n = try X.load("film.json")["next"] as! [String: Any]
        let joins = X.objs(n["joins"]).map { FilmJoin(at: X.f($0["at"]), run: $0["run"] as! String) }
        for c in X.objs(n["cases"]) {
            let got = FilmRules.next(joins, X.f(c["d"]))
            if X.isNull(c["expect"]) { XCTAssertNil(got, "\(c)") } else {
                let e = c["expect"] as! [Any]
                XCTAssertEqual(got?.metres, X.int(e[0]), "\(c)"); XCTAssertEqual(got?.run, e[1] as? String, "\(c)")
            }
        }
    }

    func testATickEachHundredMetresDownNotTooFastAtEight() throws {
        let f = try X.load("film.json")
        let l = line(f["line"])
        for c in X.objs(f["tick"]) {
            let got = FilmRules.tick(line: l, d: X.f(c["d"]), lastBand: X.int(c["lastBand"]), sinceMs: Int64(X.int(c["sinceMs"])), speed: X.int(c["speed"]))
            let e = c["expect"] as! [Any]
            XCTAssertEqual(got.band, X.int(e[0]), "\(c)"); XCTAssertEqual(got.tick, e[1] as! Bool, "\(c)")
        }
    }

    func testTheSpeedGoesEightTwoFourAndRound() throws {
        let f = try X.load("film.json")
        for c in X.objs(f["speeds"]) { XCTAssertEqual(FilmRules.nextSpeed(X.int(c["from"])), X.int(c["expect"])) }
        XCTAssertEqual(FilmRules.base, X.f(f["base"]))
    }

    func testThePiecesOfARunAreChainedIntoOneLine() throws {
        for c in X.objs(try X.load("film.json")["chain"]) {
            let pieces = (c["pieces"] as! [[[Any]]]).map { $0.flatMap { $0.map { X.f($0) } } }
            guard let chain = FilmRules.chain(pieces) else { return XCTFail("no chain: \(c)") }
            XCTAssertEqual(FilmLine(path: chain).length, X.f(c["expectLength"]), accuracy: X.f(c["tol"]), "\(c["note"]!)")
            XCTAssertEqual(chain[chain.count - 2], X.f(c["expectLastHeight"]), accuracy: 0.01, "\(c["note"]!)")
        }
    }

    func testEveryLightHasBothPackagedThumbs() throws {
        let dir = Repo.root.appendingPathComponent("tools/assets/runs-thumbs")
        let have = Set(try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".webp") })
        var want = Set<String>()
        for l in RunsThumbs.lights { for e in [true, false] { want.insert(RunsThumbs.file(light: l, endOnLeft: e)!) } }
        XCTAssertEqual(have, want)
        XCTAssertNil(RunsThumbs.file(light: "noon-ish", endOnLeft: true))
        XCTAssertEqual(RunsThumbs.file(light: "after", endOnLeft: false), "runs-after-r.webp")
    }

    func testTheOpenCardLeavesRoomAtTheTopAndNeverFallsUnder320() {
        XCTAssertEqual(RunCardRules.openMaxHeight(screen: 844), 650)
        XCTAssertEqual(RunCardRules.openMaxHeight(screen: 400), 320)
        let c = RunCardRules.conditionLines(temp: -4, wind: nil)
        XCTAssertEqual(c.temp, -4)
        XCTAssertNil(c.wind)
    }

    func testTheStripClockAndBar() throws {
        let c = try X.load("film.json")["clock"] as! [String: Any]
        for a in X.objs(c["advance"]) {
            let r = FilmClock.advance(d: X.f(a["d"]), length: X.f(a["length"]), speed: X.int(a["speed"]), dt: X.f(a["dt"]))
            XCTAssertEqual(r.d, X.f(a["expectD"]), accuracy: 0.001, "\(a)")
            XCTAssertEqual(r.ended, a["expectEnded"] as! Bool, "\(a)")
        }
        for a in X.objs(c["atEnd"]) { XCTAssertEqual(FilmClock.atEnd(d: X.f(a["d"]), length: X.f(a["length"])), a["expect"] as! Bool, "\(a)") }
        for a in X.objs(c["fraction"]) { XCTAssertEqual(FilmClock.fraction(d: X.f(a["d"]), length: X.f(a["length"])), X.f(a["expect"]), accuracy: 0.0001, "\(a)") }
        for a in X.objs(c["touch"]) { XCTAssertEqual(FilmClock.touch(x: X.f(a["x"]), width: X.f(a["width"]), rtl: a["rtl"] as! Bool), X.f(a["expect"]), accuracy: 0.0001, "\(a)") }
        XCTAssertEqual(FilmClock.startDelayMs, X.int(c["startDelayMs"]))
        XCTAssertEqual(FilmClock.closeDelayMs, X.int(c["closeDelayMs"]))
        XCTAssertEqual(FilmClock.speed, 8)
    }
}
