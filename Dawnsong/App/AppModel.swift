import Foundation
import Observation

extension LevelID: Identifiable { var id: String { key } }

/// Shared state for the whole app: progress, purchases, sound and what is on screen.
@MainActor
@Observable
final class AppModel {
    var save: SaveData { didSet { if save != oldValue { scheduleWrite() } } }
    var today = DailyCalendar.day(for: .now)
    var playing: LevelID?
    var showsPaywall = false
    var tab = Tab.today

    enum Tab: Hashable { case today, habitats, lifeList }

    @ObservationIgnored let bank: LevelBank
    @ObservationIgnored let sound = SoundPlayer()
    let store = Store()
    @ObservationIgnored private var writeTask: Task<Void, Never>?
    @ObservationIgnored private let file: URL

    init() {
        bank = LevelBank { name in
            Bundle.main.url(forResource: name, withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        }
        let folder = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        file = folder.appending(path: "dawnsong.json")
        save = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(SaveData.self, from: $0) } ?? SaveData()
        #if DEBUG
        Demo.apply(to: self)
        #endif
        sound.apply(save.settings)
    }

    var isUnlocked: Bool { store.isUnlocked }

    // MARK: Lifecycle

    func becameActive() {
        today = DailyCalendar.day(for: .now)
        sound.apply(save.settings)
        Task { await store.refresh() }
    }

    func resignedActive() {
        sound.pauseMusic()
        write()
    }

    private func scheduleWrite() {
        writeTask?.cancel()
        writeTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.write()
        }
    }

    private func write() {
        #if DEBUG
        if Demo.isActive { return }
        #endif
        guard let data = try? JSONEncoder().encode(save) else { return }
        try? data.write(to: file, options: .atomic)
    }

    // MARK: Playing

    /// Opens a puzzle, or the unlock screen when it belongs to the full game.
    func open(_ id: LevelID) {
        if isAvailable(id) { playing = id } else { showsPaywall = true }
    }

    func isAvailable(_ id: LevelID) -> Bool {
        if isUnlocked { return true }
        switch id {
        case let .habitat(h, _): return Habitat.all[h].isFree
        case let .daily(d): return d == today || save.dailies.contains(d)
        case .endless: return false
        }
    }

    /// The next campaign level after the one just solved, crossing into the next habitat when needed.
    func next(after id: LevelID) -> LevelID? {
        guard case let .habitat(h, l) = id else { return nil }
        let done = save.solved[h] ?? []
        if let later = (l + 1..<max(l + 1, Habitat.levelCount)).first(where: { !done.contains($0) }) { return .habitat(h, later) }
        if let skipped = save.nextLevel(in: h) { return .habitat(h, skipped) }
        for k in Habitat.all.indices.dropFirst(h + 1) { if let n = save.nextLevel(in: k) { return .habitat(k, n) } }
        return nil
    }

    /// Where "Keep going" leads: the earliest habitat that is open and unfinished.
    var currentLevel: LevelID? {
        for h in Habitat.all where isUnlocked || h.isFree {
            if let l = save.nextLevel(in: h.id) { return .habitat(h.id, l) }
        }
        return nil
    }

    func makeEndless(_ difficulty: Difficulty) -> LevelID { .endless(difficulty, UInt64.random(in: 1...UInt64(Int32.max))) }

    var hintsLeft: Int? { isUnlocked ? nil : save.hintsLeft(today: today) }

    func title(for id: LevelID) -> String {
        switch id {
        case let .habitat(h, l): return "\(Habitat.all[h].name) \(l + 1)"
        case let .daily(d): return DailyCalendar.date(for: d).formatted(.dateTime.month(.wide).day())
        case let .endless(d, _): return "Endless, \(d.title.lowercased())"
        }
    }

    func habitat(for id: LevelID) -> Habitat {
        switch id {
        case let .habitat(h, _): return Habitat.all[h]
        case let .daily(d): return Habitat.all[((d % 8) + 8) % 8]
        case let .endless(_, seed): return Habitat.all[Int(seed % 8)]
        }
    }

    /// Picks which species sits in each tree. The home habitat's birds always appear.
    func flock(for id: LevelID, size: Int) -> [String] {
        let home = habitat(for: id).species
        let known = Species.all.map(\.id).filter { save.lifeList.contains($0) && !home.contains($0) }
        var random = SeededRandom(seed: id.key.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ UInt64($1) })
        var pool = home + known.shuffled(using: &random).prefix(max(0, size - 3))
        while pool.count < size { pool.append(home[pool.count % home.count]) }
        return pool.shuffled(using: &random)
    }

    var birdOfTheDay: Species { Species.all[((today % Species.all.count) + Species.all.count) % Species.all.count] }
}
