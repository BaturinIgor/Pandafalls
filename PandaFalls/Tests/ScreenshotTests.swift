//
//  ScreenshotTests.swift
//  CI mode `screens`: renders the main screens on phone / SE / Pro Max / iPad in ru + en and fails
//  if anything is wider than the screen (lessons from Жуки: check every screen on every size).
//

import XCTest
import SwiftUI
@testable import PandaFalls

@MainActor
final class ScreenshotTests: XCTestCase {

    private static var size = CGSize(width: 393, height: 852)
    private static var insets: (top: CGFloat, bottom: CGFloat) = (59, 34)
    private static let devices: [String: (CGSize, CGFloat, CGFloat)] = [
        "phone": (CGSize(width: 393, height: 852), 59, 34),
        "se": (CGSize(width: 375, height: 667), 20, 0),
        "promax": (CGSize(width: 440, height: 956), 62, 34),
        "ipad": (CGSize(width: 820, height: 1180), 24, 20),
        "store": (CGSize(width: 440, height: 956), 62, 34),
    ]
    private static var device = "phone"
    private static var captureWindow: UIWindow?

    private func session(level: Int, turns: Int) -> GameSession {
        let s = GameSession(def: LevelStore.shared.level(level)!)
        for _ in 0..<turns { _ = s.fixOne() }
        return s
    }

    private func screens() -> [(String, AnyView)] {
        var list: [(String, AnyView)] = [("home", AnyView(HomeView()))]
        list.append(("level", AnyView(LevelView(level: 14, session: session(level: 14, turns: 2)))))
        // the current level (not a replay), so the popup shows what a player really gets
        let won = session(level: 14, turns: 80)
        list.append(("win", AnyView(LevelView(level: 14, session: won, instantWin: true))))
        let lost = GameSession(def: LevelStore.shared.level(9)!)
        let c = lost.board.allCells.first { lost.board[$0].turnable && !lost.def.isRight(lost.board, $0) }
        while lost.state == .playing, let cell = c { lost.tap(cell) }
        list.append(("lose", AnyView(LevelView(level: 9, session: lost))))
        list.append(("shop", AnyView(ZStack { HomeView(); Scrim(); ShopPopup(close: {}) })))
        list.append(("shop_coins", AnyView(ZStack { HomeView(); Scrim(); ShopPopup(close: {}, coinsTab: true) })))
        list.append(("offer", AnyView(ZStack { HomeView(); Scrim(); StarterOffer(close: {}) })))
        list.append(("lives", AnyView(ZStack { HomeView(); Scrim(); LivesPopup(close: {}) })))
        list.append(("settings", AnyView(ZStack { HomeView(); Scrim(); SettingsPopup(close: {}) })))
        list.append(("credits", AnyView(ZStack { HomeView(); Scrim(); CreditsPopup(close: {}) })))
        list.append(("att", AnyView(ZStack { HomeView(); Scrim(); AttPopup(next: {}) })))
        list.append(("map", AnyView(MapView())))
        list.append(("gallery", AnyView(HomeView(gallery: true))))
        list.append(("reward", AnyView(ZStack { HomeView(); Scrim(); RewardPopup(item: ShopItem.gemPacks[1], close: {}) })))
        list.append(("offer_stuck", AnyView(ZStack { HomeView(); Scrim(); SpecialOffer(item: .stuck, close: {}) })))
        list.append(("offer_backpack", AnyView(ZStack { HomeView(); Scrim(); SpecialOffer(item: .backpack, close: {}) })))
        list.append(("prize", AnyView(ZStack { HomeView(); Scrim()
            PrizePopup(prize: Prize(title: L("star_chest"), chest: "star_chest", coins: 250, gems: 10, booster: "hammer"), close: {}) })))
        list.append(("intro", AnyView(IntroView(done: {}))))
        list.append(("expedition", AnyView(ExpeditionView())))
        // LiveOps states: `stage` sets the save and the weekend event each of them needs
        list.append(("expedition_winter", AnyView(ExpeditionView())))
        list.append(("expedition_bonus", AnyView(ExpeditionView())))
        list.append(("home_event", AnyView(HomeView())))
        list.append(("event_popup", AnyView(ZStack { HomeView(); Scrim()
            WeekendPopup(event: Self.weekend(.freeCompass), close: {}) })))
        // 1.1: counting tiles, the jam popup, the coin way on the lose popup, the last level
        list.append(("level_count", AnyView(LevelView(level: 125, session: session(level: 125, turns: 1)))))
        list.append(("level_121", AnyView(LevelView(level: 121, session: session(level: 121, turns: 0)))))
        list.append(("level_300", AnyView(LevelView(level: 300, session: session(level: 300, turns: 6)))))
        // art checks: one level per mechanic (ice, gate, mill, honey)
        for (n, lv) in [("level_ice", 18), ("level_gate", 48), ("level_mill", 62), ("level_honey", 92)] {
            list.append((n, AnyView(LevelView(level: lv, session: session(level: lv, turns: 3)))))
        }
        list.append(("jam", AnyView(ZStack { LevelView(level: 125, session: session(level: 125, turns: 1)); Scrim()
            JamPopup(free: true, turns: 2, restart: {}, turn: {}, stay: {}) })))
        list.append(("levels_soon", AnyView(ZStack { HomeView(); Scrim(); LevelsSoonPopup(close: {}) })))
        let leaky = GameSession(def: LevelStore.shared.level(26)!)
        list.append(("level_leak", AnyView(LevelView(level: 26, session: leaky))))
        let lost2 = GameSession(def: LevelStore.shared.level(9)!)
        let c2 = lost2.board.allCells.first { lost2.board[$0].turnable && !lost2.def.isRight(lost2.board, $0) }
        while lost2.state == .playing, let cell = c2 { lost2.tap(cell) }
        list.append(("lose_coins", AnyView(LevelView(level: 9, session: lost2))))
        if Self.device == "store" {
            // App Store only: a golden level half solved (gold water on the board)
            list.append(("level_gold", AnyView(LevelView(level: 28, session: session(level: 28, turns: 14)))))
        }
        return list
    }

