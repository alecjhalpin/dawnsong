import SwiftUI

/// The interactive board. Drawing that never changes sits in one canvas. Birds, marks and clues are views on top.
struct BoardView: View {
    let session: GameSession
    let flock: [String]
    var letters = false
    var singing: Int?
    var chorus = false
    let onTap: (Int) -> Void
    let onPaint: (Int, Bool, Bool) -> Void

    @State private var startCell: Int?
    @State private var lastCell: Int?
    @State private var paintOn: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var n: Int { session.puzzle.size }

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / CGFloat(n)
            ZStack(alignment: .topLeading) {
                BoardArt(puzzle: session.puzzle, letters: letters).shadow(color: .black.opacity(0.14), radius: 14, y: 6)
                if let hint = session.hint { hintLayer(hint, cell) }
                marksLayer(cell)
                cluesLayer(cell)
                birdsLayer(cell)
                duetBadges(cell)
                accessibilityLayer(cell)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .gesture(drag(cell))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("board")
    }

    // MARK: Input

    private func cellAt(_ p: CGPoint, _ size: CGFloat) -> Int? {
        let c = Int(floor(p.x / size)), r = Int(floor(p.y / size))
        guard (0..<n).contains(c), (0..<n).contains(r) else { return nil }
        return r * n + c
    }

