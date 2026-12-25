import Foundation
import Observation

/// One puzzle being played. Holds no UI, so all of its rules can be tested directly.
@Observable
final class GameSession {
    enum Tile: Equatable { case empty, marked, autoMarked, bird, post(ListeningPost) }
    enum Change: Equatable { case none, marked, cleared, bird(Int), birdRemoved, solved }

    let id: LevelID
    let puzzle: Puzzle
    @ObservationIgnored let solver: LogicSolver

    private(set) var birds: CellSet
    private(set) var marks: CellSet
    private(set) var hintsUsed: Int
    var seconds: Int
    var autoMark: Bool { didSet { hint = nil } }
    private(set) var hint: Hint?
    private(set) var isSolved = false
    private var undoStack: [(CellSet, CellSet)] = []

    init(id: LevelID, puzzle: Puzzle, saved: SavedBoard? = nil, autoMark: Bool = true) {
        self.id = id
        self.puzzle = puzzle
        self.autoMark = autoMark
        solver = LogicSolver(puzzle)
        let inside = { (c: Int) in (0..<puzzle.cellCount).contains(c) && puzzle.post(at: c) == nil }
        birds = CellSet((saved?.birds ?? []).filter(inside))
        marks = CellSet((saved?.marks ?? []).filter(inside)) - CellSet((saved?.birds ?? []).filter(inside))
        seconds = saved?.seconds ?? 0
        hintsUsed = saved?.hints ?? 0
    }

    var saved: SavedBoard { SavedBoard(birds: Array(birds), marks: Array(marks), seconds: seconds, hints: hintsUsed) }
    var isUntouched: Bool { birds.isEmpty && marks.isEmpty }
    var canUndo: Bool { !undoStack.isEmpty && !isSolved }
    var conflicts: CellSet { solver.conflicts(birds) }

    /// Tiles ruled out by the birds on the board.
    var autoMarks: CellSet {
        guard autoMark else { return .empty }
        return birds.reduce(CellSet.empty) { $0 | solver.shadow[$1] } - birds
    }

    func tile(_ cell: Int) -> Tile {
        if let p = puzzle.post(at: cell) { return .post(p) }
        if birds.contains(cell) { return .bird }
        if marks.contains(cell) { return .marked }
        if autoMarks.contains(cell) { return .autoMarked }
        return .empty
    }

    /// Birds a listening post can hear right now.
    func heard(by post: ListeningPost) -> Int { (birds & Puzzle.neighbours(of: post.cell, size: puzzle.size)).count }

    // MARK: Moves

    private func remember() {
        undoStack.append((birds, marks))
        if undoStack.count > 200 { undoStack.removeFirst() }
    }

    /// Empty, then marked, then bird, then empty again.
    @discardableResult
    func tap(_ cell: Int) -> Change {
        guard !isSolved else { return .none }
        switch tile(cell) {
        case .post: return .none
        case .empty: return setMark(cell, true) ? .marked : .none
        case .marked, .autoMarked: return placeBird(cell)
        case .bird:
            remember(); hint = nil
            birds.remove(cell)
            return .birdRemoved
        }
    }

    @discardableResult
    func placeBird(_ cell: Int) -> Change {
        guard !isSolved, puzzle.post(at: cell) == nil, !birds.contains(cell) else { return .none }
        remember(); hint = nil
        marks.remove(cell)
        birds.insert(cell)
        if solver.isSolved(birds) { isSolved = true; return .solved }
        return .bird(cell)
    }

    /// Used by dragging. Returns true when the tile changed.
    @discardableResult
    func setMark(_ cell: Int, _ on: Bool, joining: Bool = false) -> Bool {
        guard !isSolved, puzzle.post(at: cell) == nil, !birds.contains(cell), marks.contains(cell) != on else { return false }
        if !joining { remember() }
        hint = nil
        if on { marks.insert(cell) } else { marks.remove(cell) }
        return true
    }

    func undo() {
        guard !isSolved, let (b, m) = undoStack.popLast() else { return }
        birds = b; marks = m; hint = nil
    }

    func restart() {
        guard !isUntouched || isSolved else { return }
        if !isSolved { remember() } else { undoStack = []; seconds = 0; hintsUsed = 0 }
        birds = .empty; marks = .empty; hint = nil; isSolved = false
    }

    // MARK: Hints

    func findHint(letters: Bool = false) -> Hint {
        let answer = puzzle.solutionCells
        let wrong = birds - answer
        if let b = wrong.first {
            return Hint(kind: .mistake, text: wrong.count == 1 ? "This bird is on the wrong perch." : "These birds are on the wrong perch.",
                        focus: wrong, place: .empty, clear: wrong.count == 1 ? CellSet([b]) : wrong)
        }
        let blocked = marks & answer
        if !blocked.isEmpty {
            return Hint(kind: .mistake, text: blocked.count == 1 ? "A bird could still perch on this marked tile." : "Birds could still perch on these marked tiles.",
                        focus: blocked, place: .empty, clear: blocked)
        }
        var k = solver.start
        k.birds = birds
        k.open = k.open - birds - marks - autoMarks
        if let d = solver.nextStep(k) {
            if d.technique == .shooed, let b = birds.first(where: { !(solver.shadow[$0] & k.open).isEmpty }) {
                var h = HintWriter.write(d, solver: solver, letters: letters)
                h = Hint(kind: h.kind, text: h.text, focus: CellSet([b]), place: h.place, clear: h.clear)
                return h
            }
            return HintWriter.write(d, solver: solver, letters: letters)
        }
        // The solver can always continue from a correct position. This only guards against a surprise.
        let next = CellSet([(answer - birds).first ?? answer.first!])
        return Hint(kind: .place, text: "A bird perches here.", focus: next, place: next, clear: .empty)
    }

    func showHint(letters: Bool = false) {
        guard !isSolved, hint == nil else { return }
        hint = findHint(letters: letters)
        hintsUsed += 1
    }

    func dismissHint() { hint = nil }

    /// Carries out the hint on the board.
    @discardableResult
    func applyHint() -> Change {
        guard let h = hint, !isSolved else { return .none }
        remember(); hint = nil
        switch h.kind {
        case .mistake:
            birds -= h.clear
            marks -= h.clear
            return .cleared
        case .clear:
            marks |= h.clear
            return .marked
        case .place:
            marks -= h.place
            birds |= h.place
            if solver.isSolved(birds) { isSolved = true; return .solved }
            return .bird(h.place.first!)
        }
    }

    /// The bird in each column from left to right: the order they sing when the board is solved.
    var songOrder: [(column: Int, cell: Int, note: Int)] {
        puzzle.solutionCells.map { (puzzle.column($0), $0, puzzle.size - 1 - puzzle.row($0)) }.sorted { $0.0 < $1.0 }
    }
}
