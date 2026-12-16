//
//  LevelView.swift
//  One level: goal bar, moves, the board on its island, the panda, boosters, win / lose popups.
//

import SwiftUI

struct LevelScreen: View {
    let level: Int
    @StateObject private var session: GameSession
    @ObservedObject private var player = Player.shared

    init(level: Int) {
        self.level = level
        let def = LevelStore.shared.level(level) ?? LevelDef.empty
        _session = StateObject(wrappedValue: GameSession(def: def))
    }

    /// Screenshot / test hook: show an existing session.
    init(level: Int, session: GameSession) {
        self.level = level
        _session = StateObject(wrappedValue: session)
    }

    var body: some View {
        LevelView(level: level, session: session)
    }
}

struct LevelView: View {
    let level: Int
    @ObservedObject var session: GameSession
    @ObservedObject private var player = Player.shared
    @State private var paidOut = false
    @State private var boostersUsed = 0

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            ZStack {
                Backdrop("bg_world_\(min(Island.count, max(1, player.save.island)))")
                VStack(spacing: 8) {
                    topBar(width: w - Theme.margin * 2)
                        .padding(.top, 4)
                    BoardView(session: session,
                              size: CGSize(width: w - Theme.margin, height: max(100, g.size.height - 250)))
                        .frame(maxHeight: .infinity)
                    bottomBar(width: w - Theme.margin * 2)
                        .padding(.bottom, 6)
                }
                .frame(width: w)
                .frame(maxWidth: .infinity)

                if session.state == .won {
                    Scrim().transition(.opacity)
                    WinPopup(level: level, movesLeft: session.movesLeft) { next() }
                        .transition(.opacity)
                }
                if session.state == .lost {
                    Scrim().transition(.opacity)
                    LosePopup(canBuy: player.save.gems >= 20, gems: player.save.gems,
                              buy: {
                                  if Player.shared.spendGems(20) {
                                      Track.spend("gems", 20, on: "plus5_moves")
                                      withAnimation(.easeInOut(duration: 0.25)) { session.buyMoves() }
                                  }
                              },
                              watchAd: {
                                  Ads.shared.showRewarded(placement: "moves") { ok in
                                      if ok { withAnimation(.easeInOut(duration: 0.25)) { session.buyMoves(3) } }
                                      else { Router.shared.say(L("ad_not_ready")) }
                                  }
                              },
                              giveUp: {
                                  track("give_up")
                                  Player.shared.loseLife()
                                  Router.shared.go(.home)
                              })
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: session.state)
        }
        .onAppear {
            Track.levelStart(level, moves: session.def.moves, lives: player.save.lives)
        }
        .onChange(of: session.state) { s in
            if s == .won {
                Haptic.win()
                track("win")
            } else if s == .lost {
                track("out_of_moves")
            }
        }
    }

    // MARK: top bar: back, goals, moves

    private func topBar(width: CGFloat) -> some View {
        // goal bar (2.79 : 1) + moves plaque (1.15 : 1) + back button must fit in the width
        let h: CGFloat = min(80, floor((width - 52 - 16) / (2.79 + 1.15)))
        return HStack(spacing: 8) {
            Button {
                if session.movesLeft < session.def.moves && session.state == .playing {
                    track("quit")
                    Player.shared.loseLife()
                }
                Router.shared.go(.home)
            } label: {
                Sprite("btn_back").frame(width: 52, height: 52)
            }
            .buttonStyle(PressStyle())

            Spacer(minLength: 0)
            GoalBar(session: session, height: h)
            Spacer(minLength: 0)

            MovesPlaque(moves: session.movesLeft, height: h)
        }
        .frame(width: width, height: h)
    }

    // MARK: bottom: panda + boosters

    private func bottomBar(width: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: 10) {
            PandaIdle(state: session.state)
                .frame(width: 104, height: 104)
            Spacer(minLength: 0)
            BoosterButton(art: "bst_compass", count: player.save.boosters["compass"] ?? 0,
                          enabled: session.state == .playing) {
                guard (Player.shared.save.boosters["compass"] ?? 0) > 0 else { Router.shared.soon("booster_shop"); return }
                if session.showHint() { _ = Player.shared.useBooster("compass"); used("compass") }
            }
            BoosterButton(art: "bst_free_turn", count: player.save.boosters["turn"] ?? 0,
                          enabled: session.state == .playing) {
                guard (Player.shared.save.boosters["turn"] ?? 0) > 0 else { Router.shared.soon("booster_shop"); return }
                if session.fixOne() { _ = Player.shared.useBooster("turn"); used("turn") }
            }
            BoosterButton(art: "bst_hammer", count: player.save.boosters["hammer"] ?? 0, enabled: false) {
                Router.shared.soon("hammer")
            }
        }
        .frame(width: width, height: 108)
    }

    private func used(_ id: String) {
        boostersUsed += 1
        Haptic.thud()
        Track.booster(id, level: level)
    }

    private func track(_ result: String) {
        Track.levelEnd(level, result: result, movesLeft: session.movesLeft,
                       movesUsed: session.def.moves + session.extraMovesBought * 5 - session.movesLeft,
                       extraBought: session.extraMovesBought, boosters: boostersUsed)
    }

    private func next() {
        guard !paidOut else { return }
        paidOut = true
        let coins = Player.winCoins(movesLeft: session.movesLeft)
        Player.shared.win(level: level, movesLeft: session.movesLeft)
        Track.earn("coins", coins, from: "level_win")
        Track.earn("stars", 1, from: "level_win")
        Cloud.shared.push()
        Ads.shared.askTrackingIfNeeded(level: level)
        Router.shared.go(.home)
    }
}

