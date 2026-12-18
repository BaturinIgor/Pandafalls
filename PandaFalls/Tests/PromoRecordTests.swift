//
//  PromoRecordTests.swift
//  CI mode `promo`: a bot plays real levels full screen on a Pro Max simulator while the workflow records
//  the screen (`simctl io recordVideo`). Raw footage for the short videos (TikTok / Shorts / Reels).
//  Nothing here ships in the app. Skipped unless PROMO_DIR is set (TEST_RUNNER_PROMO_DIR).
//  Every event goes to $PROMO_DIR/events.jsonl with wall-clock time; a small marker square (masked in the
//  edit) turns magenta when a clip starts and flips cyan / yellow on every tap, so the editor can line the
//  recording up with the log exactly and lay the game's own sounds on the moves.
//  PROMO_SET picks what to record: levels (default) | fail | build | all.
//

import XCTest
import SwiftUI
@testable import PandaFalls

@MainActor
final class PromoRecordTests: XCTestCase {

    private var log: FileHandle?
    private var window: UIWindow?
    private var marker: UIWindow?
    private var flip = false

    private func mark(_ c: UIColor) {
        if marker == nil, let scene = window?.windowScene {
            let w = UIWindow(windowScene: scene)
            w.frame = CGRect(x: 0, y: 0, width: 24, height: 24)
            w.windowLevel = .alert + 20
            w.isUserInteractionEnabled = false
            w.rootViewController = UIViewController()
            w.isHidden = false
            marker = w
        }
        marker?.rootViewController?.view.backgroundColor = c
    }

    private func tapMark() { flip.toggle(); mark(flip ? .cyan : .yellow) }

    private func emit(_ fields: [String: Any]) {
        var f = fields
        f["t"] = Date().timeIntervalSince1970
        guard let data = try? JSONSerialization.data(withJSONObject: f), let log else { return }
        log.write(data)
        log.write("\n".data(using: .utf8)!)
    }

