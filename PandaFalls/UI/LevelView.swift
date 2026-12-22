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
        _session = StateObject(wrappedValue: GameSession(def: def, bonus: Player.shared.bonusMoves(level)))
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
    /// bosses and golden levels have their own music
    static func track(_ level: Int) -> String {
        switch LevelKind.of(level) { case .boss: return "boss"; case .golden: return "golden"; default: return "level" }
    }
    /// levels won in a row via "Continue" without visiting home (home every 5th at the latest)
    static var streak = 0
    /// expedition chapters claimed when the game last sent the player home for a waiting chapter
    static var expPulledAt = -1
    /// the level whose jammed counting tile already got its free restart (the next one costs a life as usual)
    /// when the win jingle started (the popup's fanfare must not land on it)
    static var winSoundAt = Date.distantPast
    static var jamFreeUsed: Int {
        get { UserDefaults.standard.integer(forKey: "jamFreeUsed") }   // kept over an app restart (round 18)
        set { UserDefaults.standard.set(newValue, forKey: "jamFreeUsed") }
    }
    /// wins since the app was opened: the first finale is shown in full, the next ones a little shorter
    static var freeCompassSaid = false
    static var winsThisRun = 0
    let level: Int
    @ObservedObject var session: GameSession
    @ObservedObject private var player = Player.shared
    @ObservedObject private var ads = Ads.shared
    @ObservedObject private var router = Router.shared
    @State private var paidOut = false
    /// set once a leave/retry/buy action runs, so a double tap during the fade can't run it twice
    @State private var busy = false
    @State private var boostersUsed = 0
    /// The win popup waits until the water has reached the goals and the panda cheered.
    @State private var showWin = false
    /// the lose popup comes 0.7 s after the last move, so the player sees where the water stopped
    @State private var showLose = false
    @State private var showQuit = false
    @State private var showRestart = false
    /// a counting tile ran out of turns in the wrong position: restart or use the turn booster
    @State private var showJam = false
    /// captured when the level opens (the save changes as soon as the level is won)
    @State private var prevBest = Player.shared.save.best
    @State private var replay = false
    /// first level with a new mechanic: a short popup explains it before the first move
    @State private var intro: String?
    /// win finale: moves left burn down one by one, each one a coin popping off the plaque
    @State private var finaleMoves: Int?
    @State private var coinPops: [Int] = []
    /// the finale's timed steps: one task, cancelled when the level goes away
    @State private var finaleTask: Task<Void, Never>?
    @State private var finaleSkippable = false
    /// tapped +5 without enough gems: buy it as soon as the gems are there
    @State private var wantsPlus5 = false
    @State private var wantsPlus5At = Date.distantPast
    /// one word of praise over the board when the last goal fills with moves to spare
    @State private var praise: String?
    @State private var shop: String?
    /// Screenshot hook: open with the win popup already up.
    var instantWin = false

    private var tutorial: Bool { level <= 2 }

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            ZStack {
                Backdrop("bg_world_\(min(Island.count, max(1, player.save.island)))")
                VStack(spacing: 6) {
                    topBar(width: w - Theme.margin * 2)
                        .padding(.top, 4)
                    // level number, or the tutorial line, or the boss / golden promise; it never
                    // leaves, so the board never jumps
                    TutorialPlaque(text: plaqueText, icon: plaqueIcon)
                        // hidden under any result popup (its ribbon would cover it on small phones)
                        .opacity((tutorial && session.state != .playing) || showWin || showLose ? 0 : 1)
                        .animation(.easeOut(duration: 0.3), value: session.state)
                        .animation(.easeInOut(duration: 0.25), value: plaqueText)
                        .onChange(of: leakNow) { on in
                            leakHoldTask?.cancel()
                            if on { leakHold = true; return }
                            leakHoldTask = Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 2_000_000_000)
                                if !Task.isCancelled { leakHold = false }
                            }
                        }
                    // the board takes every point left between the top and bottom bars; its island
                    // spills out under them (drawn first), the tiles never do
                    GeometryReader { bg in
                        BoardView(session: session, size: bg.size)
                            // idle loops on the board rest under any popup or overlay
                            .loops(session.state == .playing && !showWin && !showLose && !showQuit
                                   && !showRestart && intro == nil && !router.shop && !router.lives && !router.offer
                                   && shop == nil && router.reward == nil && router.prize == nil)
                            .allowsHitTesting(!closed)
                    }
                    .frame(maxHeight: .infinity)
                    .zIndex(-1)
                    bottomBar(width: w - Theme.margin * 2)
                        .padding(.bottom, 6)
                }
                .frame(width: w)
                .frame(maxWidth: .infinity)

                if let p = praise, !showWin {
                    GameText(p, size: 34, title: true)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(width: w - Theme.margin * 2)
                        .offset(y: -g.size.height * 0.2)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }

                if showWin {
                    Scrim().transition(.opacity)
                    // confetti falls behind the popup, never over its text and buttons
                    if Juice.shows && !Motion.still { ConfettiRain().allowsHitTesting(false).transition(.opacity) }
                    WinPopup(level: level, movesLeft: session.ownMovesLeft, total: session.def.moves, need: session.def.need,
                             prevBest: prevBest[String(level)] ?? 0, replay: replay, shells: shellsWon, piggy: piggyWon,
                             adReady: ads.rewardedReady, doubled: doubled, onDouble: doubleCoins) { next() }
                        .transition(.opacity)
                }
                // win finale: a tap anywhere skips straight to the popup
                if session.state == .won && !showWin && finaleSkippable {
                    Color.black.opacity(0.001).ignoresSafeArea()
                        .onTapGesture { finaleTask?.cancel(); praise = nil; showWin = true }
                }
                if session.state == .lost && showLose && !session.jamPending {
                    Scrim().transition(.opacity)
                    LosePopup(session: session, gems: player.save.gems, adReady: ads.rewardedReady && session.canContinueForAd,
                              closed: closed, jammed: session.jammed != nil,
                              jamFree: session.jammed != nil && LevelView.jamFreeUsed != level, coins: player.save.coins,
                              buy: buyMoves, buyCoins: buyMovesCoins, watchAd: movesForAd, retry: retry, giveUp: giveUp)
                        .transition(.opacity)
                }
                // the last life went on "Restart": the board is closed, say so instead of a silent board
                if closed && session.state == .playing && !router.lives {
                    Scrim().transition(.opacity)
                    ClosedAttemptPopup(lives: { Router.shared.openLives("closed") }, home: { Router.shared.go(.home) })
                        .transition(.opacity)
                }
                if showQuit {
                    Scrim().transition(.opacity)
                    QuitPopup(stay: { showQuit = false }, leave: {
                        guard !busy else { return }
                        busy = true
                        track("quit")
                        Player.shared.endAttempt(won: false)
                        Router.shared.go(.home)
                    })
                    .transition(.opacity)
                }
                if showRestart {
                    Scrim().transition(.opacity)
                    QuitPopup(restart: true, stay: { showRestart = false }, leave: { restartNow() })
                        .transition(.opacity)
                }
                if showJam && session.state == .playing {
                    Scrim().transition(.opacity)
                    JamPopup(free: LevelView.jamFreeUsed != level, turns: player.save.boosters["turn"] ?? 0,
                             left: session.jammed.map { session.board[$0].count } ?? 0,
                             restart: jamRestart,
                             turn: {
                                 guard showJam else { return }   // a double tap must not spend two boosters
                                 showJam = false
                                 if (player.save.boosters["turn"] ?? 0) > 0 {
                                     if session.fixOne() {
                                         _ = Player.shared.useBooster("turn"); boostersUsed += 1
                                         Track.booster("turn", level: level)
                                         Sound.shared.play(.sparkle); Haptic.thud()
                                     }
                                 } else {
                                     shop = "turn"
                                 }
                             },
                             stay: { showJam = false })
                        .transition(.opacity)
                }
                if let m = intro {
                    Scrim().transition(.opacity)
                    MechanicIntro(mech: m) {
                        intro = nil
                        // the counting tile is learnt by doing: the paw shows one that has to turn (free)
                        if m == "count" { session.pointAtCounting(); Track.log("count_lesson_paw", ["level": level]) }
                    }.transition(.opacity)
                }
                if let id = shop {
                    Scrim().transition(.opacity)
                    BoosterShopPopup(booster: id, coins: player.save.coins, adReady: ads.rewardedReady,
                                     close: { shop = nil })
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: session.state)
            .animation(.easeInOut(duration: 0.3), value: showWin)
            .animation(.easeInOut(duration: 0.25), value: praise)
            .animation(.easeInOut(duration: 0.25), value: showQuit)
            .animation(.easeInOut(duration: 0.25), value: showRestart)
            .animation(.easeInOut(duration: 0.25), value: showJam)
            .animation(.easeInOut(duration: 0.25), value: shop)
            .animation(.easeInOut(duration: 0.25), value: intro)
        }
        .onAppear {
            Art.warm(["panda_win", "fx_win_rays", "win_ribbon", "panel_parchment", "panel_plank", "cur_coins", "cur_star",
                      "btn_green", "btn_grey", "btn_blue", "btn_orange", "btn_wood", "lose_ribbon", "panda_lose", "panda_stuck"])
            replay = Player.shared.isReplay(level)
            prevBest = Player.shared.save.best
            Track.levelStart(level, moves: session.def.moves, lives: player.save.lives)
            if session.movesLeft > session.def.moves {
                Track.log("safety_moves", ["level": level, "losses": player.save.lossCount])
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { Router.shared.say(L("bonus_moves", session.movesLeft - session.def.moves)) }
            }
            // fourth loss in a row and later: the panda shows where to start (once per attempt, free)
            if player.save.lossLevel == level && player.save.lossCount >= 4 && !tutorial && !instantWin {
                Track.log("dda_assist", ["level": level, "losses": player.save.lossCount])
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.4) {
                    guard session.state == .playing, session.hint == nil else { return }
                    session.tutorialHint()
                    Router.shared.say(L("dda_hint"))
                }
            }
            if player.save.lossLevel == level && player.save.lossCount == 3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { Router.shared.say(L("free_compass")) }
            } else if Weekend.freeCompass, level > 5, !Self.freeCompassSaid, !instantWin {
                // weekend event: said once a run, the +1 on the compass says it on every level
                Self.freeCompassSaid = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { Router.shared.say(L("wk_free_compass")) }
            }
            Sound.shared.music(Self.track(level))
            if tutorial { session.tutorialHint() }
            // the lesson comes on the first level the PLAYER meets the mechanic on: an update can add one to
            // levels behind them (1.1: counting tiles from 121; a 1.0 player may already be at 150)
            let unseen = (LevelStore.shared.level(level)?.mech ?? []).first { !player.save.introsSeen.contains($0) }
            if !instantWin, let m = LevelStore.shared.introMechanic(level) ?? unseen, !player.save.introsSeen.contains(m) {
                intro = m
                Player.shared.update { $0.introsSeen.append(m) }
            }
            startBoosterLesson()
            if instantWin && session.state == .won { showWin = true }
            if session.state == .lost { showLose = true }   // opened already lost (screenshots)
        }
        .onChange(of: session.movesLeft) { m in
            // level 1 leads every move; level 2 only shows the first tile, then the player leads
            if level == 1 { session.tutorialHint() }
            if m < session.movesGranted { Player.shared.beginAttempt(level) }
            // the last three moves tick lower and quieter: time to think, not an alarm
            if (1...3).contains(m), session.state == .playing, level > 2 { Sound.shared.play(.tickLow, volume: 0.5) }
            if intro != nil { intro = nil }
        }
        // early levels: after 7 s without a move the next pipe to turn glows
        .task(id: session.movesLeft) {
            guard level <= 10, !instantWin else { return }
            try? await Task.sleep(nanoseconds: 7_000_000_000)
            if !Task.isCancelled && session.state == .playing && intro == nil {
                session.tutorialHint()
                Track.log("idle_hint", ["level": level])
            }
        }
        .onChange(of: session.jammed) { c in
            guard c != nil else { showJam = false; return }
            Track.log("tile_jammed", ["level": level, "moves_left": session.movesLeft])
            Sound.shared.play(.thud, volume: 0.7); Haptic.thud()
            // after the turn has settled, so the player sees which tile it is
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                if session.jammed != nil && session.state == .playing { showJam = true }
            }
        }
        // the "+5 once the gems arrive" wish lives only while this lose popup does
        .onChange(of: session.state) { s in if s != .lost { wantsPlus5 = false } }
        .onChange(of: player.save.gems) { gems in
            guard wantsPlus5, session.state == .lost, !closed, session.jammed == nil,
                  Date().timeIntervalSince(wantsPlus5At) < 120 else { wantsPlus5 = false; return }
            if gems >= Prices.plus5(session.extraMovesBought) {
                Track.log("plus5_resumed", ["level": level])
                buyMoves()
            }
        }
        .onDisappear { finaleTask?.cancel() }
        .onChange(of: router.lives) { open in
            // lives refilled from the popup over a closed attempt: straight back into the level
            if !open && closed && Player.shared.hasLives { Router.shared.restart(level) }
        }
        .onChange(of: session.state) { s in
            if s != .lost { showLose = false }
            if s == .won { won() }
            else if s == .lost {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    if session.state == .lost { showLose = true }
                }
                Sound.shared.play(.fail)
                // level_end is logged once, when the attempt really ends (retry / quit / win)
                Track.log("out_of_moves", ["level": level, "extra_bought": session.extraMovesBought])
            }
        }
    }

    // MARK: top bar: back, goals, moves

    private func topBar(width: CGFloat) -> some View {
        // goal bar (2.79 : 1) + moves (1.15 : 1) + back button must fit in the width
        let h: CGFloat = min(80, floor((width - 52 - 32) / (2.79 + 1.15)))   // 4 gaps of 8 pt in the HStack
        return HStack(spacing: 8) {
            Button {
                Sound.shared.play(.tick)
                if closed {
                    Router.shared.go(.home)   // the life for this board is already paid
                } else if session.movesLeft < session.movesGranted && session.state == .playing {
                    showQuit = true
                } else if session.state == .lost {
                    giveUp()          // left before the lose popup: still a lost attempt (costs the life)
                } else {
                    Router.shared.go(.home)
                }
            } label: {
                Sprite("btn_back").frame(width: 52, height: 52)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(L("ax_back"))
            Spacer(minLength: 0)
            GoalBar(session: session, height: h)
            Spacer(minLength: 0)
            MovesPlaque(moves: finaleMoves ?? session.movesLeft, height: h,
                        total: session.state == .playing ? session.def.moves : 0,
                        stars: session.state == .lost ? 0
                            : Player.winStars(movesLeft: session.ownMovesLeft, total: session.def.moves,
                                              need: session.def.need))
                .overlay(
                    ZStack {
                        ForEach(coinPops, id: \.self) { id in CoinPop(id: id) }
                    }
                    .allowsHitTesting(false)
                )
        }
        .frame(width: width, height: h + 22)   // + the star preview under the moves
    }

    // MARK: bottom: panda + boosters

    private func bottomBar(width: CGFloat) -> some View {
        // a wooden plank shelf: the panda stands on it, the boosters and restart sit on it
        // everything fits the width: on SE the panda and the buttons shrink a little
        let k = min(1, (width - 12) / 372)
        return ZStack(alignment: .bottom) {
            Stretch("panel_plank", cap: 0.25).frame(width: width, height: 58)
            HStack(alignment: .bottom, spacing: 8 * k) {
                PandaIdle(state: session.state, cheer: session.flow.filled.count)
                    .frame(width: 92 * k, height: 92 * k)
                    .offset(y: -26 * k)
                    // one panda at a time: the popup has its own
                    .opacity(showWin || showLose ? 0 : 1)
                    .animation(.easeInOut(duration: 0.3), value: showWin || showLose)
                // the finale belongs to the water: the tools step back (dimmed, not gone) until the popup
                let rest = session.state == .won && !showWin ? 0.3 : 1.0
                Button(action: restartTapped) {
                    // the restart art is a whole round button already
                    Sprite("ic_restart").frame(width: 54 * k, height: 54 * k)
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(L("restart"))
                .padding(.bottom, 4)
                .opacity(rest)
                Spacer(minLength: 0)
                Group {
                    booster("compass", art: "bst_compass") { session.showHint() }
                    booster("turn", art: "bst_free_turn") { session.fixOne() }
                    booster("hammer", art: "bst_hammer") { session.hammer() }
                }
                .opacity(rest)
            }
            .padding(.horizontal, 14)   // the count badge sticks out right: keep it inside the 16 pt margin
            .padding(.bottom, 2)
        }
        .frame(width: width, height: 100)
    }

    /// Boosters are taught one by one (compass on 5, free turn on 8, hammer on 12): the first one is
    /// a gift, the plaque says what it does and the paw taps the button.
    static let boosterLessons: [(level: Int, id: String)] = [(5, "compass"), (8, "turn"), (12, "hammer")]

    private func startBoosterLesson() {
        guard !instantWin, intro == nil, session.state == .playing, !replay else { return }
        guard let l = Self.boosterLessons.first(where: { level >= $0.level && !player.save.introsSeen.contains("bst_" + $0.id) })
        else { return }
        Player.shared.update {
            $0.introsSeen.append("bst_" + l.id)
            $0.boosters[l.id, default: 0] += 1   // the plaque says "a gift": it always is one
        }
        teach = l.id
        Track.log("booster_lesson", ["level": level, "booster": l.id])
    }

    private func booster(_ id: String, art: String, use: @escaping () -> Bool) -> some View {
        // a booster stays greyed until its lesson level (and says when it opens)
        let lessonAt = Self.boosterLessons.first(where: { $0.id == id })?.level ?? 1
        // boosters given beyond the starting stock (bought or gifted) are usable at once; the lesson still comes
        let locked = level < lessonAt && !player.save.introsSeen.contains("bst_" + id)
            && !player.save.introsSeen.contains("own_" + id)
        // weekend event "free_compass": the first compass on every level costs nothing (shown as one more)
        let free = id == "compass" && !freeCompassUsed && Weekend.freeCompass
        return BoosterButton(art: art, count: (player.save.boosters[id] ?? 0) + (free ? 1 : 0),
                      enabled: session.state == .playing && !closed && !(tutorial && level == 1) && !locked,
                      why: closed ? L("attempt_closed") : (locked || (tutorial && level == 1)
                                                           ? L("booster_opens", max(2, lessonAt)) : nil),
                      size: 66 * min(1, (UIScreen.main.bounds.width - 32 - 28) / 372),
                      label: L(id == "compass" ? "hint" : id)) {
            guard free || (Player.shared.save.boosters[id] ?? 0) > 0 else {
                Sound.shared.play(.tick)
                shop = id
                return
            }
            if use() {
                if teach == id { teach = nil }
                if free { freeCompassUsed = true } else { _ = Player.shared.useBooster(id) }
                boostersUsed += 1
                Sound.shared.play(id == "hammer" ? .thud : .sparkle)
                Haptic.thud()
                Track.booster(id, level: level)
            }
        }
        .overlay(
            Group {
                if teach == id && session.state == .playing && intro == nil {
                    PawTap(size: 66).offset(y: -10).transition(.opacity)
                }
            }
        )
    }

    private var plaqueText: String {
        if session.jammed != nil && session.state == .playing { return L("jam_title") }
        if mixShown { return L("honey_mixed") }
        if leakShown { return L("leak_plaque") }
        if let t = teach, session.state == .playing { return L("teach_" + t) }
        if tutorial { return L(level == 1 ? "tap_to_turn" : "lead_water") }
        switch LevelKind.of(level) {
        case .boss: return L("boss_level", level)
        case .golden: return L("golden_level", level)
        case .normal: return L("level_n", level)
        }
    }
    /// honey and water met, or a goal got the wrong liquid
    private var mixShown: Bool {
        session.state == .playing && (!session.flow.mixed.isEmpty || !session.flow.spoiled.isEmpty)
    }
    /// the leak warning only after the player's first move (some levels start with water in a leak)
    private var leakShown: Bool { (leakNow || leakHold) && session.state == .playing }
    private var leakNow: Bool {
        !session.flow.leaking.isEmpty && session.state == .playing && session.movesLeft < session.movesGranted
    }
    private var plaqueIcon: String? {
        if leakShown || mixShown || session.jammed != nil { return nil }
        switch LevelKind.of(level) {
        case .boss: return tutorial ? nil : "node_boss"
        case .golden: return tutorial ? nil : "cur_coins"
        case .normal: return nil
        }
    }

    // MARK: results

    /// the "Leak!" plaque stays for 2 s after the last leak closes, so it does not blink on every turn
    @State private var leakHold = false
    @State private var leakHoldTask: Task<Void, Never>?
    @State private var shellsWon = 0
    /// the weekend's free compass was used on this level (one per level)
    @State private var freeCompassUsed = false
    /// gems this win put into the honey jug (shown on the win popup)
    @State private var piggyWon = 0
    /// the attempt is over (life taken) but no lives are left: the board can no longer be continued
    @State private var closed = false
    /// the booster being taught on this level (paw on its button, plaque explains it)
    @State private var teach: String?
    /// win coins doubled for a rewarded video (once per win)
    @State private var doubled = false

    private func won() {
        // Pay at once (safe if the app is killed on the popup); the popup only shows it.
        if !paidOut {
            paidOut = true
            let coins = Player.winCoins(movesLeft: session.ownMovesLeft, level: level) / (replay ? 3 : 1)
            let stars = Player.shared.starGain(level: level, stars: Player.winStars(movesLeft: session.ownMovesLeft,
                                                    total: session.def.moves, need: session.def.need))
            Player.shared.endAttempt(won: true)
            let jugBefore = Player.shared.save.piggy
            defer { piggyWon = Player.shared.save.piggy - jugBefore }
            Player.shared.win(level: level, movesLeft: session.ownMovesLeft, total: session.def.moves, need: session.def.need)
            // a run that starts on this win is announced on home (its popup), not silently
            if Player.shared.startExpeditionIfNeeded() { Expedition.introPending = true }
            shellsWon = Player.shared.addShells(movesLeft: session.ownMovesLeft, level: level, replay: replay)
            if level <= 2 { Player.shared.update { $0.tutorialDone = true } }
            Track.earn("coins", coins, from: "level_win")
            Track.earn("stars", stars, from: "level_win")
            // home shows them flying into the counters (a replay goes back to the map, which has none)
            if !replay { Fly.shared.hold("cur_coin", coins); Fly.shared.hold("cur_star", stars) }
            // the save is already on disk; the upload waits until the water has reached the goals,
            // so the finale's first frames are not shared with a network call
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { Cloud.shared.push() }
        }
        track("win")
        guard !instantWin else { Sound.shared.play(.win); showWin = true; return }
        // the fanfare when the water reaches the last goal (dead-end branches don't count), then the popup
        let arrive = Double(session.board.goalCells.compactMap { session.flow.order[$0] }.max() ?? 0) * 0.05 + 0.35
        let left = session.movesLeft
        // the finale takes at most ~1.6 s however many moves are left
        let tick = left > 0 ? min(0.1, 1.0 / Double(left)) : 0
        // counted from the winning tap (round 18: from the water's arrival it ran to 4-5 s with dead air):
        // the first win of a run shows the waterfall 2.4 s, later ones 1.9 s, longer only while something happens
        let hold = LevelView.winsThisRun == 0 ? 2.4 : 1.9
        LevelView.winsThisRun += 1
        // moves to spare earn a word of praise (30 %, 45 %, 60 % of the budget left)
        let spare = session.def.moves > 0 ? Double(session.ownMovesLeft) / Double(session.def.moves) : 0
        let word: String? = spare >= 0.6 ? L("praise_3") : spare >= 0.45 ? L("praise_2") : spare >= 0.3 ? L("praise_1") : nil
        let began = Date()
        func wait(until t: Double) async {
            let d = t - Date().timeIntervalSince(began)
            if d > 0 { try? await Task.sleep(nanoseconds: UInt64(d * 1_000_000_000)) }
        }
        finaleTask?.cancel()
        // one task for every timed step: leaving the level cancels them all
        finaleTask = Task { @MainActor in
            await wait(until: arrive)
            if Task.isCancelled { return }
            Haptic.win(); Sound.shared.play(.win); LevelView.winSoundAt = Date()
            finaleSkippable = true   // from here a tap goes to the popup; before it, a stray second tap must not
            if let w = word, !tutorial { praise = w }
            await wait(until: arrive + 0.4)
            for m in stride(from: left - 1, through: 0, by: -1) {
                if Task.isCancelled || showWin { break }
                finaleMoves = m
                coinPops.append(left - m)
                // the count climbs the scale: a note higher every third coin
                Sound.shared.play(.coin, volume: 0.45, step: (left - 1 - m) / 3)
                Haptic.tap()
                try? await Task.sleep(nanoseconds: UInt64(tick * 1_000_000_000))
            }
            let counted = arrive + 0.4 + tick * Double(left)
            if praise != nil { await wait(until: max(counted, arrive + 1.1)); praise = nil }
            await wait(until: max(counted + 0.45, hold))
            if !Task.isCancelled { showWin = true }
        }
    }

    private func buyMoves() {
        guard session.state == .lost, !busy, !closed else { return }
        let price = Prices.plus5(session.extraMovesBought)
        guard Player.shared.spendGems(price) else {
            // short of gems: the starter pack covers it (once), after that the shop
            Track.log("plus5_short", ["level": level, "price": price, "gems": Player.shared.save.gems])
            // remember what the player was doing: once the gems arrive (pack, starter, gift) the +5 is bought
            // by itself and the level goes on, no second tap on the same button (round 18, money panel)
            wantsPlus5 = true; wantsPlus5At = Date()
            if Player.shared.save.starterBought { Router.shared.openShop("plus5_short") } else { Router.shared.openOffer() }
            return
        }
        wantsPlus5 = false
        Track.spend("gems", price, on: "plus5_moves")
        Sound.shared.play(.coin)
        withAnimation(.easeInOut(duration: 0.25)) { session.buyMoves(5) }
    }

    /// the same +5 for coins: once an attempt and only as its first continue
    private func buyMovesCoins() {
        guard session.state == .lost, session.canContinueForCoins, !busy, !closed else { return }
        let price = Prices.plus5Coins
        guard Player.shared.spendCoins(price) else { return }
        Track.spend("coins", price, on: "plus5_moves")
        Sound.shared.play(.coin)
        withAnimation(.easeInOut(duration: 0.25)) { session.buyMoves(5, coins: true) }
    }

    private func movesForAd() {
        guard session.state == .lost, session.canContinueForAd, !busy, !closed else { return }
        Ads.shared.showRewarded(placement: "moves") { ok in
            if ok { withAnimation(.easeInOut(duration: 0.25)) { session.buyMoves(3, paid: false) } }
            else { Router.shared.say(L("ad_not_ready")) }
        }
    }

    /// Win popup: watch a video, get the level's coins once more.
    private func doubleCoins() {
        guard !doubled else { return }
        let coins = Player.winCoins(movesLeft: session.ownMovesLeft, level: level) / (replay ? 3 : 1)
        guard coins > 0 else { return }
        Ads.shared.showRewarded(placement: "win_x2") { ok in
            guard ok else { Router.shared.say(L("video_not_done")); return }
            guard !doubled else { return }
            Player.shared.update { $0.coins += coins }
            Track.earn("coins", coins, from: "win_x2")
            Cloud.shared.push()
            doubled = true
        }
    }

    /// Restart button: free before the first move, otherwise (after our own popup) it costs a life.
    private func restartTapped() {
        Sound.shared.play(.tick)
        if closed { Player.shared.refillLives(); if Player.shared.hasLives { Router.shared.restart(level) } else { Router.shared.openLives("restart") }; return }
        guard session.state == .playing else { return }
        // a stuck tile: its own popup again (closed with the cross), with the free restart it offers
        if session.jammed != nil { showJam = true; return }
        if session.movesLeft < session.movesGranted { showRestart = true } else { Router.shared.restart(level) }
    }

    /// Restart after a jam: the first one on a level is free (no life, no loss counted).
    private func jamRestart() {
        guard !busy else { return }
        if LevelView.jamFreeUsed != level {
            busy = true
            LevelView.jamFreeUsed = level
            Track.log("jam_restart", ["level": level, "free": 1])
            Player.shared.cancelAttempt()
            Router.shared.restart(level)
        } else {
            showJam = false
            Track.log("jam_restart", ["level": level, "free": 0])
            restartNow()
        }
    }

    private func restartNow() {
        guard !busy else { return }
        busy = true
        track("restart")
        Player.shared.endAttempt(won: false)
        if Player.shared.hasLives { Router.shared.restart(level) }
        else { closeAttempt("restart") }
    }

    private func retry() {
        Player.shared.refillLives()
        if closed { if Player.shared.hasLives { Router.shared.restart(level) } else { Router.shared.openLives("retry") }; return }   // the life is already paid: just get lives
        guard !busy else { return }
        // stuck on the very last move: the same free restart as one move earlier (round 18)
        if session.jammed != nil && LevelView.jamFreeUsed != level { jamRestart(); return }
        busy = true
        track("retry")
        Player.shared.endAttempt(won: false)
        if Player.shared.hasLives {
            Router.shared.restart(level)
        } else {
            closeAttempt("retry")
        }
    }

    /// No lives left after the attempt ended: the lives popup opens over the level; a refill restarts it.
    private func closeAttempt(_ from: String) {
        closed = true
        busy = false
        showRestart = false
        Router.shared.openLives(from)
    }

    private func giveUp() {
        if closed { Router.shared.go(.home); return }            // never a second life for the same board
        guard !busy else { return }
        busy = true
        track("give_up")
        Player.shared.endAttempt(won: false)
        Router.shared.go(.home)
    }

    private func track(_ result: String) {
        guard !closed else { return }   // one level_end per attempt
        Track.levelEnd(level, result: result, movesLeft: session.movesLeft,
                       movesUsed: session.movesGranted - session.movesLeft,
                       extraBought: session.extraMovesBought, boosters: boostersUsed)
    }

    private func next() {
        Player.shared.refillLives()
        let p = Player.shared
        if replay { Router.shared.go(.map); return }
        // Home when there is something to do there; otherwise keep playing (at most 5 levels in a row).
        let canBuild = (p.nextStepCost.map { p.save.stars >= $0 } ?? false)
            || (p.nextStepCost == nil && !p.allIslandsDone)              // island done, the next one waits
            || (p.allIslandsDone && p.save.stars >= Player.starChestCost)
        // a chapter waiting in the expedition calls the player home once, not after every win
        let expWaits = Expedition.claimable(p.save) && LevelView.expPulledAt != p.save.expClaimed
        if expWaits { LevelView.expPulledAt = p.save.expClaimed }
        let homeWaits = canBuild || p.giftWaitsAtHome || expWaits || Expedition.introPending
        LevelView.streak += 1
        if !homeWaits && p.hasLives && LevelView.streak < 5 {
            Router.shared.go(.level(p.save.level))
        } else {
            LevelView.streak = 0
            Router.shared.go(.home)
        }
    }
}

/// Tutorial line above the board (levels 1–2).
struct TutorialPlaque: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        ZStack {
            Stretch("plaque", cap: 0.3)
            HStack(spacing: 6) {
                if let icon { Sprite(icon).frame(width: 30, height: 30) }
                // long lesson texts (de, tr, fr…) wrap to a 2nd line, never "…"
                // (same 48 pt height, so the board never jumps)
                GameText(text, size: text.count > 34 ? 14 : (text.count > 25 ? 15 : 16), lines: 2)
                    .id(text).transition(.opacity)   // a new line fades in, it never snaps
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 3)
        }
        .frame(width: 320, height: 48)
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
        // one goal: the big centre socket; two: left and right, so the bar stays balanced
        let order = goals.count == 2 ? [1, 2] : [0, 1, 2]
        let w = height * 2.79
        ZStack {
            Sprite("goal_bar")
            if goals.count == 2 {
                // two goals sit left and right; the big centre socket shows the water they wait for
                Sprite("goal_drop").frame(width: height * 0.42, height: height * 0.42)
                    .position(x: w * 0.5, y: height / 2)
                    .opacity(0.9)
            }
            ForEach(Array(goals.enumerated()), id: \.offset) { i, g in
                let sock = Self.sockets[order[i]]
                let d = height * sock.d
                let done = g.1 == 0
                ZStack {
                    Sprite(icon(g.0)).frame(width: d * 0.86, height: d * 0.86)
                        .saturation(done ? 0.6 : 1)
                    if done {
                        Sprite("ic_check").frame(width: d * 0.5, height: d * 0.5)
                            .offset(x: d * 0.36, y: d * 0.32)
                            .transition(.opacity)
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
        goalIcon(k)
    }
}

/// Moves left. Normally a wooden plaque; at 5 and below the round alarm art takes over and pulses.
struct MovesPlaque: View {
    let moves: Int
    let height: CGFloat
    /// the level's full budget: on short tutorial levels the alarm waits for the last 2 moves
    var total: Int = 30
    /// stars a win would give right now: they go out one by one as moves are spent
    var stars: Int = 3

    var body: some View {
        let alarm = total > 0 && moves <= min(5, max(2, total / 4))
        let w = height * 1.15
        VStack(spacing: 2) {
        ZStack {
            if alarm {
                Sprite("moves_alarm").frame(width: height, height: height)
                VStack(spacing: -4) {
                    GameText(L("moves"), size: 12)
                    GameText("\(moves)", size: height * 0.34, color: Color(red: 1, green: 0.88, blue: 0.82))
                }
            } else {
                VStack(spacing: 0) {
                    GameText(L("moves"), size: 13)
                    ZStack {
                        Sprite("plaque").frame(width: w, height: w / 2.73)
                        GameText("\(moves)", size: w / 2.73 * 0.62)
                    }
                }
            }
        }
        .frame(width: w, height: height)
        .modifier(Pulse(amount: 0.06, active: alarm))
        .id(alarm)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: moves)
            HStack(spacing: 1) {
                ForEach(1...3, id: \.self) { i in
                    Sprite(i <= stars ? "star_gold_\(i)" : "star_empty_\(i)")
                        .frame(width: 20, height: 20)
                        .scaleEffect(i <= stars ? 1 : 0.85)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.45), value: stars)
        }
        .onChange(of: stars) { new in if new < 3 && total > 0 { Sound.shared.play(.tick, volume: 0.6); Haptic.tap() } }
    }
}

/// Booster: round wooden button, booster art, count badge. Greyed (not hidden) when it can't be used.
struct BoosterButton: View {
    let art: String
    let count: Int
    var enabled = true
    /// said in a toast when the greyed booster is tapped (never a silent tap)
    var why: String? = nil
    var size: CGFloat = 66
    /// the booster's name for VoiceOver
    var label = ""
    let action: () -> Void

    var body: some View {
        Button(action: { if enabled { action() } else if let w = why { Router.shared.say(w); Haptic.tap() } }) {
            ZStack {
                Sprite("btn_round_brown")
                // the compass hangs from its ring: lift it so its body sits in the middle
                Sprite(art).padding(11).offset(y: art == "bst_compass" ? -5 : 0)
                ZStack {
                    Sprite("count_badge")
                    GameText("\(count)", size: 13)
                }
                .frame(width: 26, height: 26)
                .offset(x: size / 3, y: size / 3)
            }
            .frame(width: size, height: size)
            .saturation(enabled ? 1 : 0)
            .opacity(enabled ? 1 : 0.75)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("\(label) \(count)")
    }
}

/// The panda by the board: blinks now and then, says "wow" when a goal fills,
/// cheers on a win, sad on a loss. Moods cross-fade (one picture per mood, no flipbook jitter).
struct PandaIdle: View {
    let state: GameSession.State
    var cheer = 0
    @State private var frame = 0
    @State private var wow = false
    @State private var hop = false
    @State private var lastCheer = 0

    var body: some View {
        ZStack {
            switch state {
            case .won: Sprite("panda_wave")
            case .lost: Sprite("panda_lose")
            case .playing:
                Sprite(frame == 0 ? "panda_master" : "panda_blink_\(frame)").opacity(wow ? 0 : 1)
                Sprite("panda_wow").opacity(wow ? 1 : 0)
            }
        }
        .offset(y: hop ? -8 : 0)
        .onAppear { lastCheer = cheer }
        .onChange(of: cheer) { n in
            defer { lastCheer = n }
            guard n > lastCheer, state == .playing else { return }
            // a goal just filled: a happy hop and a short "wow", then back to calm
            withAnimation(.easeInOut(duration: 0.2)) { wow = true }
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { hop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { hop = false }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                withAnimation(.easeInOut(duration: 0.3)) { wow = false }
            }
        }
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
    var total: Int = 10
    var need: Int = 0
    /// replay from the map: best stars before this win (only stars above it are paid) and 1/3 coins
    var prevBest: Int = 0
    var replay = false
    /// expedition shells for this win (0: no expedition running)
    var shells = 0
    /// gems this win put into the honey jug
    var piggy = 0
    /// " 7/9": stars in hand of the next build's price (the win is already paid out)
    private var buildProgress: String {
        guard shells == 0, !Player.shared.allIslandsDone, let cost = Player.shared.nextStepCost else { return "" }
        return " \(min(Player.shared.save.stars, cost))/\(cost)"
    }
    private var jugLine: Bool { piggy > 0 || (Piggy.on && Player.shared.save.piggy >= Piggy.cap) }
    var adReady = false
    var doubled = false
    var onDouble: () -> Void = {}
    let onNext: () -> Void
    @State private var shown = 0
    @State private var appear = false
    /// gold stars popped so far (they land one by one)
    @State private var lit = 0
    @State private var raysTurn: Double = 0

    var body: some View {
        let stars = Player.winStars(movesLeft: movesLeft, total: total, need: need)
        let coinsTotal = Player.winCoins(movesLeft: movesLeft, level: level) / (replay ? 3 : 1)
        VStack(spacing: 0) {
            ZStack {
                Stretch("win_ribbon", cap: 0.3).frame(width: 320, height: 92)
                GameText(L("win_title"), size: 30, title: true).offset(y: -6)
            }
            .zIndex(1)
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    ZStack(alignment: .bottom) {
                        // light behind the panda: it turns slowly for 3 s as the popup opens, then rests.
                        // An overlay-sized background: as a child it made the stack 250 pt tall and pushed
                        // the stars down onto the reward row (round 18 screenshots)
                        Color.clear.frame(width: 130, height: 130)
                            .background(
                                Sprite("fx_win_rays").frame(width: 250, height: 250)
                                    .rotationEffect(.degrees(raysTurn))
                                    .opacity(appear ? 0.85 : 0)
                                    .allowsHitTesting(false)
                            )
                        Sprite("panda_win").frame(width: 130, height: 130)
                            .scaleEffect(appear ? 1 : 0.4)
                        // three star sockets; the earned ones fill in one by one
                        HStack(alignment: .bottom, spacing: 4) {
                            ForEach(1...3, id: \.self) { i in
                                let big: CGFloat = i == 2 ? 62 : 50
                                ZStack {
                                    Sprite("star_empty_\(i)")
                                    Sprite("star_gold_\(i)")
                                        .scaleEffect(lit >= i ? 1 : 1.8)
                                        .opacity(lit >= i ? 1 : 0)
                                }
                                .frame(width: big, height: big)
                                .offset(y: i == 2 ? -6 : 0)
                            }
                        }
                        .offset(y: 30)
                    }
                    .frame(height: 150)
                    HStack(spacing: shells > 0 ? 10 : 22) {
                        // each reward has its own caption, so "+3" never reads as a fourth star
                        VStack(spacing: 0) {
                            HStack(spacing: 6) {
                                Sprite("cur_star").frame(width: 44, height: 44)
                                GameText("+\(max(0, min(stars, lit) - prevBest))", size: 26)
                            }
                            // how close the next build is: the "one more level" hook, on every win
                            // (with three rewards in the row there is no room for it)
                            GameText(L(Player.shared.allIslandsDone ? "rw_stars_chest" : "rw_stars") + buildProgress, size: 12)
                        }
                        VStack(spacing: 0) {
                            HStack(spacing: 6) {
                                Sprite("cur_coins").frame(width: 44, height: 44)
                                GameText("+\(shown)", size: 26)
                                    .frame(width: shells > 0 ? 58 : 70, alignment: .leading)
                            }
                            GameText(L("rw_coins"), size: 12)
                        }
                        if shells > 0 {
                            VStack(spacing: 0) {
                                HStack(spacing: 4) {
                                    Sprite(Expedition.theme(Player.shared.save).currencyS).frame(width: 40, height: 40)
                                    GameText("+\(shells)", size: 24)
                                }
                                GameText(L(Expedition.theme(Player.shared.save).currencyKey), size: 12)
                            }
                            .scaleEffect(appear ? 1 : 0.3)
                        }
                    }
                    if movesLeft > 0 {
                        HStack(spacing: 6) {
                            Sprite("cur_coin").frame(width: 34, height: 34)
                            GameText(L("moves_to_coins", movesWord(movesLeft), movesLeft * 2 * Weekend.coinFactor / (replay ? 3 : 1))
                                     + (LevelKind.of(level).coinFactor > 1 ? "  ×\(LevelKind.of(level).coinFactor)" : ""), size: 15)
                        }
                        .opacity(appear ? 1 : 0)
                    }
                    if jugLine {
                        // the jug fills as you play: seen on every win (a full jug says so), never a hidden shop item
                        HStack(spacing: 6) {
                            Sprite(Piggy.art(Player.shared.save.piggy)).frame(width: 30, height: 34)
                            GameText(piggy > 0 ? L("piggy_add", piggy) : L("piggy_ready"), size: 14)
                        }
                        .opacity(appear ? 1 : 0)
                    }
                    HStack(spacing: 8) {
                        if coinsTotal > 0 {
                            // ×2 coins for a video: greyed while no ad is loaded or once used, never hidden
                            ArtButton(art: "btn_orange", title: "×2", subtitle: "+\(coinsTotal)", icon: "ic_play", width: 132, height: 72,
                                      enabled: adReady && !doubled,
                                      whyDisabled: L(doubled ? "x2_done" : "ad_not_ready"), action: onDouble)
                        }
                        ArtButton(art: "btn_green", title: L("next"), width: coinsTotal > 0 ? 160 : 230, height: 72, action: onNext)
                            .pulse(0.04)
                    }
                }
                .padding(.top, 34)
                .padding(.bottom, 26)
            }
            .frame(width: 320, height: jugLine ? 432 : 400)
            .offset(y: -30)
        }
        .task {
            if Services.isTesting {
                // screenshots show the finished count, the same on every device
                appear = true; lit = stars; shown = coinsTotal; return
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { appear = true }
            if !Motion.still { withAnimation(.easeOut(duration: 3)) { raysTurn = 40 } }
            // the popup can open 0.85 s after the win jingle (1.6 s long): the fanfare waits for its tail
            let gap = max(0, 1.5 - Date().timeIntervalSince(LevelView.winSoundAt))
            DispatchQueue.main.asyncAfter(deadline: .now() + gap) { Sound.shared.play(.fanfare, volume: 0.7) }
            try? await Task.sleep(nanoseconds: 400_000_000)
            for i in 1...stars where !Task.isCancelled {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { lit = i }
                // each star a note higher (they were one pitch, only louder)
                Sound.shared.play(.sparkle, volume: min(1, 0.6 + 0.15 * Float(i)), step: i - 1)
                Haptic.thud()
                try? await Task.sleep(nanoseconds: 320_000_000)
            }
            let step = max(2, (coinsTotal - 10) / 14)
            var ticks = 0
            while shown < coinsTotal && !Task.isCancelled {
                shown = min(coinsTotal, shown + step)
                Haptic.tap()
                // the count climbs the scale, like the moves in the finale
                Sound.shared.play(.coin, volume: 0.35, step: ticks / 3)
                ticks += 1
                try? await Task.sleep(nanoseconds: 90_000_000)
            }
        }
        .onChange(of: doubled) { d in
            guard d else { return }
            Task { @MainActor in
                let target = coinsTotal * 2
                let step = max(2, coinsTotal / 12)
                Sound.shared.play(.sparkle, volume: 0.8)
                while shown < target {
                    shown = min(target, shown + step)
                    Haptic.tap()
                    Sound.shared.play(.coin, volume: 0.35)
                    try? await Task.sleep(nanoseconds: 70_000_000)
                }
            }
        }
    }
}

/// Lose: what is still missing, +5 moves for gems (price grows), +3 for a video, try again, give up.
/// Half-width "+5 moves" button: what it gives on top, what it costs under it.
struct PayButton: View {
    let art: String
    let title: String
    let icon: String
    let price: String
    var enabled = true
    var whyDisabled: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: {
            if enabled { action() } else if let w = whyDisabled { Router.shared.say(w); Haptic.tap() }
        }) {
            ZStack {
                Stretch(enabled ? art : "btn_grey", cap: 0.3)
                VStack(spacing: 0) {
                    GameText(title, size: 16).lineLimit(1).minimumScaleFactor(0.75)
                    HStack(spacing: 4) {
                        Sprite(icon).frame(width: 22, height: 22).saturation(enabled ? 1 : 0)
                        GameText(price, size: 15).lineLimit(1)
                    }
                }
                .padding(.horizontal, 8)
                .offset(y: -2)
            }
            .frame(width: 121, height: 64)
        }
        .buttonStyle(PressStyle())
    }
}

struct LosePopup: View {
    @ObservedObject var session: GameSession
    let gems: Int
    let adReady: Bool
    var closed = false
    /// a counting tile is stuck the wrong way: more moves would not help, so they are not sold
    var jammed = false
    /// the stuck tile's free restart is still unused: "Try again" costs nothing, and no safety moves are promised
    var jamFree = false
    var coins = 0
    let buy: () -> Void
    var buyCoins: () -> Void = {}
    let watchAd: () -> Void
    let retry: () -> Void
    let giveUp: () -> Void

    /// third loss in a row on this level (two already counted): the stuck pack
    private var stuckOffer: Bool { stuckNow }
    /// decided once when the popup opens: once per level and at most once a day (not on every loss)
    @State private var stuckNow = false
    private func decideStuck() {
        let s = Player.shared.save, d = UserDefaults.standard
        guard Offers.stuck, !closed, s.lossLevel == session.def.id, s.lossCount >= 2 else { return }
        let day = DailyGift.dayKey()
        var levels = d.array(forKey: "stuckLevels") as? [Int] ?? []
        guard d.string(forKey: "stuckDay") != day, !levels.contains(session.def.id) else { return }
        levels.append(session.def.id)
        d.set(levels, forKey: "stuckLevels"); d.set(day, forKey: "stuckDay")
        stuckNow = true
    }

    /// what the next attempt on this level brings (the loss is counted when the attempt ends)
    private var panelHeight: CGFloat {
        let base: CGFloat = stuckOffer ? 540 : 470
        let gift: CGFloat = nextGift != nil ? 34 : 0
        let foot: CGFloat = closed || stuckOffer ? 0 : 26
        return base + gift + foot
    }
    private var nextGift: String? {
        guard !closed, !jamFree else { return nil }
        let s = Player.shared.save
        let after = s.lossLevel == session.def.id ? s.lossCount + 1 : 1
        let moves = Player.safetyMoves(level: session.def.id, losses: after)
        if after == 3 { return moves > 0 ? L("next_try_compass", moves) : nil }
        if moves > 0 { return L("next_try_moves", moves) }
        return nil
    }

    var body: some View {
        let price = Prices.plus5(session.extraMovesBought)
        let left = session.goalsLeft.filter { $0.1 > 0 }
        let why = L("attempt_closed")
        // "almost there" only when water really reached a goal; otherwise suggest another path
        let partly = !session.flow.filled.isEmpty
        VStack(spacing: 0) {
            ZStack {
                Stretch("lose_ribbon", cap: 0.3).frame(width: 320, height: 92)
                GameText(L("lose_title"), size: 24, title: true).offset(y: -6)
            }
            .zIndex(1)
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        Sprite("panda_lose").frame(width: 104, height: 104)
                        VStack(spacing: 6) {
                            HStack(spacing: 8) {
                                ForEach(Array(left.enumerated()), id: \.offset) { _, g in
                                    ZStack(alignment: .bottomTrailing) {
                                        Sprite(goalIcon(g.0)).frame(width: 46, height: 46)
                                        ZStack { Sprite("count_badge"); GameText("\(g.1)", size: 13) }
                                            .frame(width: 24, height: 24).offset(x: 4, y: 4)
                                    }
                                }
                            }
                            Text(L(!session.flow.leaking.isEmpty ? "lose_leak" : (partly ? "lose_text" : "lose_text_far")))
                                .font(Theme.font(15))
                                .foregroundColor(Theme.ink)
                                .multilineTextAlignment(.center)
                                .frame(width: 150)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if let gift = nextGift {
                        HStack(spacing: 6) {
                            Sprite("cur_gift").frame(width: 28, height: 28)
                            Text(gift).font(Theme.font(14)).foregroundColor(Theme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(width: 270)
                    }
                    // the free video comes first; the paid +5 moves second
                    ArtButton(art: "btn_green", title: L("moves_for_ad"), subtitle: closed || adReady ? nil : L("ad_loading"), icon: "ic_play",
                              width: 250, height: 62, enabled: adReady && !closed && !jammed,
                              whyDisabled: closed ? why : jammed ? L("jam_title") : L("ad_not_ready"), action: watchAd)
                    // honest price: short of gems, the button says so (and leads to the shop)
                    if Offers.plus5Coins {
                        // two ways to pay for the same +5: gems, or (once an attempt, as the first continue) coins
                        let coinPrice = Prices.plus5Coins
                        let coinWhy = closed ? why : jammed ? L("jam_title")
                            : !session.canContinueForCoins ? L("plus5_coins_once") : L("coins_short", coinPrice - coins)
                        HStack(spacing: 8) {
                            PayButton(art: "btn_orange", title: L("plus5"), icon: "cur_gem",
                                      price: gems >= price ? "\(price)" : "\(gems) / \(price)",
                                      enabled: !closed && !jammed, whyDisabled: jammed ? L("jam_title") : why, action: buy)
                            PayButton(art: "btn_blue", title: L("plus5"), icon: "cur_coin", price: "\(coinPrice)",
                                      enabled: !closed && !jammed && session.canContinueForCoins && coins >= coinPrice,
                                      whyDisabled: coinWhy, action: buyCoins)
                        }
                    } else {
                        ArtButton(art: "btn_orange", title: L("plus5"),
                                  subtitle: gems >= price ? "\(price)" : L("gems_short", price, gems), icon: "cur_gem",
                                  width: 250, height: 64, enabled: !closed && !jammed, whyDisabled: jammed ? L("jam_title") : why, action: buy)
                    }
                    if stuckOffer {
                        Button { Router.shared.openSpecial(.stuck, from: "lose") } label: {
                            ZStack {
                                Stretch("panel_plank", cap: 0.3)
                                HStack(spacing: 6) {
                                    Sprite("panda_stuck").frame(width: 52, height: 52)
                                    GameText(L("stuck_title"), size: 15).frame(width: 120, alignment: .leading)
                                    ZStack {
                                        Stretch("btn_green", cap: 0.3)
                                        GameText(Store.shared.price(.stuck), size: 14)
                                    }
                                    .frame(width: 72, height: 40)
                                }
                            }
                            .frame(width: 270, height: 62)
                        }
                        .buttonStyle(PressStyle())
                    }
                    // "Try again" is the main way on, "Leave" the quiet one; what both cost is said once, under them
                    // (with the stuck offer in the popup there is no room for one more row: the note sits on the button)
                    let lifeNote = Player.shared.unlimited ? L("lives_free") : jamFree ? L("jam_free") : L("minus_life")
                    HStack(spacing: 10) {
                        ArtButton(art: "btn_blue", title: L("retry"), subtitle: stuckOffer && !closed ? lifeNote : nil,
                                  width: 160, height: 62, action: retry)
                        ArtButton(art: Art.image("btn_wood") != nil ? "btn_wood" : "btn_brown", title: L("give_up"),
                                  width: 100, height: 50, action: giveUp)
                    }
                    if !closed && !stuckOffer {
                        HStack(spacing: 4) {
                            Sprite("cur_heart").frame(width: 20, height: 20)
                            Text(lifeNote).font(Theme.font(13)).foregroundColor(Theme.ink)
                        }
                        .frame(height: 20)
                    }
                }
                .padding(.top, 34)
                .padding(.bottom, 22)
            }
            .frame(width: 320, height: panelHeight)
            .offset(y: -30)
        }
        .onAppear(perform: decideStuck)
    }
}

/// The last life went on a restart: the board is closed. Get lives (the level restarts) or go home.
struct ClosedAttemptPopup: View {
    let lives: () -> Void
    let home: () -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 14) {
                GameText(L("no_lives"), size: 26, title: true)
                Sprite("panda_lose").frame(width: 110, height: 110)
                Text(L("closed_text")).font(Theme.font(15)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center).frame(width: 250)
                    .fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("get_lives"), width: 230, height: 62) { lives() }
                ArtButton(art: "btn_brown", title: L("give_up"), width: 230, height: 56) { home() }
            }
            .padding(.vertical, 26)
        }
        .frame(width: 320, height: 460)
    }
}

