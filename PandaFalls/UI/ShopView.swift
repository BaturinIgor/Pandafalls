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

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width - Theme.margin * 2, 380)
            let cell = floor((w - 40 - 16) / 3)
            ZStack(alignment: .topTrailing) {
                ZStack {
                    Stretch("panel_parchment", cap: 0.3)
                    VStack(spacing: 10) {
                        GameText(L("shop"), size: 26, title: true)
                        CurrencyPill(icon: "cur_gem", value: fmt(player.save.gems), width: 130)
                        if !player.save.starterBought { starterBanner(width: w - 40) }
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: 8), count: 3), spacing: 8) {
                            ForEach(ShopItem.gemPacks) { packCell($0, size: cell) }
                        }
                        Button { Task { await store.restore() } } label: {
                            GameText(L("restore"), size: 13, color: Theme.ink, outline: Theme.cream)
                                .frame(width: 220, height: 30)
                        }
                        .buttonStyle(PressStyle())
                    }
                    .padding(.vertical, 22)
                }
                .frame(width: w)
                .fixedSize(horizontal: false, vertical: true)
                Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                    .buttonStyle(PressStyle())
                    .offset(x: 10, y: -10)
            }
            .frame(width: w)
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .onAppear { Track.log("shop_open", ["level": Player.shared.save.level]) }
    }

    private func starterBanner(width: CGFloat) -> some View {
        Button { Router.shared.openOffer() } label: {
            ZStack {
                Stretch("panel_plank", cap: 0.3)
                HStack(spacing: 8) {
                    Sprite("offer_bundle").frame(width: 76, height: 76)
                    VStack(alignment: .leading, spacing: 2) {
                        GameText(L("starter"), size: 18)
                        GameText(L("starter_sub"), size: 12)
                    }
                    .frame(width: width - 76 - 96 - 24, alignment: .leading)
                    ZStack {
                        Stretch("btn_green", cap: 0.3)
                        GameText(store.price(.starter), size: 16)
                    }
                    .frame(width: 90, height: 44)
                }
            }
            .frame(width: width, height: 92)
        }
        .buttonStyle(PressStyle())
        .pulse(0.03)
    }

    private func packCell(_ item: ShopItem, size: CGFloat) -> some View {
        let busy = store.busy != nil
        return Button { Task { await store.buy(item) } } label: {
            ZStack(alignment: .top) {
                Stretch("panel_board", cap: 0.3)
                VStack(spacing: 2) {
                    Sprite(item.art).frame(width: size * 0.72, height: size * 0.62)
                    GameText(fmt(item.gems), size: 16)
                    ZStack {
                        Stretch(busy ? "btn_grey" : "btn_green", cap: 0.3)
                        GameText(store.price(item), size: 14)
                    }
                    .frame(width: size - 14, height: 34)
                }
                .padding(.top, 10)
                if let l = item.label {
                    ZStack {
                        Sprite(l == "best" ? "label_green" : "label_red")
                        GameText(L(l), size: 12).offset(y: -2)
                    }
                    .frame(width: size + 6, height: 30)
                    .offset(y: -14)
                }
            }
            .frame(width: size, height: size * 0.62 + 100)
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
                    ZStack(alignment: .topTrailing) {
                        Sprite("offer_bundle").frame(width: 190, height: 170)
                            .bob(4, period: 2.2)
                        ZStack {
                            Sprite("label_sun")
                            GameText("×5", size: 20)
                        }
                        .frame(width: 70, height: 70)
                        .offset(x: 30, y: -6)
                    }
                    HStack(spacing: 14) {
                        content("cur_coins", fmt(item.coins))
                        content("cur_gems", fmt(item.gems))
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
            .frame(width: 320, height: 520)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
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

/// After a purchase: what arrived, with a burst of sparkles.
struct RewardPopup: View {
    let item: ShopItem
    let close: () -> Void
    @State private var pop = false

    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 12) {
                GameText(L("thanks"), size: 26, title: true)
                Sprite(item.art).frame(width: 150, height: 130)
                    .scaleEffect(pop ? 1 : 0.4)
                    .animation(.spring(response: 0.45, dampingFraction: 0.55), value: pop)
                HStack(spacing: 14) {
                    if item.gems > 0 { row("cur_gem", "+" + fmt(item.gems)) }
                    if item.coins > 0 { row("cur_coin", "+" + fmt(item.coins)) }
                }
                ArtButton(art: "btn_green", title: L("great"), width: 200, height: 60, action: close)
            }
            .padding(.vertical, 22)
            BuildBurst(trigger: pop ? 1 : 0).allowsHitTesting(false)
        }
        .frame(width: 300, height: 360)
        .onAppear { pop = true }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Sprite(icon).frame(width: 36, height: 36)
            GameText(text, size: 20, color: Theme.ink, outline: Theme.cream)
        }
    }
}