    private func wait(_ s: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(s * 1_000_000_000))
    }

    private func show<V: View>(_ view: V) {
        if window == nil {
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            let w = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: UIScreen.main.bounds)
            w.windowLevel = .alert + 10
            window = w
        }
        let host = UIHostingController(rootView: AnyView(view.preferredColorScheme(.light)))
        window?.rootViewController = host
        window?.makeKeyAndVisible()
        // the app's own window keeps animating the home screen underneath otherwise
        for w in window?.windowScene?.windows ?? [] where w !== window && w !== marker { w.isHidden = true }
    }

    /// Taps that solve the level from its current state: every wrong path tile is turned until right
    /// (a fogged tile takes one extra tap to reveal; a gate one tap to open).
    private func solveTaps(_ s: GameSession) -> [Cell] {
        var out: [Cell] = []
        for c in s.def.pathCells(s.board) {
            var b = s.board; var k = 0
            while !s.def.isRight(b, c) && k < 12 { b.turn(c); out.append(c); k += 1 }
        }
        return out
    }

    private func freshSave(level: Int) -> PlayerSave {
        var s = PlayerSave()
        s.level = level; s.coins = 1240; s.gems = 35; s.lives = 5; s.stars = 2
        s.island = 1; s.islandStep = 3
        s.notifyAsked = true
        s.tutorialDone = true
        // no "new tile" / booster lesson popups over the footage
        s.introsSeen = ["ice", "leak", "fog", "gate", "mill", "honey", "bst_compass", "bst_turn", "bst_hammer"]
        return s
    }

    /// Plays one level live. `stopBefore` leaves that many taps undone (near-miss / question clips);
    /// `decoys` wastes moves on tiles off the path first (the "wrong move" a viewer wants to shout at).
    private func play(_ n: Int, clip: String, gap: Double, stopBefore: Int = 0, decoys: Int = 0,
                      pauseAt: Int? = nil, pause: Double = 0, tail: Double = 9) async {
        guard let def = LevelStore.shared.level(n) else { emit(["ev": "missing", "level": n]); return }
        Player.shared.replace(freshSave(level: n))
        let s = GameSession(def: def)
        show(LevelView(level: n, session: s))
        mark(.magenta)
        emit(["ev": "clip_start", "clip": clip, "level": n, "w": def.w, "h": def.h, "moves": s.movesLeft])
        await wait(2.2)

        let off = s.board.allCells.filter { s.board[$0].turnable && !s.board[$0].fog && !s.def.pathCells(s.board).contains($0) }
        for i in 0..<decoys where !off.isEmpty && s.state == .playing {
            let c = off[i % off.count]
            s.tap(c); tapMark()
            emit(["ev": "tap", "clip": clip, "x": c.x, "y": c.y, "decoy": true, "left": s.movesLeft])
            await wait(gap * 1.3)
        }

        var taps = solveTaps(s)
        let keep = max(0, taps.count - stopBefore)
        taps = Array(taps.prefix(keep))
        for (i, c) in taps.enumerated() where s.state == .playing {
            if let p = pauseAt, i == p {
                emit(["ev": "pause", "clip": clip]); await wait(pause)
            }
            let before = s.flow.filled.count
            s.tap(c); tapMark()
            emit(["ev": "tap", "clip": clip, "x": c.x, "y": c.y, "left": s.movesLeft,
                  "filled": s.flow.filled.count > before, "won": s.state == .won])
            await wait(gap)
        }
        if stopBefore > 0 {
            // near miss: burn the remaining moves on the wrong tile until the level is lost
            emit(["ev": "near_miss", "clip": clip, "left": s.movesLeft])
            await wait(1.6)
            var guardN = 0
            while s.state == .playing, let c = off.first, guardN < 80 {
                s.tap(c); tapMark(); guardN += 1
                emit(["ev": "tap", "clip": clip, "x": c.x, "y": c.y, "decoy": true, "left": s.movesLeft])
                await wait(s.movesLeft < 4 ? 0.7 : 0.18)
            }
        }
        emit(["ev": s.state == .won ? "won" : (s.state == .lost ? "lost" : "not_won"), "clip": clip, "level": n,
              "left": s.movesLeft])
        await wait(tail)
        emit(["ev": "clip_end", "clip": clip])
    }

    private func build(island: Int) async {
        for step in 1...Island.steps {
            var s = freshSave(level: 30 * island)
            s.island = island; s.islandStep = step - 1
            Player.shared.replace(s)
            let old = Island.image(island: island, step: step - 1), new = Island.image(island: island, step: step)
            let shot = BuildShot(old: old, new: new, rect: ChangeFinder.rect(old, new))
            show(ZStack { HomeView(); BuildCinema(shot: shot) {} })
            mark(.magenta)
            emit(["ev": "clip_start", "clip": "build_\(island)_\(step)", "island": island, "step": step])
            await wait(4.5)
            emit(["ev": "clip_end", "clip": "build_\(island)_\(step)"])
        }
    }

    func testRecordPromo() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["PROMO_DIR"], !dir.isEmpty else { throw XCTSkip("PROMO_DIR not set") }
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let path = (dir as NSString).appendingPathComponent("events.jsonl")
        FileManager.default.createFile(atPath: path, contents: nil)
        log = FileHandle(forWritingAtPath: path)
        let saved = Player.shared.save
        defer { Player.shared.replace(saved) }
        Loc.lang = env["PROMO_LANG"].flatMap { $0.isEmpty ? nil : $0 } ?? "en"
        let set = env["PROMO_SET"].flatMap { $0.isEmpty ? nil : $0 } ?? "levels"
        let levels = (env["PROMO_LEVELS"].flatMap { $0.isEmpty ? nil : $0 } ?? "12,22,30,36,46,63,76,99,116")
            .split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }

        show(Color.black)
        await wait(3)
        emit(["ev": "start", "set": set])

        if set == "levels" || set == "all" {
            for n in levels { await play(n, clip: "win_\(n)", gap: 0.55) }
        }
        if set == "fail" || set == "all" {
            for n in [33, 49, 69] {
                await play(n, clip: "miss_\(n)", gap: 0.5, stopBefore: 1, tail: 5)
                await play(n, clip: "retry_\(n)", gap: 0.5)
            }
            for n in [47, 87] {
                await play(n, clip: "abc_\(n)", gap: 0.5, pauseAt: max(0, solveTaps(GameSession(def: LevelStore.shared.level(n)!)).count - 2), pause: 3)
            }
            await play(44, clip: "wrong_44", gap: 0.5, decoys: 4)
        }
        if set == "build" || set == "all" {
            await build(island: 1)
            await build(island: 3)
        }

        emit(["ev": "end"])
        show(Color.black)
        await wait(1.0)
        try? log?.close()
    }
}
