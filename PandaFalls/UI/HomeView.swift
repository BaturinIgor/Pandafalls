//
//  HomeView.swift
//  Home: the island being restored fills the screen. One big Play, one build bubble,
//  a thin HUD on top, a bottom bar. No logo, nothing that is not needed right now.
//

import SwiftUI

struct HomeView: View {
    @ObservedObject private var player = Player.shared
    @ObservedObject private var fly = Fly.shared
    @State private var now = Date()
    @State private var buildPop = false
    @State private var cinema: BuildShot?
    @State private var showGift = false
    @State private var showSettings = false
    @State private var showNotify = false
    @State private var showCredits = false
    @State private var showAtt = false
    @State private var showSoon = false
    @State private var showGallery: Bool
    /// `gallery: true` opens with the island gallery up (screenshot tests see what players see)
    init(gallery: Bool = false) { _showGallery = State(initialValue: gallery) }
    @State private var sparkle = 0
    @ObservedObject private var ads = Ads.shared

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            ZStack {
                IslandBackdrop(player.islandImage)
                    .id(player.islandImage)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.6), value: player.islandImage)
                // expedition grand prize: the rainbow fountain on the island's lower left
                FountainDecor()
                    .position(x: g.size.width * 0.2, y: g.size.height * 0.68)
                    .opacity(cinema == nil ? 1 : 0)

                // under the interface, which fades away on top of it
                if let shot = cinema {
                    BuildCinema(shot: shot) {
                        withAnimation(.easeInOut(duration: 0.4)) { cinema = nil }
                        // the interface is back: now the building's gems fly into their counter
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Fly.shared.launch(["cur_gem"], from: Fly.screenCentre) }
                        if !Player.shared.save.notifyAsked {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) { showNotify = true }
                        } else {
                            Rating.askAfterBuild()
                        }
                    }
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
                }

                VStack(spacing: 10) {
                    hud(width: w - Theme.margin * 2)
                        .padding(.top, 4)
                    IslandProgress(step: player.save.islandStep, total: Island.steps,
                                   width: min(280, w - Theme.margin * 2 - 70))
                        .contentShape(Rectangle())
                        .onTapGesture { Sound.shared.play(.tick); showGallery = true }
                    ZStack {
                        sideButtons(width: w - Theme.margin * 2)
                        buildBubble
                    }
                    .frame(maxHeight: .infinity)
                    playButton
                    bottomBar(width: w - Theme.margin * 2)
                        .padding(.bottom, 4)
                }
                .frame(width: w)
                .frame(maxWidth: .infinity)
                // the gallery is a full view of the islands: the interface steps aside for it
                .opacity(cinema == nil && !showGallery ? 1 : 0)
                .allowsHitTesting(cinema == nil && !showGallery)

                BuildBurst(trigger: sparkle)
                    .allowsHitTesting(false)


                if showGift {
                    Scrim().transition(.opacity)
                    DailyGiftPopup(close: {
                        showGift = false
                        // what the gift gave flies from the popup into the counters
                        Fly.shared.launch(["cur_coin", "cur_gem"], from: Fly.screenCentre)
                    }).transition(.opacity)
                }
                if showSettings {
                    Scrim().transition(.opacity)
                    SettingsPopup(close: { showSettings = false }, credits: { showSettings = false; showCredits = true })
                        .transition(.opacity)
                }
                if showCredits {
                    Scrim().transition(.opacity)
                    CreditsPopup(close: { showCredits = false }).transition(.opacity)
                }
                if showSoon {
                    Scrim().transition(.opacity)
                    LevelsSoonPopup(close: { showSoon = false }).transition(.opacity)
                }
                if showAtt {
                    Scrim().transition(.opacity)
                    AttPopup(next: {
                        showAtt = false
                        Track.log("att_preprompt")
                        Ads.shared.askTracking()
                    })
                    .transition(.opacity)
                }
                if showGallery {
                    Scrim().transition(.opacity)
                    IslandGallery(close: { showGallery = false }).transition(.opacity)
                }
                if showNotify {
                    Scrim().transition(.opacity)
                    NotifyPopup(answer: { yes in
                        showNotify = false
                        Player.shared.update { $0.notifyAsked = true }
                        Track.log("push_preprompt", ["yes": yes ? 1 : 0])
                        if yes { Notify.request() }
                    })
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: showGift)
            .animation(.easeInOut(duration: 0.25), value: showSettings)
            .animation(.easeInOut(duration: 0.25), value: showNotify)
            .animation(.easeInOut(duration: 0.25), value: showCredits)
            .animation(.easeInOut(duration: 0.25), value: showAtt)
            .animation(.easeInOut(duration: 0.25), value: showSoon)
            .animation(.easeInOut(duration: 0.25), value: showGallery)
            .animation(.easeInOut(duration: 0.35), value: cinema)
        }
        .onAppear {
            LevelView.streak = 0
            Sound.shared.music("home")
            // what the levels paid flies from the Play button into the counters; popups wait until it has landed
            let flying = Fly.shared.waiting(["cur_coin", "cur_star"])
            let hold = flying ? 1.5 : 0
            if flying {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Fly.shared.launch(["cur_coin", "cur_star"], from: Fly.playButton) }
            }
            // a new expedition run starts here, with its own popup (and then nothing else pops up this time)
            if !Services.isTesting && (Player.shared.startExpeditionIfNeeded() || Expedition.introPending) {
                Expedition.introPending = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8 + hold) {
                    // the player may already have tapped Play: never over a level (round 18), next visit instead
                    guard Router.shared.screen == .home else { Expedition.introPending = true; return }
                    // the new season's own name and first postcard (themes take turns)
                    let theme = Expedition.theme(Player.shared.save)
                    Router.shared.prize = Prize(title: L(theme.newKey), chest: theme.chapters[0], coins: 0, gems: 0, booster: nil,
                                                openExpedition: true)
                }
                return
            }
            // one popup per visit: the starter pack opens by itself once, after the first boss (level 10)
            // or when lives run out, and then nothing else pops up this time
            if !player.save.starterBought, player.save.level > 10 || !Player.shared.hasLives, !UserDefaults.standard.bool(forKey: "starterAuto"),
               !Services.isTesting {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8 + hold) {
                    guard Router.shared.screen == .home else { return }   // already in a level: offer it next visit
                    UserDefaults.standard.set(true, forKey: "starterAuto")
                    Router.shared.openOffer()
                }
                return
            }
            // every level is passed: say once that new ones are being built (the late levels go on meanwhile)
            let made = LevelStore.shared.levels.count
            if player.save.level > made, UserDefaults.standard.integer(forKey: "soonShown") < made, !Services.isTesting {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8 + hold) {
                    guard Router.shared.screen == .home else { return }
                    UserDefaults.standard.set(made, forKey: "soonShown")
                    Track.log("content_end", ["levels": made])
                    showSoon = true
                }
                return
            }
            // the ad-tracking question: our own popup first, here at home and never over a level;
            // the system one opens from its "Continue"
            if Ads.shared.trackingUndecided && player.save.level >= Ads.trackingFromLevel {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8 + hold) {
                    if Router.shared.screen == .home { showAtt = true }
                }
                return
            }
            // the gift opens by itself once a day, after the first two (tutorial) levels
            let today = DailyGift.dayKey()
            if Player.shared.giftAvailable && Player.shared.save.level > 2 && !Services.isTesting
                && Player.shared.save.giftShown != today
                && (Player.shared.nextStepCost.map { Player.shared.save.stars < $0 } ?? true) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6 + hold) {
                    guard Router.shared.screen == .home else { return }
                    Player.shared.update { $0.giftShown = today }
                    showGift = true
                }
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { d in
            // redraw only while a countdown is on screen (lives refilling); otherwise stay idle
            let pl = Player.shared
            guard pl.save.lives < Player.maxLives || pl.save.unlimitedUntil > d else { return }
            now = d
            pl.refillLives(now: d)
        }
    }

    // MARK: HUD

    private func hud(width: CGFloat) -> some View {
        let pillW = min(104, (width - 56 - 24) / 3)
        let lives = player.save.lives
        let livesText: String = {
            if Player.shared.unlimited, let s = Optional(player.save.unlimitedUntil.timeIntervalSince(now)) {
                let t = max(0, Int(s)); return "\(t / 60):" + String(format: "%02d", t % 60)
            }
            if lives >= Player.maxLives { return L("full") }
            if let s = Player.shared.nextLifeIn(now: now) {
                let t = Int(s)
                return "\(t / 60):" + String(format: "%02d", t % 60)
            }
            return L("full")
        }()
        return HStack(spacing: 8) {
            CurrencyPill(icon: Player.shared.unlimited ? "cur_heart_inf" : "cur_heart", value: livesText, width: pillW,
                         badge: Player.shared.unlimited ? nil : "\(lives)")
                .onTapGesture {
                    Sound.shared.play(.tick)
                    if lives < Player.maxLives && !Player.shared.unlimited { Router.shared.openLives("lives_pill") }
                    else { Router.shared.say(L("lives_full")) }
                }
            CurrencyPill(icon: "cur_coin", value: fmt(fly.shown("cur_coin", player.save.coins)), width: pillW)
                .onTapGesture { Sound.shared.play(.tick); Router.shared.openShop("coins_pill") }
            CurrencyPill(icon: "cur_gem", value: fmt(fly.shown("cur_gem", player.save.gems)), width: pillW)
                .onTapGesture { Sound.shared.play(.tick); Router.shared.openShop("gems_pill") }
            Spacer(minLength: 0)
            RoundButton(icon: "ic_gear", size: 48, label: L("settings")) { Sound.shared.play(.tick); showSettings = true }
        }
        .frame(width: width)
    }

    // MARK: side hooks (left: daily + rating, right: event + offer)

    private func sideButtons(width: CGFloat) -> some View {
        HStack(alignment: .top) {
            VStack(spacing: 14) {
                RoundButton(icon: "cur_gift", caption: L("daily"), size: 58, dot: player.giftAvailable && player.save.level > 2) {
                    Sound.shared.play(.tick); showGift = true
                }
                .pulse(0.05, active: player.giftAvailable && player.save.level > 2)
                .id("gift\(player.giftAvailable)")
                // the weekend event from Remote Config (nothing when none is set)
                WeekendCard()
            }
            Spacer(minLength: 0)
            VStack(spacing: 14) {
                ExpeditionCard()
                Button { Sound.shared.play(.tick); Router.shared.openOffer() } label: {
                    Sprite(player.save.starterBought ? "ic_shop" : "offer_cloud").frame(width: 84, height: 70)
                }
                .buttonStyle(PressStyle())
            }
        }
        .frame(width: width)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 6)
    }

    // MARK: build bubble

    private var buildBubble: some View {
        let step = player.save.islandStep
        let cost = Player.shared.nextStepCost
        let lastDone = cost == nil && player.save.island >= Island.count
        // stars a level just paid are still in the air: the ribbon counts them as they land
        let stars = fly.shown("cur_star", player.save.stars)
        let affordable = cost.map { stars >= $0 } ?? (lastDone ? stars >= Player.starChestCost : true)
        return Button {
            if cost == nil {
                if player.save.island < Island.count {
                    Track.islandDone(player.save.island)
                    withAnimation(.easeInOut(duration: 0.6)) { Player.shared.nextIsland() }
                    Cloud.shared.push(force: true)
                } else if let r = Player.shared.openStarChest() {
                    sparkle += 1
                    Track.earn("coins", r.coins, from: "star_chest"); Track.earn("gems", r.gems, from: "star_chest")
                    withAnimation(.easeInOut(duration: 0.25)) {
                        Router.shared.prize = Prize(title: L("star_chest"), chest: "star_chest",
                                                    coins: r.coins, gems: r.gems, booster: r.booster)
                    }
                    Cloud.shared.push(force: true)
                } else {
                    Router.shared.say(L("need_stars", Player.starChestCost - player.save.stars))
                }
                return
            }
            let before = player.islandImage
            let gemsBefore = player.save.gems
            if Player.shared.build() {
                Track.build(island: player.save.island, step: player.save.islandStep, stars: cost ?? 0)
                // the gems a building pays are shown, not slipped into the counter
                let gemsWon = player.save.gems - gemsBefore
                Track.earn("gems", gemsWon, from: player.save.islandStep >= Island.steps ? "island" : "build")
                Fly.shared.hold("cur_gem", gemsWon)
                Cloud.shared.push(force: true)
                let after = player.islandImage
                if before != after, !Services.isTesting {
                    // the show: UI away, camera to the new building, "magic" swap, back (tap to skip)
                    cinema = BuildShot(old: before, new: after, rect: ChangeFinder.rect(before, after))
                } else {
                    Haptic.win(); Sound.shared.play(.sparkle); sparkle += 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { Fly.shared.launch(["cur_gem"], from: Fly.screenCentre) }
                    if !Player.shared.save.notifyAsked {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { showNotify = true }
                    }
                }
            } else if let c = cost {
                Router.shared.say(L("need_stars", c - player.save.stars))
            }
        } label: {
            VStack(spacing: -10) {
                ZStack {
                    Sprite("build_bubble")
                    if cost != nil {
                        // what the stars will buy, in colour: the piece of this island's own picture
                        if Art.image("build_\(player.save.island)_\(step + 1)") != nil {
                            Sprite("build_\(player.save.island)_\(step + 1)")
                                .clipShape(Circle())
                                .frame(width: 92, height: 92)
                                .offset(y: -3)
                        } else {
                            Sprite(ghost(step)).padding(30)
                        }
                    } else {
                        Sprite("progress_chest").padding(30)
                    }
                }
                .frame(width: 128, height: 128)
                ZStack {
                    Stretch("star_ribbon", cap: 0.3)
                    HStack(spacing: 4) {
                        if let c = cost {
                            Sprite("cur_star").frame(width: 26, height: 26)
                            GameText(stars >= c ? L("build") + " \(c)" : "\(stars)/\(c)", size: 17)
                        } else {
                            if lastDone {
                                Sprite("cur_star").frame(width: 26, height: 26)
                                GameText(stars >= Player.starChestCost ? L("open_chest") + " \(Player.starChestCost)"
                                                                       : "\(stars)/\(Player.starChestCost)", size: 17)
                            } else {
                                GameText(L("next_island"), size: 15)
                            }
                        }
                    }
                }
                .frame(width: 150, height: 44)
                .modifier(FlyTarget(icon: "cur_star", anchor: 0.5))
            }
            .scaleEffect(buildPop ? 1.15 : 1)
            // a star lands: the bubble hops, like the pills do
            .onChange(of: fly.landed["cur_star"] ?? 0) { _ in
                withAnimation(.spring(response: 0.14, dampingFraction: 0.5)) { buildPop = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { buildPop = false }
                }
            }
            .saturation(affordable ? 1 : 0.75)
            .id("bubble\(step)\(affordable)")
            .modifier(Pulse(amount: 0.06, active: affordable))
        }
        .buttonStyle(PressStyle())
        .frame(maxHeight: .infinity, alignment: .center)
    }

    /// Ghost picture of the next building; falls back to the bridge until art 176 arrives.
    private func ghost(_ step: Int) -> String {
        let name = "ghost_" + (Island.stepNames.indices.contains(step) ? Island.stepNames[step] : "bridge")
        return Art.image(name) != nil ? name : "build_ghost_bridge"
    }

    // MARK: play

    private var playButton: some View {
        let hasLives = Player.shared.hasLives
        return Group {
            if hasLives {
                ArtButton(art: "btn_green", title: L("play"), subtitle: L("level_n", player.save.level),
                          width: 270, height: 88) {
                    Router.shared.go(.level(player.save.level))
                }
            } else {
                // out of lives: one button opens our own lives popup (gems / 1 hour unlimited / video)
                ArtButton(art: "btn_orange", title: L("lives_out_btn"), subtitle: L("lives_out_sub"),
                          width: 270, height: 88) {
                    Router.shared.openLives("home")
                }
            }
        }
        .modifier(Pulse(amount: 0.04, active: hasLives))
        .id("play\(hasLives)")
        .overlay(alignment: .top) {
            if !hasLives, let s = Player.shared.nextLifeIn(now: now) {
                let t = Int(s)
                GameText(L("next_life", "\(t / 60):" + String(format: "%02d", t % 60)), size: 14)
                    .offset(y: -22)
            }
        }
    }

    // MARK: bottom bar (only Home is live; others greyed, not hidden)

    private func bottomBar(width: CGFloat) -> some View {
        let items: [(String, String)] = [("ic_shop", "shop"), ("ic_friends", "friends"), ("ic_home", "island"),
                                         ("progress_island", "map"), ("ic_scroll", "album")]
        let cell = min(68, (width - 24) / 5)
        return ZStack {
            Stretch("panel_plank", cap: 0.25)
            HStack(spacing: 0) {
                ForEach(items, id: \.0) { item in
                    let selected = item.1 == "island"
                    let live = selected || item.1 == "shop" || item.1 == "map"
                    Button {
                        if item.1 == "shop" { Router.shared.openShop("tab") }
                        else if item.1 == "map" { Sound.shared.play(.tick); Router.shared.go(.map) }
                        else if !selected { Router.shared.soon(item.1) }
                    } label: {
                        VStack(spacing: 0) {
                            Sprite(item.0).frame(width: cell * (selected ? 0.72 : 0.6), height: cell * (selected ? 0.72 : 0.6))
                            GameText(L(item.1), size: 12)
                        }
                        .frame(width: cell)
                        .saturation(live ? 1 : 0)
                        .opacity(live ? 1 : 0.6)
                    }
                    .buttonStyle(PressStyle())
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12)
        }
        .frame(width: width, height: 84)
    }
}

