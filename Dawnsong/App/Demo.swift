#if DEBUG
import Foundation

/// Launch arguments used by UI tests and the screenshot job. Not compiled into release builds.
///   -demo <fresh|today|habitats|lifelist|board|posts|duets|hint|win|paywall|settings>   -unlocked
enum Demo {
    static let scene: String? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-demo"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }()
    static var isActive: Bool { scene != nil }
    static let forcesUnlock = ProcessInfo.processInfo.arguments.contains("-unlocked")

    @MainActor
    static func apply(to m: AppModel) {
        guard let scene else { return }
        var s = SaveData()
        s.settings.music = false
        if scene != "fresh" {
            s.seenIntros = ["basics", "posts", "duets"]
            for (h, n) in [(0, 45), (1, 45), (2, 23), (3, 21), (4, 20), (5, 6), (6, 5), (7, 5)] { s.solved[h] = Set(0..<n) }
            for d in (m.today - 11)..<m.today { s.dailies.insert(d); s.dailiesOnTime.insert(d) }
            s.dailies.formUnion((-60)...(-48))
        }
        switch scene {
        case "habitats": m.tab = .habitats
        case "lifelist": m.tab = .lifeList
        case "board": m.playing = .habitat(1, 30); s.boards["h1-30"] = partial(m, .habitat(1, 30), 0.6)
        case "posts": m.playing = .habitat(3, 33); s.boards["h3-33"] = partial(m, .habitat(3, 33), 0.4)
        case "hint": m.playing = .habitat(3, 38); s.boards["h3-38"] = partial(m, .habitat(3, 38), 0.15)
        case "duets": m.playing = .habitat(4, 30); s.boards["h4-30"] = partial(m, .habitat(4, 30), 0.5)
        case "win": m.playing = .habitat(2, 24); s.boards["h2-24"] = partial(m, .habitat(2, 24), 1)
        case "paywall": m.showsPaywall = true
        default: break
        }
        m.save = s
    }

    /// Fills in part of the answer so a board looks lived in.
    @MainActor
    private static func partial(_ m: AppModel, _ id: LevelID, _ share: Double) -> SavedBoard? {
        guard let p = m.bank.puzzle(id) else { return nil }
        let answer = Array(p.solutionCells)
        let n = share >= 1 ? answer.count - 1 : Int(Double(answer.count) * share)
        return SavedBoard(birds: Array(answer.prefix(n)), marks: [], seconds: 94, hints: 0)
    }
}
#endif
