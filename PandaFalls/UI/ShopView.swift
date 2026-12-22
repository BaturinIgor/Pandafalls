//
//  ShopView.swift
//  Gem shop, the one-time starter pack offer and the "you got" popup after a purchase.
//  All pictures are Gemini art (shop_gems, offer_bundle, offer_labels); popups fade in and out.
//

import SwiftUI

/// Gem shop: starter banner (until bought), 6 gem packs in a 3×2 grid, restore purchases.
struct ShopPopup: View {
    let close: () -> Void
    @ObservedObject private var store = Store.shared
    @ObservedObject private var player = Player.shared
    @ObservedObject private var fly = Fly.shared
    @State private var coinsTab: Bool

    init(close: @escaping () -> Void, coinsTab: Bool = false) {
        self.close = close
        _coinsTab = State(initialValue: coinsTab)
    }

    @State private var panelH: CGFloat = 0

    var body: some View {
        GeometryReader { g in
            // the close button sticks out 10 pt: keep it inside the 16 pt screen margin too
            let w = min(g.size.width - Theme.margin * 2 - 20, 380)
            let cell = floor((w - 40 - 16) / 3)
            ZStack(alignment: .topTrailing) {
                ZStack {
                    Stretch("panel_parchment", cap: 0.3)
                    // short screens (SE): the balance pills repeat the HUD, so they go and the sheet fits
                    // at full size (no shrinking: text stays >= 12 pt)
                    let compact = g.size.height < 700
                    VStack(spacing: compact ? 6 : 10) {
                        GameText(L("shop"), size: 26, title: true)
                        if !compact {
                            HStack(spacing: 8) {
                                CurrencyPill(icon: "cur_gem", value: fmt(fly.shown("cur_gem", player.save.gems)), width: 120)
                                CurrencyPill(icon: "cur_coin", value: fmt(fly.shown("cur_coin", player.save.coins)), width: 120)
                            }
                        }
                        if Offers.coins || Piggy.on {
                            HStack(spacing: 8) {
                                tab(L("tab_gems"), on: !coinsTab) { coinsTab = false }
                                tab(L("tab_coins"), on: coinsTab) { coinsTab = true }
                            }
                        }
                        if coinsTab {
                            if Piggy.on { piggyBanner(width: w - 40) }
                            if Offers.coins {
                                HStack(spacing: 8) { ForEach(ShopItem.coinPacks) { packCell($0, size: cell, compact: compact) } }
                            }
                        } else {
                            if !player.save.starterBought { starterBanner(width: w - 40, compact: compact) }
                            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: 8), count: 3), spacing: 8) {
                                ForEach(ShopItem.gemPacks) { packCell($0, size: cell, compact: compact) }
                            }
                        }
                        Button { Task { await store.restore() } } label: {
                            GameText(L("restore"), size: 13, color: Theme.ink, outline: Theme.cream)
                                .frame(width: 220, height: 30)
                        }
                        .buttonStyle(PressStyle())
                    }
                    .padding(.vertical, g.size.height < 700 ? 10 : 22)
                }
                .frame(width: w)
                .fixedSize(horizontal: false, vertical: true)
                Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                    .buttonStyle(PressStyle())
                    .offset(x: 10, y: -10)
            }
            .frame(width: w)
            .background(GeometryReader { p in Color.clear.onAppear { panelH = p.size.height }
                .onChange(of: p.size.height) { panelH = $0 } })
            // never taller than the screen (iPhone SE): the whole sheet shrinks a little instead
            .scaleEffect(panelH > 0 ? min(1, (g.size.height - 36) / panelH) : 1)
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .onAppear { Track.log("shop_open", ["level": Player.shared.save.level]) }
    }

    private func tab(_ title: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button { Sound.shared.play(.tick); withAnimation(.easeInOut(duration: 0.2)) { action() } } label: {
            ZStack {
                Stretch(on ? "btn_green" : "btn_grey", cap: 0.3)
                GameText(title, size: 15)
            }
            .frame(width: 130, height: 44)
        }
        .buttonStyle(PressStyle())
    }

    /// the jug: grey button with "save N more" until it holds enough, then it can be opened
    private func piggyBanner(width: CGFloat) -> some View {
        let n = player.save.piggy
        let ready = n >= Piggy.open
        return ZStack {
            Stretch("panel_plank", cap: 0.3)
            // the name on its own row across the plank; under it the jug, the count and the price
            // (in one column the name and "N more to open" had 90 pt on SE: cut or out of the plank)
            VStack(spacing: 2) {
            GameText(L("piggy"), size: 15, lines: 1)
                .frame(width: width - 32, height: 20)
            HStack(spacing: 8) {
                Sprite(Piggy.art(n)).frame(width: 56, height: 62)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 3) {
                        Sprite("cur_gem").frame(width: 20, height: 20)
                        GameText("\(n) / \(max(n, Piggy.cap))", size: 13)
                    }
                    GameText(ready ? L("piggy_ready") : L("piggy_more", Piggy.open - n), size: 12, lines: 2, align: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ArtButton(art: "btn_green", title: store.price(.piggyJug), width: 90, height: 48,
                          enabled: ready && store.busy == nil, whyDisabled: L("piggy_more", Piggy.open - n)) {
                    Task { await store.buy(.piggyJug) }
                }
            }
            }
            .padding(.horizontal, 12)
        }
        .frame(width: width, height: 112)
    }

    private func starterBanner(width: CGFloat, compact: Bool = false) -> some View {
        Button { Router.shared.openOffer() } label: {
            ZStack {
                Stretch("panel_plank", cap: 0.3)
                HStack(spacing: 8) {
                    Sprite("offer_bundle").frame(width: compact ? 50 : 58, height: compact ? 56 : 66)
                    VStack(alignment: .leading, spacing: 2) {
                        GameText(L("starter"), size: compact ? 15 : 17, lines: 2, align: .leading)
                        GameText(L("starter_sub"), size: 12, lines: 2, align: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        Stretch("btn_green", cap: 0.3)
                        GameText(store.price(.starter), size: 16)
                    }
                    .frame(width: 84, height: 44)
                }
                .padding(.horizontal, 12)
            }
            .frame(width: width, height: compact ? 74 : 92)
        }
        .buttonStyle(PressStyle())
        .pulse(0.03)
    }

    /// `compact` (iPhone SE): shorter cells, so the sheet fits between the HUD pills and the bottom menu
    private func packCell(_ item: ShopItem, size: CGFloat, compact: Bool = false) -> some View {
        let busy = store.busy != nil
        return Button { Task { await store.buy(item) } } label: {
            ZStack(alignment: .top) {
                Stretch("panel_board", cap: 0.3)
                VStack(spacing: 2) {
                    Sprite(item.art).frame(width: size * (compact ? 0.6 : 0.72), height: size * (compact ? 0.5 : 0.62))
                    GameText(fmtFull(item.gems > 0 ? item.gems : item.coins), size: 16)
                    GameText(item.bonus > 0 ? "+\(item.bonus)%" : " ", size: 13)
                    ZStack {
                        Stretch(busy ? "btn_grey" : "btn_green", cap: 0.3)
                        GameText(store.price(item), size: 14)
                    }
                    .frame(width: size - 14, height: compact ? 30 : 34)
                }
                .padding(.top, compact ? 8 : 10)
                if let l = item.label {
                    ZStack {
                        Sprite(l == "best" ? "label_green" : "label_red")
                        GameText(L(l), size: 12).offset(y: -2)
                    }
                    .frame(width: size + 10, height: 32)
                    .offset(y: -6)
                }
            }
            .frame(width: size, height: compact ? size * 0.5 + 96 : size * 0.62 + 116)
        }
        .buttonStyle(PressStyle())
    }
}

