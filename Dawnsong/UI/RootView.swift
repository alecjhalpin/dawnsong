import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
            TodayView().tabItem { Label("Today", systemImage: "sunrise.fill") }.tag(AppModel.Tab.today)
            HabitatsView().tabItem { Label("Habitats", systemImage: "tree.fill") }.tag(AppModel.Tab.habitats)
            LifeListView().tabItem { Label("Life list", systemImage: "bird.fill") }.tag(AppModel.Tab.lifeList)
        }
        .fullScreenCover(item: $model.playing) { id in GameScreen(id: id).sheet(isPresented: $model.showsPaywall) { PaywallView() } }
        .sheet(isPresented: Binding(get: { model.showsPaywall && model.playing == nil }, set: { model.showsPaywall = $0 })) { PaywallView() }
    }
}

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    VStack(spacing: 16) {
                        dailyCard
                        if let level = model.currentLevel { continueCard(level) }
                        endlessCard
                        if !model.isUnlocked { flockCard }
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: 640)
                }
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .ignoresSafeArea(edges: .top)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showsSettings) { SettingsView() }
            #if DEBUG
            .onAppear { if Demo.scene == "settings" { showsSettings = true } }
            #endif
        }
    }

    private var hero: some View {
        let bird = model.birdOfTheDay
        return ZStack(alignment: .bottom) {
            Scenery(style: Habitat.all[0].scenery)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dawnsong").font(.system(size: 40, weight: .bold, design: .serif)).foregroundStyle(Color(hex: 0x17383A))
                        .accessibilityAddTraits(.isHeader)
                    Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(.label(.subheadline)).foregroundStyle(Color(hex: 0x17383A).opacity(0.85))
                    Spacer()
                }
                Spacer()
            }
            .padding(.horizontal, 22).padding(.top, 68)
            HStack {
                Spacer()
                SingingBird(species: bird).frame(width: 148, height: 148)
            }
            .padding(.trailing, 26).padding(.bottom, 24)
        }
        .frame(height: 316)
        .overlay(alignment: .topTrailing) {
            Button { showsSettings = true } label: {
                Image(systemName: "gearshape.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(hex: 0x17383A))
                    .frame(width: 44, height: 44).background(.white.opacity(0.55), in: Circle())
            }
            .accessibilityLabel("Settings")
            .padding(.top, 62).padding(.trailing, 16)
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34, style: .continuous))
    }

    // MARK: Daily

    private var dailyCard: some View {
        let id = LevelID.daily(model.today)
        let done = model.save.dailies.contains(model.today)
        let started = model.save.boards[id.key] != nil
        let streak = model.save.streak(today: model.today)
        return VStack(spacing: 16) {
            HStack(spacing: 16) {
                if let p = model.bank.puzzle(id) {
                    BoardArt(puzzle: p).frame(width: 104, height: 104)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text("Today’s puzzle").font(.display(.title3)).foregroundStyle(Theme.ink)
                    if let p = model.bank.puzzle(id) {
                        Text("\(p.difficulty.title), \(p.size) by \(p.size)").font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
                    }
                    if streak > 0 {
                        Label("\(streak)-day streak", systemImage: "sunrise.fill").font(.label(.subheadline)).foregroundStyle(Theme.accent)
                    }
                }
                Spacer(minLength: 0)
            }
            Button { model.open(id) } label: {
                Text(done ? "Play again" : started ? "Continue" : "Play").frame(maxWidth: .infinity)
            }
            .buttonStyle(MainButtonStyle(color: done ? Theme.pine : Theme.button))
            .accessibilityIdentifier("play-daily")
            week
        }
        .card()
    }

    private var week: some View {
        let monday = model.today - ((model.today % 7) + 7) % 7
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let day = monday + i, date = DailyCalendar.date(for: day), done = model.save.dailies.contains(day), future = day > model.today
                Button { model.open(.daily(day)) } label: {
                    VStack(spacing: 6) {
                        Text(date.formatted(.dateTime.weekday(.narrow))).font(.label(.caption)).foregroundStyle(Theme.softInk)
                        ZStack {
                            Circle().fill(done ? Theme.gold : Theme.paper)
                            Circle().strokeBorder(day == model.today ? Theme.accent : Theme.line, lineWidth: day == model.today ? 2.5 : 1)
                            if done {
                                Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color(hex: 0x20343A))
                            } else {
                                Text(date.formatted(.dateTime.day())).font(.label(.footnote)).foregroundStyle(Theme.ink)
                            }
                        }
                        .frame(width: 36, height: 36)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(future ? 0.4 : 1)
                }
                .buttonStyle(PressStyle())
                .disabled(future)
                .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide).day())), \(done ? "solved" : future ? "not open yet" : "not solved")")
            }
        }
    }

    // MARK: Other cards

    private func continueCard(_ level: LevelID) -> some View {
        let h = model.habitat(for: level), done = model.save.solvedCount(h.id)
        return Button { model.open(level) } label: {
            HStack(spacing: 14) {
                BirdImage(species: h.species[done >= 20 ? 2 : done >= 5 ? 1 : 0]).frame(width: 74, height: 74)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keep going").font(.label(.subheadline)).foregroundStyle(Theme.softInk)
                    Text(model.title(for: level)).font(.display(.title3)).foregroundStyle(Theme.ink)
                    ProgressView(value: Double(done), total: Double(Habitat.levelCount)).tint(Theme.pine)
                        .accessibilityLabel("\(done) of \(Habitat.levelCount) solved")
                }
                Image(systemName: "chevron.right").font(.headline).foregroundStyle(Theme.softInk).accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("keep-going")
    }

    private var endlessCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Endless").font(.display(.title3)).foregroundStyle(Theme.ink)
                Spacer()
                if !model.isUnlocked { Image(systemName: "lock.fill").foregroundStyle(Theme.softInk).accessibilityLabel("Locked") }
            }
            Text("A brand-new board every time.").font(.label(.subheadline, .medium)).foregroundStyle(Theme.softInk)
            HStack(spacing: 8) {
                ForEach(Difficulty.allCases, id: \.self) { d in
                    Button { model.open(model.makeEndless(d)) } label: {
                        Text(d.title).font(.label(.subheadline)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.trees[[3, 0, 1, 9][d.rawValue]].opacity(0.55), in: Capsule())
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
        .card()
    }

    private var flockCard: some View {
        Button { model.showsPaywall = true } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: -14) {
                    ForEach(["painted", "kingfisher", "bluebird", "tanager"], id: \.self) { BirdImage(species: $0, small: true).frame(width: 62, height: 62) }
                }
                Text("Unlock the Full Flock").font(.display(.title3)).foregroundStyle(.white)
                Text("Five more habitats, endless boards and unlimited hints. Pay once, keep it forever.")
                    .font(.label(.subheadline, .medium)).foregroundStyle(.white.opacity(0.92)).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color(hex: 0x1F5F57), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }
}
