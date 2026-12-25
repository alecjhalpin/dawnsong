import SwiftUI

enum Links {
    static let site = "https://alecjhalpin.github.io/dawnsong"
    static let privacy = URL(string: site + "/privacy.html")!
    static let support = URL(string: site + "/support.html")!
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

struct PaywallView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var restoreMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                VStack(alignment: .leading, spacing: 14) {
                    if !model.isUnlocked {
                        VStack(spacing: 6) {
                            Text("Unlock the Full Flock").font(.display(.title)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                            Text("One payment. No ads and no subscription.").font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 4)
                    }
                    line("map.fill", "Five more habitats", "225 boards, from the Marsh to the High Canopy")
                    line("music.note", "Duets", "A new kind of clue that starts in the Meadow")
                    line("infinity", "Endless boards", "Fresh puzzles at four difficulties")
                    line("lightbulb.fill", "Unlimited hints", "Each one explains the reasoning")
                    line("calendar", "Past daily puzzles", "Catch up on any day you missed")
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 560)
            }
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity)
        }
        // Pinned, so the price and button never sit below the fold.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                purchase
                HStack(spacing: 18) {
                    Button("Restore purchase") { Task { restoreMessage = await model.store.restore() ? "Your purchase is back." : "No past purchase was found for this Apple Account." } }
                    Link("Privacy", destination: Links.privacy)
                    Link("Terms", destination: Links.terms)
                }
                .font(.label(.footnote)).foregroundStyle(Theme.softInk).lineLimit(1).minimumScaleFactor(0.7)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, 24).padding(.top, 14)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .background(Theme.paper.shadow(.drop(color: .black.opacity(0.08), radius: 10, y: -3)))
        }
        .background(Theme.paper)
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44).background(Theme.card.opacity(0.9), in: Circle())
            }
            .accessibilityLabel("Close").padding(12)
        }
        .task { await model.store.loadProduct() }
        .onChange(of: model.isUnlocked) { _, now in if now { model.sound.effect(.unlock) } }
        .alert(restoreMessage ?? "", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) { Button("OK") {} }
    }

    private var header: some View {
        ZStack(alignment: .bottom) {
            Scenery(style: Habitat.all[7].scenery)
            HStack(spacing: -22) {
                ForEach(["bluebird", "painted", "kingfisher", "tanager"], id: \.self) { BirdImage(species: $0, pose: .sing).frame(width: 104, height: 104) }
            }
            .padding(.bottom, 12)
        }
        .frame(height: 206)
        .clipped()
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.paper).frame(height: 1) }
    }

    @ViewBuilder private var purchase: some View {
        VStack(spacing: 10) {
            if model.isUnlocked {
                Text("The Full Flock is yours").font(.display(.title2)).foregroundStyle(Theme.ink)
                Text("Thank you for supporting a small game.").font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                Button { dismiss() } label: { Text("Start exploring").frame(maxWidth: .infinity) }.buttonStyle(MainButtonStyle())
            } else {
                switch model.store.phase {
                case .unavailable:
                    Text("The App Store can’t be reached right now.").font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                    Button("Try again") { Task { await model.store.loadProduct() } }.buttonStyle(MainButtonStyle())
                case .pending:
                    Text("Waiting for approval. The birds will arrive as soon as it comes through.")
                        .font(.label(.subheadline)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                default:
                    Button { Task { await model.store.buy() } } label: {
                        Group {
                            if model.store.phase == .buying { ProgressView().tint(.white) }
                            else if let p = model.store.product { Text("Unlock for \(p.displayPrice)") }
                            else { ProgressView().tint(.white) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(MainButtonStyle())
                    .disabled(model.store.product == nil || model.store.phase == .buying)
                    .accessibilityIdentifier("buy")
                    if model.store.phase == .failed {
                        Text("The purchase didn’t go through, and you weren’t charged. Please try again.")
                            .font(.label(.footnote, .medium)).foregroundStyle(Theme.accent).multilineTextAlignment(.center)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func line(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                .frame(width: 40, height: 40).background(Theme.pine, in: Circle()).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.label(.headline)).foregroundStyle(Theme.ink)
                Text(detail).font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
