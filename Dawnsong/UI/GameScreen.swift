import StoreKit
import SwiftUI

/// Loads a puzzle and hosts it. Swapping `id` moves on to another board without leaving the screen.
struct GameScreen: View {
    @State var id: LevelID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var session: GameSession?
    @State private var failed = false

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            if let session {
                GameTable(session: session) { next in
                    if model.isAvailable(next) { self.session = nil; id = next } else { dismiss(); model.showsPaywall = true }
                }
                .id(session.id)
            } else if failed {
                VStack(spacing: 16) {
                    Text("This board couldn’t be opened.").font(.label(.headline))
                    Button("Go back") { dismiss() }.buttonStyle(MainButtonStyle())
                }
            } else {
                VStack(spacing: 14) {
                    BirdImage(species: model.habitat(for: id).species[0], pose: .sleep, small: true).frame(width: 120)
                    ProgressView()
                    Text("Finding a fresh board").font(.label(.subheadline)).foregroundStyle(Theme.softInk)
                }
            }
        }
        .task(id: id) { await load() }
    }

    private func load() async {
        let bank = model.bank, wanted = id
        let puzzle: Puzzle?
        if case .endless = wanted {
            puzzle = await Task.detached(priority: .userInitiated) { bank.puzzle(wanted) }.value
        } else {
            puzzle = bank.puzzle(wanted)
        }
        guard let puzzle else { failed = true; return }
        session = GameSession(id: wanted, puzzle: puzzle, saved: model.save.boards[wanted.key], autoMark: model.save.settings.autoMark)
    }
}

struct GameTable: View {
    @Bindable var session: GameSession
    let goTo: (LevelID) -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @State private var singing: Int?
    @State private var chorus = false
    @State private var win: WinSummary?
    @State private var intro: IntroSet?
    @State private var confirmsRestart = false

