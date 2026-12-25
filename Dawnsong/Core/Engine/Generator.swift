import Foundation

/// What a level should contain.
public struct Recipe: Hashable, Sendable {
    public var size: Int
    public var difficulty: Difficulty
    /// Number of listening posts to aim for. Zero means the puzzle has none.
    public var posts: ClosedRange<Int>
    public var duets: ClosedRange<Int>
    public init(size: Int, difficulty: Difficulty, posts: ClosedRange<Int> = 0...0, duets: ClosedRange<Int> = 0...0) {
        self.size = size; self.difficulty = difficulty; self.posts = posts; self.duets = duets
    }
    var hasClues: Bool { posts.upperBound + duets.upperBound > 0 }
}

public struct Generator {
    public var random: SeededRandom
    public init(seed: UInt64) { random = SeededRandom(seed: seed) }

    /// Grades a solved report. The hardest idea needed sets the floor, total effort can raise it.
    public static func grade(_ r: LogicSolver.Report, size: Int) -> Difficulty {
        let perRow = Double(r.effort) / Double(size)
        switch r.hardest {
        case .shooed, .satisfied, .lastPerch, .confined: return perRow > 5 ? .steady : .gentle
        case .crowdsOut: return perRow > 9 ? .tricky : .steady
        case .pair: return perRow > 14 ? .fierce : .tricky
        case .trio: return .fierce
        }
    }

    /// Tries until a puzzle matches the recipe or `attempts` runs out.
    public mutating func make(_ recipe: Recipe, attempts: Int = 4000) -> Puzzle? {
        for _ in 0..<attempts {
            guard let p = recipe.hasClues ? clued(recipe) : classic(recipe.size) else { continue }
            let r = LogicSolver(p).solve()
            guard r.solved else { continue }
            let g = Self.grade(r, size: p.size)
            guard g == recipe.difficulty else { continue }
            return Puzzle(size: p.size, trees: p.trees, posts: p.posts, duets: p.duets, solution: p.solution, difficulty: g)
        }
        return nil
    }

    // MARK: Building blocks

    /// A random placement with one bird per row and column and none touching.
    mutating func placement(_ n: Int) -> [Int]? {
        for _ in 0..<200 {
            var cols: [Int] = []
            var left = Array(0..<n)
            while !left.isEmpty {
                let options = left.filter { c in cols.last.map { abs($0 - c) >= 2 } ?? true }
                guard !options.isEmpty else { break }
                let c = options[random.below(options.count)]
                cols.append(c)
                left.removeAll { $0 == c }
            }
            if cols.count == n { return cols }
        }
        return nil
    }

    /// Grows one connected tree around each bird. Uneven growth gives a mix of tiny and sprawling trees.
    mutating func grow(_ n: Int, birds: [Int]) -> [Int] {
        var trees = [Int](repeating: -1, count: n * n)
        for (r, c) in birds.enumerated() { trees[r * n + c] = r }
        let pull = (0..<n).map { _ in 1 + random.below(6) }
        var empty = n * n - n
        while empty > 0 {
            var frontier: [(Int, Int)] = []
            for cell in 0..<n * n where trees[cell] < 0 {
                for m in Self.sides(cell, n) where trees[m] >= 0 {
                    for _ in 0..<pull[trees[m]] { frontier.append((cell, trees[m])) }
                }
            }
            let (cell, t) = frontier[random.below(frontier.count)]
            trees[cell] = t
            empty -= 1
        }
        return trees
    }

    static func sides(_ cell: Int, _ n: Int) -> [Int] {
        var out: [Int] = []
        let r = cell / n, c = cell % n
        if r > 0 { out.append(cell - n) }
        if r < n - 1 { out.append(cell + n) }
        if c > 0 { out.append(cell - 1) }
        if c < n - 1 { out.append(cell + 1) }
        return out
    }

    static func isConnected(_ trees: [Int], tree: Int, without cell: Int, _ n: Int) -> Bool {
        var all = CellSet()
        for (i, t) in trees.enumerated() where t == tree && i != cell { all.insert(i) }
        guard let start = all.first else { return false }
        var seen = CellSet([start]), stack = [start]
        while let x = stack.popLast() {
            for m in sides(x, n) where all.contains(m) && !seen.contains(m) { seen.insert(m); stack.append(m) }
        }
        return seen == all
    }