extension LevelDef {
    /// Fallback when levels.json is missing: never crash, show an empty board.
    static let empty = LevelDef(id: 0, w: 3, h: 3, moves: 1, need: 0,
                                tiles: ["R R R", "R R R", "R R R"], sol: ["0 0 0", "0 0 0", "0 0 0"])
}

/// Goal: the wooden bar has three round sockets in the art. Goals sit in them (centre first,
/// then left, right); each shows how many are left, or a check when done.
struct GoalBar: View {
    @ObservedObject var session: GameSession
    let height: CGFloat
    /// socket centres (x as a fraction of the bar width) and their size (fraction of the bar height)
    private static let sockets: [(x: CGFloat, d: CGFloat)] = [(0.5, 0.66), (0.183, 0.5), (0.817, 0.5)]

    var body: some View {
        let goals = Array(session.goalsLeft.prefix(3))
        let w = height * 2.79
        ZStack {
            Sprite("goal_bar")
            ForEach(Array(goals.enumerated()), id: \.offset) { i, g in
                let sock = Self.sockets[i]
                let d = height * sock.d
                let done = g.1 == 0
                ZStack {
                    Sprite(icon(g.0)).frame(width: d * 0.86, height: d * 0.86)
                        .saturation(done ? 0.6 : 1)
                    if done {
                        Sprite("ic_check").frame(width: d * 0.5, height: d * 0.5)
                            .offset(x: d * 0.36, y: d * 0.32)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        ZStack {
                            Sprite("count_badge")
                            GameText("\(g.1)", size: max(12, d * 0.26))
                        }
                        .frame(width: d * 0.48, height: d * 0.48)
                        .offset(x: d * 0.36, y: d * 0.32)
                    }
                }
                .frame(width: d, height: d)
                .position(x: w * sock.x, y: height / 2)
                .animation(.spring(response: 0.4, dampingFraction: 0.5), value: done)
            }
        }
        .frame(width: w, height: height)
    }

    private func icon(_ k: TileKind) -> String {
        k == .garden ? "goal_flowers" : "goal_pond"
    }
}

/// Moves left on a plaque; at 5 and below the alarm art takes over and pulses.
struct MovesPlaque: View {
    let moves: Int
    let height: CGFloat

    var body: some View {
        let alarm = moves <= 5
        ZStack {
            Sprite(alarm ? "moves_alarm" : "plaque")
            VStack(spacing: -2) {
                GameText(L("moves"), size: 12)
                GameText("\(moves)", size: height * 0.36, color: alarm ? Color(red: 1, green: 0.86, blue: 0.8) : Theme.cream)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: moves)
            }
        }
        .frame(width: height * 1.15, height: height)
        .modifier(Pulse(amount: 0.06, active: alarm))
        .id(alarm)
    }
}

/// Booster: round wooden button, booster art, count badge. Greyed (not hidden) when it can't be used.
struct BoosterButton: View {
    let art: String
    let count: Int
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Sprite("btn_round_brown")
                Sprite(art).padding(10)
                ZStack {
                    Sprite("count_badge")
                    GameText("\(count)", size: 13)
                }
                .frame(width: 26, height: 26)
                .offset(x: 22, y: 22)
            }
            .frame(width: 64, height: 64)
            .saturation(enabled ? 1 : 0)
            .opacity(enabled ? 1 : 0.75)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
    }
}