/// The one-time starter pack: big bundle art, what is inside, one green buy button.
struct StarterOffer: View {
    let close: () -> Void
    @ObservedObject private var store = Store.shared
    private let item = ShopItem.starter

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    GameText(L("starter"), size: 26, title: true)
                    Sprite("offer_bundle").frame(width: 190, height: 160)
                        .bob(4, period: 2.2)
                    HStack(spacing: 14) {
                        content("cur_coins", fmtFull(item.coins))
                        content("cur_gems", fmtFull(item.gems))
                    }
                    HStack(spacing: 6) {
                        Sprite("cur_heart_inf").frame(width: 34, height: 34)
                        GameText(L("unlimited_1h"), size: 15, color: Theme.ink, outline: Theme.cream)
                    }
                    HStack(spacing: 14) {
                        content("bst_compass", "×2")
                        content("bst_free_turn", "×2")
                        content("bst_hammer", "×2")
                    }
                    ArtButton(art: "btn_green", title: store.price(item), width: 230, height: 64,
                              enabled: store.busy == nil) { Task { await store.buy(item) } }
                    GameText(L("once_only"), size: 12, color: Theme.ink, outline: Theme.cream)
                }
                .padding(.vertical, 22)
            }
            .frame(width: 320, height: 540)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
        .onAppear { Track.log("offer_view", ["offer": "starter", "level": Player.shared.save.level]) }
    }

    private func content(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Sprite(icon).frame(width: 40, height: 40)
            GameText(text, size: 17, color: Theme.ink, outline: Theme.cream)
        }
        .frame(width: 84)
    }
}

