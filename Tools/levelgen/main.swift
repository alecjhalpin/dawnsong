import DawnsongCore
import Foundation

// Builds the bundled puzzles.
//   levelgen habitat <0-7>          45 levels, easiest first
//   levelgen daily <first> <last>   daily puzzles for that range of day numbers
//   levelgen verify <file>...       checks every line has one solution that logic can reach

func fail(_ s: String) -> Never { FileHandle.standardError.write(Data((s + "\n").utf8)); exit(1) }

typealias Step = (count: Int, recipe: Recipe)
func r(_ n: Int, _ d: Difficulty, _ p: ClosedRange<Int> = 0...0, _ e: ClosedRange<Int> = 0...0) -> Recipe {
    Recipe(size: n, difficulty: d, posts: p, duets: e)
}

let habitats: [[Step]] = [
    // Backyard: the basic rule.
    [(12, r(5, .gentle)), (18, r(6, .gentle)), (15, r(6, .steady))],
    // Orchard: bigger boards.
    [(10, r(6, .steady)), (15, r(7, .gentle)), (20, r(7, .steady))],
    // Woodland: listening posts arrive.
    [(12, r(5, .gentle, 1...3)), (15, r(6, .steady, 1...3)), (18, r(7, .steady, 2...4))],
    // Marsh
    [(15, r(7, .steady, 2...4)), (15, r(8, .steady, 1...4)), (15, r(8, .steady, 2...5))],
    // Meadow: duets arrive.
    [(12, r(6, .gentle, 0...0, 1...2)), (15, r(7, .steady, 0...0, 1...3)), (18, r(8, .steady, 1...3, 1...2))],
    // Pine Ridge
    [(15, r(8, .steady, 2...5, 0...2)), (15, r(8, .tricky, 1...4, 1...2)), (15, r(8, .tricky, 2...5))],
    // Desert
    [(15, r(9, .steady, 2...5)), (15, r(9, .tricky)), (15, r(9, .tricky, 1...4, 0...2))],
    // High Canopy
    [(15, r(9, .tricky, 1...5, 1...3)), (15, r(9, .fierce)), (15, r(10, .tricky))],
]

/// Day 0 is a Monday. The week builds from gentle to fierce.
let week: [Recipe] = [
    r(6, .gentle), r(7, .steady), r(7, .steady, 1...4), r(7, .steady, 0...2, 1...2),
    r(8, .steady, 1...4), r(8, .tricky), r(9, .tricky, 0...4, 0...2),
]

func puzzle(_ recipe: Recipe, seed: UInt64) -> Puzzle {
    var s = seed
    while true {
        var g = Generator(seed: s)
        if let p = g.make(recipe, attempts: 1500), BruteForce.solutions(of: p, limit: 2) == [p.solution] { return p }
        s &+= 1_000_003
    }
}

let args = Array(CommandLine.arguments.dropFirst())
switch args.first {
case "habitat":
    guard args.count == 2, let h = Int(args[1]), habitats.indices.contains(h) else { fail("habitat 0-7") }
    var seen = Set<[Int]>()
    for (si, step) in habitats[h].enumerated() {
        var batch: [(Int, Puzzle)] = []
        var i = 0
        while batch.count < step.count {
            let p = puzzle(step.recipe, seed: UInt64(1_000_000 * (h + 1) + 10_000 * si + i))
            i += 1
            guard seen.insert(p.trees).inserted else { continue }
            batch.append((LogicSolver(p).solve().effort, p))
        }
        for (_, p) in batch.sorted(by: { $0.0 < $1.0 }) { print(p.encoded) }
    }
case "daily":
    guard args.count == 3, let lo = Int(args[1]), let hi = Int(args[2]), lo <= hi else { fail("daily first last") }
    for day in lo...hi { print(puzzle(week[day % 7], seed: UInt64(77_000_000 + day)).encoded) }
case "verify":
    var total = 0
    for path in args.dropFirst() {
        guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("cannot read \(path)") }
        for (n, line) in text.split(separator: "\n").enumerated() {
            guard let p = Puzzle(encoded: String(line)) else { fail("\(path):\(n + 1) does not parse") }
            guard BruteForce.solutions(of: p, limit: 2) == [p.solution] else { fail("\(path):\(n + 1) is not unique") }
            let rep = LogicSolver(p).solve()
            guard rep.solved, Generator.grade(rep, size: p.size) == p.difficulty else { fail("\(path):\(n + 1) needs a guess or is misgraded") }
            total += 1
        }
    }
    print("ok: \(total) puzzles, each with exactly one solution reachable by logic")
default:
    fail("usage: levelgen habitat|daily|verify ...")
}
