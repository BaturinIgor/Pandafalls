//
//  HomeView.swift
//  Home: the island being restored fills the screen. One big Play, one build bubble,
//  a thin HUD on top, a bottom bar. No logo, nothing that is not needed right now.
//

import SwiftUI

struct HomeView: View {
    @ObservedObject private var player = Player.shared
    @State private var now = Date()
    @State private var buildPop = false

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            ZStack {
                Backdrop(player.islandImage)
                    .id(player.islandImage)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.6), value: player.islandImage)

                VStack(spacing: 10) {
                    hud(width: w - Theme.margin * 2)
                        .padding(.top, 4)
                    IslandProgress(step: player.save.islandStep, total: Island.steps,
                                   width: min(280, w - Theme.margin * 2 - 70))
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
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { d in
            now = d
            Player.shared.refillLives(now: d)
        }
    }

    // MARK: HUD

    private func hud(width: CGFloat) -> some View {
        let pillW = min(104, (width - 56 - 24) / 3)
        let lives = player.save.lives
        let livesText: String = {
            if lives >= Player.maxLives { return L("full") }
            if let s = Player.shared.nextLifeIn(now: now) {
                let t = Int(s)
                return "\(lives) · \(t / 60):" + String(format: "%02d", t % 60)
            }
            return "\(lives)"
        }()
        return HStack(spacing: 8) {
            CurrencyPill(icon: "cur_heart", value: livesText, width: pillW)
            CurrencyPill(icon: "cur_coin", value: fmt(player.save.coins), width: pillW)
            CurrencyPill(icon: "cur_gem", value: fmt(player.save.gems), width: pillW)
            Spacer(minLength: 0)
            RoundButton(icon: "ic_gear", size: 48) { Router.shared.soon("settings") }
        }
        .frame(width: width)
    }

    // MARK: side hooks (left: daily + rating, right: event + offer)

    private func sideButtons(width: CGFloat) -> some View {
        HStack(alignment: .top) {
            VStack(spacing: 14) {
                RoundButton(icon: "ic_calendar", caption: L("daily"), size: 58, dot: true) { Router.shared.soon("daily") }
                RoundButton(icon: "cur_trophy", caption: L("rating"), size: 58) { Router.shared.soon("rating") }
            }
            Spacer(minLength: 0)
            VStack(spacing: 14) {
                Button { Router.shared.soon("event") } label: {
                    ZStack(alignment: .topTrailing) {
                        Sprite("event_card").frame(width: 76, height: 92)
                        Sprite("dot_red").frame(width: 18, height: 18).offset(x: 2, y: -2)
                    }
                }
                .buttonStyle(PressStyle())
                .bob(4, period: 2.0)
                Button { Router.shared.soon("offer") } label: {
                    Sprite("offer_cloud").frame(width: 84, height: 70)
                }
                .buttonStyle(PressStyle())
                .bob(5, period: 2.6)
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
        let affordable = cost.map { player.save.stars >= $0 } ?? true
        return Button {
            if cost == nil {
                if player.save.island < Island.count {
                    Track.islandDone(player.save.island)
                    withAnimation(.easeInOut(duration: 0.6)) { Player.shared.nextIsland() }
                    Cloud.shared.push(force: true)
                } else {
                    Router.shared.say(L("island_done"))
                }
                return
            }
            if Player.shared.build() {
                Track.build(island: player.save.island, step: player.save.islandStep, stars: cost ?? 0)
                Cloud.shared.push()
                Haptic.win()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { buildPop = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { buildPop = false }
                }
            } else if let c = cost {
                Router.shared.say(L("need_stars", c - player.save.stars))
            }
        } label: {
            VStack(spacing: -10) {
                ZStack {
                    Sprite("build_bubble")
                    if cost != nil {
                        Sprite("build_ghost_bridge").padding(30).opacity(0.85)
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
                            GameText("\(player.save.stars)/\(c)", size: 17)
                        } else {
                            GameText(player.save.island < Island.count ? L("next_island") : L("island_done"), size: 15)
                        }
                    }
                }
                .frame(width: 150, height: 44)
            }
            .scaleEffect(buildPop ? 1.15 : 1)
            .saturation(affordable ? 1 : 0.35)
            .id("bubble\(step)\(affordable)")
            .modifier(Pulse(amount: 0.06, active: affordable))
        }
        .buttonStyle(PressStyle())
        .bob(6, period: 1.8)
        .frame(maxHeight: .infinity, alignment: .center)
    }

    // MARK: play

    private var playButton: some View {
        let hasLives = player.save.lives > 0
        return Group {
            if hasLives {
                ArtButton(art: "btn_green", title: L("play"), subtitle: L("level_n", player.save.level),
                          width: 270, height: 88) {
                    Router.shared.go(.level(player.save.level))
                }
            } else {
                ArtButton(art: "btn_orange", title: L("life_for_ad"), icon: "cur_heart",
                          width: 270, height: 88) {
                    Ads.shared.showRewarded(placement: "life") { ok in
                        if ok { Player.shared.update { $0.lives = max($0.lives, 1) } }
                        else { Router.shared.say(L("ad_not_ready")) }
                    }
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
                                         ("ic_podium", "rating"), ("ic_scroll", "album")]
        let cell = min(68, (width - 24) / 5)
        return ZStack {
            Stretch("panel_plank", cap: 0.25)
            HStack(spacing: 0) {
                ForEach(items, id: \.0) { item in
                    let selected = item.1 == "island"
                    Button {
                        if !selected { Router.shared.soon(item.1) }
                    } label: {
                        VStack(spacing: 0) {
                            Sprite(item.0).frame(width: cell * (selected ? 0.72 : 0.6), height: cell * (selected ? 0.72 : 0.6))
                            GameText(L(item.1), size: 12)
                        }
                        .frame(width: cell)
                        .saturation(selected ? 1 : 0.2)
                        .opacity(selected ? 1 : 0.8)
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
