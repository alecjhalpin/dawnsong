import Foundation

/// The parts of a puzzle a player reasons about. Each says "exactly `need` birds among `cells`".
public struct Rule: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case row(Int), column(Int), tree(Int), post(Int), duet(Int) }
    public let kind: Kind
    public let cells: CellSet
    public let need: Int
}

/// Ways of making progress, from easiest to hardest for a person to spot.
public enum Technique: Int, Comparable, CaseIterable, Sendable {
    /// A placed bird rules out its row, column, tree and neighbours.
    case shooed = 0
    /// A rule already has all its birds, so its other cells are empty.
    case satisfied
    /// A rule has exactly as many open cells as it still needs birds.
    case lastPerch
    /// Every open cell of one rule sits inside another rule.
    case confined
    /// A bird here would leave some rule without enough open cells.
    case crowdsOut
    /// Two trees share two rows (or columns), and so on.
    case pair
    case trio
    public static func < (a: Technique, b: Technique) -> Bool { a.rawValue < b.rawValue }

    public var weight: Int {
        switch self {
        case .shooed: return 0
        case .satisfied: return 1
        case .lastPerch: return 1
        case .confined: return 3
        case .crowdsOut: return 5
        case .pair: return 9
        case .trio: return 14
        }
    }
}

public struct Deduction: Sendable {
    public let technique: Technique
    public let place: CellSet
    public let eliminate: CellSet
    /// The rules the reasoning starts from.
    public let because: [Rule]
    /// The rules the conclusion acts on.
    public let affects: [Rule]
}

/// What is known so far. `open` holds the cells that may still take a bird.
public struct Knowledge: Sendable {
    public var birds: CellSet
    public var open: CellSet
    public init(birds: CellSet, open: CellSet) { self.birds = birds; self.open = open }
}

/// Solves by human-style reasoning only. Every step is sound, so a puzzle this finishes has
/// exactly one solution and never needs a guess.
public struct LogicSolver: Sendable {
    public let puzzle: Puzzle
    public let rules: [Rule]
    public let lines: (rows: [Rule], columns: [Rule], trees: [Rule])
    /// Cells a bird in this position rules out.
    public let shadow: [CellSet]

    public init(_ p: Puzzle) {
        puzzle = p
        let n = p.size
        let rows = (0..<n).map { r in Rule(kind: .row(r), cells: CellSet((0..<n).map { r * n + $0 }), need: 1) }
        let cols = (0..<n).map { c in Rule(kind: .column(c), cells: CellSet((0..<n).map { $0 * n + c }), need: 1) }
        var treeCells = [CellSet](repeating: .empty, count: n)
        for (cell, t) in p.trees.enumerated() { treeCells[t].insert(cell) }
        let trees = (0..<n).map { Rule(kind: .tree($0), cells: treeCells[$0], need: 1) }
        let posts = p.posts.enumerated().map { i, post in
            Rule(kind: .post(i), cells: Puzzle.neighbours(of: post.cell, size: n), need: post.count)
        }
        let duets = p.duets.enumerated().map { i, d in Rule(kind: .duet(i), cells: CellSet([d.a, d.b]), need: 1) }
        lines = (rows, cols, trees)
        rules = trees + rows + cols + posts + duets
        shadow = (0..<n * n).map { cell in
            var s = rows[cell / n].cells | cols[cell % n].cells | trees[p.trees[cell]].cells
            s |= Puzzle.neighbours(of: cell, size: n)
            for d in duets where d.cells.contains(cell) { s |= d.cells }
            s.remove(cell)
            return s
        }
    }

    public var start: Knowledge {
        var open = CellSet(0..<puzzle.cellCount)
        for p in puzzle.posts { open.remove(p.cell) }
        return Knowledge(birds: .empty, open: open)
    }

    /// True when the birds satisfy every rule.
    public func isSolved(_ birds: CellSet) -> Bool {
        guard birds.count == puzzle.size else { return false }
        for r in rules where (birds & r.cells).count != r.need { return false }
        for b in birds where !(shadow[b] & birds).isEmpty { return false }
        for p in puzzle.posts where birds.contains(p.cell) { return false }
        return true
    }

    /// Birds that currently break a rule.
    public func conflicts(_ birds: CellSet) -> CellSet {
        var bad = CellSet()
        for b in birds where !(shadow[b] & birds).isEmpty { bad.insert(b) }
        for r in rules { if case .post = r.kind, (birds & r.cells).count > r.need { bad |= birds & r.cells } }
        return bad
    }

