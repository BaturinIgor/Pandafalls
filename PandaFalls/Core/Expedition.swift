//
//  Expedition.swift
//  The 14-day event: wins give shells, shells open 4 story chapters (postcards) and the grand
//  prize, a rainbow fountain that stands on the home island for good. Rewards are earned by
//  play only; nothing here is sold.
//  Seasons take turns between themes (ExpTheme): the same rules, another currency, story and prize.
//

import Foundation

/// One look of the expedition: its currency, four chapter postcards, the grand prize and their texts.
/// Art names are files in Resources/Art, text names are keys for L(_:).
struct ExpTheme: Equatable {
    let id: String
    /// the currency in three sizes: a few (win popup, home card), a pile (the bar, offers), a basketful
    let currency: [String]
    /// four chapter postcards
    let chapters: [String]
    /// the grand prize: on the chapter card, in the prize popup and then on the home island
    let prize: String
    /// screen title, and the title of the "a new season began" popup
    let titleKey: String
    let newKey: String
    let chapterKeys: [String]
    /// the line under the grand prize card
    let prizeKey: String
    /// how the currency is earned, and the line shown once every chapter is claimed (%d = currency per bonus chest)
    let howKey: String
    let bonusKey: String
    /// the currency's caption on the win popup
    let currencyKey: String
    /// the local notification "a new season began", and the backpack offer's line (it names the currency)
    let pushKey: String
    let backpackKey: String

    var currencyS: String { currency[0] }
    var currencyM: String { currency[1] }
    var currencyL: String { currency[2] }
}

enum Expedition {
    /// a run started on a level win: home shows its "new expedition" popup next time it opens
    /// kept on disk: a killed app still shows the popup next time home opens
    static var introPending: Bool {
        get { UserDefaults.standard.bool(forKey: "expIntroPending") }
        set { UserDefaults.standard.set(newValue, forKey: "expIntroPending") }
    }
    static var unlockLevel: Int { Remote.int("exp_unlock_level", 8) }
    /// the switch only stops NEW seasons; a running one and its rewards stay
    static var enabled: Bool { Remote.bool("exp_enabled", true) }
    static var days: Int { Remote.int("exp_days", 14) }
    static func length(_ s: PlayerSave) -> TimeInterval { TimeInterval(s.expDays > 0 ? s.expDays : days) * 86_400 }
    /// a short rest between runs; then a new expedition starts by itself
    static var pause: TimeInterval { TimeInterval(Remote.int("exp_pause_days", 2)) * 86_400 }
    /// shells needed for chapters 1…4 and the grand prize (5)
    static var goals: [Int] { Remote.ints("exp_goals", [40, 100, 180, 280, 400]) }
    static func goals(_ s: PlayerSave) -> [Int] { s.expGoals.count == rewards.count ? s.expGoals : goals }
    /// The themes take turns: run 0 is the first, run 1 the second, run 2 the first again.
    static let themes: [ExpTheme] = [
        ExpTheme(id: "falls", currency: ["shell_s", "shell_m", "shell_l"],
                 chapters: ["exp_chapter_1", "exp_chapter_2", "exp_chapter_3", "exp_chapter_4"], prize: "prize_fountain",
                 titleKey: "exp_title", newKey: "exp_new", chapterKeys: ["exp_ch1", "exp_ch2", "exp_ch3", "exp_ch4"],
                 prizeKey: "exp_ch5", howKey: "exp_how", bonusKey: "exp_bonus_how", currencyKey: "rw_shells",
                 pushKey: "push_exp_new", backpackKey: "backpack_sub"),
        // "Winter Festival": gifts instead of shells, the festive tree instead of the fountain (tools/cut_exp2.py)
        ExpTheme(id: "winter", currency: ["gift_s", "gift_m", "gift_l"],
                 chapters: ["exp2_chapter_1", "exp2_chapter_2", "exp2_chapter_3", "exp2_chapter_4"], prize: "prize_tree",
                 titleKey: "exp2_title", newKey: "exp2_new", chapterKeys: ["exp2_ch1", "exp2_ch2", "exp2_ch3", "exp2_ch4"],
                 prizeKey: "exp2_ch5", howKey: "exp2_how", bonusKey: "exp2_bonus_how", currencyKey: "rw_gifts",
                 pushKey: "push_exp2_new", backpackKey: "backpack2_sub"),
    ]
    /// Remote Config `exp_theme`: a theme id ("falls", "winter") or its number (1, 2); empty = the themes take turns
    static var remoteTheme: String { Remote.string("exp_theme", "") }

