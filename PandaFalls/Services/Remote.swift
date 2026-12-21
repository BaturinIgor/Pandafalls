//
//  Remote.swift
//  Firebase Remote Config: prices and the expedition schedule can change without a release.
//  Values are cached in UserDefaults and read synchronously; the built-in defaults below are
//  what the game uses offline, in tests, and until the first fetch.
//

import Foundation
#if canImport(FirebaseRemoteConfig)
import FirebaseRemoteConfig
#endif

enum Remote {
    private static let cacheKey = "panda.remote.v1"
    private static var cache: [String: Any] = UserDefaults.standard.dictionary(forKey: cacheKey) ?? [:]

    /// keys in the Firebase console (all optional; missing ones keep the default)
    static let keys = ["exp_enabled", "exp_unlock_level", "exp_days", "exp_pause_days", "exp_goals",
                       "price_compass", "price_turn", "price_hammer", "price_plus5", "price_plus5_step", "price_plus5_max", "price_plus5_coins", "offer_plus5_coins",
                       "price_life", "price_unlimited_1h", "ad_boosters_per_day",
                       "offer_stuck", "offer_backpack", "offer_piggy", "offer_coins",
                       "piggy_per_win", "piggy_open", "piggy_cap",
                       // LiveOps (1.1): expedition theme, weekend event (JSON, see Core/Weekend.swift),
                       // motion level, idle nudge, A/B group
                       "exp_theme", "weekend", "juice", "nudge_after_s", "nudge_max", "ab_group",
                       // the safety net after losses in a row (Player.safetyMoves)
                       "safety_from_loss", "safety_first_until_level", "safety_step", "safety_max"]

    /// allowed range per key: a typo in the console falls back to the default, never to a free gift
    static let ranges: [String: ClosedRange<Int>] = [
        "exp_unlock_level": 3...60, "exp_days": 3...28, "exp_pause_days": 0...14,
        "price_compass": 50...2000, "price_turn": 50...2000, "price_hammer": 50...3000,
        "price_plus5_step": 0...200, "price_plus5_coins": 500...10000, "price_plus5_max": 100...2000, "price_life": 5...40, "price_unlimited_1h": 30...300,
        "ad_boosters_per_day": 0...20,
        "piggy_per_win": 5...100, "piggy_open": 100...1000, "piggy_cap": 300...3000,
        "juice": 0...2, "nudge_after_s": 3...120, "nudge_max": 0...10,
        "safety_from_loss": 1...6, "safety_first_until_level": 0...1000, "safety_step": 0...6, "safety_max": 0...15,
    ]

    static func int(_ k: String, _ def: Int) -> Int {
        guard !Services.isTesting else { return def }
        return clamp(k, raw: cache[k], def)
    }

    /// pure, so tests can check the limits
    static func clamp(_ k: String, raw: Any?, _ def: Int) -> Int {
        var v: Int?
        if let i = raw as? Int { v = i } else if let s = raw as? String { v = Int(s.trimmingCharacters(in: .whitespaces)) }
        guard let n = v, ranges[k].map({ $0.contains(n) }) ?? (n >= 0) else { return def }
        return n
    }

    static func bool(_ k: String, _ def: Bool) -> Bool {
        guard !Services.isTesting else { return def }
        if let v = cache[k] as? Bool { return v }
        if let s = cache[k] as? String { return s == "true" || s == "1" }
        return def
    }

    /// free text (a theme id, the weekend JSON); the reader validates it
    static func string(_ k: String, _ def: String) -> String {
        guard !Services.isTesting else { return def }
        return (cache[k] as? String) ?? def
    }

    /// A/B group from the console, as a Firebase user property value: letters, digits, "_" and "-",
    /// at most 36 characters (Firebase's limit); anything else gives "" = no group.
    static func variant(_ raw: String?) -> String {
        let v = (raw ?? "").trimmingCharacters(in: .whitespaces)
        let ok = !v.isEmpty && v.count <= 36
            && v.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") }
        return ok ? v : ""
    }
    static var abGroup: String { variant(string("ab_group", "")) }

    /// Tells Analytics which A/B group this player is in (user property `rc_variant`; "none" without one).
    static func applyVariant() {
        let g = abGroup
        Track.setUser("rc_variant", g.isEmpty ? "none" : g)
    }

    /// comma separated ints, e.g. "50,90,150"
    static func ints(_ k: String, _ def: [Int]) -> [Int] {
        guard !Services.isTesting else { return def }
        return parseInts(cache[k] as? String, def)
    }

    /// same count as the default, every value 1…10000, strictly rising (goals, price ladders)
    static func parseInts(_ s: String?, _ def: [Int]) -> [Int] {
        guard let s else { return def }
        let v = s.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        guard v.count == def.count, v.allSatisfy({ (1...10_000).contains($0) }),
              zip(v, v.dropFirst()).allSatisfy({ $0 < $1 }) else { return def }
        return v
    }

    static func fetch() {
        #if canImport(FirebaseRemoteConfig)
        guard Services.firebaseOn else { return }
        applyVariant()          // the cached group at once; the fetched one below
        let rc = RemoteConfig.remoteConfig()
        let st = RemoteConfigSettings()
        st.minimumFetchInterval = 3600
        rc.configSettings = st
        rc.fetchAndActivate { _, _ in
            var d: [String: Any] = [:]
            for k in keys {
                let v = rc.configValue(forKey: k)
                let s = v.stringValue
                if v.source == .remote, !s.isEmpty { d[k] = s }
            }
            DispatchQueue.main.async {
                cache = d
                UserDefaults.standard.set(d, forKey: cacheKey)
                applyVariant()
            }
        }
        #endif
    }
}

/// How much moves on screen (Remote Config `juice`): a switch against heat that needs no new build.
/// 0 = everything, 1 = no idle motion (pulses, bobbing, glints), 2 = only the feedback of a move.
enum Juice: Int {
    case full = 0
    case noIdle = 1
    case movesOnly = 2

    static var level: Juice { Juice(rawValue: Remote.int("juice", 0)) ?? .full }
    /// idle loops may run (level 0 only)
    static var idle: Bool { level == .full }
    /// one-shot shows beyond a move's own feedback may run: confetti, bursts, flights (levels 0 and 1)
    static var shows: Bool { level != .movesOnly }
}

/// The idle nudge on a level (Remote Config): seconds without a tap before the first one
/// (`nudge_after_s`, 3…120, default 8; each next one waits twice as long) and how many per pause
/// (`nudge_max`, 0…10, default 3; 0 switches the nudge off).
enum Nudge {
    static var afterSeconds: Int { Remote.int("nudge_after_s", 8) }
    static var perPause: Int { Remote.int("nudge_max", 3) }
}
