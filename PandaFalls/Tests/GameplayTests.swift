//
//  GameplayTests.swift
//  CI mode `gameplay`: a bot plays real levels live in the simulator while we grab a frame every
//  0.35 s. The frames go to branch `gameplay`; tools/storyboard.py turns them into contact sheets
//  so reviewers can judge motion, timing and feedback, not only static screenshots.
//

import XCTest
import SwiftUI
@testable import PandaFalls

@MainActor
final class GameplayTests: XCTestCase {

    private let size = CGSize(width: 393, height: 852)
    private let step: TimeInterval = 0.35
    private var dir = ""
    private var window: UIWindow?

    private struct Beat { let at: TimeInterval; let act: () -> Void }

    private func record<V: View>(_ name: String, _ view: V, length: TimeInterval, beats: [Beat]) throws {
        let frame = CGRect(origin: .zero, size: size)
        let w: UIWindow
        if let x = window { w = x }
        else if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            w = UIWindow(windowScene: scene); window = w
        } else { w = UIWindow(frame: frame); window = w }
        w.frame = frame
        let root = view
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 59) }
            .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 34) }
            .frame(width: size.width, height: size.height)
        let host = UIHostingController(rootView: root)
        if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
        host.view.frame = frame
        w.rootViewController = host
        w.isHidden = false
        w.makeKeyAndVisible()
        let start = Date()
        var pending = beats.sorted { $0.at < $1.at }
        var n = 0
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        while Date().timeIntervalSince(start) < length {
            let t = Date().timeIntervalSince(start)
            while let b = pending.first, b.at <= t { b.act(); pending.removeFirst() }
            RunLoop.main.run(until: Date().addingTimeInterval(step))
            let img = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
                if !host.view.drawHierarchy(in: frame, afterScreenUpdates: false) { host.view.layer.render(in: ctx.cgContext) }
            }
            if let d = img.jpegData(compressionQuality: 0.6) {
                try d.write(to: URL(fileURLWithPath: dir).appendingPathComponent(String(format: "%@_%03d.jpg", name, n)))
            }
            n += 1
        }
        w.rootViewController = nil
    }

    /// Bot moves for a session: each wrong path tile is turned until it is right; `mistakes` decoy
    /// or extra taps are mixed in, like a real player who tries things.
    private func botBeats(_ s: GameSession, start: TimeInterval, gap: TimeInterval, mistakes: Int) -> [Beat] {
        var taps: [Cell] = []
        var b = s.board
        for c in s.def.pathCells(b) {
            var k = 0
            while !s.def.isRight(b, c) && k < 8 { b.turn(c); taps.append(c); k += 1 }
        }
        let decoys = s.board.allCells.filter { s.board[$0].turnable && !s.def.pathCells(s.board).contains($0) }
        for i in 0..<mistakes {
            if let d = decoys.isEmpty ? nil : decoys[i % decoys.count] {
                let at = min(taps.count, 1 + i * 3)
                taps.insert(d, at: at)   // a tap on a tile that is not on the path: costs a move
            }
        }
        return taps.enumerated().map { i, c in Beat(at: start + Double(i) * gap) { s.tap(c) } }
    }

    func testRecordGameplay() throws {
        guard let d = ProcessInfo.processInfo.environment["GAMEPLAY_DIR"], !d.isEmpty else {
            throw XCTSkip("GAMEPLAY_DIR not set")
        }
        dir = d
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let saved = Player.shared.save
        defer { Player.shared.replace(saved) }
        Loc.lang = "ru"

        // 1. First launch: home, then tutorial level 1 played slowly.
        var fresh = PlayerSave(); fresh.level = 1; fresh.coins = 200; fresh.gems = 10; fresh.lives = 5
        Player.shared.replace(fresh)
        try record("01_home_first", HomeView(), length: 4, beats: [])
        let s1 = GameSession(def: LevelStore.shared.level(1)!)
        try record("02_level1_tutorial", LevelView(level: 1, session: s1), length: 9,
                   beats: botBeats(s1, start: 2.0, gap: 0.9, mistakes: 0))

        // 2. Mid game: level 14 with two mistakes, through the win celebration and coin count.
        var mid = PlayerSave(); mid.level = 14; mid.stars = 2; mid.coins = 1240; mid.gems = 35; mid.lives = 4
        mid.islandStep = 3
        Player.shared.replace(mid)
        let s14 = GameSession(def: LevelStore.shared.level(14)!)
        let b14 = botBeats(s14, start: 1.0, gap: 0.6, mistakes: 2)
        try record("03_level14_win", LevelView(level: 14, session: s14),
                   length: 1.0 + Double(b14.count) * 0.6 + 7, beats: b14)

        // 3. A loss: the bot wastes all moves on one tile, then the lose popup.
        let s9 = GameSession(def: LevelStore.shared.level(9)!)
        let c9 = s9.board.allCells.first { s9.board[$0].turnable && !s9.def.isRight(s9.board, $0) }!
        let lose = (0..<s9.movesLeft).map { i in Beat(at: 1.0 + Double(i) * 0.4) { s9.tap(c9) } }
        try record("04_level9_lose", LevelView(level: 9, session: s9),
                   length: 1.0 + Double(lose.count) * 0.4 + 4, beats: lose)

        // 3b. New mechanics: level 26 (intro popup for leaky pipes, then ice + leak) and a golden level.
        for n in [26, 36, 28] {
            var lv = mid; lv.level = n
            Player.shared.replace(lv)
            let s = GameSession(def: LevelStore.shared.level(n)!)
            let b = botBeats(s, start: 3.0, gap: 0.5, mistakes: 0)
            try record(String(format: "06_level%d", n), LevelView(level: n, session: s),
                       length: 3.0 + Double(b.count) * 0.5 + 5, beats: b)
        }

        // 4. Home with stars to spend (build bubble, pulses) after the win.
        var rich = mid; rich.stars = 6; rich.level = 15
        Player.shared.replace(rich)
        try record("05_home_stars", HomeView(), length: 5, beats: [])
    }

    // MARK: heat check

    /// CPU time this process used (user + system), in seconds.
    private func cpuTime() -> Double {
        var u = rusage(); getrusage(RUSAGE_SELF, &u)
        return Double(u.ru_utime.tv_sec) + Double(u.ru_utime.tv_usec) / 1e6
             + Double(u.ru_stime.tv_sec) + Double(u.ru_stime.tv_usec) / 1e6
    }

    /// Shows a screen live (no frame grabs) and reports the app's CPU use while it sits there or plays.
    /// longest main-thread stall seen in the last `cpu` run, ms (a lag the player would feel)
    private var lastGap = 0.0
    /// the three longest stalls of the last run: "t=…s after beat n: … ms"
    private var lastStalls: [String] = []

    private func cpu<V: View>(_ name: String, _ view: V, length: TimeInterval, beats: [Beat] = []) -> Double {
        let frame = CGRect(origin: .zero, size: size)
        let w = window ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first.map { UIWindow(windowScene: $0) }
            ?? UIWindow(frame: frame)
        window = w; w.frame = frame
        let host = UIHostingController(rootView: view.frame(width: size.width, height: size.height))
        host.view.frame = frame
        w.rootViewController = host; w.isHidden = false; w.makeKeyAndVisible()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))   // settle: appear animations end
        var pending = beats.sorted { $0.at < $1.at }
        let c0 = cpuTime(), t0 = Date()
        var gap = 0.0
        var stalls: [(Double, String)] = []
        var done = 0
        while Date().timeIntervalSince(t0) < length {
            let t = Date().timeIntervalSince(t0)
            let a = Date()
            while let b = pending.first, b.at <= t { b.act(); pending.removeFirst(); done += 1 }
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            let g = Date().timeIntervalSince(a) * 1000 - 50
            gap = max(gap, g)
            if g > 30 { stalls.append((g, String(format: "t=%.2fs beat %d/%d: %.0f ms", t, done, beats.count, g))) }
        }
        lastGap = gap
        lastStalls = stalls.sorted { $0.0 > $1.0 }.prefix(5).map { $0.1 }
        let pct = (cpuTime() - c0) / Date().timeIntervalSince(t0) * 100
        print(String(format: "CPU: %@ %.1f%%", name, pct))
        w.rootViewController = nil
        return pct
    }

    /// Time from putting a view on screen to the end of its first layout and frame, ms.
    /// Round 18: a 140–260 ms stall when the win popup opens; this says which part of it costs.
    private func firstFrame<V: View>(_ view: V) -> Double {
        let frame = CGRect(origin: .zero, size: size)
        guard let w = window else { return -1 }
        let host = UIHostingController(rootView: view.frame(width: size.width, height: size.height))
        host.view.frame = frame
        let a = Date()
        w.rootViewController = host
        host.view.setNeedsLayout(); host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        let ms = Date().timeIntervalSince(a) * 1000 - 20
        w.rootViewController = nil
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        return ms
    }

    /// The idle screens must cost almost nothing (no endless redraw), play stays moderate.
    /// Numbers are simulator CPU on the CI Mac: compared run to run, not against a phone.
    func testCPUUse() throws {
        guard ProcessInfo.processInfo.environment["GAMEPLAY_DIR"] != nil else { throw XCTSkip("GAMEPLAY_DIR not set") }
        let saved = Player.shared.save
        defer { Player.shared.replace(saved) }
        var mid = PlayerSave(); mid.level = 14; mid.stars = 2; mid.coins = 1240; mid.gems = 35; mid.lives = 4
        Player.shared.replace(mid)
        var out: [String: Double] = [:]
        out["home_idle"] = cpu("home_idle", HomeView(), length: 10)
        out["map_idle"] = cpu("map_idle", MapView(), length: 10)
        let s = GameSession(def: LevelStore.shared.level(14)!)
        // 12 s idle on a level: includes the 8 s nudge of the spring and goals
        out["level_idle"] = cpu("level_idle", LevelView(level: 14, session: s), length: 12)
        let s2 = GameSession(def: LevelStore.shared.level(14)!)
        out["level_play"] = cpu("level_play", LevelView(level: 14, session: s2), length: 10,
                                beats: botBeats(s2, start: 0.5, gap: 0.5, mistakes: 2))
        out["level_play_max_stall_ms"] = lastGap
        let stallNotes = lastStalls
        // the shop with its sheets and the purchase "thank you" show
        out["shop_idle"] = cpu("shop_idle", ShopPopup(close: {}), length: 8)
        var first: [String: Double] = [:]
        first["empty"] = firstFrame(Color.clear)
        first["texts_10"] = firstFrame(VStack { ForEach(0..<10, id: \.self) { GameText("Sample \($0) text", size: 18) } })
        first["stretch_4"] = firstFrame(VStack {
            Stretch("win_ribbon", cap: 0.3).frame(width: 320, height: 92)
            Stretch("panel_parchment", cap: 0.3).frame(width: 320, height: 300)
            Stretch("btn_green").frame(width: 180, height: 62)
            Stretch("btn_grey").frame(width: 120, height: 62)
        })
        first["sprites_2"] = firstFrame(VStack { Sprite("panda_win").frame(width: 150, height: 150)
                                               Sprite("fx_win_rays").frame(width: 250, height: 250) })
        first["win_popup_1st"] = firstFrame(WinPopup(level: 14, movesLeft: 10, total: 20, need: 1) {})
        first["win_popup_2nd"] = firstFrame(WinPopup(level: 14, movesLeft: 10, total: 20, need: 1) {})
        if let d = ProcessInfo.processInfo.environment["GAMEPLAY_DIR"],
           let j = try? JSONSerialization.data(withJSONObject: ["cpu": out, "play_stalls": stallNotes, "first_frame_ms": first] as [String: Any],
                                               options: [.prettyPrinted, .sortedKeys]) {
            try? FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: true)
            try? j.write(to: URL(fileURLWithPath: d).appendingPathComponent("cpu.json"))
        }
    }
}
