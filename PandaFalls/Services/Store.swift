//
//  Store.swift
//  StoreKit 2 purchases: gem packs (consumable) and the one-time starter pack (non-consumable).
//  Contents are granted once per transaction id; unfinished transactions are granted on launch.
//

import Foundation
import StoreKit
#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
#endif
import SwiftUI

struct ShopItem: Identifiable {
    let id: String          // App Store product id
    let art: String
    var gems: Int
    let coins: Int
    let boosters: [String: Int]
    let fallbackPrice: String   // shown until the App Store answers (screenshots, no network)
    var label: String? = nil    // "Популярно", "Выгодно"
    var bonus: Int = 0          // % more gems per dollar than the smallest pack
    var unlimitedHours: Double = 0
    var shells: Int = 0         // expedition shells (backpack)
    var piggy: Bool = false     // opens the piggy jug: gives the gems saved in it

    static let prefix = "com.dawnwell.pandafalls."
    /// consumable (it holds consumables; a non-consumable would be granted again by Restore on every device)
    static let starter = ShopItem(id: prefix + "starterpack", art: "offer_bundle", gems: 150, coins: 1500,
                                  boosters: ["compass": 2, "turn": 2, "hammer": 2], fallbackPrice: "$1.99",
                                  unlimitedHours: 1)
    static let gemPacks: [ShopItem] = [
        ShopItem(id: prefix + "gems100", art: "gems_1", gems: 100, coins: 0, boosters: [:], fallbackPrice: "$0.99"),
        ShopItem(id: prefix + "gems550", art: "gems_2", gems: 550, coins: 0, boosters: [:], fallbackPrice: "$4.99", label: "popular", bonus: 10),
        ShopItem(id: prefix + "gems1200", art: "gems_3", gems: 1200, coins: 0, boosters: [:], fallbackPrice: "$9.99", bonus: 20),
        ShopItem(id: prefix + "gems2600", art: "gems_4", gems: 2600, coins: 0, boosters: [:], fallbackPrice: "$19.99", bonus: 30),
        ShopItem(id: prefix + "gems5600", art: "gems_5", gems: 5600, coins: 0, boosters: [:], fallbackPrice: "$39.99", bonus: 40),
        ShopItem(id: prefix + "gems15000", art: "gems_6", gems: 15000, coins: 0, boosters: [:], fallbackPrice: "$99.99", label: "best", bonus: 50),
    ]
    /// after the 3rd loss in a row on one level
    static let stuck = ShopItem(id: prefix + "stuckoffer", art: "panda_stuck", gems: 100, coins: 0,
                                boosters: ["compass": 3, "turn": 3, "hammer": 3], fallbackPrice: "$0.99")
    /// expedition helper: shells now + gems + boosters
    static let backpack = ShopItem(id: prefix + "backpack", art: "offer_backpack", gems: 200, coins: 0,
                                   boosters: ["compass": 2, "turn": 2, "hammer": 2], fallbackPrice: "$2.99", shells: 150)
    /// the jug fills with gems from wins; buying opens it
    static let piggyJug = ShopItem(id: prefix + "piggy", art: "jug_full", gems: 0, coins: 0, boosters: [:],
                                   fallbackPrice: "$1.99", piggy: true)
    static let coinPacks: [ShopItem] = [
        ShopItem(id: prefix + "coins_s", art: "coins_pack_s", gems: 0, coins: 1000, boosters: [:], fallbackPrice: "$0.99"),
        ShopItem(id: prefix + "coins_m", art: "coins_pack_m", gems: 0, coins: 3500, boosters: [:], fallbackPrice: "$2.99", label: "popular", bonus: 15),
        ShopItem(id: prefix + "coins_l", art: "coins_pack_l", gems: 0, coins: 7000, boosters: [:], fallbackPrice: "$4.99", label: "best", bonus: 40),
    ]
    static var all: [ShopItem] { [starter, stuck, backpack, piggyJug] + gemPacks + coinPacks }
    /// the first (non-consumable) starter id, never sold any more; only an unfinished transaction can still name it
    static let legacyStarter = prefix + "starter"
    static func find(_ id: String) -> ShopItem? { id == legacyStarter ? starter : all.first { $0.id == id } }
}