/// Sparkles bursting over the island when a step is built (Gemini sparkle sprites, moved by code).
struct BuildBurst: View {
    let trigger: Int
    @State private var t: CGFloat = 1

    var body: some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let a = Double(i) / 14 * 2 * .pi
                let r = 40 + 150 * t
                Sprite(i % 2 == 0 ? "fx_sparkle_a" : "fx_sparkle_b")
                    .frame(width: 26, height: 32)
                    .offset(x: CGFloat(cos(a)) * r, y: CGFloat(sin(a)) * r * 0.8)
                    .opacity(Double(1 - t))
                    .scaleEffect(1.2 - t * 0.6)
            }
            Sprite("fx_ring").frame(width: 120, height: 120)
                .scaleEffect(0.4 + t * 2.2).opacity(Double(1 - t) * 0.9)
        }
        .onChange(of: trigger) { _ in
            t = 0
            withAnimation(.easeOut(duration: 0.9)) { t = 1 }
        }
    }
}

/// Daily gift: 7 days in a row, day 7 is the big one. Claimed by tapping "Claim".
struct DailyGiftPopup: View {
    let close: () -> Void
    @ObservedObject private var player = Player.shared
    @State private var claimed: DailyGift.Reward?

    var body: some View {
        let avail = player.giftAvailable
        let yesterday = DailyGift.dayKey(Date().addingTimeInterval(-86_400))
        let nextDay = player.save.giftDay == yesterday || !avail ? player.save.giftStreak % 7 + 1 : 1
        let today = avail ? nextDay : player.save.giftStreak
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    GameText(L("gift_title"), size: 26, title: true)
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(62), spacing: 6), count: 4), spacing: 8) {
                        ForEach(1...7, id: \.self) { d in
                            dayCell(d, today: today, avail: avail)
                        }
                    }
                    .frame(width: 270)
                    if avail {
                        ArtButton(art: "btn_green", title: L("take"), width: 220, height: 64) {
                            if let r = Player.shared.claimGift() {
                                claimed = r
                                Fly.shared.hold("cur_coin", r.coins); Fly.shared.hold("cur_gem", r.gems)
                                Sound.shared.play(.reveal)
                                Haptic.win()
                                Track.log("daily_gift", ["day": Player.shared.save.giftStreak])
                                if r.coins > 0 { Track.earn("coins", r.coins, from: "daily_gift") }
                                if r.gems > 0 { Track.earn("gems", r.gems, from: "daily_gift") }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { close() }
                            }
                        }
                        .pulse(0.04)
                    } else {
                        GameText(L("come_tomorrow"), size: 16, color: Theme.ink, outline: Theme.cream)
                    }
                }
                .padding(.vertical, 24)
            }
            .frame(width: 320, height: 430)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }

    private func dayCell(_ d: Int, today: Int, avail: Bool) -> some View {
        let r = DailyGift.cycle[d - 1]
        let isToday = d == today
        let done = d < today || (d == today && !avail)
        let icon = r.booster.map { ["compass": "bst_compass", "turn": "bst_free_turn", "hammer": "bst_hammer"][$0] ?? "cur_gift" }
            ?? (r.gems > 0 ? "cur_gems" : "cur_coins")
        let amount = r.booster != nil ? "x1" : (r.gems > 0 ? "\(r.gems)" : "\(r.coins)")
        return ZStack {
            Sprite(isToday ? "goal_socket_done" : "goal_socket")
            VStack(spacing: 0) {
                GameText(L("gift_day", d), size: 12)
                Sprite(icon).frame(width: 30, height: 30)
                GameText(amount, size: 13)
            }
            if done { Sprite("ic_check").frame(width: 26, height: 26).offset(x: 20, y: 22) }
        }
        .frame(width: 62, height: 74)
        .scaleEffect(isToday && claimed != nil ? 1.15 : 1)
        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: claimed != nil)
        .saturation(done && !isToday ? 0.4 : 1)
    }
}

