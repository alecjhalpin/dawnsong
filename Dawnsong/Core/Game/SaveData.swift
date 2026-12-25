import Foundation

struct SavedBoard: Codable, Equatable {
    var birds: [Int] = []
    var marks: [Int] = []
    var seconds = 0
    var hints = 0
}

struct GameSettings: Codable, Equatable {
    var sound = true
    var music = true
    var haptics = true
    /// Marks the tiles each placed bird rules out.
    var autoMark = true
    /// Prints a letter on each tree so color is never the only cue.
    var treeLetters = false
    var reminderOn = false
    var reminderHour = 8
    var reminderMinute = 0
}

/// Everything the game remembers. All of it stays on the device.
struct SaveData: Codable, Equatable {
    var version = 1
    /// Solved level numbers for each habitat.
    var solved: [Int: Set<Int>] = [:]
    var bestSeconds: [String: Int] = [:]
    /// Daily puzzles solved on any day, and those solved on their own day.
    var dailies: Set<Int> = []
    var dailiesOnTime: Set<Int> = []
    var endlessSolved = 0
    var boards: [String: SavedBoard] = [:]
    var hintDay = -1
    var hintsUsed = 0
    var seenIntros: Set<String> = []
    var settings = GameSettings()

    static let freeHintsPerDay = 3

    var totalSolved: Int { solved.values.reduce(0) { $0 + $1.count } + dailies.count + endlessSolved }

    func solvedCount(_ habitat: Int) -> Int { solved[habitat]?.count ?? 0 }

    /// The first unsolved level, or nil when the habitat is finished.
    func nextLevel(in habitat: Int) -> Int? {
        let done = solved[habitat] ?? []
        return (0..<Habitat.levelCount).first { !done.contains($0) }
    }

    /// Levels open in order, with a little slack so one hard board never blocks the path.
    func isOpen(_ habitat: Int, _ level: Int) -> Bool {
        let done = solved[habitat] ?? []
        return done.contains(level) || (0..<level).filter { !done.contains($0) }.count < 3
    }

    var lifeList: Set<String> {
        var birds = Set<String>()
        for h in Habitat.all {
            let n = solvedCount(h.id)
            for (i, need) in Habitat.milestones.enumerated() where n >= need { birds.insert(h.species[i]) }
        }
        for v in Species.visitors where dailies.count >= v.dailies { birds.insert(v.species) }
        return birds
    }

    /// Consecutive days with the daily solved on time. Today still counts as open until midnight.
    func streak(today: Int) -> Int {
        var d = dailiesOnTime.contains(today) ? today : today - 1
        var n = 0
        while dailiesOnTime.contains(d) { n += 1; d -= 1 }
        return n
    }

    func hintsLeft(today: Int) -> Int {
        hintDay == today ? max(0, SaveData.freeHintsPerDay - hintsUsed) : SaveData.freeHintsPerDay
    }

    mutating func spendHint(today: Int) {
        if hintDay != today { hintDay = today; hintsUsed = 0 }
        hintsUsed += 1
    }

    /// Records a win and returns any birds that just joined the life list.
    mutating func recordWin(_ id: LevelID, seconds: Int, today: Int) -> [String] {
        let before = lifeList
        switch id {
        case let .habitat(h, l): solved[h, default: []].insert(l)
        case let .daily(d):
            dailies.insert(d)
            if d == today { dailiesOnTime.insert(d) }
        case .endless: endlessSolved += 1
        }
        if case .endless = id {} else {
            bestSeconds[id.key] = min(bestSeconds[id.key] ?? .max, seconds)
        }
        boards[id.key] = nil
        let after = lifeList
        return Species.all.map(\.id).filter { after.contains($0) && !before.contains($0) }
    }
}

extension SaveData {
    // Decodes field by field so a save from an older version never fails to load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ k: CodingKeys, _ fallback: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? fallback }
        self.init()
        version = get(.version, 1)
        solved = get(.solved, [:])
        bestSeconds = get(.bestSeconds, [:])
        dailies = get(.dailies, [])
        dailiesOnTime = get(.dailiesOnTime, [])
        endlessSolved = get(.endlessSolved, 0)
        boards = get(.boards, [:])
        hintDay = get(.hintDay, -1)
        hintsUsed = get(.hintsUsed, 0)
        seenIntros = get(.seenIntros, [])
        settings = get(.settings, GameSettings())
    }
}