    private var letters: Bool { model.save.settings.treeLetters }
    private var habitat: Habitat { model.habitat(for: session.id) }
    private var flock: [String] { model.flock(for: session.id, size: session.puzzle.size) }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            ZStack {
                VStack(spacing: 0) {
                    header
                    if wide {
                        HStack(spacing: 28) {
                            board.frame(maxWidth: geo.size.height - 90)
                            VStack(spacing: 18) {
                                Spacer()
                                if let win { panel(win, in: geo.size) } else { footer }
                                Spacer()
                            }
                            .frame(maxWidth: 380)
                        }
                        .padding(.horizontal, 24)
                        .frame(maxHeight: .infinity)
                    } else {
                        // Slides up after a win so the panel leaves the board in view.
                        Spacer(minLength: 8).frame(maxHeight: win == nil ? .infinity : 8)
                        // The footer gets the height it needs, then the board, then the gaps.
                        board.frame(maxWidth: 760).padding(.horizontal, 12).layoutPriority(1)
                        Spacer(minLength: 12)
                        // Keeps its space after a win, but the panel takes its place.
                        footer.frame(maxWidth: 600).padding(.horizontal, 16).padding(.bottom, 10).layoutPriority(2)
                            .opacity(win == nil ? 1 : 0).accessibilityHidden(win != nil)
                    }
                }
                if let win, !wide {
                    VStack { Spacer(); panel(win, in: geo.size) }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 12).padding(.bottom, 10)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(1)
                }
            }
        }
        // Past this size the text would crowd out the board.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(alignment: .top) {
            Scenery(style: habitat.scenery).frame(height: 260)
                .overlay(LinearGradient(colors: [.clear, Theme.paper], startPoint: .init(x: 0.5, y: 0.35), endPoint: .bottom))
                .ignoresSafeArea()
        }
        .task { await keepTime() }
        .onAppear(perform: prepareIntros)
        .onDisappear(perform: store)
        .onChange(of: phase) { _, now in if now != .active { store() } }
        .sheet(item: $intro) { IntroSheet(intros: $0.cards) }
        .confirmationDialog("Clear the whole board?", isPresented: $confirmsRestart, titleVisibility: .visible) {
            Button("Clear board", role: .destructive) { withAnimation { session.restart() } }
        }
    }

    // MARK: Pieces

    private func panel(_ win: WinSummary, in size: CGSize) -> some View {
        WinPanel(summary: win, id: session.id, compact: size.height < 700, replay: { Task { await sing() } }, next: { goTo($0) }, close: { dismiss() })
    }

    private var header: some View {
        HStack {
            circleButton("chevron.left", "Back") { store(); dismiss() }
            Spacer()
            VStack(spacing: 1) {
                Text(model.title(for: session.id)).font(.display(.headline)).foregroundStyle(Theme.ink)
                Text("\(session.puzzle.difficulty.title) · \(clock(session.seconds))")
                    .font(.label(.caption)).monospacedDigit().foregroundStyle(Theme.ink.opacity(0.75))
                    .accessibilityLabel("\(session.puzzle.difficulty.title), \(session.seconds) seconds")
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Theme.card.opacity(0.88), in: Capsule())
            Spacer()
            circleButton("questionmark", "How to play") { intro = IntroSet(cards: Intro.needed(for: session.puzzle)) }
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private func circleButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44).background(Theme.card.opacity(0.88), in: Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }

    private var board: some View {
        BoardView(session: session, flock: flock, letters: letters, singing: singing, chorus: chorus, onTap: tap, onPaint: paint)
            .overlay { if chorus { NoteBurst().allowsHitTesting(false) } }
    }

    @ViewBuilder private var footer: some View {
        if let hint = session.hint {
            hintCard(hint)
        } else {
            VStack(spacing: 14) {
                Text(coaching)
                    .font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 42)
                HStack(spacing: 10) {
                    tool("arrow.uturn.backward", "Undo", enabled: session.canUndo) { withAnimation { session.undo() }; model.sound.effect(.unmark) }
                    tool("lightbulb.fill", hintLabel, enabled: !session.isSolved, prominent: true, action: askForHint)
                    tool("arrow.counterclockwise", "Clear", enabled: !session.isUntouched && !session.isSolved) { confirmsRestart = true }
                }
            }
        }
    }

    private var hintLabel: String { model.hintsLeft.map { "Hint (\($0))" } ?? "Hint" }

    private var coaching: String {
        let placed = session.birds.count, all = session.puzzle.size
        if case .habitat(0, 0) = session.id {
            if session.isUntouched { return "Tap a tile to mark it. Tap again to place a bird." }
            if placed == 0 { return "Tap a marked tile again and a bird lands there." }
        }
        if case .habitat(0, 1) = session.id, session.isUntouched { return "Slide a finger to mark many tiles at once." }
        if !session.conflicts.isEmpty { return "Some birds are too close or share a row, column or tree." }
        return "\(placed) of \(all) birds perched"
    }

    private func tool(_ icon: String, _ label: String, enabled: Bool, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 19, weight: .bold)).frame(height: 22)
                Text(label).font(.label(.caption)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(prominent ? Color.white : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(prominent ? Theme.pine : Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(prominent ? .clear : Theme.line))
            .opacity(enabled ? 1 : 0.45)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
    }

    private func hintCard(_ hint: Hint) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: hint.kind == .mistake ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                    .foregroundStyle(hint.kind == .mistake ? Theme.accent : Theme.gold)
                    .accessibilityHidden(true)
                Text(hint.text).font(.label(.body, .medium)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("hint-text")
            }
            HStack(spacing: 10) {
                Button("I’ll do it") { withAnimation { session.dismissHint() } }
                    .font(.label(.headline)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1.5))
                Button(applyTitle(hint)) { withAnimation { react(to: session.applyHint()) } }
                    .buttonStyle(MainButtonStyle(color: Theme.pine))
                    .accessibilityIdentifier("hint-apply")
            }
        }
        .card()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func applyTitle(_ h: Hint) -> String {
        switch h.kind {
        case .mistake: return "Fix it"
        case .place: return h.place.count == 1 ? "Place bird" : "Place birds"
        case .clear: return "Mark tiles"
        }
    }

    // MARK: Actions

    private func tap(_ cell: Int) {
        guard win == nil, !session.isSolved else { return }
        if session.hint != nil { withAnimation { session.dismissHint() }; return }
        if case let .post(p) = session.tile(cell) { listen(to: p); return }
        react(to: session.tap(cell))
    }

    private func paint(_ cell: Int, _ on: Bool, _ joining: Bool) {
        if session.setMark(cell, on, joining: joining) { model.sound.effect(on ? .mark : .unmark); model.sound.tick() }
    }

    /// Tapping a post chirps as many times as the birds it hears.
    private func listen(to post: ListeningPost) {
        model.sound.tick()
        Task {
            for _ in 0..<post.count {
                model.sound.note(5, volume: 0.5)
                try? await Task.sleep(for: .milliseconds(260))
            }
        }
    }

    private func react(to change: GameSession.Change) {
        switch change {
        case .none: break
        case .marked: model.sound.effect(.mark); model.sound.tick()
        case .cleared, .birdRemoved: model.sound.effect(.unmark); model.sound.tick()
        case let .bird(cell):
            if session.conflicts.contains(cell) { model.sound.effect(.oops); model.sound.warn() }
            else { model.sound.note(session.puzzle.size - 1 - session.puzzle.row(cell)); model.sound.bump() }
        case .solved: Task { await celebrate() }
        }
    }

    private func askForHint() {
        if let left = model.hintsLeft, left <= 0 { model.showsPaywall = true; return }
        withAnimation(.easeOut(duration: 0.25)) { session.showHint(letters: letters) }
        model.sound.effect(.hint)
        if !model.isUnlocked, session.hint?.kind != .mistake { model.save.spendHint(today: model.today) }
    }

    /// The board sings its own melody: columns are time, rows are pitch.
    private func sing() async {
        chorus = false
        for note in session.songOrder {
            singing = note.cell
            model.sound.note(note.note)
            try? await Task.sleep(for: .milliseconds(250))
        }
        singing = nil
        chorus = true
        for note in session.songOrder where note.note % 2 == 0 { model.sound.note(note.note, volume: 0.35) }
    }

    private func celebrate() async {
        model.sound.cheer()
        let previous = model.save.bestSeconds[session.id.key]
        let found = model.save.recordWin(session.id, seconds: session.seconds, today: model.today)
        try? await Task.sleep(for: .milliseconds(350))
        await sing()
        try? await Task.sleep(for: .milliseconds(650))
        if !found.isEmpty { model.sound.effect(.unlock) }
        withAnimation(.spring(duration: 0.5, bounce: 0.25)) {
            win = WinSummary(seconds: session.seconds, hints: session.hintsUsed,
                             isBest: previous.map { session.seconds < $0 } ?? false,
                             newBirds: found, puzzle: session.puzzle)
        }
        // Ask for a rating only at a happy moment, well into the game.
        if !found.isEmpty, model.save.totalSolved >= 20 {
            try? await Task.sleep(for: .seconds(2))
            requestReview()
        }
    }

    private func store() {
        guard !session.isSolved else { return }
        model.save.boards[session.id.key] = session.isUntouched ? nil : session.saved
    }

    private func keepTime() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if phase == .active, intro == nil, !session.isSolved, !Task.isCancelled { session.seconds += 1 }
        }
    }

    private func prepareIntros() {
        let unseen = Intro.needed(for: session.puzzle).filter { !model.save.seenIntros.contains($0.rawValue) }
        if !unseen.isEmpty {
            intro = IntroSet(cards: unseen)
            model.save.seenIntros.formUnion(unseen.map(\.rawValue))
        }
        #if DEBUG
        if Demo.scene == "hint" { session.showHint() }
        if Demo.scene == "win", let last = (session.puzzle.solutionCells - session.birds).first { react(to: session.placeBird(last)) }
        #endif
    }
}

/// Music notes that drift up while the whole flock sings.
struct NoteBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    var body: some View {
        if !reduceMotion {
            TimelineView(.animation) { time in
                Canvas { ctx, size in
                    let t = time.date.timeIntervalSince(start)
                    var random = SeededRandom(seed: 11)
                    for _ in 0..<22 {
                        let x = Double(random.below(1000)) / 1000, delay = Double(random.below(900)) / 1000
                        let speed = 0.35 + Double(random.below(400)) / 1000, tint = Theme.trees[random.below(10)], big = Double(16 + random.below(16))
                        let age = t - delay
                        guard age > 0, age < 2.6 else { continue }
                        var layer = ctx
                        layer.opacity = max(0, 1 - age / 2.6)
                        let px = x * Double(size.width) + sin(age * 3 + x * 9) * 14
                        let py = Double(size.height) * (0.95 - age * speed)
                        let at = CGPoint(x: px, y: py)
                        let note = Text(Image(systemName: "music.note")).font(.system(size: big, weight: .heavy))
                        layer.draw(note.foregroundStyle(Color.white), at: CGPoint(x: at.x + 1.5, y: at.y + 1.5))
                        layer.draw(note.foregroundStyle(tint), at: at)
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }
}