/// Settings: sound, music, privacy choices (Google consent form), all in our own popup.
struct SettingsPopup: View {
    let close: () -> Void
    var credits: () -> Void = {}
    @ObservedObject private var player = Player.shared

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 12) {
                    GameText(L("settings"), size: 26, title: true)
                    row(icon: player.save.sound ? "ic_sound" : "ic_mute", title: L("sound"), on: player.save.sound) {
                        Player.shared.update { $0.sound.toggle() }
                        Sound.shared.play(.tick)
                    }
                    row(icon: "ic_music", title: L("music"), on: player.save.music) {
                        Player.shared.update { $0.music.toggle() }
                        if Player.shared.save.music { Sound.shared.music("home") } else { Sound.shared.stopMusic() }
                    }
                    // the vibration icon is its own art once it is in the bundle (prompt 305)
                    row(icon: Art.image("ic_vibro") != nil ? "ic_vibro" : "ic_gear", title: L("vibration"),
                        on: player.save.haptics) {
                        Player.shared.update { $0.haptics.toggle() }
                        Sound.shared.play(.tick); Haptic.thud()
                    }
                    ArtButton(art: "btn_blue", title: L("privacy"), width: 230, height: 50) {
                        Ads.shared.showPrivacyOptions()
                    }
                    ArtButton(art: "btn_green", title: L("contact_us"), width: 230, height: 50) {
                        UIApplication.shared.open(Support.mailURL)
                    }
                    HStack(spacing: 18) {
                        Button { UIApplication.shared.open(Support.privacyURL) } label: {
                            GameText(L("privacy_policy"), size: 13, color: Theme.ink, outline: Theme.cream, lines: 2).underline()
                                .frame(width: 150)
                        }
                        Button { Sound.shared.play(.tick); credits() } label: {
                            GameText(L("credits"), size: 13, color: Theme.ink, outline: Theme.cream).underline()
                                .frame(width: 90)
                        }
                    }
                    GameText("Panda Falls " + Support.version + " · ID " + Support.shortId,
                             size: 12, color: Theme.ink, outline: Theme.cream)
                }
                .padding(.vertical, 22)
            }
            .frame(width: 310, height: 500)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }

    private func row(icon: String, title: String, on: Bool, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                Sprite(icon).frame(width: 40, height: 40)
                GameText(title, size: 20, color: Theme.ink, outline: Theme.cream)
                    .frame(width: 110, alignment: .leading)
                Sprite(on ? "toggle_on" : "toggle_off").frame(width: 70, height: 40)
            }
            .frame(width: 240)
        }
        .buttonStyle(PressStyle())
    }
}