/// Leaving a level after a move costs a life: ask first (own popup, never a system alert).
/// A new mechanic, shown once on the first level that has it.
struct MechanicIntro: View {
    let mech: String
    let close: () -> Void
    private var art: String { ["ice": "ov_ice_slab_1", "leak": "ch_wet_leak", "fog": "ov_fog", "gate": "ch_dry_gate", "mill": "windmill_body", "honey": "ov_honeypot_full"][mech] ?? "ov_ice_slab_1" }
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 14) {
                GameText(L("mech_\(mech)_title"), size: 26, title: true)
                ZStack {
                    Sprite("floor_paving")
                    Sprite("ch_dry_straight")
                    if mech == "count" { CountMark(count: 3, size: 110, openings: [.left, .right]) } else { Sprite(art) }
                }
                .frame(width: 110, height: 110)
                .pulse(0.04, active: true)
                Text(L("mech_\(mech)_text"))
                    .font(Theme.font(15)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center).frame(width: 250)
                    .fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("got_it"), width: 220, height: 62) {
                    close()
                }
            }
            .padding(.vertical, 26)
        }
        .frame(width: 320, height: 440)   // the honey text is the longest: room for it
    }
}

/// A counting tile is out of turns and faces the wrong way. An offer, never a forced restart:
/// the cross keeps the board (another route may still work).
struct JamPopup: View {
    let free: Bool
    let turns: Int
    var left = 0   // turns the stuck tile still has (it can be stuck with one left, facing the wrong way)
    let restart: () -> Void
    let turn: () -> Void
    let stay: () -> Void
    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 12) {
                    GameText(L("jam_title"), size: 24, title: true)
                    ZStack {
                        Sprite("floor_paving")
                        Sprite("ch_dry_corner")
                        CountMark(count: left, size: 96, openings: [.left, .bottom])
                    }
                    .frame(width: 96, height: 96)
                    Text(L("jam_text"))
                        .font(Theme.font(15)).foregroundColor(Theme.ink)
                        .multilineTextAlignment(.center).frame(width: 250)
                        .fixedSize(horizontal: false, vertical: true)
                    if free {
                        ArtButton(art: "btn_green", title: L("retry"), subtitle: L("jam_free"), width: 240, height: 64, action: restart)
                    } else {
                        ArtButton(art: "btn_green", title: L("retry"), subtitle: "-1", icon: "cur_heart", width: 240, height: 64, action: restart)
                    }
                    ArtButton(art: "btn_blue", title: L("turn"), subtitle: "\(turns)", icon: "bst_free_turn", width: 240, height: 58, action: turn)
                }
                .padding(.vertical, 24)
            }
            .frame(width: 320, height: 460)
            Button { Sound.shared.play(.tick); stay() } label: { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }
}

