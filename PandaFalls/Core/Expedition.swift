//
//  Expedition.swift
//  The 14-day event: wins give shells, shells open 4 story chapters (postcards) and the grand
//  prize, a rainbow fountain that stands on the home island for good. Rewards are earned by
//  play only; nothing here is sold.
//

import Foundation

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
    struct Reward { let coins: Int; let gems: Int; let booster: String? }
    static let rewards: [Reward] = [
        Reward(coins: 300, gems: 0, booster: "compass"),
        Reward(coins: 0, gems: 20, booster: "turn"),
        Reward(coins: 500, gems: 0, booster: "hammer"),
        Reward(coins: 0, gems: 40, booster: "compass"),
        Reward(coins: 1000, gems: 50, booster: nil),          // + the fountain
    ]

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
        guard first || now >= Expedition.nextStart(save) else { return false }
        // chapters reached but not claimed last season are given now, never lost
        var late: [Expedition.Reward] = []
        while let r = claimChapter() { late.append(r) }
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
        update {
            $0.expStart = now; $0.expShells = 0; $0.expClaimed = 0; $0.expRun += first ? 0 : 1
            $0.expDays = Expedition.days; $0.expGoals = Expedition.goals
        }
        Track.log("event_start", ["event": "expedition", "run": save.expRun + 1])
        return true
    }

    /// Shells for a win (0 when no expedition runs).
    @discardableResult
    func addShells(movesLeft: Int, level: Int, replay: Bool) -> Int {
        guard Expedition.active(save) else { return 0 }
        let n = Expedition.shells(movesLeft: movesLeft, level: level, replay: replay)
        update { $0.expShells += n }
        Track.earn("shells", n, from: "level_win")
        return n
    }

    /// Claims the next reached chapter; returns its reward.
    func claimChapter() -> Expedition.Reward? {
        guard Expedition.claimable(save) else { return nil }
        let i = save.expClaimed
        var r = Expedition.rewards[i]
        // the fountain already stands on the island: a repeat season pays its worth in gems instead
        let last = i == Expedition.rewards.count - 1
        if last && save.fountain { r = Expedition.Reward(coins: r.coins, gems: r.gems + 100, booster: r.booster) }
        update { s in
            s.expClaimed += 1
            s.coins += r.coins; s.gems += r.gems
            if let b = r.booster { s.boosters[b, default: 0] += 1 }
            if last { s.fountain = true }
        }
        Track.log("event_step", ["event": "expedition", "run": save.expRun + 1, "step": i + 1])
        Cloud.shared.push()
        return r
    }
}