/// Who made the music, the sounds and the font (CC BY asks for the names to be shown in the app).
struct CreditsPopup: View {
    let close: () -> Void
    private func line(_ s: String, size: CGFloat = 13) -> some View {
        Text(s).font(Theme.font(size)).foregroundColor(Theme.ink)
            .multilineTextAlignment(.center)
            .frame(width: 262).fixedSize(horizontal: false, vertical: true)
    }
    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 8) {
                    GameText(L("credits"), size: 26, title: true)
                    GameText(L("music"), size: 16, color: Theme.ink, outline: Theme.cream)
                    line("Yanni Ziangos (YannZ), “Indie Meditations FREE Music Pack”, CC BY 4.0, opengameart.org")
                    line("Cleyton Kauffman, “Snow Theme”, CC0")
                    GameText(L("sound"), size: 16, color: Theme.ink, outline: Theme.cream)
                    line("bart, “Level Up!”, CC BY 3.0 · spuispuin, “Won!”, CC BY 4.0, opengameart.org")
                    line("Kenney (kenney.nl), CC0 · rubberduck, CC0")
                    line("Nunito © The Nunito Project Authors, SIL OFL 1.1")
                    line("Audio converted, trimmed and normalised.", size: 12)
                    line("Panda Falls © 2026 Igor Baturin", size: 12)
                }
                .padding(.vertical, 22)
            }
            .frame(width: 310, height: 430)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }
}

