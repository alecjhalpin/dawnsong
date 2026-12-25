import Foundation

/// A single explained step, ready to show on the board.
struct Hint: Equatable {
    enum Kind: Equatable { case mistake, place, clear }
    let kind: Kind
    let text: String
    /// Tiles the reasoning looks at.
    let focus: CellSet
    /// Tiles that should get a bird.
    let place: CellSet
    /// Tiles that turn out to be empty, or wrong marks and birds to remove.
    let clear: CellSet
}

enum HintWriter {
    static let treeNames = ["amber", "coral", "cream", "green", "lime", "teal", "yellow", "blue", "pink", "violet"]
    static let treeLetters = Array("ABCDEFGHIJ").map(String.init)

    static func tree(_ t: Int, letters: Bool = false) -> String {
        letters ? "\(treeNames[t]) (\(treeLetters[t]))" : treeNames[t]
    }

    static func list(_ parts: [String]) -> String {
        guard parts.count > 1 else { return parts.first ?? "" }
        return parts.dropLast().joined(separator: ", ") + " and " + parts.last!
    }

    /// Names a group of rules of one kind, for example "rows 2 and 3" or "the amber and pink trees".
    static func name(_ rules: [Rule], letters: Bool) -> String {
        var rows: [Int] = [], cols: [Int] = [], trees: [Int] = [], posts = 0, duets = 0
        for r in rules {
            switch r.kind {
            case let .row(i): rows.append(i + 1)
            case let .column(i): cols.append(i + 1)
            case let .tree(t): trees.append(t)
            case .post: posts += 1
            case .duet: duets += 1
            }
        }
        if !rows.isEmpty { return (rows.count == 1 ? "row " : "rows ") + list(rows.sorted().map(String.init)) }
        if !cols.isEmpty { return (cols.count == 1 ? "column " : "columns ") + list(cols.sorted().map(String.init)) }
        if !trees.isEmpty { return "the " + list(trees.sorted().map { tree($0, letters: letters) }) + (trees.count == 1 ? " tree" : " trees") }
        return posts > 0 ? "this listening post" : "this duet"
    }

    static func capital(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    static func write(_ d: Deduction, solver: LogicSolver, letters: Bool) -> Hint {
        let open = d.because.reduce(CellSet.empty) { $0 | $1.cells }
        var focus = open
        for r in d.because {
            if case let .post(i) = r.kind { focus.insert(solver.puzzle.posts[i].cell) }
        }
        let first = d.because[0]
        let who = name(d.because, letters: letters)
        let text: String
        switch d.technique {
        case .shooed:
            text = "This bird rules out its row, its column, its tree and every tile it touches."
        case .satisfied:
            switch first.kind {
            case .post where first.need == 0: text = "This listening post hears no birds, so every tile around it is empty."
            case .post: text = "This listening post already hears all its birds, so the other tiles around it are empty."
            case .duet: text = "One half of this duet is singing, so the other half is empty."
            default: text = "\(capital(who)) already has its bird."
            }
        case .lastPerch:
            switch first.kind {
            case .post: text = d.place.count == 1
                ? "This listening post needs one more bird, and only one tile around it is open."
                : "This listening post needs \(d.place.count) more birds, and only \(d.place.count) tiles around it are open."
            case .duet: text = "Only one half of this duet is still open, so a bird perches there."
            default: text = "\(capital(who)) has just one open tile left. A bird must perch there."
            }
        case .confined:
            let where_ = name(d.affects, letters: letters)
            if case .post = first.kind {
                text = "The birds this listening post hears all fall in \(where_), so the rest of \(where_) is empty."
            } else if case .post = d.affects[0].kind {
                text = "Every open tile in \(who) touches this listening post. That covers what it hears, so its other tiles are empty."
            } else {
                text = "Every open tile in \(who) is also in \(where_), so the rest of \(where_) is empty."
            }
        case .crowdsOut:
            let spot = d.eliminate.count == 1 ? "the crossed tile" : "any crossed tile"
            switch first.kind {
            case .post: text = "A bird on \(spot) would leave this listening post without enough birds to hear."
            case .duet: text = "A bird on \(spot) would silence both halves of this duet."
            default: text = "A bird on \(spot) would leave \(who) with nowhere to perch."
            }
        case .pair, .trio:
            let spaces = name(d.affects, letters: letters)
            let all = d.technique == .pair ? "both" : "all three"
            if case .tree = first.kind {
                text = "\(capital(who)) only fit in \(spaces). They fill \(all), so every other tile there is empty."
            } else {
                text = "\(capital(who)) only have open tiles in \(spaces). Those trees must perch there, so their other tiles are empty."
            }
        }
        for r in d.affects { if case let .post(i) = r.kind { focus.insert(solver.puzzle.posts[i].cell) } }
        return Hint(kind: d.place.isEmpty ? .clear : .place, text: text, focus: focus, place: d.place, clear: d.eliminate)
    }
}
