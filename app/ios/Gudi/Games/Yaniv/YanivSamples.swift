import AVFoundation
import Foundation

/// Real card recordings for Yaniv (G-8; Android `YanivSamples`): Kenney's Casino Audio, Impact Sounds and RPG Audio (CC0), cut and
/// shaped for the card room, the same 23 takes as Android re-encoded to AAC (`Sounds/yaniv-*.m4a`, 128 KB; Ogg does not play on
/// iPhone), listed in `licenses/sounds.md`. Several takes per sound, picked in turn, so a deal never repeats one click. Off with
/// the settings' sound switch. The short musical notes stay made on the phone by `Synth`, as on Android.
@MainActor
final class YanivSamples {
    /// The screenshot states keep every sound off.
    var muted = false
    private var urls: [String: URL] = [:]
    private var turn: [String: Int] = [:]
    /// A few players per take, so quick repeats overlap instead of cutting each other.
    private var players: [String: [AVAudioPlayer]] = [:]

    init() {
        GameAudio.activate()
        for u in Bundle.main.urls(forResourcesWithExtension: "m4a", subdirectory: nil) ?? [] where u.lastPathComponent.hasPrefix("yaniv-") {
            urls[String(u.deletingPathExtension().lastPathComponent.dropFirst("yaniv-".count))] = u
        }
    }

    /// Plays `name`, or the next of its takes `name-1`, `name-2`, ...
    func play(_ name: String, _ vol: Float = 1, _ rate: Float = 1) {
        guard FxPrefs.sound, !muted else { return }
        let key: String
        if urls[name] != nil { key = name } else {
            let takes = (1...6).map { "\(name)-\($0)" }.filter { urls[$0] != nil }
            guard !takes.isEmpty else { return }
            let k = (turn[name] ?? 0) % takes.count
            turn[name] = k + 1
            key = takes[k]
        }
        guard let p = player(key) else { return }
        p.volume = min(1, max(0, vol))
        p.enableRate = true
        p.rate = min(2, max(0.5, rate))
        p.currentTime = 0
        p.play()
    }

    private func player(_ key: String) -> AVAudioPlayer? {
        var list = players[key] ?? []
        if let free = list.first(where: { !$0.isPlaying }) { return free }
        guard list.count < 3, let u = urls[key], let p = try? AVAudioPlayer(contentsOf: u) else { return list.first }
        p.enableRate = true
        p.prepareToPlay()
        list.append(p); players[key] = list
        return p
    }

    func stop() { players.values.flatMap { $0 }.forEach { $0.stop() } }
}