    /// a weekend event that is on right now (started an hour ago, ends in about a day)
    private static func weekend(_ kind: WeekendEvent.Kind) -> WeekendEvent {
        let week = 7 * 24 * 60
        let m = WeekendEvent.minuteOfWeek(Date(), calendar: Weekend.calendar)
        return WeekendEvent(kind: kind, from: (m + week - 60) % week, to: (m + 26 * 60) % week)
    }

    /// The save and the weekend event are global: set what a LiveOps screen shows; the returned
    /// closure puts everything back before the next screen.
    private func stage(_ name: String) -> () -> Void {
        guard ["expedition_winter", "expedition_bonus", "home_event", "event_popup", "lose_coins"].contains(name) else { return {} }
        let before = Player.shared.save
        var s = before
        switch name {
        case "lose_coins":
            s.coins = 3200   // enough for "+5 moves" for coins
        case "expedition_winter":
            // theme 2 in its second run: gifts, winter chapters, the festive tree as the prize
            s.expRun = 1; s.expTheme = "winter"; s.fountain = true
        case "expedition_bonus":
            // every chapter claimed, one bonus chest waiting
            s.expTheme = "winter"; s.expRun = 1; s.fountain = true; s.expPrizes = ["winter"]
            s.expGoals = Expedition.goals; s.expClaimed = 5; s.expShells = 400 + 75
        default:
            // both prizes on the island next to the event card
            s.expPrizes = ["winter"]; s.fountain = true
            Weekend.forced = Self.weekend(name == "home_event" ? .shellsX2 : .freeCompass)
        }
        Player.shared.replace(s)
        return {
            Weekend.forced = nil
            Player.shared.replace(before)
        }
    }

    func testRenderScreens() throws {
        guard let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"], !dir.isEmpty else {
            throw XCTSkip("SCREENSHOT_DIR not set")
        }
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let saved = Player.shared.save
        defer { Player.shared.replace(saved) }
        var mid = PlayerSave()
        mid.level = 14; mid.stars = 2; mid.coins = 1240; mid.gems = 35; mid.lives = 4
        mid.expStart = Date().addingTimeInterval(-3 * 86_400); mid.expShells = 112; mid.expClaimed = 1
        mid.livesStamp = Date().addingTimeInterval(-600); mid.islandStep = 3
        for n in 1...13 { mid.best[String(n)] = n % 4 == 0 ? 2 : 3 }   // passed levels show their stars on the map
        Player.shared.replace(mid)

