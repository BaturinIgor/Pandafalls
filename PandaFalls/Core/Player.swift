//
//  Player.swift
//  The save: progress, currencies, lives, island building. Stored as JSON in UserDefaults
//  (Firebase sync comes with the backend step; the shape is kept flat and Codable for it).
//

import Foundation
import Combine

struct PlayerSave: Codable, Equatable {
    /// A booster given beyond the starting stock (bought, gifted, won, bought for coins): usable at once,
    /// even before its lesson level. The starting stock alone does not unlock it; the lesson still comes.
    mutating func grantBooster(_ id: String, _ n: Int = 1) {
        boosters[id, default: 0] += n
        if n > 0 && !introsSeen.contains("own_" + id) { introsSeen.append("own_" + id) }
    }

    var level = 1
    var stars = 0
    var coins = 200
    var gems = 100
    var lives = 5
    var livesStamp: Date = .distantPast
    var island = 1
    var islandStep = 0
    var boosters: [String: Int] = ["compass": 3, "hammer": 1, "turn": 1]
    var sound = true
    var music = true
    var haptics = true
    /// Daily gift: last claimed day ("2026-12-16") and the streak (1...7, then it loops).
    var giftDay: String = ""
    var giftStreak: Int = 0
    var tutorialDone = false
    /// a level with moves made and no result yet: if the app dies, the life is lost on next launch
    var attempt = 0
    var giftShown: String = ""
    /// free boosters for a video: at most `Player.adBoostersPerDay` a day
    var adBoostDay: String = ""
    var adBoostCount: Int = 0
    var adLivesDay: String = ""
    var adLives = 0
    var introsSeen: [String] = []
    /// Purchases: the starter pack is once only; granted ids guard against granting a transaction twice.
    var starterBought = false
    var paidCount = 0
    var grantedTx: [String] = []
    /// Safety net: losses in a row on the same level (+3 moves from the 2nd, a free compass at the 3rd).
    var lossLevel = 0
    var lossCount = 0
    /// Unlimited lives until this moment (starter pack, gem refill).
    var unlimitedUntil: Date = .distantPast
    var notifyAsked = false
    var introSeen = false
    /// Expedition (14-day event): when this run started, shells collected, chapters claimed (0…5).
    var expStart: Date = .distantPast
    var expShells = 0
    var expClaimed = 0
    var expRun = 0
    /// the run's own length and goals, fixed when it starts (Remote Config changes never hit a running season)
    var expDays = 0
    var expGoals: [Int] = []
    /// the running season's theme id (ExpTheme; "" on saves from before themes = the first theme),
    /// bonus chests opened this season, and the grand prizes owned besides the fountain (theme ids)
    var expTheme = ""
    var expBonus = 0
    var expPrizes: [String] = []
    /// the second "remind you?" popup (after the first claimed chapter) was shown
    var notifyAsked2 = false
    /// transaction id -> product id of every granted purchase (to re-add it if a cloud copy lacks it)
    var paidLog: [String: String] = [:]
    /// transaction id -> gems the honey jug actually held when that purchase opened it (refunds and
    /// cloud merges use this, never the jug's current amount)
    var paidJug: [String: Int] = [:]
    /// the expedition run in which the backpack was bought (once per run: shells must stay earned by play)
    var backpackRun = -1
    /// bumped on every change: the cloud copy is taken only when it is newer than this phone's
    var rev = 0
    var fountain = false
    /// piggy jug: gems saved from wins (opened by a purchase), and what the last opening gave
    var piggy = 0
    var piggyLast = 0
    /// Best stars per finished level ("12": 3). Replays pay only the stars above the best.
    var best: [String: Int] = [:]