/// After a purchase: the same show as a chest. The pack bursts in with a ring and sparkles,
/// then every reward pops in one by one with a rising chime.
struct RewardPopup: View {
    let item: ShopItem
    let close: () -> Void
    // CI screenshots show the finished popup (its animation never runs there)
    @State private var pop = Services.isTesting
    @State private var shown = Services.isTesting ? 99 : 0
    @State private var burst: CGFloat = 0
    @State private var ringGone = false

    private var rows: [[(String, String)]] {
        var out: [[(String, String)]] = []
        var cur: [(String, String)] = []
        if item.gems > 0 { cur.append(("cur_gem", "+" + fmtFull(item.gems))) }
        if item.coins > 0 { cur.append(("cur_coin", "+" + fmtFull(item.coins))) }
        if item.shells > 0 { cur.append((Expedition.theme(Player.shared.save).currencyM, "+" + fmtFull(item.shells))) }
        if !cur.isEmpty { out.append(cur) }
        if let nb = item.boosters.values.max(), nb > 0 {
            out.append([("bst_compass", "×\(nb)"), ("bst_free_turn", "×\(nb)"), ("bst_hammer", "×\(nb)")])
        }
        return out
    }

    var body: some View {
        let all = rows
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 12) {
                GameText(L("thanks"), size: 26, title: true)
                ZStack {
                    Sprite("fx_ring").opacity(pop && !ringGone ? 0.85 : 0).scaleEffect(pop ? (ringGone ? 1.55 : 1.25) : 0.4)
                    ForEach(0..<8, id: \.self) { i in
                        let a = Double(i) / 8 * 2 * .pi
                        Sprite(i % 2 == 0 ? "fx_sparkle_a" : "fx_sparkle_b").frame(width: 28, height: 34)
                            .offset(x: CGFloat(cos(a)) * 90 * burst, y: CGFloat(sin(a)) * 80 * burst)
                            .opacity(burst > 0 ? Double(1 - burst) : 0)
                    }
                    Sprite(item.art).frame(width: 150, height: 130)
                        .scaleEffect(pop ? 1 : 0.4)
                }
                .frame(height: 130)
                ForEach(0..<all.count, id: \.self) { r in
                    HStack(spacing: r == 0 ? 14 : 10) {
                        ForEach(0..<all[r].count, id: \.self) { k in
                            let idx = all[..<r].reduce(0) { $0 + $1.count } + k
                            row(all[r][k].0, all[r][k].1)
                                .scaleEffect(shown > idx ? 1 : 0.3)
                                .opacity(shown > idx ? 1 : 0)
                        }
                    }
                }
                if item.unlimitedHours > 0 {
                    HStack(spacing: 6) {
                        Sprite("cur_heart_inf").frame(width: 32, height: 32)
                        GameText(L("unlimited_1h"), size: 15, color: Theme.ink, outline: Theme.cream)
                    }
                }
                ArtButton(art: "btn_green", title: L("great"), width: 200, height: 60) {
                    // still revealing: show everything now, close on the next tap
                    if shown < all.reduce(0, { $0 + $1.count }) {
                        withAnimation(.easeOut(duration: 0.2)) { pop = true; shown = 99 }
                        return
                    }
                    close()
                }
            }
            .padding(.vertical, 22)
            BuildBurst(trigger: pop ? 1 : 0).allowsHitTesting(false)
        }
        .frame(width: 320, height: item.boosters.isEmpty ? 360 : 450)
        .onAppear {
            Fly.shared.hold("cur_gem", item.gems); Fly.shared.hold("cur_coin", item.coins)
        }
        .onDisappear { Fly.shared.launch(["cur_gem", "cur_coin"], from: Fly.screenCentre) }
        .task {
            let n = all.reduce(0) { $0 + $1.count }
            if Services.isTesting { return }
            Haptic.win(); Sound.shared.play(.win)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { pop = true }
            withAnimation(.easeOut(duration: 0.7)) { burst = 1 }
            withAnimation(.easeOut(duration: 0.8).delay(0.5)) { ringGone = true }
            try? await Task.sleep(nanoseconds: 380_000_000)
            for i in 0..<n where !Task.isCancelled && shown < n {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { shown = i + 1 }
                Sound.shared.play(.coin, volume: 0.6, step: i); Haptic.tap()
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Sprite(icon).frame(width: 36, height: 36)
            GameText(text, size: 20, color: Theme.ink, outline: Theme.cream)
        }
    }
}