    /// A touch that stays on one tile is a tap. Sliding on to other tiles marks or clears them.
    private func drag(_ size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                guard let now = cellAt(v.location, size) else { return }
                if startCell == nil {
                    startCell = cellAt(v.startLocation, size); lastCell = startCell
                }
                guard now != lastCell, let start = startCell else { return }
                lastCell = now
                if paintOn == nil {
                    let on = session.tile(start) != .marked
                    paintOn = on
                    onPaint(start, on, false)
                }
                onPaint(now, paintOn ?? true, true)
            }
            .onEnded { v in
                if paintOn == nil, let c = startCell ?? cellAt(v.startLocation, size) { onTap(c) }
                startCell = nil; lastCell = nil; paintOn = nil
            }
    }

    // MARK: Layers

    private func place<V: View>(_ cell: Int, _ size: CGFloat, @ViewBuilder _ content: () -> V) -> some View {
        content()
            .frame(width: size, height: size)
            .offset(x: CGFloat(cell % n) * size, y: CGFloat(cell / n) * size)
    }

    private func marksLayer(_ size: CGFloat) -> some View {
        let auto = session.autoMarks - session.marks
        let postCells = CellSet(session.puzzle.posts.map(\.cell))
        return ZStack(alignment: .topLeading) {
            ForEach(Array(auto - postCells), id: \.self) { c in
                place(c, size) { Circle().fill(Color.black.opacity(0.17)).frame(width: size * 0.15) }
            }
            ForEach(Array(session.marks), id: \.self) { c in
                place(c, size) {
                    Image(systemName: "xmark")
                        .font(.system(size: size * 0.27, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.black.opacity(0.38))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func cluesLayer(_ size: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(session.puzzle.posts, id: \.self) { post in
                place(post.cell, size) { PostTile(count: post.count, heard: session.heard(by: post), size: size) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func birdsLayer(_ size: CGFloat) -> some View {
        let bad = session.conflicts
        return ZStack(alignment: .topLeading) {
            ForEach(Array(session.birds), id: \.self) { c in
                place(c, size) {
                    BirdTile(species: flock[session.puzzle.trees[c]], sings: chorus || singing == c, wrong: bad.contains(c), size: size)
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.2).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.32, bounce: 0.45), value: session.birds)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func duetBadges(_ size: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(session.puzzle.duets.enumerated()), id: \.offset) { i, d in
                ForEach([d.a, d.b], id: \.self) { c in
                    place(c, size) {
                        DuetBadge(index: i, size: size * 0.34)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .padding(size * 0.04)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func hintLayer(_ h: Hint, _ size: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.26)
            ForEach(Array(h.focus | h.place | h.clear), id: \.self) { c in
                place(c, size) {
                    ZStack {
                        Rectangle().fill(Theme.trees[session.puzzle.trees[c]])
                        if h.focus.contains(c) { Rectangle().fill(Color.white.opacity(0.35)) }
                        RoundedRectangle(cornerRadius: size * 0.16)
                            .strokeBorder(h.clear.contains(c) ? Theme.button : Theme.gold, lineWidth: max(2, size * 0.06))
                            .padding(size * 0.04)
                        if h.clear.contains(c), h.kind == .clear {
                            Image(systemName: "xmark").font(.system(size: size * 0.4, weight: .heavy)).foregroundStyle(Theme.button)
                        }
                        if h.place.contains(c) {
                            BirdImage(species: flock[session.puzzle.trees[c]], small: true).padding(size * 0.08).opacity(0.55)
                        }
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transition(.opacity)
    }

    /// One readable element per tile, laid out over the board so VoiceOver can move by row and column.
    private func accessibilityLayer(_ size: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<session.puzzle.cellCount, id: \.self) { c in
                place(c, size) {
                    Color.clear
                        .accessibilityElement()
                        .accessibilityLabel(describe(c))
                        .accessibilityIdentifier("tile-\(c)")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { onTap(c) }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func describe(_ c: Int) -> String {
        let p = session.puzzle
        var parts = ["Row \(p.row(c) + 1), column \(p.column(c) + 1)", "\(HintWriter.treeNames[p.trees[c]]) tree"]
        switch session.tile(c) {
        case .empty: parts.append("empty")
        case .marked: parts.append("marked")
        case .autoMarked: parts.append("ruled out")
        case .bird: parts.append(session.conflicts.contains(c) ? "bird, breaks a rule" : "bird")
        case let .post(post): parts.append("listening post, hears \(post.count), now \(session.heard(by: post))")
        }
        if let i = p.duetIndex(at: c) {
            let d = p.duets[i], other = d.a == c ? d.b : d.a
            parts.append("duet with row \(p.row(other) + 1), column \(p.column(other) + 1)")
        }
        return parts.joined(separator: ", ")
    }
}

/// Tree colors, borders, duet links and optional letters.
struct BoardArt: View, Equatable {
    let puzzle: Puzzle
    var letters = false

    var body: some View {
        Canvas { ctx, size in
            let n = puzzle.size, s = size.width / CGFloat(n)
            func rect(_ c: Int) -> CGRect { CGRect(x: CGFloat(c % n) * s, y: CGFloat(c / n) * s, width: s, height: s) }
            func mid(_ c: Int) -> CGPoint { CGPoint(x: rect(c).midX, y: rect(c).midY) }
            for c in 0..<puzzle.cellCount {
                ctx.fill(Path(rect(c).insetBy(dx: -0.25, dy: -0.25)), with: .color(Theme.trees[puzzle.trees[c]]))
            }
            var thin = Path(), thick = Path()
            for r in 0..<n {
                for c in 0..<n {
                    let here = puzzle.trees[r * n + c], x = CGFloat(c) * s, y = CGFloat(r) * s
                    if c + 1 < n {
                        let line = Path { $0.move(to: .init(x: x + s, y: y)); $0.addLine(to: .init(x: x + s, y: y + s)) }
                        if puzzle.trees[r * n + c + 1] == here { thin.addPath(line) } else { thick.addPath(line) }
                    }
                    if r + 1 < n {
                        let line = Path { $0.move(to: .init(x: x, y: y + s)); $0.addLine(to: .init(x: x + s, y: y + s)) }
                        if puzzle.trees[(r + 1) * n + c] == here { thin.addPath(line) } else { thick.addPath(line) }
                    }
                }
            }
            ctx.stroke(thin, with: .color(.white.opacity(0.42)), lineWidth: 1)
            ctx.stroke(thick, with: .color(Color(hex: 0x20343A).opacity(0.85)), style: StrokeStyle(lineWidth: max(2, s * 0.05), lineCap: .round))
            for d in puzzle.duets {
                let link = Path { $0.move(to: mid(d.a)); $0.addLine(to: mid(d.b)) }
                ctx.stroke(link, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: s * 0.09, lineCap: .round))
                ctx.stroke(link, with: .color(Color(hex: 0x6A3FA0)), style: StrokeStyle(lineWidth: s * 0.045, lineCap: .round, dash: [s * 0.02, s * 0.12]))
            }
            if letters {
                for c in 0..<puzzle.cellCount {
                    let t = Text(HintWriter.treeLetters[puzzle.trees[c]]).font(.system(size: s * 0.2, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.black.opacity(0.5))
                    ctx.draw(t, at: CGPoint(x: rect(c).minX + s * 0.16, y: rect(c).minY + s * 0.17))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color(hex: 0x20343A).opacity(0.85), lineWidth: 3))
        .accessibilityHidden(true)
    }
}

struct BirdTile: View {
    let species: String
    var sings = false
    var wrong = false
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if wrong {
                RoundedRectangle(cornerRadius: size * 0.2).fill(Theme.button.opacity(0.85)).padding(size * 0.05)
            }
            BirdImage(species: species, pose: sings ? .sing : .idle, small: size < 90)
                .padding(size * 0.03)
                .scaleEffect(sings && !reduceMotion ? 1.36 : 1.2)
                .offset(y: sings && !reduceMotion ? -size * 0.07 : 0)
        }
        .animation(.spring(duration: 0.24, bounce: 0.5), value: sings)
        .animation(.easeOut(duration: 0.15), value: wrong)
    }
}

/// A wooden post with the number of birds it can hear.
struct PostTile: View {
    let count: Int
    let heard: Int
    let size: CGFloat
    private var tone: Color { heard > count ? Theme.button : heard == count && count > 0 ? Theme.pine : Color(hex: 0x4A3A30) }

    var body: some View {
        ZStack {
            Circle().fill(tone)
            Circle().strokeBorder(Color(hex: 0xFFF6E0), lineWidth: max(1.5, size * 0.045))
            Text("\(count)")
                .font(.system(size: size * 0.42, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(hex: 0xFFF6E0))
        }
        .padding(size * 0.12)
        .overlay {
            // Sound waves either side, so a post never reads as a plain number.
            HStack {
                Image(systemName: "chevron.compact.left")
                Spacer()
                Image(systemName: "chevron.compact.right")
            }
            .font(.system(size: size * 0.24, weight: .black))
            .foregroundStyle(tone)
            .padding(.horizontal, size * 0.005)
        }
        .animation(.easeOut(duration: 0.2), value: heard)
    }
}

struct DuetBadge: View {
    let index: Int
    let size: CGFloat
    var body: some View {
        Image(systemName: index == 0 ? "music.note" : "music.quarternote.3")
            .font(.system(size: size * 0.6, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color(hex: 0x6A3FA0), in: Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 1))
    }
}