    init() {}
    // Tolerant decoding: fields added later keep their defaults on old saves.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let z = PlayerSave()
        level = (try? c.decode(Int.self, forKey: .level)) ?? z.level
        stars = (try? c.decode(Int.self, forKey: .stars)) ?? z.stars
        coins = (try? c.decode(Int.self, forKey: .coins)) ?? z.coins
        gems = (try? c.decode(Int.self, forKey: .gems)) ?? z.gems
        lives = (try? c.decode(Int.self, forKey: .lives)) ?? z.lives
        livesStamp = (try? c.decode(Date.self, forKey: .livesStamp)) ?? z.livesStamp
        island = (try? c.decode(Int.self, forKey: .island)) ?? z.island
        islandStep = (try? c.decode(Int.self, forKey: .islandStep)) ?? z.islandStep
        boosters = (try? c.decode([String: Int].self, forKey: .boosters)) ?? z.boosters
        sound = (try? c.decode(Bool.self, forKey: .sound)) ?? z.sound
        music = (try? c.decode(Bool.self, forKey: .music)) ?? z.music
        haptics = (try? c.decode(Bool.self, forKey: .haptics)) ?? z.haptics
        giftDay = (try? c.decode(String.self, forKey: .giftDay)) ?? z.giftDay
        giftStreak = (try? c.decode(Int.self, forKey: .giftStreak)) ?? z.giftStreak
        tutorialDone = (try? c.decode(Bool.self, forKey: .tutorialDone)) ?? z.tutorialDone
        attempt = (try? c.decode(Int.self, forKey: .attempt)) ?? z.attempt
        giftShown = (try? c.decode(String.self, forKey: .giftShown)) ?? z.giftShown
        adBoostDay = (try? c.decode(String.self, forKey: .adBoostDay)) ?? z.adBoostDay
        adBoostCount = (try? c.decode(Int.self, forKey: .adBoostCount)) ?? z.adBoostCount
        adLivesDay = (try? c.decode(String.self, forKey: .adLivesDay)) ?? z.adLivesDay
        adLives = (try? c.decode(Int.self, forKey: .adLives)) ?? z.adLives
        introsSeen = (try? c.decode([String].self, forKey: .introsSeen)) ?? z.introsSeen
        starterBought = (try? c.decode(Bool.self, forKey: .starterBought)) ?? z.starterBought
        paidCount = (try? c.decode(Int.self, forKey: .paidCount)) ?? z.paidCount
        grantedTx = (try? c.decode([String].self, forKey: .grantedTx)) ?? z.grantedTx
        lossLevel = (try? c.decode(Int.self, forKey: .lossLevel)) ?? z.lossLevel
        lossCount = (try? c.decode(Int.self, forKey: .lossCount)) ?? z.lossCount
        unlimitedUntil = (try? c.decode(Date.self, forKey: .unlimitedUntil)) ?? z.unlimitedUntil
        notifyAsked = (try? c.decode(Bool.self, forKey: .notifyAsked)) ?? z.notifyAsked
        // players who already passed level 1 never see the intro
        expStart = (try? c.decode(Date.self, forKey: .expStart)) ?? z.expStart
        expShells = (try? c.decode(Int.self, forKey: .expShells)) ?? z.expShells
        expClaimed = (try? c.decode(Int.self, forKey: .expClaimed)) ?? z.expClaimed
        expRun = (try? c.decode(Int.self, forKey: .expRun)) ?? z.expRun
        piggy = (try? c.decode(Int.self, forKey: .piggy)) ?? z.piggy
        piggyLast = (try? c.decode(Int.self, forKey: .piggyLast)) ?? z.piggyLast
        expDays = (try? c.decode(Int.self, forKey: .expDays)) ?? z.expDays
        expGoals = (try? c.decode([Int].self, forKey: .expGoals)) ?? z.expGoals
        expTheme = (try? c.decode(String.self, forKey: .expTheme)) ?? z.expTheme
        expBonus = (try? c.decode(Int.self, forKey: .expBonus)) ?? z.expBonus
        expPrizes = (try? c.decode([String].self, forKey: .expPrizes)) ?? z.expPrizes
        notifyAsked2 = (try? c.decode(Bool.self, forKey: .notifyAsked2)) ?? z.notifyAsked2
        paidLog = (try? c.decode([String: String].self, forKey: .paidLog)) ?? z.paidLog
        paidJug = (try? c.decode([String: Int].self, forKey: .paidJug)) ?? z.paidJug
        backpackRun = (try? c.decode(Int.self, forKey: .backpackRun)) ?? z.backpackRun
        rev = (try? c.decode(Int.self, forKey: .rev)) ?? z.rev
        fountain = (try? c.decode(Bool.self, forKey: .fountain)) ?? z.fountain
        introSeen = (try? c.decode(Bool.self, forKey: .introSeen)) ?? (((try? c.decode(Int.self, forKey: .level)) ?? 1) > 1)
        best = (try? c.decode([String: Int].self, forKey: .best)) ?? [:]
        // saves from before the map: finished levels count as 2 stars (no free star farming)
        if best.isEmpty && level > 1 { for l in 1..<level { best[String(l)] = 2 } }
    }
}