/// Out of lives (from Home or after a loss): all lives for gems, one hour unlimited for gems,
/// or one life for a video (3 a day). Short of gems -> the shop. Next-life timer on top.
struct LivesPopup: View {
    let close: () -> Void
    @ObservedObject private var player = Player.shared
    @ObservedObject private var ads = Ads.shared
    @State private var now = Date()
    @State private var busy = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    GameText(player.save.lives > 0 ? L("lives_n", player.save.lives, Player.maxLives) : L("lives_out_title"),
                             size: 26, title: true)
                    Sprite("panda_sleep").frame(width: 130, height: 110)
                    if let s = player.nextLifeIn(now: now) {
                        let t = Int(s)
                        GameText(L("next_life", "\(t / 60):" + String(format: "%02d", t % 60)), size: 16,
                                 color: Theme.ink, outline: Theme.cream)
                    }
                    // the free way first; a paid button that is out of reach says how far ("you have 35 of 90")
                    ArtButton(art: "btn_orange", title: L("video_life"), subtitle: ads.rewardedReady
                                ? L("ad_lives_left", player.adLivesLeft) : L("ad_loading"),
                              icon: "ic_play", width: 270, height: 70,
                              enabled: ads.rewardedReady && player.adLivesLeft > 0,
                              whyDisabled: player.adLivesLeft > 0 ? L("ad_not_ready") : L("ad_lives_done")) {
                        Ads.shared.showRewarded(placement: "life") { ok in
                            if ok { Player.shared.noteAdLife(); Player.shared.update { $0.lives = min(Player.maxLives, $0.lives + 1) }; close() }
                            else { Router.shared.say(L("ad_not_ready")) }
                        }
                    }
                    let refillPrice = Prices.refill(missing: Player.maxLives - player.save.lives)
                    ArtButton(art: player.save.gems >= refillPrice ? "btn_green" : "btn_orange", title: L("refill"),
                              subtitle: player.save.gems >= refillPrice ? L("refill_sub", refillPrice)
                                : L("have_of", player.save.gems, refillPrice),
                              icon: "cur_heart", width: 270, height: 70,
                              enabled: !player.unlimited, whyDisabled: L("lives_free")) {
                        guard !busy else { return }
                        if player.save.gems < refillPrice { Router.shared.openShop("refill_lives"); return }
                        busy = true
                        if player.buyFullLives() { Sound.shared.play(.coin); close() } else { busy = false }
                    }
                    ArtButton(art: player.save.gems >= Prices.unlimited1h ? "btn_blue" : "btn_orange", title: L("unlimited_btn"),
                              subtitle: player.save.gems >= Prices.unlimited1h ? L("for_gems", Prices.unlimited1h)
                                : L("have_of", player.save.gems, Prices.unlimited1h),
                              icon: "cur_heart_inf", width: 270, height: 70) {
                        guard !busy else { return }
                        if player.save.gems < Prices.unlimited1h { Router.shared.openShop("unlimited_1h"); return }
                        busy = true
                        if player.buyUnlimitedHour() { Sound.shared.play(.coin); close() } else { busy = false }
                    }
                }
                .padding(.vertical, 20)
            }
            .frame(width: 320, height: 520)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
        .onReceive(tick) { now = $0; Player.shared.refillLives(now: $0)
            if Player.shared.save.lives >= Player.maxLives || Player.shared.unlimited { close() } }
        .onAppear {
            // out of lives is the moment the starter pack helps most: shown once, by itself
            let p = Player.shared
            // not over a lost level (no sales pitch at the moment of defeat), and its own once-flag
            var onLevel = false
            if case .level = Router.shared.screen { onLevel = true }
            if !p.save.starterBought && !p.hasLives && !onLevel && !Services.isTesting
                && !UserDefaults.standard.bool(forKey: "starterAutoLives") {
                UserDefaults.standard.set(true, forKey: "starterAutoLives")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { Router.shared.openOffer() }
            }
        }
    }
}

