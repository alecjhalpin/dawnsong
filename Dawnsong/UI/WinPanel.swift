import SwiftUI

struct WinSummary {
    let seconds: Int
    let hints: Int
    let isBest: Bool
    let newBirds: [String]
    let puzzle: Puzzle
}

struct WinPanel: View {
    let summary: WinSummary
    let id: LevelID
    /// Short screens drop the headline so the board stays in view.
    var compact = false
    let replay: () -> Void
    let next: (LevelID) -> Void
    let close: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: compact ? 10 : 16) {
                if let bird = summary.newBirds.first.flatMap({ Species.byID[$0] }) {
                    VStack(spacing: 6) {
                        SingingBird(species: bird).frame(width: compact ? 88 : 120, height: compact ? 88 : 120)
                        Text("New on your life list").font(.label(.subheadline)).foregroundStyle(Theme.accent)
                        Text(bird.name).font(.display(.title2)).foregroundStyle(Theme.ink)
                    }
                } else if !compact {
                    Text(headline).font(.display(.title2)).foregroundStyle(Theme.ink)
                }
                HStack(spacing: 10) {
                    fact("clock", clock(summary.seconds), summary.isBest ? "New best" : "Time")
                    fact("lightbulb", "\(summary.hints)", summary.hints == 1 ? "Hint" : "Hints")
                    if case .daily = id { fact("sunrise.fill", "\(model.save.streak(today: model.today))", "Day streak") }
                }
                mainButton
                HStack(spacing: 24) {
                    Button { replay() } label: { Label("Sing again", systemImage: "music.note") }
                    ShareLink(item: shareText) { Label("Share", systemImage: "square.and.arrow.up") }
                    if hasNext { Button("Done", action: close) }
                }
                .font(.label(.subheadline)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, compact ? 16 : 22).padding(.top, compact ? 16 : 22).padding(.bottom, compact ? 4 : 10)
            .frame(maxWidth: 520)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .compositingGroup()
            .shadow(color: .black.opacity(0.22), radius: 26, y: 8)
            .padding(.horizontal, 12).padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
    }

    private var headline: String {
        if summary.hints == 0, summary.puzzle.difficulty >= .tricky { return "A flawless chorus" }
        return ["Every bird has a perch", "What a chorus", "The whole flock is singing"][summary.seconds % 3]
    }

    private var following: LevelID? {
        if case let .endless(d, _) = id { return model.makeEndless(d) }
        return model.next(after: id)
    }
    private var hasNext: Bool { if case .daily = id { return false } else { return following != nil } }

    @ViewBuilder private var mainButton: some View {
        if hasNext, let following {
            Button { next(following) } label: { Text(label(for: following)).frame(maxWidth: .infinity) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("win-next")
        } else {
            Button(action: close) { Text("Done").frame(maxWidth: .infinity) }.buttonStyle(MainButtonStyle())
        }
    }

    private func label(for n: LevelID) -> String {
        if case let .habitat(h, _) = n, case let .habitat(now, _) = id, h != now { return "On to the \(Habitat.all[h].name)" }
        return "Next board"
    }

    private func fact(_ icon: String, _ value: String, _ name: String) -> some View {
        VStack(spacing: 2) {
            Label(value, systemImage: icon).font(.label(.headline, .bold)).monospacedDigit().foregroundStyle(Theme.ink)
            Text(name).font(.label(.caption, .medium)).foregroundStyle(Theme.softInk)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Never gives the answer away.
    private var shareText: String {
        let notes = summary.hints == 0 ? "no hints" : summary.hints == 1 ? "1 hint" : "\(summary.hints) hints"
        let streak = model.save.streak(today: model.today)
        if case .daily = id {
            return "Dawnsong, \(model.title(for: id)) 🐦\n\(clock(summary.seconds)), \(notes)" + (streak > 1 ? "\n🌅 \(streak)-day streak" : "")
        }
        return "Dawnsong, \(model.title(for: id)) 🐦\n\(clock(summary.seconds)), \(notes)"
    }
}
