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
         thud = "sfx_thud", flip = "sfx_card_flip", reveal = "sfx_dig_reveal"
}

final class Sound {
    static let shared = Sound()
    private var pools: [Sfx: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?
    private var musicName: String?
    private var ambience: AVAudioPlayer?

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func url(_ name: String, _ ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: ext)
    }

    /// `rate` above 1 plays the sound a little higher (a run of quick moves climbs in pitch).
    func play(_ s: Sfx, volume: Float = 1, rate: Float = 1) {
        guard Player.shared.save.sound, !Services.isTesting else { return }
        var pool = pools[s] ?? []
        if let free = pool.first(where: { !$0.isPlaying }) {
            free.volume = volume; free.rate = rate; free.currentTime = 0; free.play(); return
        }
        guard pool.count < 4, let u = url(s.rawValue, "caf"), let p = try? AVAudioPlayer(contentsOf: u) else { return }
        p.volume = volume
        p.enableRate = true; p.rate = rate
        p.prepareToPlay(); p.play()
        pool.append(p); pools[s] = pool
    }

    /// "home" or "level". Crossfades when the track changes.
    func music(_ track: String) {
        let name = track == "home" ? "music_main" : "music_event_merge"
        waterAmbience(track == "level")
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
