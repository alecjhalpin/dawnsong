import XCTest
#if canImport(DawnsongCore)
@testable import DawnsongCore
#else
@testable import Dawnsong
#endif

final class GameTests: XCTestCase {
    static let bank = LevelBank { name in
        #if canImport(DawnsongCore)
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try? String(contentsOf: root.appendingPathComponent("Dawnsong/Resources/Levels/\(name).txt"), encoding: .utf8)
        #else
        return Bundle.main.url(forResource: name, withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        #endif
    }

    private func session(_ id: LevelID = .habitat(0, 0), autoMark: Bool = true) throws -> GameSession {
        GameSession(id: id, puzzle: try XCTUnwrap(Self.bank.puzzle(id)), autoMark: autoMark)
    }

    func testEveryBundledLevelLoads() {
        for h in Habitat.all { for l in 0..<Habitat.levelCount { XCTAssertNotNil(Self.bank.puzzle(.habitat(h.id, l)), "h\(h.id) l\(l)") } }
        for d in stride(from: -3, to: 3000, by: 37) { XCTAssertNotNil(Self.bank.puzzle(.daily(d))) }
        XCTAssertNil(Self.bank.puzzle(.habitat(0, 45)))
    }

    /// New clue types must not show up before the habitat that teaches them.
    func testCluesAppearOnlyAfterTheyAreTaught() throws {
        for h in 0..<2 { for l in 0..<45 {
            let p = try XCTUnwrap(Self.bank.puzzle(.habitat(h, l)))
            XCTAssertTrue(p.posts.isEmpty && p.duets.isEmpty)
        } }
        for h in 2..<4 { for l in 0..<45 {
            let p = try XCTUnwrap(Self.bank.puzzle(.habitat(h, l)))
            XCTAssertTrue(!p.posts.isEmpty && p.duets.isEmpty)
        } }
        XCTAssertFalse(try XCTUnwrap(Self.bank.puzzle(.habitat(4, 0))).duets.isEmpty)
    }

    func testTapCyclesThroughMarkBirdEmpty() throws {
        let g = try session(autoMark: false)
        XCTAssertEqual(g.tap(0), .marked); XCTAssertEqual(g.tile(0), .marked)
        XCTAssertEqual(g.tap(0), .bird(0)); XCTAssertEqual(g.tile(0), .bird)
        XCTAssertEqual(g.tap(0), .birdRemoved); XCTAssertEqual(g.tile(0), .empty)
        g.undo(); XCTAssertEqual(g.tile(0), .bird)
        g.undo(); g.undo(); XCTAssertTrue(g.isUntouched); XCTAssertFalse(g.canUndo)
    }

    func testAutoMarksFollowBirds() throws {
        let g = try session()
        let b = try XCTUnwrap(g.puzzle.solutionCells.first)
        g.placeBird(b)
        XCTAssertEqual(g.autoMarks, g.solver.shadow[b])
        g.tap(b)
        XCTAssertTrue(g.autoMarks.isEmpty)
    }

    func testPlacingTheSolutionWins() throws {
        for id in [LevelID.habitat(0, 0), .habitat(2, 3), .habitat(4, 5), .habitat(7, 44), .daily(4)] {
            let g = try session(id)
            var last = GameSession.Change.none
            for c in g.puzzle.solutionCells { last = g.placeBird(c) }
            XCTAssertEqual(last, .solved); XCTAssertTrue(g.isSolved)
            XCTAssertEqual(g.tap(0), .none, "a solved board is locked")
            XCTAssertEqual(g.songOrder.map(\.column), Array(0..<g.puzzle.size))
            XCTAssertTrue(g.songOrder.allSatisfy { (0..<10).contains($0.note) })
        }
    }

    /// Following hints from an empty board must finish it, in every habitat and with auto-mark on or off.
    func testHintsAloneSolveEveryKindOfBoard() throws {
        for auto in [true, false] {
            for h in 0..<8 { for l in stride(from: 0, to: 45, by: 11) {
                let g = try session(.habitat(h, l), autoMark: auto)
                var steps = 0
                while !g.isSolved, steps < 400 {
                    let hint = g.findHint(letters: steps % 2 == 0)
                    XCTAssertNotEqual(hint.kind, .mistake)
                    XCTAssertFalse(hint.focus.isEmpty)
                    XCTAssertTrue(hint.place.isSubset(of: g.puzzle.solutionCells))
                    XCTAssertTrue((hint.clear & g.puzzle.solutionCells).isEmpty)
                    XCTAssertNotEqual(hint.text, "A bird perches here.", "fell back to a reveal")
                    g.showHint(); g.applyHint(); steps += 1
                }
                XCTAssertTrue(g.isSolved, "h\(h) l\(l) auto \(auto)")
            } }
        }
    }

    func testHintsPointOutMistakesFirst() throws {
        let g = try session()
        let answer = g.puzzle.solutionCells
        let wrong = try XCTUnwrap((0..<g.puzzle.cellCount).first { !answer.contains($0) })
        g.placeBird(wrong)
        XCTAssertEqual(g.findHint().kind, .mistake)
        g.showHint(); XCTAssertEqual(g.applyHint(), .cleared)
        XCTAssertTrue(g.birds.isEmpty)
        g.setMark(try XCTUnwrap(answer.first), true)
        XCTAssertEqual(g.findHint().kind, .mistake)
    }

    func testPostsCannotBeChanged() throws {
        let g = try session(.habitat(2, 0))
        let post = try XCTUnwrap(g.puzzle.posts.first)
        XCTAssertEqual(g.tap(post.cell), .none)
        XCTAssertEqual(g.placeBird(post.cell), .none)
        XCTAssertFalse(g.setMark(post.cell, true))
        XCTAssertEqual(g.heard(by: post), 0)
    }

    func testSavedBoardsRestoreAndIgnoreBadCells() throws {
        let g = try session()
        g.placeBird(3); g.setMark(9, true); g.seconds = 42
        let again = GameSession(id: g.id, puzzle: g.puzzle, saved: g.saved)
        XCTAssertEqual(again.birds, g.birds); XCTAssertEqual(again.marks, g.marks); XCTAssertEqual(again.seconds, 42)
        let bad = GameSession(id: g.id, puzzle: g.puzzle, saved: SavedBoard(birds: [-1, 500, 2], marks: [2, 900]))
        XCTAssertEqual(bad.birds, CellSet([2])); XCTAssertTrue(bad.marks.isEmpty)
    }

    func testStreaksAndHints() {
        var s = SaveData()
        XCTAssertEqual(s.streak(today: 10), 0)
        for d in 7...9 { _ = s.recordWin(.daily(d), seconds: 60, today: d) }
        XCTAssertEqual(s.streak(today: 10), 3, "yesterday keeps the streak alive")
        XCTAssertEqual(s.streak(today: 11), 0)
        _ = s.recordWin(.daily(10), seconds: 60, today: 12)
        XCTAssertEqual(s.streak(today: 11), 0, "late solves do not repair a streak")
        XCTAssertEqual(s.hintsLeft(today: 5), 3)
        for _ in 0..<3 { s.spendHint(today: 5) }
        XCTAssertEqual(s.hintsLeft(today: 5), 0); XCTAssertEqual(s.hintsLeft(today: 6), 3)
    }

    func testLifeListGrowsAtMilestones() {
        var s = SaveData(), found: [String] = []
        for l in 0..<45 { found += s.recordWin(.habitat(0, l), seconds: 30, today: 0) }
        XCTAssertEqual(found, Habitat.all[0].species)
        XCTAssertNil(s.nextLevel(in: 0)); XCTAssertEqual(s.nextLevel(in: 1), 0)
        for d in 0..<50 { found += s.recordWin(.daily(d), seconds: 30, today: d) }
        XCTAssertEqual(Set(found), Set(Habitat.all[0].species + ["eurorobin", "bluetit", "bullfinch"]))
        XCTAssertEqual(Set(Habitat.all.flatMap(\.species) + Species.visitors.map(\.species)), Set(Species.all.map(\.id)))
    }

    func testLevelsOpenWithSlack() {
        var s = SaveData()
        XCTAssertTrue(s.isOpen(0, 2)); XCTAssertFalse(s.isOpen(0, 3))
        _ = s.recordWin(.habitat(0, 1), seconds: 1, today: 0)
        XCTAssertTrue(s.isOpen(0, 3)); XCTAssertFalse(s.isOpen(0, 4))
    }

    func testSaveRoundTripsAndToleratesOldFiles() throws {
        var s = SaveData()
        _ = s.recordWin(.habitat(2, 7), seconds: 88, today: 0)
        s.boards["d3"] = SavedBoard(birds: [1], marks: [2], seconds: 3, hints: 4)
        XCTAssertEqual(try JSONDecoder().decode(SaveData.self, from: JSONEncoder().encode(s)), s)
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"endlessSolved":4,"dailies":"oops"}"#.utf8))
        XCTAssertEqual(old.endlessSolved, 4); XCTAssertTrue(old.dailies.isEmpty)
    }

    func testDailyCalendar() throws {
        for zone in ["America/New_York", "Asia/Tokyo", "Pacific/Auckland", "UTC"] {
            var c = Calendar(identifier: .gregorian); c.timeZone = try XCTUnwrap(TimeZone(identifier: zone))
            let xmas = try XCTUnwrap(c.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 23, minute: 59)))
            XCTAssertEqual(DailyCalendar.day(for: xmas, calendar: c), 4)
            let summer = try XCTUnwrap(c.date(from: DateComponents(year: 2027, month: 7, day: 5, hour: 0, minute: 1)))
            XCTAssertEqual(DailyCalendar.day(for: summer, calendar: c), 196)
            XCTAssertEqual(DailyCalendar.day(for: DailyCalendar.date(for: 196, calendar: c), calendar: c), 196)
        }
    }

    func testEndlessMakesEveryDifficulty() throws {
        for d in Difficulty.allCases { for seed in 1...3 {
            let p = try XCTUnwrap(LevelBank.endless(d, seed: UInt64(seed)))
            XCTAssertEqual(p.difficulty, d)
            XCTAssertEqual(BruteForce.solutions(of: p, limit: 2), [p.solution])
        } }
    }
}
