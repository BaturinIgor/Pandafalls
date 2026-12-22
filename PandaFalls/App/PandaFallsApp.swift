//
//  PandaFallsApp.swift
//

import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Services.configure()
        Notify.start()   // before launch ends: a tap on a notification that opened the app arrives right after
        Cloud.shared.pull(); Remote.fetch(); Perf.shared.start()
        return true
    }
}

@main
struct PandaFallsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                // Arabic text still runs right-to-left inside its labels; the art-based layout stays put
                .environment(\.layoutDirection, .leftToRight)
                .preferredColorScheme(.light)
                .statusBarHidden(false)
                .onOpenURL { DeepLink.open($0) }
                .task {
                    Player.shared.settleOpenAttempt()
                    Store.shared.start()
                    Track.setUser("island", "\(Player.shared.save.island)")
                    Track.log("app_open", ["level": Player.shared.save.level])
                    try? await Task.sleep(nanoseconds: 800_000_000)
                    Ads.shared.bootstrap()
                    Sound.shared.music("home")
                }
        }
        .onChange(of: phase) { p in
            if p == .background { Cloud.shared.flush(); Notify.schedule() }
            if p == .active { Cloud.shared.resume(); Remote.fetch(); Ads.shared.wake(); Player.shared.refillLives() }
        }
    }
}

/// Links from outside (the App Store event card): pandafalls://expedition. An unknown or locked target
/// leaves the player at home, never on a broken screen.
enum DeepLink {
    static func target(_ url: URL) -> String? {
        guard url.scheme?.lowercased() == "pandafalls" else { return nil }
        return (url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))).lowercased()
    }
    static func open(_ url: URL) {
        guard let t = target(url) else { return }
        Track.log("deep_link", ["target": t])
        // only from home or the map: a level in play is never thrown away by a link
        switch Router.shared.screen { case .level: return; default: break }
        guard t == "expedition" else { Router.shared.go(.home); return }
        // a cold start by the link: the season may not have been started yet
        Player.shared.startExpeditionIfNeeded()
        let s = Player.shared.save
        if Expedition.active(s) { Router.shared.go(.expedition); return }
        // not there yet: say why instead of a silent home screen
        Router.shared.go(.home)
        Router.shared.say(s.level < Expedition.unlockLevel ? String(format: L("exp_locked"), Expedition.unlockLevel)
                                                           : L("exp_soon"))
    }
}

/// Which screen is on top. Screens change with a plain fade (lesson from Жуки: no slides, no system navigation).
enum Screen: Equatable {
    case home
    case map
    case expedition
    case level(Int)
}

final class Router: ObservableObject {
    static let shared = Router()
    @Published var screen: Screen = .home
    /// Text of the short toast at the bottom ("Скоро", "Нужно ещё 2").
    @Published var toast: String?
    /// Bumped on "try again" so the level view is rebuilt from scratch.
    @Published var attempt = 0
    /// Shop popups shown over any screen.
    @Published var shop = false
    @Published var offer = false
    @Published var lives = false
    @Published var reward: ShopItem? { didSet { if reward != nil { rewardSeq += 1 } } }
    /// counts shown "Thank you!" popups: each one is a fresh view, also for the same item twice in a row
    private(set) var rewardSeq = 0
    /// a one-item offer popup (stuck pack, expedition backpack)
    @Published var special: ShopItem?
    /// a chest's contents (star chest, expedition chapter)
    @Published var prize: Prize?
    /// the weekend event's popup (opened from its home card)
    @Published var weekend: WeekendEvent?
    private var toastTask: Task<Void, Never>?

    /// The only way into a level from a menu: no lives -> the lives popup instead.
    func play(_ n: Int, from: String) {
        Player.shared.refillLives()   // back after hours on the map / expedition: count the lives first
        guard Player.shared.hasLives else { openLives(from); return }
        go(.level(n))
    }

    func go(_ s: Screen) {
        switch s {
        case .home: Track.screen("home"); Sound.shared.music("home")
        case .map: Track.screen("map"); Sound.shared.music("home")
        case .expedition:
            Track.screen("expedition")
            // the Winter Festival has its own tune
            Sound.shared.music(Expedition.theme(Player.shared.save).id == "winter" ? "winter" : "home")
        case .level(let n): Track.screen("level"); Sound.shared.music(LevelView.track(n))
        }
        withAnimation(.easeInOut(duration: 0.3)) { screen = s }
    }

    func restart(_ n: Int) {
        Track.screen("level")
        withAnimation(.easeInOut(duration: 0.3)) { attempt += 1; screen = .level(n) }
    }