struct QuitPopup: View {
    var restart = false
    let stay: () -> Void
    let leave: () -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 14) {
                GameText(L(restart ? "restart_title" : "quit_title"), size: 24, title: true)
                HStack(spacing: 6) {
                    Sprite("cur_heart").frame(width: 40, height: 40)
                    GameText("-1", size: 26)
                }
                Text(L("quit_text"))
                    .font(Theme.font(16)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center).frame(width: 240)
                    .fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("keep_playing"), width: 230, height: 62, action: stay)
                ArtButton(art: restart ? "btn_blue" : "btn_red", title: L(restart ? "restart" : "leave"),
                          width: 170, height: 48, action: leave)
            }
            .padding(.vertical, 26)
        }
        .frame(width: 310, height: 360)
    }
}

/// Out of a booster: buy one for coins or get one for a video.
struct BoosterShopPopup: View {
    let booster: String
    let coins: Int
    let adReady: Bool
    let close: () -> Void

    var body: some View {
        let price = Prices.booster[booster] ?? 0
        ZStack(alignment: .topTrailing) {
            ZStack {
                Stretch("panel_parchment", cap: 0.3)
                VStack(spacing: 12) {
                    GameText(L(booster == "compass" ? "hint" : booster), size: 24, title: true)
                    Sprite(art).frame(width: 96, height: 96).bob(4)
                    Text(L("bst_" + booster + "_text"))
                        .font(Theme.font(15)).foregroundColor(Theme.ink)
                        .multilineTextAlignment(.center).frame(width: 240)
                        .fixedSize(horizontal: false, vertical: true)
                    ArtButton(art: "btn_green", title: "\(price)", icon: "cur_coin",
                              width: 220, height: 62, enabled: coins >= price,
                              whyDisabled: L("coins_short", price - coins)) {
                        if Player.shared.buyBooster(booster) {
                            Sound.shared.play(.coin)
                            Track.spend("coins", price, on: "booster_" + booster)
                            close()
                        }
                    }
                    ArtButton(art: "btn_orange", title: L("free_for_ad"), icon: "ic_play",
                              width: 220, height: 54, enabled: adReady && Player.shared.adBoostersLeft > 0,
                              whyDisabled: L(Player.shared.adBoostersLeft > 0 ? "ad_not_ready" : "ad_limit")) {
                        Ads.shared.showRewarded(placement: "booster_" + booster) { ok in
                            if ok { Player.shared.grantAdBooster(booster); close() }
                            else { Router.shared.say(L("ad_not_ready")) }
                        }
                    }
                }
                .padding(.vertical, 24)
            }
            .frame(width: 310, height: 420)
            Button(action: close) { Sprite("btn_close").frame(width: 48, height: 48) }
                .accessibilityLabel(L("close"))
                .buttonStyle(PressStyle())
                .offset(x: 10, y: -10)
        }
    }

