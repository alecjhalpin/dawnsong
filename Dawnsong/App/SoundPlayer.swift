import AVFoundation
import UIKit

/// Plays short effects, bird songs and the background ambience. Respects the silent switch
/// and mixes with whatever the player is already listening to.
@MainActor
final class SoundPlayer {
    enum Effect: String { case mark, unmark, tap, oops, hint, unlock }

    private var players: [String: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?
    private var soundOn = true
    private var musicOn = true
    private var hapticsOn = true
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let notice = UINotificationFeedbackGenerator()

    private var isReady = false

    /// Loads the common sounds a few at a time once the first screen is up, so launch stays quick.
    func warmUp() async {
        guard !isReady else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        isReady = true
        if musicOn { startMusic() }
        for e in [Effect.mark, .unmark, .tap] { load(e.rawValue, "wav", copies: 3); await Task.yield() }
        for i in 0..<10 { load("note\(i)", "wav", copies: 2); await Task.yield() }
    }

    private func load(_ name: String, _ ext: String, copies: Int) {
        guard players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: ext) else { return }
        players[name] = (0..<copies).compactMap { _ in
            let p = try? AVAudioPlayer(contentsOf: url)
            p?.prepareToPlay()
            return p
        }
    }

    func apply(_ s: GameSettings) {
        soundOn = s.sound; musicOn = s.music; hapticsOn = s.haptics
        if musicOn { startMusic() } else { pauseMusic() }
    }

    private func startMusic() {
        guard isReady else { return }
        // Never talk over someone's own music or podcast.
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else { return }
        if music == nil, let url = Bundle.main.url(forResource: "ambience", withExtension: "m4a") {
            music = try? AVAudioPlayer(contentsOf: url)
            music?.numberOfLoops = -1
            music?.volume = 0.32
        }
        music?.play()
    }

    func pauseMusic() { music?.pause() }

    private func play(_ name: String, _ ext: String, volume: Float, copies: Int = 1) {
        guard soundOn else { return }
        load(name, ext, copies: copies)
        guard let set = players[name], let p = set.first(where: { !$0.isPlaying }) ?? set.first else { return }
        p.currentTime = 0
        p.volume = volume
        p.play()
    }

    func effect(_ e: Effect) { play(e.rawValue, "wav", volume: 0.7) }
    func note(_ i: Int, volume: Float = 0.8) { play("note\(min(max(i, 0), 9))", "wav", volume: volume, copies: 2) }
    func song(_ species: String) { play("song-\(species)", "m4a", volume: 0.8) }

    func tick() { if hapticsOn { light.impactOccurred(intensity: 0.6) } }
    func bump() { if hapticsOn { soft.impactOccurred() } }
    func warn() { if hapticsOn { notice.notificationOccurred(.warning) } }
    func cheer() { if hapticsOn { notice.notificationOccurred(.success) } }
}