    /// The theme for run number `run` (0 = the first): the one Remote Config names, else by turns. Pure, for tests.
    static func pickTheme(run: Int, remote: String?) -> ExpTheme {
        let r = (remote ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        if let t = themes.first(where: { $0.id == r }) { return t }
        if let n = Int(r), themes.indices.contains(n - 1) { return themes[n - 1] }
        return themes[max(0, run) % themes.count]
    }

    /// The running season's theme: fixed when the season starts, like its length and goals (a Remote
    /// Config change never repaints a running season). Seasons from before themes are the first one.
    static func theme(_ s: PlayerSave) -> ExpTheme {
        themes.first(where: { $0.id == s.expTheme }) ?? themes[0]
    }

    /// A holiday names the theme of every season that starts (and of one nobody has played yet), so the
    /// App Store event card and the game show the same thing, on a fresh install too. Remote Config
    /// `exp_theme_now` names it ("winter", "falls"); empty = winter in December and January. Pure, for tests.
    static func holidayTheme(now: Date, remote: String) -> ExpTheme? {
        let r = remote.trimmingCharacters(in: .whitespaces).lowercased()
        if let t = themes.first(where: { $0.id == r }) { return t }
        guard r.isEmpty else { return nil }
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        return month == 12 || month == 1 ? themes.first(where: { $0.id == "winter" }) : nil
    }
    /// unit tests check the plain turn of themes whatever the month they run in
    static var holidayOn = NSClassFromString("XCTestCase") == nil
    /// the theme the season after this one will have (for the "new expedition" notification)
    static func nextTheme(_ s: PlayerSave) -> ExpTheme { pickTheme(run: s.expRun + 1, remote: remoteTheme) }
    /// 1 for the first theme, 2 for the second (analytics: "expedition_1", "expedition_2")
    static func themeNumber(_ s: PlayerSave) -> Int { (themes.firstIndex(of: theme(s)) ?? 0) + 1 }

    struct Reward { let coins: Int; let gems: Int; let booster: String? }
    static let rewards: [Reward] = [
        Reward(coins: 300, gems: 0, booster: "compass"),
        Reward(coins: 0, gems: 20, booster: "turn"),
        Reward(coins: 500, gems: 0, booster: "hammer"),
        Reward(coins: 0, gems: 40, booster: "compass"),
        Reward(coins: 1000, gems: 50, booster: nil),          // + the fountain
    ]

    /// Repeat seasons pay more: every chapter's coins and gems grow by 20 % for each run played
    /// before this one (run 0: ×1.0, run 1: ×1.2, run 2: ×1.4 …), at most double.
    static let repeatPercent = 20
    static let repeatPercentMax = 100
    static func rewardPercent(run: Int) -> Int { 100 + min(repeatPercentMax, repeatPercent * max(0, run)) }
    /// what chapter `i` (0…4) pays in run number `run`
    static func reward(_ i: Int, run: Int) -> Reward {
        let r = rewards[i], p = rewardPercent(run: run)
        return Reward(coins: r.coins * p / 100, gems: r.gems * p / 100, booster: r.booster)
    }

    /// What chapter `i` pays this player now: the run's bonus, and for the grand prize 100 gems more
    /// when this theme's prize already stands on the island (a repeat season pays its worth in gems).
    static func reward(_ i: Int, for s: PlayerSave) -> Reward {
        let r = reward(i, run: s.expRun)
        guard i == rewards.count - 1, s.ownsPrize(theme(s)) else { return r }
        return Reward(coins: r.coins, gems: r.gems + 100, booster: r.booster)
    }

    /// After the grand prize the currency keeps a purpose: a bonus chest for every 60 above the top goal,
    /// 150 coins and 10 gems by turns (known before it is opened: the button shows what is inside).
    static let bonusEvery = 60
    static func bonusReward(_ n: Int) -> Reward {
        n % 2 == 0 ? Reward(coins: 150, gems: 0, booster: nil) : Reward(coins: 0, gems: 10, booster: nil)
    }
    /// bonus chests earned this season, opened or not (none before the grand prize is claimed)
    static func bonusEarned(_ s: PlayerSave) -> Int {
        guard let top = goals(s).last, s.expClaimed >= goals(s).count else { return 0 }
        return max(0, s.expShells - top) / bonusEvery
    }
    static func bonusReady(_ s: PlayerSave) -> Bool { bonusEarned(s) > s.expBonus }
    /// currency collected towards the next unopened bonus chest (`bonusEvery` or more: one waits)
    static func bonusProgress(_ s: PlayerSave) -> Int {
        guard let top = goals(s).last else { return 0 }
        return max(0, s.expShells - top - s.expBonus * bonusEvery)
    }

    /// 3 for a win, +1 for every 3 moves left (up to +3), twice on bosses; replays give none
    /// (otherwise level 1 could be farmed for the whole event in an hour).
    static func shells(movesLeft: Int, level: Int, replay: Bool) -> Int {
        guard !replay else { return 0 }
        return (3 + min(max(0, movesLeft), 9) / 3) * (LevelKind.of(level) == .boss ? 2 : 1)
    }
    static func nextStart(_ s: PlayerSave) -> Date { end(s).addingTimeInterval(pause) }

    static func end(_ s: PlayerSave) -> Date { s.expStart.addingTimeInterval(length(s)) }
    static func active(_ s: PlayerSave, now: Date = Date()) -> Bool {
        s.level >= unlockLevel && s.expStart <= now && now < end(s)
    }
    /// chapters whose goal is reached but not claimed yet
    static func claimable(_ s: PlayerSave) -> Bool {
        s.expClaimed < goals(s).count && s.expShells >= goals(s)[s.expClaimed]
    }
    /// something to take on the expedition screen: a chapter or a bonus chest
    static func waiting(_ s: PlayerSave) -> Bool { claimable(s) || bonusReady(s) }
}

extension PlayerSave {
    /// The first theme's prize is the old `fountain` flag (saves from 1.0 have it); later themes are listed by id.
    func ownsPrize(_ t: ExpTheme) -> Bool {
        t.id == Expedition.themes[0].id ? fountain : expPrizes.contains(t.id)
    }
    mutating func grantPrize(_ t: ExpTheme) {
        if t.id == Expedition.themes[0].id { fountain = true }
        else if !expPrizes.contains(t.id) { expPrizes.append(t.id) }
    }
}

extension Player {
    /// Starts the first expedition once the player reaches the unlock level.
    /// Starts the first expedition at the unlock level, and a new one after each run's rest.
    @discardableResult
    func startExpeditionIfNeeded(now: Date = Date()) -> Bool {
        guard save.level >= Expedition.unlockLevel else { return false }
        // the clock went back: a run "starting in the future" would hide the expedition for weeks.
        // Keep its shells and chapters, just let it start now.
        if save.expStart > now.addingTimeInterval(60) { update { $0.expStart = now } }
        let first = save.expStart == .distantPast
        // a running season nobody has played yet takes the holiday's look (nothing earned is touched)
        if !first, Expedition.holidayOn, Expedition.active(save, now: now), save.expShells == 0, save.expClaimed == 0,
           let h = Expedition.holidayTheme(now: now, remote: Remote.string("exp_theme_now", "")), h.id != save.expTheme {
            update { $0.expTheme = h.id }
        }
        guard first || now >= Expedition.nextStart(save) else { return false }
        // chapters reached but not claimed last season are given now, never lost
        var late: [Expedition.Reward] = []
        while let r = claimChapter() { late.append(r) }
        while let r = claimBonus() { late.append(r) }
        if !late.isEmpty {
            let c = late.reduce(0) { $0 + $1.coins }, g = late.reduce(0) { $0 + $1.gems }
            var parts: [String] = []
            if c > 0 { parts.append(L("got_coins", c)) }
            if g > 0 { parts.append(L("got_gems", g)) }
            let b = late.compactMap(\.booster).count
            if b > 0 { parts.append(L("got_boosters", b)) }
            DispatchQueue.main.async { Router.shared.say(L("exp_late") + " + " + parts.joined(separator: ", ")) }
        }
        guard Expedition.enabled else { return false }
        if !first {
            Track.log("event_end", ["event": "expedition_\(Expedition.themeNumber(save))", "run": save.expRun + 1,
                                    "shells": save.expShells, "steps": save.expClaimed])
        }
        update {
            $0.expStart = now; $0.expShells = 0; $0.expClaimed = 0; $0.expBonus = 0; $0.expRun += first ? 0 : 1
            $0.expDays = Expedition.days; $0.expGoals = Expedition.goals
            let holiday = Expedition.holidayOn
                ? Expedition.holidayTheme(now: now, remote: Remote.string("exp_theme_now", "")) : nil
            $0.expTheme = (holiday ?? Expedition.pickTheme(run: $0.expRun, remote: Expedition.remoteTheme)).id
        }
        Track.log("event_start", ["event": "expedition", "run": save.expRun + 1, "theme": save.expTheme])
        return true
    }

