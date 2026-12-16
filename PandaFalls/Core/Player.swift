//
//  Player.swift
//  The save: progress, currencies, lives, island building. Stored as JSON in UserDefaults
//  (Firebase sync comes with the backend step; the shape is kept flat and Codable for it).
//

import Foundation
import Combine

struct PlayerSave: Codable, Equatable {
    var level = 1
    var stars = 0
    var coins = 200
    var gems = 20
    var lives = 5
    var livesStamp: Date = .distantPast
    var island = 1
    var islandStep = 0
    var boosters: [String: Int] = ["compass": 3, "hammer": 1, "turn": 1]
    var sound = true
    var music = true
}

enum Island {
    static let count = 5
    static let steps = 8
    static let costs = [1, 2, 2, 3, 3, 3, 4, 4]

    static func image(island: Int, step: Int) -> String {
        step == 0 ? "island_\(island)_base" : "island_\(island)_step\(step)"
    }

    static let stepNames = ["mill", "bridge", "garden", "swing", "house", "lanterns", "airship", "waterfall"]
}

final class Player: ObservableObject {
    static let shared = Player()
    static let maxLives = 5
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
        refillLives()
    }

    func update(_ f: (inout PlayerSave) -> Void) {
        var s = save
        f(&s)
        guard s != save else { return }
        save = s
        if let d = try? JSONEncoder().encode(s) { defaults.set(d, forKey: key) }
    }

    /// Test / screenshot hook: replace the whole save.
    func replace(_ s: PlayerSave) { update { $0 = s } }

    // MARK: lives

    func refillLives(now: Date = Date()) {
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

    func loseLife(now: Date = Date()) {
        update { s in
            if s.lives >= Self.maxLives { s.livesStamp = now }
            s.lives = max(0, s.lives - 1)
        }
    }

    // MARK: level results

    /// Coins for a win: base + 2 per move left (the "cascade").
    static func winCoins(movesLeft: Int) -> Int { 10 + 2 * movesLeft }

    func win(level: Int, movesLeft: Int) {
        update { s in
            if level == s.level { s.level += 1 }
            s.stars += 1
            s.coins += Self.winCoins(movesLeft: movesLeft)
        }
    }

    func spendGems(_ n: Int) -> Bool {
        guard save.gems >= n else { return false }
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
        }
        return true
    }

    func nextIsland() {
        guard save.islandStep >= Island.steps, save.island < Island.count else { return }
        update { s in
            s.island += 1
            s.islandStep = 0
        }
    }
}