@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var busy: String?
    private var updates: Task<Void, Never>?

    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await r in StoreKit.Transaction.updates { await self?.handle(r) }
        }
        Task {
            await load()
            for await r in StoreKit.Transaction.unfinished { await handle(r) }
        }
    }

    /// Products load at launch and again whenever the shop is opened without them (no network at launch).
    func load() async {
        guard products.isEmpty else { return }
        if let ps = try? await Product.products(for: ShopItem.all.map(\.id)) {
            products = Dictionary(uniqueKeysWithValues: ps.map { ($0.id, $0) })
        }
    }

    func price(_ item: ShopItem) -> String { products[item.id]?.displayPrice ?? item.fallbackPrice }

    func buy(_ item: ShopItem) async {
        guard busy == nil else { return }
        // busy before any await: two quick taps never open two purchase sheets
        busy = item.id
        defer { busy = nil }
        if products[item.id] == nil { await load() }
        guard let p = products[item.id] else { Router.shared.say(L("store_off")); return }
        Track.log("purchase_tap", ["item": short(item.id)])
        do {
            switch try await p.purchase() {
            case .success(let r): await handle(r)
            case .pending: Router.shared.say(L("store_pending"))
            case .userCancelled: Track.log("purchase_cancel", ["item": short(item.id)])
            @unknown default: break
            }
        } catch {
            Track.log("purchase_error", ["item": short(item.id)])
            Router.shared.say(L("store_off"))
        }
    }

    /// Restore: every product is consumable, so nothing is granted again; this only syncs with the
    /// App Store and delivers purchases that were paid but never finished (and says honestly which).
    func restore() async {
        try? await AppStore.sync()
        var n = 0
        for await r in StoreKit.Transaction.unfinished { if await handle(r) { n += 1 } }
        Router.shared.say(L(n > 0 ? "restored" : "nothing_to_restore"))
    }

    @discardableResult
    private func handle(_ r: VerificationResult<StoreKit.Transaction>) async -> Bool {
        guard case .verified(let t) = r else { return false }
        var granted = false
        if let item = ShopItem.find(t.productID) {
            if t.revocationDate == nil {
                granted = grant(item, tx: String(t.id), price: t.price)
                #if canImport(FirebaseAnalytics)
                // Google's own purchase record (value, currency, product) for GA4 revenue
                if granted && Services.firebaseOn { Analytics.logTransaction(t) }
                #endif
            }
            else { revoke(item, tx: String(t.id)) }
        }
        await t.finish()
        return granted
    }

    /// What a purchase gives, applied to any save (used again when a cloud copy lacks a purchase).
    /// `jug` = the honey-jug gems this transaction really opened (cloud merge); nil = open the save's own jug.
    nonisolated static func add(_ item: ShopItem, to s: inout PlayerSave, tx: String? = nil, jug: Int? = nil) {
        s.gems += item.gems
        s.coins += item.coins
        for (k, v) in item.boosters where v > 0 {
            s.boosters[k, default: 0] += v
            // a bought booster is usable at once, never greyed until its lesson
            if !s.introsSeen.contains("bst_" + k) { s.introsSeen.append("bst_" + k) }
        }
        if item.unlimitedHours > 0 { s.unlimitedUntil = max(s.unlimitedUntil, Date()).addingTimeInterval(item.unlimitedHours * 3600) }
        if item.id == ShopItem.starter.id { s.starterBought = true }
        if item.shells > 0 { s.expShells += item.shells; s.backpackRun = s.expRun }
        if item.piggy {
            if let jug {
                s.gems += jug
            } else {
                s.gems += s.piggy
                s.piggyLast = s.piggy
                s.piggy = 0
            }
            if let tx { s.paidJug[tx] = jug ?? s.piggyLast }
        }
    }

    /// What a refund takes back: exactly what that transaction gave (never below zero).
    nonisolated static func remove(_ item: ShopItem, tx: String, from s: inout PlayerSave) {
        s.gems = max(0, s.gems - item.gems - (item.piggy ? s.paidJug[tx] ?? 0 : 0))
        s.expShells = max(0, s.expShells - item.shells)
        s.coins = max(0, s.coins - item.coins)
        for (k, v) in item.boosters { s.boosters[k] = max(0, s.boosters[k, default: 0] - v) }
        if item.unlimitedHours > 0, s.unlimitedUntil > Date() {
            s.unlimitedUntil = max(Date(), s.unlimitedUntil.addingTimeInterval(-item.unlimitedHours * 3600))
        }
    }

    @discardableResult
    private func grant(_ item: ShopItem, tx: String, price: Decimal?) -> Bool {
        let pl = Player.shared
        // paidLog keeps every purchase for good (grantedTx is trimmed to 200), so an old one never pays twice
        guard !pl.save.grantedTx.contains(tx), pl.save.paidLog[tx] == nil else { return false }
        pl.update { s in
            s.grantedTx.append(tx)
            if s.grantedTx.count > 200 { s.grantedTx.removeFirst(s.grantedTx.count - 200) }
            s.paidLog[tx] = item.id
            Store.add(item, to: &s, tx: tx)
            s.paidCount += 1
        }
        Sound.shared.play(.coin)
        var shown = item
        if item.piggy { shown.gems = pl.save.piggyLast }
        withAnimation(.easeInOut(duration: 0.25)) {
            Router.shared.offer = false; Router.shared.special = nil; Router.shared.reward = shown
        }
        let value = price.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0
        let currency = products[item.id]?.priceFormatStyle.currencyCode ?? "USD"
        Track.log("iap_purchase", ["item": short(item.id), "value": value, "currency": currency,
                                   "paid_count": pl.save.paidCount, "level": pl.save.level])
        Track.setUser("payer", "yes")
        Cloud.shared.push(force: true)   // paid gems must reach the cloud at once
        return true
    }

    /// Refunded purchase: take back what it gave (never below zero), once per transaction.
    private func revoke(_ item: ShopItem, tx: String) {
        let pl = Player.shared
        let key = "r" + tx
        guard pl.save.grantedTx.contains(tx) || pl.save.paidLog[tx] != nil, !pl.save.grantedTx.contains(key),
              pl.save.paidLog[key] == nil else { return }
        pl.update { s in
            s.grantedTx.append(key)
            s.paidLog[key] = "refund"
            Store.remove(item, tx: tx, from: &s)
        }
        Track.log("iap_refund", ["item": short(item.id)])
        Cloud.shared.push(force: true)
    }

    private func short(_ id: String) -> String { id.replacingOccurrences(of: ShopItem.prefix, with: "") }
}