/// The panda by the board: blinks now and then, cheers on a win, sad on a loss.
struct PandaIdle: View {
    let state: GameSession.State
    @State private var frame = 0

    var body: some View {
        Group {
            switch state {
            case .won: Sprite("panda_win")
            case .lost: Sprite("panda_lose")
            case .playing: Sprite(frame == 0 ? "panda_master" : "panda_blink_\(frame)")
            }
        }
        .bob(3, period: 2.2)
        .task {
            // Blink every few seconds: a short task loop, cancelled with the view (no stuck timeline).
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64.random(in: 2_500_000_000...4_500_000_000))
                for f in [1, 2, 3, 0] {
                    if Task.isCancelled { return }
                    frame = f
                    try? await Task.sleep(nanoseconds: 70_000_000)
                }
            }
        }
    }
}

/// Win: ribbon, happy panda, star, coins counting up (leftover moves turn into coins), one button.
struct WinPopup: View {
    let level: Int
    let movesLeft: Int
    let onNext: () -> Void
    @State private var shown = 10
    @State private var appear = false

    var body: some View {
        let total = Player.winCoins(movesLeft: movesLeft)
        VStack(spacing: 0) {
            ZStack {
                Stretch("win_ribbon", cap: 0.3).frame(width: 320, height: 92)
                GameText(L("win_title"), size: 30, title: true).offset(y: -6)
            }
            .zIndex(1)
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    Sprite("panda_win").frame(width: 150, height: 150)
                        .scaleEffect(appear ? 1 : 0.4)
                    HStack(spacing: 22) {
                        HStack(spacing: 6) {
                            Sprite("cur_star").frame(width: 44, height: 44)
                            GameText("+1", size: 26)
                        }
                        HStack(spacing: 6) {
                            Sprite("cur_coins").frame(width: 44, height: 44)
                            GameText("+\(shown)", size: 26)
                                .frame(width: 70, alignment: .leading)
                        }
                    }
                    if movesLeft > 0 {
                        HStack(spacing: 6) {
                            CascadeSprite().frame(width: 34, height: 44)
                            GameText(L("moves_to_coins", movesLeft), size: 15)
                        }
                        .opacity(appear ? 1 : 0)
                    }
                    ArtButton(art: "btn_green", title: L("next"), width: 230, height: 72, action: onNext)
                        .pulse(0.04)
                }
                .padding(.top, 34)
                .padding(.bottom, 26)
            }
            .frame(width: 320, height: 400)
            .offset(y: -30)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { appear = true }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000)
                while shown < total {
                    shown = min(total, shown + 2)
                    Haptic.tap()
                    try? await Task.sleep(nanoseconds: 90_000_000)
                }
            }
        }
    }
}

/// Lose: offer 5 more moves for gems (greyed if not enough), or give up and lose a life.
struct LosePopup: View {
    let canBuy: Bool
    let gems: Int
    let buy: () -> Void
    var watchAd: () -> Void = {}
    let giveUp: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Stretch("lose_ribbon", cap: 0.3).frame(width: 320, height: 92)
                GameText(L("lose_title"), size: 24, title: true).offset(y: -6)
            }
            .zIndex(1)
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 12) {
                    Sprite("panda_lose").frame(width: 130, height: 130)
                    Text(L("lose_text"))
                        .font(Theme.font(17))
                        .foregroundColor(Theme.ink)
                        .multilineTextAlignment(.center)
                        .frame(width: 250)
                        .fixedSize(horizontal: false, vertical: true)
                    ArtButton(art: "btn_green", title: L("plus5"), subtitle: "20", icon: "cur_gem",
                              width: 240, height: 72, enabled: canBuy, action: buy)
                    ArtButton(art: "btn_orange", title: L("moves_for_ad"), icon: "ic_play",
                              width: 240, height: 60, action: watchAd)
                    ArtButton(art: "btn_red", title: L("give_up"), width: 200, height: 52, action: giveUp)
                }
                .padding(.top, 34)
                .padding(.bottom, 24)
            }
            .frame(width: 320, height: 500)
            .offset(y: -30)
        }
    }
}

/// Leftover moves turning into coins: the 4 Gemini frames played in a loop.
struct CascadeSprite: View {
    @State private var f = 0
    var body: some View {
        Sprite("cascade_\(f)")
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 160_000_000)
                    f = (f + 1) % 4
                }
            }
    }
}
