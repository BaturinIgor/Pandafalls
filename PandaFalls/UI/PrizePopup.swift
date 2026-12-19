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
    // CI screenshots show the finished popup (its animation never runs there)
    @State private var open = Services.isTesting
    @State private var shown = Services.isTesting ? 99 : 0
    @State private var ringGone = false
    /// a tap during the show reveals everything at once; the next tap closes
    @State private var wiggle = false
    @State private var glow = false
    @State private var burst: CGFloat = 0

    /// a booster or a big pile of gems: a longer, brighter build-up before the lid flies off
    private var rare: Bool { prize.booster != nil || prize.gems >= 50 || prize.homeAfter }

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
                    // build-up: a warm glow breathes behind the shaking chest
                    Sprite("fx_ring").opacity(glow && !open ? 0.55 : 0).scaleEffect(glow ? 1.05 : 0.8)
                    Sprite("fx_ring").opacity(open && !ringGone ? 0.9 : 0).scaleEffect(open ? (ringGone ? 1.6 : 1.3) : 0.4)
                    // the lid flies off: sparkles shoot out and fade
                    ForEach(0..<8, id: \.self) { i in
                        let a = Double(i) / 8 * 2 * .pi
                        Sprite(i % 2 == 0 ? "fx_sparkle_a" : "fx_sparkle_b").frame(width: 30, height: 36)
                            .offset(x: CGFloat(cos(a)) * 95 * burst, y: CGFloat(sin(a)) * 95 * burst)
                            .opacity(burst > 0 ? Double(1 - burst) : 0)
                    }
                    // the star chest swaps to its own open art as it bursts
                    let openArt = prize.chest == "star_chest" ? "star_chest_open" : prize.chest
                    Sprite(prize.chest).scaleEffect(open ? 1 : 0.6).opacity(open && openArt != prize.chest ? 0 : 1)
                    Sprite(openArt).scaleEffect(open ? 1 : 0.6).opacity(open ? 1 : 0)
                }
                .rotationEffect(.degrees(wiggle ? 6 : 0), anchor: .bottom)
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
                    Sound.shared.play(.tick)
                    if !open || shown < items.count {
                        // still opening: show every reward now, close on the next tap
                        withAnimation(.easeOut(duration: 0.2)) { open = true; shown = 99; wiggle = false; glow = false }
                        return
                    }
                    close()
                }
            }
            .padding(.vertical, 24)
        }
        .frame(width: 320, height: 430)
        .onAppear { Fly.shared.hold("cur_coin", prize.coins); Fly.shared.hold("cur_gem", prize.gems) }
        .onDisappear { Fly.shared.launch(["cur_coin", "cur_gem"], from: Fly.screenCentre) }
        .task {
            if Services.isTesting { return }
            // the chest shakes first (longer and with a glow when it holds something rare), then bursts
            let shakes = Motion.calm ? 0 : (rare ? 5 : 3)
            withAnimation(.easeInOut(duration: 0.5)) { glow = true }
            for k in 0..<shakes where !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.07).repeatCount(3, autoreverses: true)) { wiggle = true }
                if open { break }   // the player tapped to skip
                Haptic.tap(); Sound.shared.play(.tick, volume: 0.5, step: k)
                try? await Task.sleep(nanoseconds: 210_000_000)
                withAnimation(.easeOut(duration: 0.05)) { wiggle = false }
                try? await Task.sleep(nanoseconds: UInt64(rare ? 160_000_000 : 90_000_000))
            }
            guard !Task.isCancelled else { return }   // closed during the shake: no fanfare afterwards
            Haptic.win(); Sound.shared.play(.win)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { open = true }
            withAnimation(.easeOut(duration: 0.7)) { burst = 1 }
            withAnimation(.easeOut(duration: 0.8).delay(0.5)) { ringGone = true }
            if rare { Sound.shared.play(.sparkle, volume: 0.8) }
            try? await Task.sleep(nanoseconds: rare ? 600_000_000 : 350_000_000)
            for i in 1...max(1, items.count) where !Task.isCancelled && shown < items.count {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { shown = i }
                Sound.shared.play(.coin, volume: 0.6, step: i - 1); Haptic.tap()
                try? await Task.sleep(nanoseconds: UInt64(rare ? 380_000_000 : 250_000_000))
            }
        }
    }
}
