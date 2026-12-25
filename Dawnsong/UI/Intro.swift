import SwiftUI

/// Rule cards, shown the first time a clue appears and from the help button.
enum Intro: String, CaseIterable, Identifiable {
    case basics, posts, duets
    var id: String { rawValue }

    static func needed(for p: Puzzle) -> [Intro] {
        var out: [Intro] = [.basics]
        if !p.posts.isEmpty { out.append(.posts) }
        if !p.duets.isEmpty { out.append(.duets) }
        return out
    }

    var title: String {
        switch self {
        case .basics: return "Find every bird a perch"
        case .posts: return "Listening posts"
        case .duets: return "Duets"
        }
    }

    var lines: [String] {
        switch self {
        case .basics: return ["Each row, each column and each colored tree holds exactly one bird.", "Birds like their space. They never touch, not even at the corners."]
        case .posts: return ["A post tells you how many birds sit in the eight tiles around it.", "A post can’t hold a bird itself."]
        case .duets: return ["Two linked tiles make a duet. Exactly one of them holds a bird."]
        }
    }
}

/// Carries its cards into the sheet, so the sheet can never open without them.
struct IntroSet: Identifiable, Equatable {
    let cards: [Intro]
    var id: String { cards.map(\.rawValue).joined() }
}

struct IntroSheet: View {
    let intros: [Intro]
    @State private var page = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let intro = intros[min(page, intros.count - 1)]
        ScrollView {
            VStack(spacing: 20) {
                RuleArt(intro: intro).frame(width: 216, height: 216).padding(.top, 28)
                Text(intro.title).font(.display(.title2)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                VStack(spacing: 10) {
                    ForEach(intro.lines, id: \.self) { Text($0) }
                }
                .font(.label(.body, .medium)).foregroundStyle(Theme.softInk).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                Button(page + 1 < intros.count ? "Next" : "Got it") {
                    if page + 1 < intros.count { withAnimation { page += 1 } } else { dismiss() }
                }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("intro-done")
            }
            .padding(.horizontal, 28).padding(.bottom, 20)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper)
        .presentationDetents([.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
    }
}

/// A small worked example for each rule.
struct RuleArt: View {
    let intro: Intro

    private var puzzle: Puzzle {
        let basics = Puzzle(size: 5, trees: [0, 0, 3, 3, 3, 0, 1, 1, 3, 3, 1, 1, 1, 1, 7, 8, 8, 1, 7, 7, 8, 8, 8, 7, 7], solution: [1, 3, 0, 2, 4])
        switch intro {
        case .basics: return basics
        case .posts: return Puzzle(size: 5, trees: basics.trees, posts: [.init(cell: 7, count: 2)], solution: basics.solution)
        case .duets: return Puzzle(size: 5, trees: basics.trees, duets: [Duet(8, 16)], solution: basics.solution)
        }
    }

    private var birds: [(Int, String)] {
        switch intro {
        case .basics: return [(8, "robin")]
        case .posts: return [(1, "bluejay"), (13, "nuthatch")]
        case .duets: return [(8, "bluebird")]
        }
    }

    private var crosses: [Int] {
        switch intro {
        case .basics: return [2, 3, 4, 5, 6, 7, 9, 12, 13, 14, 18, 23]
        case .posts: return [2, 3, 6, 8, 11, 12]
        case .duets: return [16]
        }
    }

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / 5
            let p = puzzle
            ZStack(alignment: .topLeading) {
                BoardArt(puzzle: p)
                ForEach(crosses, id: \.self) { c in
                    Image(systemName: "xmark").font(.system(size: s * 0.27, weight: .bold, design: .rounded)).foregroundStyle(Color.black.opacity(0.4))
                        .frame(width: s, height: s).offset(x: CGFloat(c % 5) * s, y: CGFloat(c / 5) * s)
                }
                ForEach(p.posts, id: \.self) { q in
                    PostTile(count: q.count, heard: q.count, size: s).frame(width: s, height: s).offset(x: CGFloat(q.cell % 5) * s, y: CGFloat(q.cell / 5) * s)
                }
                ForEach(birds, id: \.0) { c, b in
                    BirdTile(species: b, size: s).frame(width: s, height: s).offset(x: CGFloat(c % 5) * s, y: CGFloat(c / 5) * s)
                }
                ForEach(p.duets.flatMap { [$0.a, $0.b] }, id: \.self) { c in
                    DuetBadge(index: 0, size: s * 0.34).frame(width: s, height: s, alignment: .topTrailing).offset(x: CGFloat(c % 5) * s, y: CGFloat(c / 5) * s)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