/// One-item offer: the stuck pack after a 3rd loss, the expedition backpack.
struct SpecialOffer: View {
    let item: ShopItem
    let close: () -> Void
    @ObservedObject private var store = Store.shared

    var body: some View {
        let stuck = item.id == ShopItem.stuck.id
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    GameText(L(stuck ? "stuck_title" : "backpack_title"), size: 24, title: true)
                    Sprite(item.art).frame(width: 190, height: 160)
                        .bob(3, period: 2.4)
                    GameText(L(stuck ? "stuck_sub" : Expedition.theme(Player.shared.save).backpackKey), size: 14,
                             color: Theme.ink, outline: Theme.cream, lines: 2)
                        .frame(width: 270)
                    HStack(spacing: 10) {
                        if item.shells > 0 { content(Expedition.theme(Player.shared.save).currencyM, "+\(item.shells)") }
                        if item.gems > 0 { content("cur_gems", "+\(item.gems)") }
                    }
                    HStack(spacing: 10) {
                        content("bst_compass", "×\(item.boosters["compass"] ?? 0)")
                        content("bst_free_turn", "×\(item.boosters["turn"] ?? 0)")
                        content("bst_hammer", "×\(item.boosters["hammer"] ?? 0)")
                    }
                    ArtButton(art: "btn_green", title: store.price(item), width: 230, height: 64,
                              enabled: store.busy == nil) { Task { await store.buy(item) } }
                }
                .padding(.vertical, 22)
            }
            .frame(width: 320, height: 540)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }

    private func content(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Sprite(icon).frame(width: 40, height: 40)
            GameText(text, size: 17, color: Theme.ink, outline: Theme.cream)
        }
        .frame(width: 88)
    }
}