    /// Tap on a feature that is not there yet: toast + analytics (shows what players want next).
    func soon(_ feature: String) {
        Track.soonTap(feature)
        say(L("soon"))
    }

    func openShop(_ from: String) {
        Track.log("shop_from", ["from": from])
        Fly.shared.settle()
        withAnimation(.easeInOut(duration: 0.25)) { offer = false; shop = true }
    }

    func openLives(_ from: String) {
        Track.log("lives_popup", ["from": from])
        Fly.shared.settle()
        withAnimation(.easeInOut(duration: 0.25)) { lives = true }
    }

    func openOffer() {
        if Player.shared.save.starterBought { openShop("offer"); return }
        Fly.shared.settle()
        withAnimation(.easeInOut(duration: 0.25)) { shop = false; offer = true }
    }

    func openSpecial(_ item: ShopItem, from: String) {
        Track.log("offer_view", ["offer": item.id.replacingOccurrences(of: ShopItem.prefix, with: ""), "from": from])
        withAnimation(.easeInOut(duration: 0.25)) { special = item }
    }

    func say(_ text: String) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { self.toast = nil }
        }
    }
}

struct RootView: View {
    @StateObject private var router = Router.shared
    @State private var intro = !Player.shared.save.introSeen
    private var globalPopup: Bool { router.shop || router.lives || router.offer || router.reward != nil || router.prize != nil || router.special != nil
        || router.weekend != nil }

    var body: some View {
        ZStack {
            Color(red: 0.651, green: 0.820, blue: 0.925).ignoresSafeArea()
            switch router.screen {
            case .home:
                HomeView()
                    .loops(!globalPopup)
                    .transition(.opacity)
            case .map:
                MapView()
                    .loops(!globalPopup)
                    .transition(.opacity)
            case .expedition:
                ExpeditionView()
                    .loops(!globalPopup)
                    .transition(.opacity)
            case .level(let n):
                LevelScreen(level: n)
                    .id("\(n)-\(router.attempt)")
                    .transition(.opacity)
            }
            if intro {
                IntroView(done: {
                    let first = Player.shared.save.level == 1
                    withAnimation(.easeInOut(duration: 0.5)) {
                        intro = false
                        if first { router.go(.level(1)) }
                    }
                })
                .transition(.opacity)
                .zIndex(5)
            }
            if router.lives && !router.shop && !router.offer {
                Scrim().transition(.opacity)
                LivesPopup(close: { withAnimation(.easeInOut(duration: 0.25)) { router.lives = false } })
                    .transition(.opacity)
            }
            if router.shop || router.offer || router.reward != nil || router.special != nil {
                Scrim().transition(.opacity)
            }
            if let item = router.special, router.reward == nil {
                SpecialOffer(item: item, close: { withAnimation(.easeInOut(duration: 0.25)) { router.special = nil } })
                    .transition(.opacity)
            }
            if router.shop {
                ShopPopup(close: { withAnimation(.easeInOut(duration: 0.25)) { router.shop = false } })
                    .transition(.opacity)
            }
            if router.offer {
                StarterOffer(close: { withAnimation(.easeInOut(duration: 0.25)) { router.offer = false } })
                    .transition(.opacity)
            }
            if let item = router.reward {
                RewardPopup(item: item, close: { withAnimation(.easeInOut(duration: 0.25)) { router.reward = nil } })
                    .id(router.rewardSeq)   // a second purchase in a row shows its own popup from the start
                    .transition(.opacity)
            }
            if let p = router.prize {
                Scrim().transition(.opacity)
                PrizePopup(prize: p, close: {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        router.prize = nil
                        if p.openExpedition { router.go(.expedition) } else if p.homeAfter { router.go(.home) }
                    }
                })
                    .transition(.opacity)
            }
            if let e = router.weekend {
                Scrim().transition(.opacity)
                WeekendPopup(event: e, close: { withAnimation(.easeInOut(duration: 0.25)) { router.weekend = nil } })
                    .transition(.opacity)
            }
            if let t = router.toast {
                // under the top bar, never over the Play button or the boosters
                VStack {
                    Toast(text: t).padding(.top, 118)
                    Spacer()
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }
            FlyLayer().zIndex(20)
        }
    }
}

/// Small wooden plaque with one line of text.
struct Toast: View {
    let text: String
    var body: some View {
        ZStack {
            Stretch("plaque", cap: 0.3)
            GameText(text, size: 18).padding(.horizontal, 22)
        }
        .frame(width: 280, height: 56)
    }
}
