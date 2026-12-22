//
//  Sound.swift
//  Licensed sound effects + music (Resources/Audio, see CREDITS.txt). Ambient session: respects
//  the silent switch and lets the player's own music keep playing.
//

import Foundation
import AVFoundation

enum Sfx: String {
    case turn = "sfx_click", tick = "sfx_tick", fill = "sfx_water_splash", water = "sfx_water_bubble", win = "sfx_win",
         fanfare = "sfx_fanfare", coin = "sfx_coin", fail = "sfx_fail", sparkle = "sfx_sparkle",
         thud = "sfx_thud", flip = "sfx_card_flip", reveal = "sfx_dig_reveal",
         // 1.1: each mechanic answers in its own voice
         ice = "sfx_ice", gate = "sfx_gate", poof = "sfx_poof", honey = "sfx_honey", tickLow = "sfx_tick_low"
}

final class Sound {
    static let shared = Sound()
    private var pools: [String: [AVAudioPlayer]] = [:]
    /// effects are loaded and started off the main thread: creating a player can take a few ms,
    /// which showed up as a dropped frame when a burst of coins or a new pitch played for the first time
    private let q = DispatchQueue(label: "sfx", qos: .userInitiated)
    /// pentatonic steps (semitones) of the pitched copies sfx_<name>_p<n>.caf
    static let steps = [0, 2, 4, 7, 9, 12]
    private static let pitched: Set<Sfx> = [.turn, .coin, .tick, .fill, .sparkle]
    private var music: AVAudioPlayer?
    private var musicName: String?
    private var ambience: AVAudioPlayer?

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        // a call, Siri or an alarm ends: take the session back and let the music go on
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                               queue: .main) { [weak self] n in
            guard let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            try? AVAudioSession.sharedInstance().setActive(true)
            self?.music?.play()
            self?.ambience?.play()
        }
    }

    private func url(_ name: String, _ ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: ext)
    }

    /// `step` 0…5 plays a copy pitched up the pentatonic scale (0, 2, 4, 7, 9, 12 semitones):
    /// a run of good moves or a stream of coins really climbs in pitch (AVAudioPlayer.rate would
    /// only change the speed). Click, coin, tick and the goal's splash have pitched copies
    /// (made by tools/pitch_sfx.sh).
    func play(_ s: Sfx, volume: Float = 1, step: Int = 0) {
        guard Player.shared.save.sound, !Services.isTesting else { return }
        let st = Self.pitched.contains(s) ? Self.steps[max(0, min(step, Self.steps.count - 1))] : 0
        let name = st == 0 ? s.rawValue : "\(s.rawValue)_p\(st)"
        q.async { self.start(name, volume) }
    }

    private func start(_ name: String, _ volume: Float) {
        var pool = pools[name] ?? []
        if let free = pool.first(where: { !$0.isPlaying }) {
            free.volume = volume; free.currentTime = 0; free.play(); return
        }
        // coins and sparkles come in bursts of up to 10: 8 voices, so none of them is dropped
        let voices = name.hasPrefix("sfx_coin") || name.hasPrefix("sfx_sparkle") ? 8 : 6
        guard pool.count < voices, let u = url(name, "caf"), let p = try? AVAudioPlayer(contentsOf: u) else { return }
        p.volume = volume
        p.prepareToPlay(); p.play()
        pool.append(p); pools[name] = pool
    }

    /// "home", "level", "boss", "golden" or "winter". Crossfades when the track changes.
    func music(_ track: String) {
        let name = ["home": "music_main", "boss": "music_hard", "golden": "music_golden",
                    "winter": "music_event_winter"][track] ?? "music_event_merge"
        waterAmbience(["level", "boss", "golden"].contains(track))
        guard Player.shared.save.music, !Services.isTesting else { stopMusic(); return }
        if musicName == name, music?.isPlaying == true { return }
        let old = music
        old?.setVolume(0, fadeDuration: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { old?.stop() }
        guard let u = url(name, "m4a"), let p = try? AVAudioPlayer(contentsOf: u) else { return }
        p.numberOfLoops = -1
        p.volume = 0
        p.play()
        p.setVolume(0.35, fadeDuration: 0.8)
        music = p; musicName = name
    }

    /// A quiet running-water loop under the level music (CC0, see CREDITS.txt).
    func waterAmbience(_ on: Bool) {
        guard on, Player.shared.save.sound, !Services.isTesting else {
            let a = ambience; ambience = nil
            a?.setVolume(0, fadeDuration: 0.4)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { a?.stop() }
            return
        }
        if ambience?.isPlaying == true { return }
        guard let u = url("amb_water", "caf"), let p = try? AVAudioPlayer(contentsOf: u) else { return }
        p.numberOfLoops = -1
        p.volume = 0
        p.play()
        p.setVolume(0.16, fadeDuration: 1.2)
        ambience = p
    }

    func stopMusic() {
        music?.setVolume(0, fadeDuration: 0.3)
        let m = music
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { m?.stop() }
        music = nil; musicName = nil
    }
}
