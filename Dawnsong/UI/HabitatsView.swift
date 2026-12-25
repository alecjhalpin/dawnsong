import SwiftUI

struct HabitatsView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320, maximum: 520), spacing: 16)], spacing: 16) {
                    ForEach(Habitat.all) { h in
                        if h.isFree || model.isUnlocked {
                            NavigationLink(value: h) { HabitatCard(habitat: h) }.buttonStyle(PressStyle())
                        } else {
                            Button { model.showsPaywall = true } label: { HabitatCard(habitat: h, locked: true) }.buttonStyle(PressStyle())
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.paper)
            .navigationTitle("Habitats")
            .navigationDestination(for: Habitat.self) { HabitatView(habitat: $0) }
        }
    }
}

struct HabitatCard: View {
    let habitat: Habitat
    var locked = false
    @Environment(AppModel.self) private var model

    var body: some View {
        let done = model.save.solvedCount(habitat.id)
        VStack(spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                Scenery(style: habitat.scenery)
                HStack(spacing: -10) {
                    ForEach(Array(habitat.species.enumerated()), id: \.offset) { i, s in
                        let found = done >= Habitat.milestones[i]
                        Silhouette(species: s, found: found, tone: Color(hex: 0x14262C).opacity(0.55)).frame(width: 58, height: 58)
                    }
                }
                .padding(10)
            }
            .frame(height: 118)
            .clipped()
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(habitat.name).font(.display(.title3)).foregroundStyle(Theme.ink)
                    Text(habitat.tagline).font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                }
                Spacer()
                if locked {
                    Image(systemName: "lock.fill").foregroundStyle(Theme.softInk).accessibilityLabel("Locked")
                } else {
                    Text("\(done)/\(Habitat.levelCount)").font(.label(.headline)).monospacedDigit().foregroundStyle(done == Habitat.levelCount ? Theme.accent : Theme.ink)
                }
            }
            .padding(14)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.line))
        .accessibilityElement(children: .combine)
    }
}

/// A found bird in full color, or its outline until then.
struct Silhouette: View {
    let species: String
    let found: Bool
    var tone = Theme.softInk.opacity(0.35)
    var small = true
    var body: some View {
        if found {
            BirdImage(species: species, small: small)
        } else {
            Image("\(species)-idle\(small ? "-small" : "")").renderingMode(.template).resizable().scaledToFit().foregroundStyle(tone).accessibilityHidden(true)
        }
    }
}

struct HabitatView: View {
    let habitat: Habitat
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let next = model.save.nextLevel(in: habitat.id)
        ScrollView {
            VStack(spacing: 18) {
                birds
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 58, maximum: 84), spacing: 10)], spacing: 10) {
                    ForEach(0..<Habitat.levelCount, id: \.self) { l in level(l, isNext: l == next) }
                }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper)
        .navigationTitle(habitat.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var birds: some View {
        let done = model.save.solvedCount(habitat.id)
        let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 8))
        return row {
            ForEach(Array(habitat.species.enumerated()), id: \.offset) { i, s in
                let need = Habitat.milestones[i], found = done >= need
                VStack(spacing: 4) {
                    Silhouette(species: s, found: found, small: false).frame(height: 84)
                    Text(found ? Species.byID[s]!.name : "\(need - done) to go")
                        .font(.label(.caption)).foregroundStyle(found ? Theme.ink : Theme.softInk)
                        .multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }

    private func level(_ l: Int, isNext: Bool) -> some View {
        let id = LevelID.habitat(habitat.id, l)
        let done = model.save.solved[habitat.id]?.contains(l) ?? false
        let open = model.save.isOpen(habitat.id, l), started = model.save.boards[id.key] != nil
        return Button { model.open(id) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(done ? Theme.trees[3].opacity(0.75) : Theme.card)
                RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(isNext ? Theme.accent : Theme.line, lineWidth: isNext ? 2.5 : 1)
                VStack(spacing: 2) {
                    Text("\(l + 1)").font(.label(.headline, .bold)).foregroundStyle(Theme.ink)
                    if done { Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy)).foregroundStyle(Theme.ink) }
                    else if started { Circle().fill(Theme.gold).frame(width: 7, height: 7) }
                }
            }
            .frame(height: 58)
            .opacity(open ? 1 : 0.4)
        }
        .buttonStyle(PressStyle())
        .disabled(!open)
        .accessibilityLabel("Board \(l + 1), \(done ? "solved" : open ? (started ? "in progress" : "open") : "locked")")
    }
}
