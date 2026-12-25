import Foundation

/// Identifies any puzzle a player can open.
enum LevelID: Hashable, Codable, Sendable {
    case habitat(Int, Int)
    case daily(Int)
    case endless(Difficulty, UInt64)

    /// Stable key used in the save file.
    var key: String {
        switch self {
        case let .habitat(h, l): return "h\(h)-\(l)"
        case let .daily(d): return "d\(d)"
        case let .endless(d, s): return "e\(d.rawValue)-\(s)"
        }
    }
}

/// Loads the bundled puzzles on first use.
final class LevelBank: @unchecked Sendable {
    private let read: (String) -> String?
    private var cache: [String: [Puzzle]] = [:]
    private let lock = NSLock()

    /// `read` returns the text of a level file, given its name without an extension.
    init(read: @escaping (String) -> String?) { self.read = read }

    private func file(_ name: String) -> [Puzzle] {
        lock.lock(); defer { lock.unlock() }
        if let hit = cache[name] { return hit }
        let puzzles = (read(name) ?? "").split(separator: "\n").compactMap { Puzzle(encoded: String($0)) }
        cache[name] = puzzles
        return puzzles
    }

    func puzzle(_ id: LevelID) -> Puzzle? {
        switch id {
        case let .habitat(h, l):
            let all = file("habitat\(h)")
            return all.indices.contains(l) ? all[l] : nil
        case let .daily(d):
            let all = file("daily")
            guard !all.isEmpty else { return nil }
            return all[((d % all.count) + all.count) % all.count]
        case let .endless(difficulty, seed):
            return LevelBank.endless(difficulty, seed: seed)
        }
    }

    static func endless(_ difficulty: Difficulty, seed: UInt64) -> Puzzle? {
        var g = Generator(seed: seed)
        // Vary the ingredients so endless boards do not all feel alike.
        let flavor = seed % 3
        let posts = flavor == 0 ? 0...0 : 1...5
        let duets = flavor == 2 ? 1...2 : 0...0
        let size: Int
        switch difficulty {
        case .gentle: size = 6
        case .steady: size = 7
        case .tricky: size = 8
        case .fierce: size = 9
        }
        let first = Recipe(size: size, difficulty: difficulty, posts: posts, duets: duets)
        return g.make(first, attempts: 1500) ?? g.make(Recipe(size: size, difficulty: difficulty), attempts: 4000)
    }
}

/// Daily puzzles are numbered from Monday 21 December 2026 in the player's own time zone.
enum DailyCalendar {
    static func day(for date: Date, calendar: Calendar = .current) -> Int {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = calendar.timeZone
        let epoch = c.date(from: DateComponents(year: 2026, month: 12, day: 21))!
        return c.dateComponents([.day], from: epoch, to: c.startOfDay(for: date)).day ?? 0
    }
    static func date(for day: Int, calendar: Calendar = .current) -> Date {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = calendar.timeZone
        let epoch = c.date(from: DateComponents(year: 2026, month: 12, day: 21))!
        return c.date(byAdding: .day, value: day, to: epoch)!
    }
}
