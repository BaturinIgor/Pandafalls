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
                       "price_compass", "price_turn", "price_hammer", "price_plus5", "price_plus5_step",
                       "price_life", "price_unlimited_1h", "ad_boosters_per_day"]

    static func int(_ k: String, _ def: Int) -> Int {
        guard !Services.isTesting else { return def }
        if let v = cache[k] as? Int { return v }
        if let s = cache[k] as? String, let v = Int(s) { return v }
        return def
    }

    static func bool(_ k: String, _ def: Bool) -> Bool {
        guard !Services.isTesting else { return def }
        if let v = cache[k] as? Bool { return v }
        if let s = cache[k] as? String { return s == "true" || s == "1" }
        return def
    }

    /// comma separated ints, e.g. "50,90,150"
    static func ints(_ k: String, _ def: [Int]) -> [Int] {
        guard !Services.isTesting, let s = cache[k] as? String else { return def }
        let v = s.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        return v.count == def.count && v.allSatisfy({ $0 > 0 }) ? v : def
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
