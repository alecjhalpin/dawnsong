import XCTest
#if canImport(DawnsongCore)
@testable import DawnsongCore
#else
@testable import Dawnsong
#endif

final class EngineTests: XCTestCase {
    private let recipes: [Recipe] = [
        Recipe(size: 5, difficulty: .gentle),
        Recipe(size: 6, difficulty: .steady),
        Recipe(size: 7, difficulty: .steady),
        Recipe(size: 7, difficulty: .steady, posts: 1...4),
        Recipe(size: 7, difficulty: .steady, posts: 0...3, duets: 1...2),
        Recipe(size: 8, difficulty: .tricky, posts: 1...5),
    ]

    func testCellSetBehavesLikeASet() {
        var r = SeededRandom(seed: 1)
        for _ in 0..<500 {
            let a = Set((0..<20).map { _ in r.below(121) }), b = Set((0..<20).map { _ in r.below(121) })
            let ca = CellSet(a), cb = CellSet(b)
            XCTAssertEqual(Set(ca), a)
            XCTAssertEqual(ca.count, a.count)
            XCTAssertEqual(Set(ca & cb), a.intersection(b))
            XCTAssertEqual(Set(ca | cb), a.union(b))
            XCTAssertEqual(Set(ca - cb), a.subtracting(b))
            XCTAssertEqual(ca.isSubset(of: cb), a.isSubset(of: b))
        }
    }

    func testGeneratedPuzzlesHaveExactlyOneSolution() throws {
        for (i, recipe) in recipes.enumerated() {
            var g = Generator(seed: UInt64(100 + i))
            for _ in 0..<4 {
                let p = try XCTUnwrap(g.make(recipe), "no puzzle for \(recipe)")
                XCTAssertEqual(BruteForce.solutions(of: p, limit: 3), [p.solution])
                XCTAssertEqual(p.difficulty, recipe.difficulty)
                XCTAssertTrue(recipe.posts.contains(p.posts.count))
                XCTAssertTrue(recipe.duets.contains(p.duets.count))
            }
        }
    }

    /// No deduction may ever remove a real bird or place a wrong one.
    func testEveryDeductionIsSound() throws {
        for (i, recipe) in recipes.enumerated() {
            var g = Generator(seed: UInt64(900 + i))
            let p = try XCTUnwrap(g.make(recipe))
            let s = LogicSolver(p)
            var k = s.start
            while k.birds.count < p.size {
                let d = try XCTUnwrap(s.nextStep(k))
                XCTAssertTrue((d.eliminate & p.solutionCells).isEmpty)
                XCTAssertTrue(d.place.isSubset(of: p.solutionCells))
                XCTAssertFalse(d.place.isEmpty && d.eliminate.isEmpty)
                k.birds |= d.place; k.open -= d.place; k.open -= d.eliminate
            }
            XCTAssertTrue(s.isSolved(k.birds))
        }
    }

    func testTreesAreConnected() throws {
        var g = Generator(seed: 7)
        let p = try XCTUnwrap(g.make(Recipe(size: 8, difficulty: .steady)))
        for t in 0..<8 {
            let cells = CellSet(p.trees.enumerated().filter { $0.element == t }.map(\.offset))
            var seen = CellSet([cells.first!]), stack = [cells.first!]
            while let x = stack.popLast() {
                for m in Generator.sides(x, 8) where cells.contains(m) && !seen.contains(m) { seen.insert(m); stack.append(m) }
            }
            XCTAssertEqual(seen, cells)
        }
    }

    func testSameSeedGivesSamePuzzle() {
        var a = Generator(seed: 42), b = Generator(seed: 42)
        let r = Recipe(size: 7, difficulty: .steady, posts: 1...4)
        XCTAssertEqual(a.make(r), b.make(r))
    }

    func testEncodingRoundTrips() throws {
        for (i, recipe) in recipes.enumerated() {
            var g = Generator(seed: UInt64(300 + i))
            let p = try XCTUnwrap(g.make(recipe))
            XCTAssertEqual(Puzzle(encoded: p.encoded), p)
        }
        for bad in ["", "5 0 aaaa 01234 - -", "7 9 x y - -", "5 0 aaaaaaaaaaaaaaaaaaaaaaaaz 01234 - -"] {
            XCTAssertNil(Puzzle(encoded: bad))
        }
    }

    func testConflictsAndSolvedCheck() throws {
        var g = Generator(seed: 5)
        let p = try XCTUnwrap(g.make(Recipe(size: 6, difficulty: .steady)))
        let s = LogicSolver(p)
        XCTAssertTrue(s.isSolved(p.solutionCells))
        XCTAssertTrue(s.conflicts(p.solutionCells).isEmpty)
        XCTAssertFalse(s.isSolved(.empty))
        XCTAssertEqual(s.conflicts(CellSet([0, 1])), CellSet([0, 1]))
        XCTAssertEqual(s.conflicts(CellSet([0, 7])), CellSet([0, 7]))
    }
}