    /// Reshapes trees until the intended placement is the only one that works.
    mutating func tighten(_ trees: inout [Int], birds: [Int], rounds: Int, posts: [ListeningPost] = [], duets: [Duet] = []) -> Bool {
        let n = birds.count
        for _ in 0..<rounds {
            let p = Puzzle(size: n, trees: trees, posts: posts, duets: duets, solution: birds)
            guard let rival = BruteForce.solutions(of: p, limit: 2).first(where: { $0 != birds }) else { return true }
            // Hand one of the rival's cells to a neighbouring tree, which breaks the rival but not the answer.
            var moves: [(Int, Int)] = []
            for r in 0..<n where rival[r] != birds[r] {
                let cell = r * n + rival[r]
                guard Self.isConnected(trees, tree: trees[cell], without: cell, n) else { continue }
                for m in Self.sides(cell, n) where trees[m] != trees[cell] { moves.append((cell, trees[m])) }
            }
            guard !moves.isEmpty else { return false }
            let (cell, t) = moves[random.below(moves.count)]
            trees[cell] = t
        }
        return false
    }

    mutating func classic(_ n: Int) -> Puzzle? {
        guard let birds = placement(n) else { return nil }
        var trees = grow(n, birds: birds)
        guard tighten(&trees, birds: birds, rounds: 60) else { return nil }
        return Puzzle(size: n, trees: trees, solution: birds)
    }

    /// Starts from trees that are not enough on their own, then adds posts and duets until logic
    /// finishes the board, and finally drops any clue that turned out to be unnecessary.
    mutating func clued(_ recipe: Recipe) -> Puzzle? {
        let n = recipe.size
        guard let birds = placement(n) else { return nil }
        var trees = grow(n, birds: birds)
        _ = tighten(&trees, birds: birds, rounds: 3 + random.below(8))
        let answer = CellSet(birds.enumerated().map { $0.offset * n + $0.element })
        var posts: [ListeningPost] = [], duets: [Duet] = []
        func build() -> Puzzle { Puzzle(size: n, trees: trees, posts: posts, duets: duets, solution: birds) }
        if LogicSolver(build()).solve().solved { return nil }

        var spots = (0..<n * n).filter { !answer.contains($0) }
        spots.shuffle(using: &random)
        let wantPosts = recipe.posts.lowerBound + random.below(recipe.posts.count)
        let wantDuets = recipe.duets.lowerBound + random.below(recipe.duets.count)
        var used = CellSet()
        while duets.count < wantDuets {
            let bird = Array(answer).filter { !used.contains($0) }.randomElement(using: &random)!
            // Partners sit close by, so the pair is readable, but not in a spot the bird already rules out.
            let near = spots.filter { c in
                let dr = abs(c / n - bird / n), dc = abs(c % n - bird % n)
                return !used.contains(c) && dr > 0 && dc > 0 && max(dr, dc) >= 2 && max(dr, dc) <= 4 && trees[c] != trees[bird]
            }
            guard let partner = near.randomElement(using: &random) else { return nil }
            duets.append(Duet(bird, partner)); used.insert(bird); used.insert(partner)
        }
        var zeros = 0
        for cell in spots where posts.count < wantPosts {
            if used.contains(cell) { continue }
            let around = Puzzle.neighbours(of: cell, size: n)
            if posts.contains(where: { around.contains($0.cell) }) { continue }
            // Never let a post swallow a tree's only other cell.
            if trees.filter({ $0 == trees[cell] }).count <= 2 { continue }
            let heard = (around & answer).count
            if heard == 0 { if zeros == 1 { continue }; zeros += 1 }
            posts.append(.init(cell: cell, count: heard))
        }
        guard LogicSolver(build()).solve().solved else { return nil }
        // Every clue left on the board must matter.
        for p in posts {
            let keep = posts
            posts.removeAll { $0 == p }
            if !LogicSolver(build()).solve().solved { posts = keep }
        }
        for d in duets {
            let keep = duets
            duets.removeAll { $0 == d }
            if !LogicSolver(build()).solve().solved { duets = keep }
        }
        guard recipe.posts.contains(posts.count), recipe.duets.contains(duets.count) else { return nil }
        return build()
    }
}
