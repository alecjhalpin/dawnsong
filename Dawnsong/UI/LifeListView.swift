import SwiftUI

struct LifeListView: View {
    @Environment(AppModel.self) private var model
    @State private var selected: Species?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let found = model.save.lifeList
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("\(found.count) of \(Species.all.count) birds found")
                        .font(.label(.subheadline)).foregroundStyle(Theme.softInk)
                    ForEach(Habitat.all) { h in
                        section(h.name, h.species.enumerated().map { ($1, "Solve \(Habitat.milestones[$0]) in \(h.name)") }, found)
                    }
                    section("Rare visitors", Species.visitors.map { ($0.species, "Solve \($0.dailies) daily puzzles") }, found)
                }
                .padding(16)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .navigationTitle("Life list")
            .sheet(item: $selected) { SpeciesView(species: $0) }
        }
    }

    private var isLarge: Bool { typeSize.isAccessibilitySize }
    private var row: AnyLayout { isLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10)) }
    private var tile: AnyLayout { isLarge ? AnyLayout(HStackLayout(spacing: 14)) : AnyLayout(VStackLayout(spacing: 6)) }

    private func section(_ title: String, _ birds: [(String, String)], _ found: Set<String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.display(.headline)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            row {
                ForEach(birds, id: \.0) { id, how in
                    let isFound = found.contains(id), s = Species.byID[id]!
                    Button { selected = s } label: {
                        tile {
                            Silhouette(species: id, found: isFound, small: false).frame(height: 88)
                            Text(isFound ? s.name : how).font(.label(.caption, isFound ? .bold : .medium))
                                .foregroundStyle(isFound ? Theme.ink : Theme.softInk)
                                .multilineTextAlignment(isLarge ? .leading : .center).lineLimit(3, reservesSpace: !isLarge).minimumScaleFactor(0.8)
                                .frame(maxWidth: isLarge ? .infinity : nil, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity)
                        .card(padding: 10)
                    }
                    .buttonStyle(PressStyle())
                    .disabled(!isFound)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

struct SpeciesView: View {
    let species: Species
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SingingBird(species: species).frame(width: 230, height: 230).padding(.top, 34)
                Text(species.name).font(.display(.largeTitle)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                Text(species.latin).font(.system(.title3, design: .serif)).italic().foregroundStyle(Theme.softInk)
                Text(species.note).font(.label(.body, .medium)).foregroundStyle(Theme.ink).multilineTextAlignment(.center).padding(.top, 6)
                Text("Tap the bird to hear it. Songs here are musical sketches, not field recordings.")
                    .font(.label(.footnote, .medium)).foregroundStyle(Theme.softInk).multilineTextAlignment(.center)
                Button("Close") { dismiss() }.buttonStyle(MainButtonStyle(color: Theme.pine)).padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
    }
}
