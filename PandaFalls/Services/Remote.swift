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
                       "price_compass", "price_turn", "price_hammer", "price_plus5", "price_plus5_step", "price_plus5_max",
                       "price_life", "price_unlimited_1h", "ad_boosters_per_day",
                       "offer_stuck", "offer_backpack", "offer_piggy", "offer_coins",
                       "piggy_per_win", "piggy_open", "piggy_cap"]

    /// allowed range per key: a typo in the console falls back to the default, never to a free gift
    static let ranges: [String: ClosedRange<Int>] = [
        "exp_unlock_level": 3...60, "exp_days": 3...28, "exp_pause_days": 0...14,
        "price_compass": 50...2000, "price_turn": 50...2000, "price_hammer": 50...3000,
        "price_plus5_step": 0...200, "price_plus5_max": 100...2000, "price_life": 5...40, "price_unlimited_1h": 30...300,
        "ad_boosters_per_day": 0...20,
        "piggy_per_win": 5...100, "piggy_open": 100...1000, "piggy_cap": 300...3000,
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
            }
        }
        #endif
    }
}