/// The daily gift: 7-day cycle, day 7 is the big one. Gems come from here and from building.
enum DailyGift {
    struct Reward { let coins: Int; let gems: Int; let booster: String? }
    static let cycle: [Reward] = [
        Reward(coins: 50, gems: 0, booster: nil), Reward(coins: 0, gems: 0, booster: "compass"),
        Reward(coins: 100, gems: 0, booster: nil), Reward(coins: 0, gems: 5, booster: nil),
        Reward(coins: 0, gems: 0, booster: "turn"), Reward(coins: 150, gems: 0, booster: nil),
        Reward(coins: 200, gems: 15, booster: "hammer"),
    ]
    private static let keyFormat: DateFormatter = {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"; return f
    }()
    static func dayKey(_ d: Date = Date()) -> String { keyFormat.string(from: d) }
}

/// Booster prices in coins (the coin sink) — the shop popup and "+5 moves" escalation.
enum Prices {
    static var booster: [String: Int] {
        ["compass": Remote.int("price_compass", 150), "turn": Remote.int("price_turn", 200), "hammer": Remote.int("price_hammer", 300)]
    }
    /// +5 moves on the lose popup: 50, 90, 150, then +60 each time within one attempt
    /// (the $0.99 pack of 100 gems always covers the next one).
    /// and never above the cap (150 by default): no endless price climb on one level.
    static func plus5(_ bought: Int) -> Int {
        min(Remote.int("price_plus5_max", 150),
            Remote.ints("price_plus5", [50, 90, 150])[min(bought, 2)] + max(0, bought - 2) * Remote.int("price_plus5_step", 60))
    }
    /// the same +5 for coins, once an attempt: what an average player saves in about 8 wins
    static var plus5Coins: Int { Remote.int("price_plus5_coins", 2500) }
    /// Out of lives: all 5 back for gems, or unlimited lives for a while.
    static let refillLives = 60
    /// 12 gems per missing life (60 for all five)
    static func refill(missing: Int) -> Int { Remote.int("price_life", 12) * max(1, missing) }
    static var unlimited1h: Int { Remote.int("price_unlimited_1h", 90) }
    static let buildGems = 3        // every island step
    static let islandGems = 30      // finishing an island
}

enum Island {
    static let count = 5
    static let steps = 8
    /// ~51 stars an island: about 25 levels at ~2 stars a level; after the 5th island, star chests (Player.openStarChest)
    static let costs = [2, 4, 5, 6, 7, 8, 9, 10]

    static func image(island: Int, step: Int) -> String {
        step == 0 ? "island_\(island)_base" : "island_\(island)_step\(step)"
    }

    static let stepNames = ["mill", "bridge", "garden", "house", "lanterns", "swing", "airship", "waterfall"]  // the order the island art builds in
}

final class Player: ObservableObject {
    static let shared = Player()
    static let maxLives = 5
    static var adBoostersPerDay: Int { Remote.int("ad_boosters_per_day", 5) }

    var adBoostersLeft: Int {
        save.adBoostDay == DailyGift.dayKey() ? max(0, Self.adBoostersPerDay - save.adBoostCount) : Self.adBoostersPerDay
    }

    func grantAdBooster(_ id: String) {
        let today = DailyGift.dayKey()
        update { s in
            if s.adBoostDay != today { s.adBoostDay = today; s.adBoostCount = 0 }
            s.adBoostCount += 1
            s.grantBooster(id)
        }
    }
    static let lifeSeconds: TimeInterval = 30 * 60