        let langsEnv = ProcessInfo.processInfo.environment["SCREENSHOT_LANGS"] ?? ""
        let langs = langsEnv.isEmpty ? Loc.all : langsEnv.split(separator: ",").map(String.init)
        let sizeNames = (ProcessInfo.processInfo.environment["SCREENSHOT_SIZES"] ?? "")
            .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { Self.devices[$0] != nil }
        let names = Set((ProcessInfo.processInfo.environment["SCREENSHOT_NAMES"] ?? "")
            .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        let savedLang = Loc.lang
        defer { Loc.lang = savedLang }
        var written = 0
        var tooWide: [String] = []
        for device in (sizeNames.isEmpty ? ["phone", "se", "promax", "ipad"] : sizeNames) {
            let spec = Self.devices[device]!
            Self.device = device; Self.size = spec.0; Self.insets = (spec.1, spec.2)
            for lang in langs {
                Loc.lang = lang
                for (name, view) in screens() where names.isEmpty || names.contains(name) {
                    let unstage = stage(name)
                    defer { unstage() }
                    // mechanic lessons: shown only where the state is about the lesson (level_121), in every
                    // language and size; elsewhere they would cover the board (round 18: "Ice!" over level 300)
                    Player.shared.update { s in
                        for m in ["ice", "leak", "mill", "honey", "fog", "gate", "count"] {
                            s.introsSeen.removeAll { $0 == m }
                            if !(name == "level_121" && m == "count") { s.introsSeen.append(m) }
                        }
                    }
                    // (before the first layout pass: sizeThatFits already runs onAppear)
                    let host = UIHostingController(rootView: view)
                    if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
                    let width = host.sizeThatFits(in: Self.size).width
                    if width > Self.size.width + 0.5 {
                        tooWide.append("\(name) [\(lang) \(device)]: \(Int(width)) > \(Int(Self.size.width))")
                    }
                    // the App Store set: 1320×2868 PNG (Apple's 6.9" size), no lesson plaques
                    let store = device == "store"
                    if store {
                        Player.shared.update { s in
                            for i in ["bst_compass", "bst_turn", "bst_hammer"] where !s.introsSeen.contains(i) { s.introsSeen.append(i) }
                        }
                    }
                    guard let img = snapshot(view, settle: name == "win" ? 4.5 : 1.2),
                          let data = store ? img.pngData() : img.jpegData(compressionQuality: 0.75) else { continue }
                    let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name)__\(lang)__\(device).\(store ? "png" : "jpg")")
                    try data.write(to: url)
                    written += 1
                }
            }
        }
        XCTAssertGreaterThan(written, 0)
        if !tooWide.isEmpty {
            let report = tooWide.joined(separator: "\n")
            try? report.write(to: URL(fileURLWithPath: dir).appendingPathComponent("_too_wide.txt"), atomically: true, encoding: .utf8)
            XCTFail("Content wider than the window:\n" + report)
        }
    }

    private func snapshot<V: View>(_ view: V, settle: TimeInterval) -> UIImage? {
        let frame = CGRect(origin: .zero, size: Self.size)
        let window: UIWindow
        if let w = Self.captureWindow {
            window = w
        } else if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            window = UIWindow(windowScene: scene); Self.captureWindow = window
        } else {
            window = UIWindow(frame: frame); Self.captureWindow = window
        }
        window.frame = frame
        let root = view
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: Self.insets.top) }
            .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: Self.insets.bottom) }
            .frame(width: Self.size.width, height: Self.size.height)
        let host = UIHostingController(rootView: root)
        if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
        host.view.frame = frame
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(settle))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = Self.device == "store" ? 3 : 1.5   // 440×956 pt × 3 = 1320×2868
        let img = UIGraphicsImageRenderer(size: Self.size, format: fmt).image { ctx in
            if !host.view.drawHierarchy(in: frame, afterScreenUpdates: true) { host.view.layer.render(in: ctx.cgContext) }
        }
        window.rootViewController = nil
        return img
    }
}
