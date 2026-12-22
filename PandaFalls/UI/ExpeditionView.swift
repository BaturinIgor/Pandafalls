//
//  ExpeditionView.swift
//  The 14-day expedition: the chapter postcard (grey and locked until its shells are collected),
//  the shell bar, five chapter medallions, and one button: claim the reached chapter or play.
//

import SwiftUI

struct ExpeditionView: View {
    @ObservedObject private var player = Player.shared
    @State private var sel: Int? = nil
    @State private var now = Date()
    @State private var popped = false
    @State private var lastClaim = Date.distantPast
    @ObservedObject private var router = Router.shared
    /// the second "remind you?" popup: offered once, when the first claimed chapter's prize popup closes
    @State private var askPushAfterPrize = false
    @State private var showPush = false
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private static let boosterArt = ["compass": "bst_compass", "turn": "bst_free_turn", "hammer": "bst_hammer"]

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520) - Theme.margin * 2
            let s = player.save
            let next = min(s.expClaimed, Expedition.goals(s).count - 1)
            let shown = sel ?? next
            let reached = s.expShells >= Expedition.goals(s)[shown]
            let small = g.size.height < 700
            // every chapter claimed and the season still runs: the currency now fills bonus chests
            let bonus = s.expClaimed >= Expedition.goals(s).count && Expedition.active(s)
            ZStack {
                Backdrop(Expedition.themeNumber(s) == 2 && Art.image("bg_winter") != nil ? "bg_winter" : "bg_menu")
                VStack(spacing: small ? 8 : 12) {
                    header(width: w, s: s)
                    card(shown, width: w, open: reached || shown < s.expClaimed, small: small)
                    bar(width: w, s: s, next: next)
                    medals(width: w, s: s, shown: shown)
                    if true {
                        // outlined like every other game text: readable over the light clouds in every language
                        GameText(bonus ? L(theme.bonusKey, Expedition.bonusEvery) : L(theme.howKey), size: small ? 12 : 14, lines: 3)
                            .frame(width: w - 20)
                    }
                    Spacer(minLength: 0)
                    button(width: w, s: s)
                        .padding(.bottom, 8)
                }
                .padding(.top, 4)
                .frame(width: w)
                .frame(maxWidth: .infinity)

                if showPush {
                    Scrim().transition(.opacity)
                    PushAskPopup(answer: { yes in
                        showPush = false
                        Player.shared.update { $0.notifyAsked2 = true }
                        Track.log("push_preprompt", ["yes": yes ? 1 : 0, "ask": 2])
                        if yes { Notify.request() }
                    })
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: showPush)
        }
        .onReceive(timer) { now = $0; Player.shared.startExpeditionIfNeeded(now: $0) }
        .onAppear {
            Track.log("event_open", ["event": "expedition_\(Expedition.themeNumber(player.save))", "shells": player.save.expShells])
        }
        .onChange(of: router.prize) { p in
            // the chapter's prize popup has closed: the moment to offer reminders once more
            guard p == nil, askPushAfterPrize else { return }
            askPushAfterPrize = false
            Notify.secondAsk { ask in if ask { showPush = true } }
        }
    }

    private var theme: ExpTheme { Expedition.theme(player.save) }

    // MARK: parts

    private func header(width: CGFloat, s: PlayerSave) -> some View {
        HStack(spacing: 8) {
            Button { Sound.shared.play(.tick); Router.shared.go(.home) } label: {
                Sprite("btn_back").frame(width: 52, height: 52)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(L("ax_back"))
            ZStack {
                Stretch("plaque", cap: 0.3)
                GameText(L(theme.titleKey), size: 18).frame(width: 140)
            }
            .frame(width: 160, height: 50)
            Spacer(minLength: 0)
            ZStack {
                Stretch("label_timer", cap: 0.3)
                HStack(spacing: 4) {
                    Sprite("cur_clock").frame(width: 24, height: 24)
                    GameText(left(s), size: 14).frame(width: 74)
                }
            }
            .frame(width: 116, height: 42)
        }
        .frame(width: width)
    }

    private func left(_ s: PlayerSave, to: Date? = nil) -> String {
        let sec = max(0, Int((to ?? Expedition.end(s)).timeIntervalSince(now)))
        let d = sec / 86_400, h = sec % 86_400 / 3600, m = sec % 3600 / 60
        return d > 0 ? L("exp_days", d, h) : L("exp_hours", h, m)
    }

    private func title(_ i: Int) -> String {
        i < 4 ? L("exp_chapter_title", i + 1, L(theme.chapterKeys[i])) : L("exp_prize")
    }

    private func card(_ i: Int, width: CGFloat, open: Bool, small: Bool) -> some View {
        let h = width * (small ? 0.62 : 0.75)
        return VStack(spacing: 4) {
            ZStack {
                Stretch("panel_board", cap: 0.2)
                Group {
                    if i < 4 {
                        Backdrop(theme.chapters[i])
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        ZStack {
                            Stretch("panel_parchment", cap: 0.3)
                            Sprite(prizeArt).padding(10)
                        }
                    }
                }
                .padding(10)
                .saturation(open ? 1 : 0)
                .blur(radius: open ? 0 : 2)
                .animation(.easeInOut(duration: 0.6), value: open)
                if !open {
                    Sprite("badge_lock").frame(width: 64, height: 64)
                }
            }
            .frame(width: width, height: h)
            .id(i)
            .transition(.opacity)
            // every chapter claimed: the card is the bonus chest (coins, gems or a booster), not "chest of gems"
            let allClaimed = player.save.expClaimed >= Expedition.goals(player.save).count
            GameText(i < 4 ? title(i) : L(allClaimed ? "exp_bonus_title" : (player.save.ownsPrize(theme) ? "exp_ch5_again" : theme.prizeKey)), size: 16)
                .frame(width: width)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .animation(.easeInOut(duration: 0.3), value: i)
    }

    private func bar(width: CGFloat, s: PlayerSave, next: Int) -> some View {
        // all chapters claimed: the bar counts towards the next bonus chest, which stands at its end
        let all = s.expClaimed >= Expedition.goals(s).count
        let goal = all ? Expedition.bonusEvery : Expedition.goals(s)[next]
        let prev = all || next == 0 ? 0 : Expedition.goals(s)[next - 1]
        let have = all ? min(Expedition.bonusProgress(s), goal) : min(s.expShells, goal)
        let p = all ? CGFloat(have) / CGFloat(max(1, goal))
            : min(1, max(0, CGFloat(s.expShells - prev) / CGFloat(max(1, goal - prev))))
        let bw = width - 60 - (all ? 52 : 0)
        return HStack(spacing: 6) {
            Sprite(theme.currencyM).frame(width: 52, height: 52)
            ZStack(alignment: .leading) {
                Stretch("bar_track", cap: 0.4)
                Stretch("bar_yellow", cap: 0.4)
                    .frame(width: max(30, (bw - 8) * p))
                    .padding(.leading, 4)
                    .animation(.easeOut(duration: 0.6), value: p)
                GameText("\(have) / \(goal)", size: 16)
                    .frame(width: bw)
            }
            .frame(width: bw, height: 36)
            if all {
                Sprite("goal_chest").frame(width: 46, height: 46)
                    .pulse(0.08, active: Expedition.bonusReady(s))
            }
        }
        .frame(width: width)
    }

    private func medals(width: CGFloat, s: PlayerSave, shown: Int) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<Expedition.goals(s).count, id: \.self) { i in
                let done = i < s.expClaimed
                let ready = i == s.expClaimed && s.expShells >= Expedition.goals(s)[i]
                Button { Sound.shared.play(.tick); sel = i } label: {
                    VStack(spacing: 2) {
                        ZStack {
                            Group {
                                if i < 4 {
                                    Backdrop(theme.chapters[i])
                                } else {
                                    ZStack { Color(red: 0.98, green: 0.92, blue: 0.78); Sprite(prizeArt).padding(4) }
                                }
                            }
                            .frame(width: 54, height: 54)
                            .clipShape(Circle())
                            .saturation(done || ready ? 1 : 0)
                            if done {
                                Sprite("badge_check").frame(width: 24, height: 24).offset(x: 20, y: 20)
                            } else if !ready {
                                Sprite("badge_lock").frame(width: 22, height: 22).offset(x: 20, y: 20)
                            }
                        }
                        .scaleEffect(shown == i ? 1.12 : 1)
                        .pulse(0.08, active: ready)
                        GameText("\(Expedition.goals(s)[i])", size: 13)
                    }
                    .frame(width: width / 5)
                }
                .buttonStyle(PressStyle())
            }
        }
        .frame(width: width)
    }

    @ViewBuilder
    private func button(width: CGFloat, s: PlayerSave) -> some View {
        if Expedition.claimable(s) {
            let r = Expedition.reward(s.expClaimed, for: s)
            VStack(spacing: 6) {
                HStack(spacing: 14) {
                    if r.coins > 0 { reward("cur_coins", r.coins) }
                    if r.gems > 0 { reward("cur_gems", r.gems) }
                    if let b = r.booster { reward(Self.boosterArt[b] ?? "cur_gift", 1) }
                    if s.expClaimed == Expedition.goals(s).count - 1 { Sprite(prizeArt).frame(width: 40, height: 40) }
                }
                ArtButton(art: "btn_gold", title: L("exp_claim"), width: min(260, width), height: 76) {
                    // one tap = one chapter: a fast double tap must not open the next one unseen
                    guard Date().timeIntervalSince(lastClaim) > 1 else { return }
                    lastClaim = Date()
                    let final = s.expClaimed == Expedition.goals(s).count - 1
                    let mainPrize = prizeArt          // read before the claim marks the fountain as owned
                    if let r = player.claimChapter() {
                        sel = max(0, player.save.expClaimed - 1)
                        if !final { askPushAfterPrize = true }
                        Track.earn("coins", r.coins, from: "expedition"); Track.earn("gems", r.gems, from: "expedition")
                        withAnimation(.easeInOut(duration: 0.25)) {
                            // the last chapter gives the main prize itself, not another chest
                            Router.shared.prize = Prize(title: L(final ? "exp_done" : "exp_chapter_done"), chest: final ? mainPrize : "goal_chest",
                                                        coins: r.coins, gems: r.gems, booster: r.booster, homeAfter: final)
                        }
                    }
                }
                .pulse(0.05)
            }
        } else if Expedition.bonusReady(s) {
            let r = Expedition.bonusReward(s.expBonus)
            VStack(spacing: 6) {
                HStack(spacing: 14) {
                    if r.coins > 0 { reward("cur_coins", r.coins) }
                    if r.gems > 0 { reward("cur_gems", r.gems) }
                }
                ArtButton(art: "btn_gold", title: L("exp_claim"), width: min(260, width), height: 76) {
                    // one tap = one chest, as with the chapters
                    guard Date().timeIntervalSince(lastClaim) > 1 else { return }
                    lastClaim = Date()
                    if let r = player.claimBonus() {
                        Track.earn("coins", r.coins, from: "expedition_bonus"); Track.earn("gems", r.gems, from: "expedition_bonus")
                        withAnimation(.easeInOut(duration: 0.25)) {
                            Router.shared.prize = Prize(title: L("exp_bonus_title"), chest: "goal_chest",
                                                        coins: r.coins, gems: r.gems, booster: nil)
                        }
                    }
                }
                .pulse(0.05)
            }
        } else if s.expClaimed >= Expedition.goals(s).count && !Expedition.active(s) {
            GameText(L("exp_done"), size: 22, title: true)
        } else if !Expedition.active(s) {
            // switched off in Remote Config: no fake countdown to a season that will not start
            GameText(Expedition.enabled ? L("exp_next", left(s, to: Expedition.nextStart(s))) : L("exp_soon"), size: 18)
                .frame(width: width)
                .multilineTextAlignment(.center)
        } else {
            VStack(spacing: 8) {
                if Offers.backpack {
                    // once per run: after the purchase it stays, greyed, until the next expedition
                    let bought = s.backpackRun == s.expRun
                    Button { Router.shared.openSpecial(.backpack, from: "expedition") } label: {
                        HStack(spacing: 6) {
                            Sprite("offer_backpack").frame(width: 48, height: 48)
                            GameText(L("backpack_title"), size: 15)
                        }
                        .frame(width: min(260, width), height: 52)
                    }
                    .buttonStyle(PressStyle())
                    .disabled(bought)
                    .saturation(bought ? 0 : 1).opacity(bought ? 0.55 : 1)
                }
                ArtButton(art: "btn_green", title: L("play"), subtitle: L("level_n", s.level),
                          width: min(260, width), height: 76) {
                    Router.shared.play(s.level, from: "expedition")
                }
            }
        }
    }

    /// a theme's prize is the grand prize once; later seasons of that theme give a chest of gems instead
    private var prizeArt: String { player.save.ownsPrize(theme) ? "goal_chest" : theme.prize }

    private func reward(_ icon: String, _ n: Int) -> some View {
        HStack(spacing: 3) {
            Sprite(icon).frame(width: 36, height: 36)
            GameText("×\(n)", size: 18)
        }
    }
}