    @Published private(set) var save: PlayerSave
    private let key: String
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard, key: String = "panda.save.v1") {
        self.defaults = defaults
        self.key = key
        if let d = defaults.data(forKey: key), let s = try? JSONDecoder().decode(PlayerSave.self, from: d) {
            save = s
        } else {
            save = PlayerSave()
        }
        refillLives(now: Date())
    }

    func update(_ f: (inout PlayerSave) -> Void) {
        var s = save
        f(&s)
        guard s != save else { return }
        s.rev = save.rev + 1
        save = s
        if let d = try? JSONEncoder().encode(s) { defaults.set(d, forKey: key) }
    }

    /// Replace the whole save (cloud restore, tests, screenshots). The revision is kept at least as
    /// high as the incoming copy's, so the same cloud copy never "wins" again on the next pull.
    func replace(_ s: PlayerSave) {
        var n = s
        n.rev = max(s.rev, save.rev)
        save = n
        if let d = try? JSONEncoder().encode(n) { defaults.set(d, forKey: key) }
    }

    // MARK: lives

    func refillLives(now: Date = Date()) {
        // clock turned back: a stamp in the future would block lives until real time catches up,
        // and an "unlimited" end far ahead would last for months
        if save.livesStamp > now && save.livesStamp != .distantPast { update { $0.livesStamp = now } }
        // nothing sells more than a few hours of unlimited lives: an end far ahead means the clock went back
        if save.unlimitedUntil > now.addingTimeInterval(6 * 3600) { update { $0.unlimitedUntil = now.addingTimeInterval(3600) } }
        guard save.lives < Self.maxLives else { return }
        let gained = Int(now.timeIntervalSince(save.livesStamp) / Self.lifeSeconds)
        guard gained > 0 else { return }
        update { s in
            s.lives = min(Self.maxLives, s.lives + gained)
            s.livesStamp = s.lives >= Self.maxLives ? .distantPast
                : s.livesStamp.addingTimeInterval(Double(gained) * Self.lifeSeconds)
        }
    }

    /// Seconds until the next life, nil when full.
    func nextLifeIn(now: Date = Date()) -> TimeInterval? {
        guard save.lives < Self.maxLives else { return nil }
        return max(0, Self.lifeSeconds - now.timeIntervalSince(save.livesStamp))
    }

    /// First move of a level: from now on leaving or dying costs a life (once).
    func beginAttempt(_ level: Int) {
        guard save.attempt != level else { return }
        update { $0.attempt = level }
    }

    /// Ends the attempt: a loss takes exactly one life, a win takes none. Safe to call twice.
    func endAttempt(won: Bool) {
        guard save.attempt != 0 else { return }
        let lvl = save.attempt
        update { s in
            s.attempt = 0
            if won { s.lossLevel = 0; s.lossCount = 0 }
            else if s.lossLevel == lvl { s.lossCount += 1 }
            else { s.lossLevel = lvl; s.lossCount = 1 }
            // third loss in a row: a free compass to point at the next pipe
            if !won && s.lossCount == 3 { s.grantBooster("compass") }
        }
        if !won { loseLife() }
    }

    /// Drops the attempt without a loss (a jammed counting tile's free restart): no life, no loss count.
    func cancelAttempt() {
        guard save.attempt != 0 else { return }
        update { $0.attempt = 0 }
    }

    /// Free moves after losses in a row on this level (see `safetyMoves`).
    func bonusMoves(_ level: Int) -> Int { save.lossLevel == level ? Self.safetyMoves(level: level, losses: save.lossCount) : 0 }

    /// The safety net: free moves after losses in a row on one level, growing with each loss
    /// (+3, +6, +9). Early levels (up to `safety_first_until_level`) help from the very first loss,
    /// later ones from the second. All four numbers live in Remote Config.
    static func safetyMoves(level: Int, losses: Int) -> Int {
        let from = level <= Remote.int("safety_first_until_level", 40) ? 1 : Remote.int("safety_from_loss", 2)
        guard losses >= from else { return 0 }
        return min(Remote.int("safety_max", 9), Remote.int("safety_step", 3) * (losses - from + 1))
    }

    var unlimited: Bool { save.unlimitedUntil > Date() }
    var hasLives: Bool { unlimited || save.lives > 0 }

    /// Out of lives: all 5 back for gems. Never charges when lives are already full.
    func buyFullLives() -> Bool {
        guard save.lives < Self.maxLives, !unlimited else { return false }
        let price = Prices.refill(missing: Self.maxLives - save.lives)
        guard spendGems(price) else { return false }
        update { $0.lives = Self.maxLives; $0.livesStamp = .distantPast }
        Track.spend("gems", price, on: "refill_lives")
        return true
    }

    /// Out of lives: one hour of unlimited lives for gems.
    func buyUnlimitedHour() -> Bool {
        guard spendGems(Prices.unlimited1h) else { return false }
        addUnlimited(hours: 1)
        Track.spend("gems", Prices.unlimited1h, on: "unlimited_1h")
        return true
    }

    func addUnlimited(hours: Double) {
        update { s in s.unlimitedUntil = max(s.unlimitedUntil, Date()).addingTimeInterval(hours * 3600) }
    }

    /// On launch: an attempt left open by a killed app is a loss.
    func settleOpenAttempt() { endAttempt(won: false) }

    static let adLivesPerDay = 3
    var adLivesLeft: Int { save.adLivesDay == DailyGift.dayKey() ? max(0, Self.adLivesPerDay - save.adLives) : Self.adLivesPerDay }
    func noteAdLife() {
        let today = DailyGift.dayKey()
        update { s in
            if s.adLivesDay != today { s.adLivesDay = today; s.adLives = 0 }
            s.adLives += 1
        }
    }

    func loseLife(now: Date = Date()) {
        guard !unlimited else { return }
        update { s in
            if s.lives >= Self.maxLives { s.livesStamp = now }
            s.lives = max(0, s.lives - 1)
        }
    }

    // MARK: level results

    /// Coins for a win: base + 2 per move left (the "cascade"); bosses pay x2, golden levels x3;
    /// everything twice during a "coins_x2" weekend (`event`: the running weekend event, if any).
    static func winCoins(movesLeft: Int, level: Int = 1, event: WeekendEvent.Kind? = Weekend.kind()) -> Int {
        (10 + 2 * movesLeft) * LevelKind.of(level).coinFactor * (event == .coinsX2 ? 2 : 1)
    }

    /// 1–3 stars by how much of the level's slack (budget minus the fewest taps) is left:
    /// 3 at half or more, 2 at a fifth or more. Bought/video moves never count.
    static func winStars(movesLeft: Int, total: Int, need: Int = 0) -> Int {
        let slack = max(1, total - need)
        let f = Double(min(movesLeft, slack)) / Double(slack)
        return f >= 0.5 ? 3 : (f >= 0.2 ? 2 : 1)
    }

    /// Stars this win adds to the wallet: only what beats the level's best (replays from the map).
    func starGain(level: Int, stars: Int) -> Int { max(0, stars - (save.best[String(level)] ?? 0)) }
    /// Replays pay a third of the coins.
    func isReplay(_ level: Int) -> Bool { level < save.level }

    func win(level: Int, movesLeft: Int, total: Int = 10, need: Int = 0, event: WeekendEvent.Kind? = Weekend.kind()) {
        let stars = Self.winStars(movesLeft: movesLeft, total: total, need: need)
        let gain = starGain(level: level, stars: stars)
        let replay = isReplay(level)
        update { s in
            if level == s.level { s.level += 1 }
            s.stars += gain
            s.best[String(level)] = max(s.best[String(level)] ?? 0, stars)
            s.coins += Self.winCoins(movesLeft: movesLeft, level: level, event: event) / (replay ? 3 : 1)
            // a jug already fuller than today's cap (an older build, a changed Remote Config) is never emptied
            if Piggy.on && level >= Piggy.fromLevel && !replay { s.piggy = max(s.piggy, min(Piggy.cap, s.piggy + Piggy.perWin)) }
        }
    }

    var giftAvailable: Bool { save.giftDay.isEmpty || DailyGift.dayKey() > save.giftDay }
    /// The gift is worth a trip home only before its popup was seen today (closing it with X counts).
    var giftWaitsAtHome: Bool { giftAvailable && save.level > 2 && save.giftShown != DailyGift.dayKey() }

    /// Claims today's gift; returns the reward (nil if already taken today).
    func claimGift(now: Date = Date()) -> DailyGift.Reward? {
        let today = DailyGift.dayKey(now)
        // "yyyy-MM-dd" sorts by date: a day before the last claim (clock turned back) gives nothing
        guard save.giftDay.isEmpty || today > save.giftDay else { return nil }
        let yesterday = DailyGift.dayKey(now.addingTimeInterval(-86_400))
        let streak = save.giftDay == yesterday ? save.giftStreak % 7 + 1 : 1
        let r = DailyGift.cycle[streak - 1]
        update { s in
            s.giftDay = today; s.giftStreak = streak
            s.coins += r.coins; s.gems += r.gems
            if let b = r.booster { s.grantBooster(b) }
        }
        return r
    }

    func buyBooster(_ id: String) -> Bool {
        guard let p = Prices.booster[id], save.coins >= p else { return false }
        update { $0.coins -= p; $0.grantBooster(id) }
        return true
    }

    func spendCoins(_ n: Int) -> Bool {
        guard n > 0, save.coins >= n else { return false }
        update { $0.coins -= n }
        return true
    }

    func spendGems(_ n: Int) -> Bool {
        guard n > 0, save.gems >= n else { return false }
        update { $0.gems -= n }
        return true
    }

    func useBooster(_ id: String) -> Bool {
        guard (save.boosters[id] ?? 0) > 0 else { return false }
        update { $0.boosters[id, default: 0] -= 1 }
        return true
    }

    // MARK: island

    var nextStepCost: Int? {
        save.islandStep < Island.steps ? Island.costs[save.islandStep] : nil
    }

    var islandImage: String { Island.image(island: save.island, step: save.islandStep) }

    /// Spend stars on the next island step. When the island is done the next one starts.
    @discardableResult
    func build() -> Bool {
        guard let cost = nextStepCost, save.stars >= cost else { return false }
        update { s in
            s.stars -= cost
            s.islandStep += 1
            s.gems += Prices.buildGems
            if s.islandStep >= Island.steps { s.gems += Prices.islandGems }
        }
        return true
    }

    /// After the last island the stars keep a purpose: every 30 stars open a star chest.
    static let starChestCost = 30
    var allIslandsDone: Bool { nextStepCost == nil && save.island >= Island.count }

    /// Opens a star chest: coins, a few gems and sometimes a booster. Returns what it gave.
    func openStarChest() -> Expedition.Reward? {
        guard allIslandsDone, save.stars >= Self.starChestCost else { return nil }
        var rng = SystemRandomNumberGenerator()
        let coins = [150, 200, 250, 300, 400].randomElement(using: &rng)!
        let gems = [5, 8, 10, 15, 20].randomElement(using: &rng)!
        let booster: String? = Int.random(in: 0..<3, using: &rng) == 0 ? ["compass", "turn", "hammer"].randomElement(using: &rng) : nil
        update { s in
            s.stars -= Self.starChestCost
            s.coins += coins
            s.gems += gems
            if let b = booster { s.grantBooster(b) }
        }
        Track.log("star_chest", ["coins": coins, "gems": gems, "booster": booster ?? ""])
        return Expedition.Reward(coins: coins, gems: gems, booster: booster)
    }

    func nextIsland() {
        guard save.islandStep >= Island.steps, save.island < Island.count else { return }
        update { s in
            s.island += 1
            s.islandStep = 0
        }
    }
}