    private var art: String {
        ["compass": "bst_compass", "turn": "bst_free_turn", "hammer": "bst_hammer"][booster] ?? "bst_compass"
    }
}

/// One coin jumping off the moves plaque during the win finale (Gemini coin art, code only moves it).
struct CoinPop: View {
    let id: Int
    @State private var go = false
    var body: some View {
        let dx = CGFloat((id * 37) % 60 - 30)
        Sprite("cur_coin")
            .frame(width: 30, height: 30)
            .offset(x: go ? dx : 0, y: go ? -34 - CGFloat(id % 3) * 10 : 0)
            .scaleEffect(go ? 1.15 : 0.5)
            .opacity(go ? 0 : 1)
            .onAppear { withAnimation(.easeOut(duration: 0.7)) { go = true } }
    }
}


/// Win confetti: Gemini pieces (leaves, petals, drops, coins, gems, ribbons) fall, sway and spin.
/// Code only moves and rotates the art. Bursts from the top for ~3.5 s, then stops.
struct ConfettiRain: View {
    private static let art = ["cf_leaf", "cf_green", "cf_spark", "cf_star", "cf_drop", "cf_petal", "cf_coin", "cf_gem", "cf_ribbon"]
    private struct Piece { let art: String; let x: Double; let delay: Double; let speed: Double; let size: Double; let sway: Double; let spin: Double; let phase: Double }
    @State private var pieces: [Piece] = (0..<46).map { i in
        var g = SystemRandomNumberGenerator()
        return Piece(art: ConfettiRain.art[i % ConfettiRain.art.count],
                     x: Double.random(in: 0.02...0.98, using: &g),
                     delay: Double.random(in: 0...1.6, using: &g),
                     speed: Double.random(in: 0.28...0.45, using: &g),
                     size: Double.random(in: 18...32, using: &g),
                     sway: Double.random(in: 10...28, using: &g),
                     spin: Double.random(in: -260...260, using: &g),
                     phase: Double.random(in: 0...6.28, using: &g))
    }
    @State private var start = Date()
    @State private var done = false

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: done)) { tl in
                let t = tl.date.timeIntervalSince(start)
                ZStack {
                    ForEach(0..<pieces.count, id: \.self) { i in
                        let p = pieces[i]
                        let lt = t - p.delay
                        let y = -0.08 + lt * p.speed
                        if lt > 0 && y < 1.08 {
                            Sprite(p.art)
                                .frame(width: p.size, height: p.size)
                                .rotationEffect(.degrees(lt * p.spin))
                                .position(x: p.x * geo.size.width + sin(lt * 2.4 + p.phase) * p.sway,
                                          y: y * geo.size.height)
                                .opacity(min(1, (1.08 - y) * 4))
                        }
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            start = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + 6.5) { done = true }
        }
    }
}

/// Goal bar icon for a goal kind (all Gemini art).
func goalIcon(_ k: TileKind) -> String {
    switch k {
    case .garden: return "goal_flowers"
    case .honeyPot: return "goal_honey"
    case .mill: return "goal_windmill"
    default: return "goal_pond"
    }
}