/// Home side card: the event art, shells and time left; greyed with a reason before level 8.
struct ExpeditionCard: View {
    @ObservedObject private var player = Player.shared

    var body: some View {
        let s = player.save
        let open = s.level >= Expedition.unlockLevel
        let running = Expedition.active(s)
        Button {
            Sound.shared.play(.tick)
            if !open { Router.shared.say(L("exp_locked", Expedition.unlockLevel)); return }
            Player.shared.startExpeditionIfNeeded()
            Router.shared.go(.expedition)
        } label: {
            ZStack(alignment: .bottom) {
                Sprite("event_card").frame(width: 76, height: 92)
                if open {
                    ZStack {
                        Stretch("label_timer", cap: 0.3)
                        if Expedition.waiting(s) {
                            // a chapter (or a bonus chest) waits: say so instead of a bare shell count
                            GameText(L("exp_claim"), size: 13)
                        } else {
                            HStack(spacing: 2) {
                                Sprite(Expedition.theme(s).currencyS).frame(width: 20, height: 20)
                                GameText("\(s.expShells)", size: 13)
                            }
                        }
                    }
                    .frame(width: 76, height: 28)
                    .offset(y: 10)
                }
                if Expedition.waiting(s) {
                    Sprite("badge_dot").frame(width: 22, height: 22).offset(x: 30, y: -76)
                }
            }
            .saturation(open && running ? 1 : 0.25).opacity(open ? 1 : 0.85)
        }
        .buttonStyle(PressStyle())
        .pulse(0.05, active: Expedition.waiting(s))
    }
}

/// The grand prizes stand on the home island once they are won: the fountain (theme 1), the festive
/// tree (theme 2). One alone stands in the fountain's place; both stand side by side there, a little
/// smaller, the tree in front and to the right (towards the middle, never off the screen's edge).
struct FountainDecor: View {
    @ObservedObject private var player = Player.shared
    var body: some View {
        let owned = Expedition.themes.filter { player.save.ownsPrize($0) }.map(\.prize)
        ZStack {
            if owned.count == 1 {
                Sprite(owned[0]).frame(width: 96, height: 128)
            } else if owned.count > 1 {
                ForEach(Array(owned.prefix(2).enumerated()), id: \.offset) { i, art in
                    Sprite(art)
                        .frame(width: 84, height: 112)
                        .offset(x: i == 0 ? -8 : 62, y: i == 0 ? 0 : 20)
                }
            }
        }
        .frame(width: 96, height: 128)
        .allowsHitTesting(false)
    }
}