    public func nextStep(_ k: Knowledge, upTo limit: Technique = .trio) -> Deduction? {
        for b in k.birds {
            let gone = shadow[b] & k.open
            if !gone.isEmpty {
                return Deduction(technique: .shooed, place: .empty, eliminate: gone, because: [
                    Rule(kind: .row(puzzle.row(b)), cells: CellSet([b]), need: 1)], affects: [])
            }
        }
        // Work out what each rule still needs once, then reuse it below.
        var live: [(rule: Rule, open: CellSet, need: Int)] = []
        live.reserveCapacity(rules.count)
        for r in rules {
            let need = r.need - (k.birds & r.cells).count
            let open = r.cells & k.open
            if need == 0 {
                if limit >= .satisfied, !open.isEmpty {
                    return Deduction(technique: .satisfied, place: .empty, eliminate: open, because: [r], affects: [])
                }
            } else {
                live.append((r, open, need))
            }
        }
        if limit >= .lastPerch {
            for l in live where l.open.count == l.need {
                return Deduction(technique: .lastPerch, place: l.open, eliminate: .empty, because: [l.rule], affects: [])
            }
        }
        if limit >= .confined {
            for a in live {
                for b in live where a.need == b.need && a.rule != b.rule && a.open.isSubset(of: b.open) && a.open != b.open {
                    return Deduction(technique: .confined, place: .empty, eliminate: b.open - a.open, because: [a.rule], affects: [b.rule])
                }
            }
        }
        if limit >= .crowdsOut {
            var best: Deduction?
            for x in k.open {
                let left = k.open - shadow[x]
                for l in live {
                    if (left & l.rule.cells).count < l.need {
                        // `left` keeps x itself, so rules that x belongs to are counted correctly too.
                        let size = l.open.count
                        if best == nil || size < best!.because[0].cells.count {
                            // Gather every cell that starves the same rule, so one hint explains them all.
                            var gone = CellSet()
                            for y in k.open where ((k.open - shadow[y]) & l.rule.cells).count < l.need { gone.insert(y) }
                            best = Deduction(technique: .crowdsOut, place: .empty, eliminate: gone,
                                             because: [Rule(kind: l.rule.kind, cells: l.open, need: l.need)], affects: [])
                        }
                    }
                }
            }
            if let best { return best }
        }
        if limit >= .pair, let d = grouped(k, live: live, size: 2) { return d }
        if limit >= .trio, let d = grouped(k, live: live, size: 3) { return d }
        return nil
    }

    /// `size` trees whose open cells all lie in `size` rows own those rows, and the reverse.
    private func grouped(_ k: Knowledge, live: [(rule: Rule, open: CellSet, need: Int)], size: Int) -> Deduction? {
        func open(_ rs: [Rule]) -> [(rule: Rule, open: CellSet, need: Int)] {
            let kinds = Set(rs.map(\.kind))
            return live.filter { kinds.contains($0.rule.kind) }
        }
        let rows = open(lines.rows), cols = open(lines.columns), trees = open(lines.trees)
        for (owners, spaces) in [(trees, rows), (trees, cols), (rows, trees), (cols, trees)] {
            guard owners.count > size else { continue }
            var pick = Array(0..<size)
            while true {
                var cells = CellSet()
                for i in pick { cells |= owners[i].open }
                let touched = spaces.filter { !($0.open & cells).isEmpty }
                if touched.count == size {
                    var area = CellSet()
                    for t in touched { area |= t.open }
                    let gone = area - cells
                    if !gone.isEmpty {
                        return Deduction(technique: size == 2 ? .pair : .trio, place: .empty, eliminate: gone,
                                         because: pick.map { owners[$0].rule }, affects: touched.map(\.rule))
                    }
                }
                var i = size - 1
                while i >= 0, pick[i] == owners.count - size + i { i -= 1 }
                if i < 0 { break }
                pick[i] += 1
                for j in (i + 1)..<max(size, i + 1) where j < size { pick[j] = pick[j - 1] + 1 }
            }
        }
        return nil
    }

    public struct Report: Sendable {
        public let solved: Bool
        public let hardest: Technique
        public let effort: Int
        public let knowledge: Knowledge
    }

    public func solve(upTo limit: Technique = .trio) -> Report {
        var k = start
        var hardest = Technique.shooed
        var effort = 0
        while k.birds.count < puzzle.size, let d = nextStep(k, upTo: limit) {
            k.birds |= d.place
            k.open -= d.place
            k.open -= d.eliminate
            hardest = max(hardest, d.technique)
            effort += d.technique.weight
        }
        return Report(solved: isSolved(k.birds), hardest: hardest, effort: effort, knowledge: k)
    }
}

/// Exhaustive search. Used by the generator to find rival solutions and by tests as an
/// independent check on the logic solver.
public enum BruteForce {
    public static func solutions(of p: Puzzle, limit: Int) -> [[Int]] {
        let n = p.size
        var found: [[Int]] = []
        var cols = [Int](repeating: -1, count: n)
        var postAt = [Int: Int]()
        for q in p.posts { postAt[q.cell] = q.count }
        func ok() -> Bool {
            let birds = CellSet(cols.enumerated().map { $0.offset * n + $0.element })
            for q in p.posts where (birds & Puzzle.neighbours(of: q.cell, size: n)).count != q.count { return false }
            for d in p.duets where birds.contains(d.a) == birds.contains(d.b) { return false }
            return true
        }
        func go(_ r: Int, _ usedC: Int, _ usedT: Int) {
            if r == n { if ok() { found.append(cols) }; return }
            for c in 0..<n where usedC & (1 << c) == 0 {
                if r > 0, abs(cols[r - 1] - c) < 2 { continue }
                let cell = r * n + c, t = p.trees[cell]
                if usedT & (1 << t) != 0 || postAt[cell] != nil { continue }
                cols[r] = c
                go(r + 1, usedC | 1 << c, usedT | 1 << t)
                if found.count >= limit { return }
            }
        }
        go(0, 0, 0)
        return found
    }
}