/// Our own words before the system tracking question (shown at home after level 6, never over a level).
/// One button only: it leads to the system popup, where the player makes the choice.
struct AttPopup: View {
    let next: () -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 12) {
                GameText(L("att_title"), size: 24, title: true, lines: 2).frame(width: 260)
                Sprite("panda_letter").frame(width: 110, height: 138)
                Text(L("att_text"))
                    .font(Theme.font(16)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(width: 250).fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("continue"), width: 220, height: 60, action: next)
            }
            .padding(.vertical, 22)
        }
        .frame(width: 310, height: 420)
    }
}

/// All levels passed: new ones are on the way, and the game goes on with the late levels meanwhile.
struct LevelsSoonPopup: View {
    let close: () -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 10) {
                GameText(L("soon_title"), size: 24, title: true, lines: 2).frame(width: 270)
                Sprite("levels_soon").frame(width: 152, height: 270)
                Text(L("soon_text"))
                    .font(Theme.font(15)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(width: 262).fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("soon_play"), width: 230, height: 60, action: close)
            }
            .padding(.vertical, 20)
        }
        .frame(width: 320, height: 520)
    }
}

/// Our own question before the system one: reminders for full lives and the daily gift.
struct NotifyPopup: View {
    let answer: (Bool) -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 12) {
                GameText(L("notify_title"), size: 26, title: true)
                Sprite("panda_letter").frame(width: 120, height: 150)
                Text(L("notify_text"))
                    .font(Theme.font(16)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(width: 240).fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("yes"), width: 220, height: 60) { answer(true) }
                ArtButton(art: "btn_blue", title: L("not_now"), width: 220, height: 50) { answer(false) }
            }
            .padding(.vertical, 22)
        }
        .frame(width: 310, height: 440)
    }
}


