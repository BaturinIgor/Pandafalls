//
//  PrizePopup.swift
//  What a chest gave (star chest, expedition chapter): the chest bursts open, every reward
//  pops in one by one with a sound. Art only from Resources/Art.
//

import SwiftUI

struct Prize: Equatable {
    let title: String
    let chest: String
    let coins: Int
    let gems: Int
    let booster: String?
    /// a new expedition: the button says "Let's go!" and leads there
    var openExpedition = false
    /// the expedition's main prize: home afterwards, where it now stands
    var homeAfter = false
}

struct PrizePopup: View {
    let prize: Prize
    let close: () -> Void
    @State private var open = false
    @State private var shown = 0

    private var items: [(String, String)] {
        var out: [(String, String)] = []
        if prize.coins > 0 { out.append(("cur_coins", "+\(prize.coins)")) }
        if prize.gems > 0 { out.append(("cur_gems", "+\(prize.gems)")) }
        if let b = prize.booster {
            out.append((["compass": "bst_compass", "turn": "bst_free_turn", "hammer": "bst_hammer"][b] ?? "cur_gift", "+1"))
        }
        return out
    }

    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 14) {
                GameText(prize.title, size: 26, title: true)
                ZStack {
                    Sprite("fx_ring").opacity(open ? 0.9 : 0).scaleEffect(open ? 1.3 : 0.4)
                    // the star chest swaps to its own open art as it bursts
                    let openArt = prize.chest == "star_chest" ? "star_chest_open" : prize.chest
                    Sprite(prize.chest).scaleEffect(open ? 1 : 0.6).opacity(open && openArt != prize.chest ? 0 : 1)
                    Sprite(openArt).scaleEffect(open ? 1 : 0.6).opacity(open ? 1 : 0)
                }
                .frame(width: 150, height: 150)
                HStack(spacing: 14) {
                    ForEach(Array(items.enumerated()), id: \.offset) { i, it in
                        VStack(spacing: 2) {
                            Sprite(it.0).frame(width: 52, height: 52)
                            GameText(it.1, size: 22)
                        }
                        .frame(width: 76)
                        .scaleEffect(shown > i ? 1 : 0.3)
                        .opacity(shown > i ? 1 : 0)
                    }
                }
                .frame(height: 86)
                ArtButton(art: "btn_green", title: L(prize.openExpedition ? "intro_go" : "take"), width: 220, height: 64) {
                    Sound.shared.play(.tick); close()
                }
            }
            .padding(.vertical, 24)
        }
        .frame(width: 320, height: 430)
        .onAppear { Fly.shared.hold("cur_coin", prize.coins); Fly.shared.hold("cur_gem", prize.gems) }
        .onDisappear { Fly.shared.launch(["cur_coin", "cur_gem"], from: Fly.screenCentre) }
        .task {
            if Services.isTesting { open = true; shown = items.count; return }
            Haptic.win(); Sound.shared.play(.win)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { open = true }
            try? await Task.sleep(nanoseconds: 350_000_000)
            for i in 1...max(1, items.count) where !Task.isCancelled {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { shown = i }
                Sound.shared.play(.coin, volume: 0.6); Haptic.tap()
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
        }
    }
}