/// Every 10th level is a boss (hardest, pays double); every 8th (4, 12, 20 … not bosses) is golden:
/// gold channels, triple coins.
enum LevelKind {
    case normal, boss, golden
    static func of(_ n: Int) -> LevelKind {
        if n >= 10 && n % 10 == 0 { return .boss }
        // never golden: a level that teaches something (a mechanic or a booster) and a honey level
        // (gold and honey water look alike, worse for colour-blind players)
        if n > 8 && n % 8 == 4 && LevelStore.shared.introMechanic(n) == nil
            && !boosterLessonLevels.contains(n) && !LevelStore.shared.has("honey", n) { return .golden }
        return .normal
    }
    /// the levels where a booster is given and taught (compass, free turn, hammer)
    static let boosterLessonLevels: Set<Int> = [5, 8, 12]
    var coinFactor: Int { self == .boss ? 2 : (self == .golden ? 3 : 1) }
}

/// Piggy jug: +gems per first win from a level on, capped; can be opened (bought) once it holds `open`.
enum Piggy {
    static var on: Bool { Remote.bool("offer_piggy", true) }
    static let fromLevel = 8
    /// tuned from Remote Config; the full jug is worth about 2.5x the best gem pack per dollar (was 5x at 1500)
    /// 1.1: 10 a win up to 500 (was 25 up to 750, which made the $1.99 jug worth more than the $4.99 pack)
    static var perWin: Int { Remote.int("piggy_per_win", 10) }
    static var open: Int { Remote.int("piggy_open", 300) }
    static var cap: Int { max(open, Remote.int("piggy_cap", 500)) }
    static func art(_ n: Int) -> String { n >= cap ? "jug_full" : (n >= open ? "jug_half" : "jug_empty") }
}

/// Offers that can be switched off from Remote Config without a release.
enum Offers {
    static var stuck: Bool { Remote.bool("offer_stuck", true) }
    static var backpack: Bool { Remote.bool("offer_backpack", true) }
    static var coins: Bool { Remote.bool("offer_coins", true) }
    /// "+5 moves" for coins on the lose popup (the first continue of an attempt): a use for coins
    static var plus5Coins: Bool { Remote.bool("offer_plus5_coins", true) }
}