    /// Shells for a win (0 when no expedition runs); twice as many during a "shells_x2" weekend.
    @discardableResult
    func addShells(movesLeft: Int, level: Int, replay: Bool, event: WeekendEvent.Kind? = Weekend.kind()) -> Int {
        guard Expedition.active(save) else { return 0 }
        let n = Expedition.shells(movesLeft: movesLeft, level: level, replay: replay) * (event == .shellsX2 ? 2 : 1)
        update { $0.expShells += n }
        Track.earn("shells", n, from: "level_win")
        return n
    }

    /// Claims the next reached chapter; returns its reward.
    func claimChapter() -> Expedition.Reward? {
        guard Expedition.claimable(save) else { return nil }
        let i = save.expClaimed
        let r = Expedition.reward(i, for: save)
        let last = i == Expedition.rewards.count - 1
        let theme = Expedition.theme(save)
        update { s in
            s.expClaimed += 1
            s.coins += r.coins; s.gems += r.gems
            if let b = r.booster { s.grantBooster(b) }
            if last { s.grantPrize(theme) }
        }
        Track.log("event_step", ["event": "expedition", "run": save.expRun + 1, "step": i + 1])
        Cloud.shared.push()
        return r
    }

    /// Opens the next bonus chest earned past the top goal; returns what it held.
    func claimBonus() -> Expedition.Reward? {
        guard Expedition.bonusReady(save) else { return nil }
        let n = save.expBonus
        let r = Expedition.bonusReward(n)
        update { s in
            s.expBonus += 1
            s.coins += r.coins; s.gems += r.gems
        }
        Track.log("event_bonus", ["event": "expedition", "run": save.expRun + 1, "chest": n + 1])
        Cloud.shared.push()
        return r
    }
}
