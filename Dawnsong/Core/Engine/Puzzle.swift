import Foundation

/// A tile that cannot hold a bird and reports how many of its eight neighbours do.
public struct ListeningPost: Hashable, Sendable {
    public let cell: Int
    public let count: Int
    public init(cell: Int, count: Int) { self.cell = cell; self.count = count }
}

/// Two tiles of which exactly one holds a bird.
public struct Duet: Hashable, Sendable {
    public let a: Int
    public let b: Int
    public init(_ a: Int, _ b: Int) { self.a = Swift.min(a, b); self.b = Swift.max(a, b) }
}

public enum Difficulty: Int, CaseIterable, Comparable, Sendable, Codable {
    case gentle = 0, steady, tricky, fierce
    public static func < (a: Difficulty, b: Difficulty) -> Bool { a.rawValue < b.rawValue }
    public var title: String {
        switch self {
        case .gentle: return "Gentle"
        case .steady: return "Steady"
        case .tricky: return "Tricky"
        case .fierce: return "Fierce"
        }
    }
}

/// One bird per row, column and tree. Birds never touch, not even diagonally.
public struct Puzzle: Hashable, Sendable {
    public let size: Int
    /// Tree index (0..<size) of every cell, row by row.
    public let trees: [Int]
    public let posts: [ListeningPost]
    public let duets: [Duet]
    /// Column of the bird in each row.
    public let solution: [Int]
    public let difficulty: Difficulty

    public init(size: Int, trees: [Int], posts: [ListeningPost] = [], duets: [Duet] = [],
                solution: [Int], difficulty: Difficulty = .gentle) {
        self.size = size
        self.trees = trees
        self.posts = posts.sorted { $0.cell < $1.cell }
        self.duets = duets.sorted { ($0.a, $0.b) < ($1.a, $1.b) }
        self.solution = solution
        self.difficulty = difficulty
    }

    public var cellCount: Int { size * size }
    public func row(_ cell: Int) -> Int { cell / size }
    public func column(_ cell: Int) -> Int { cell % size }
    public func cell(row: Int, column: Int) -> Int { row * size + column }
    public var solutionCells: CellSet { CellSet(solution.enumerated().map { $0.offset * size + $0.element }) }
    public func post(at cell: Int) -> ListeningPost? { posts.first { $0.cell == cell } }
    public func duetIndex(at cell: Int) -> Int? { duets.firstIndex { $0.a == cell || $0.b == cell } }

    public static func neighbours(of cell: Int, size: Int) -> CellSet {
        var s = CellSet()
        let r = cell / size, c = cell % size
        for dr in -1...1 {
            for dc in -1...1 where dr != 0 || dc != 0 {
                let nr = r + dr, nc = c + dc
                if nr >= 0, nr < size, nc >= 0, nc < size { s.insert(nr * size + nc) }
            }
        }
        return s
    }
}

// MARK: - Compact text form, one puzzle per line

extension Puzzle {
    private static let digits = Array("0123456789abcdefghijklmnopqrstuvwxyz")

    /// `size difficulty trees solution posts duets`, for example `5 0 aabbc... 02413 7:1,12:2 3-9`
    public var encoded: String {
        let t = String(trees.map { Self.digits[$0 + 10] })
        let s = String(solution.map { Self.digits[$0] })
        let p = posts.isEmpty ? "-" : posts.map { "\($0.cell):\($0.count)" }.joined(separator: ",")
        let d = duets.isEmpty ? "-" : duets.map { "\($0.a)+\($0.b)" }.joined(separator: ",")
        return "\(size) \(difficulty.rawValue) \(t) \(s) \(p) \(d)"
    }

    public init?(encoded line: String) {
        let f = line.split(separator: " ")
        guard f.count == 6, let n = Int(f[0]), (4...11).contains(n),
              let dv = Int(f[1]), let diff = Difficulty(rawValue: dv),
              f[2].count == n * n, f[3].count == n else { return nil }
        let trees = f[2].compactMap { Self.digits.firstIndex(of: $0).map { $0 - 10 } }
        let sol = f[3].compactMap { Self.digits.firstIndex(of: $0) }
        guard trees.count == n * n, trees.allSatisfy({ (0..<n).contains($0) }),
              sol.count == n, sol.allSatisfy({ (0..<n).contains($0) }) else { return nil }
        var posts: [ListeningPost] = []
        if f[4] != "-" {
            for part in f[4].split(separator: ",") {
                let v = part.split(separator: ":").compactMap { Int($0) }
                guard v.count == 2, (0..<n * n).contains(v[0]) else { return nil }
                posts.append(.init(cell: v[0], count: v[1]))
            }
        }
        var duets: [Duet] = []
        if f[5] != "-" {
            for part in f[5].split(separator: ",") {
                let v = part.split(separator: "+").compactMap { Int($0) }
                guard v.count == 2, v.allSatisfy({ (0..<n * n).contains($0) }) else { return nil }
                duets.append(.init(v[0], v[1]))
            }
        }
        self.init(size: n, trees: trees, posts: posts, duets: duets, solution: sol, difficulty: diff)
    }
}