/// All islands, whole (Home crops the picture to fill the screen): finished ones as built,
/// the current one as it is now, the next ones greyed (not hidden). Own arrows, fade between.
struct IslandGallery: View {
    let close: () -> Void
    @ObservedObject private var player = Player.shared
    @State private var shown = Player.shared.save.island

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width - Theme.margin * 2, 420)
            // title (~40) + arrows (52) + gaps leave room above the home bar on every phone
            // keep clear of the top HUD (~70) and the bottom home bar (~110)
            let h = min(g.size.height - 300, w * 1344 / 756)
            let picW = h * 756 / 1344
            VStack(spacing: 12) {
                GameText(L("island_n", shown), size: 26, title: true)
                ZStack(alignment: .topTrailing) {
                    Sprite(image(shown))
                        .frame(width: picW, height: h)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .saturation(shown > player.save.island ? 0 : 1)
                        .opacity(shown > player.save.island ? 0.6 : 1)
                        .id(shown)
                        .transition(.opacity)
                    Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                        .accessibilityLabel(L("close"))
                        .buttonStyle(PressStyle())
                        .offset(x: 12, y: -12)
                }
                .frame(width: picW, height: h)
                .overlay(alignment: .topLeading) {
                    // a postcard of this island to send to a friend; an island not reached yet has none
                    let open = shown <= player.save.island
                    Button {
                        if open { Sound.shared.play(.tick); Postcard.share(island: image(shown), number: shown) }
                        else { Router.shared.say(L("island_locked")); Haptic.tap() }
                    } label: {
                        Sprite("ic_share").frame(width: 56, height: 48)
                            .saturation(open ? 1 : 0).opacity(open ? 1 : 0.6)
                    }
                    .accessibilityLabel(L("share"))
                    .buttonStyle(PressStyle())
                    .offset(x: -10, y: -12)
                }
                HStack(spacing: 18) {
                    arrow(-1)
                    GameText(status(shown), size: 16)
                        .frame(width: max(120, w - 160))
                    arrow(1)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
            .offset(y: -10)
            .animation(.easeInOut(duration: 0.25), value: shown)
        }
    }

    private func image(_ i: Int) -> String {
        if i < player.save.island { return Island.image(island: i, step: Island.steps) }
        if i == player.save.island { return Island.image(island: i, step: player.save.islandStep) }
        return Island.image(island: i, step: 0)
    }

    private func status(_ i: Int) -> String {
        if i < player.save.island { return L("island_built") }
        if i == player.save.island { return "\(player.save.islandStep)/\(Island.steps)" }
        return L("island_locked")
    }

    private func arrow(_ d: Int) -> some View {
        let ok = (1...Island.count).contains(shown + d)
        return Button { if ok { Sound.shared.play(.tick); shown += d } } label: {
            Sprite("btn_back").frame(width: 52, height: 52)
                .scaleEffect(x: d > 0 ? -1 : 1, y: 1)
                .saturation(ok ? 1 : 0).opacity(ok ? 1 : 0.5)
        }
        .buttonStyle(PressStyle())
    }
}

/// Support links: our own mail form text with the player id, version and device; the privacy page.
enum Support {
    static let mail = "dawnwell.app+pandafalls@gmail.com"
    static let privacyURL = URL(string: "https://baturinigor.github.io/pandafalls/privacy.html")!
    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }
    static var playerId: String { Cloud.shared.uid ?? "-" }
    static var shortId: String { String(playerId.prefix(8)) }
    static var mailURL: URL {
        var c = URLComponents()
        c.scheme = "mailto"; c.path = mail
        let body = "\n\n—\nPlayer ID: \(playerId)\nVersion: \(version)\nDevice: \(UIDevice.current.model) iOS \(UIDevice.current.systemVersion)\nLevel: \(Player.shared.save.level)"
        c.queryItems = [URLQueryItem(name: "subject", value: "Panda Falls"), URLQueryItem(name: "body", value: body)]
        return c.url ?? URL(string: "mailto:" + mail)!
    }
}
