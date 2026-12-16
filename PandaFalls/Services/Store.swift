//
//  Store.swift
//  StoreKit 2 purchases: gem packs (consumable) and the one-time starter pack (non-consumable).
//  Contents are granted once per transaction id; unfinished transactions are granted on launch.
//

import Foundation
import StoreKit
import SwiftUI

struct ShopItem: Identifiable {
    let id: String          // App Store product id
    let art: String
    let gems: Int
    let coins: Int
    let boosters: [String: Int]
    let fallbackPrice: String   // shown until the App Store answers (screenshots, no network)
    var label: String? = nil    // "Популярно", "Выгодно"
    var bonus: Int = 0          // % more gems per dollar than the smallest pack
    var unlimitedHours: Double = 0

    static let prefix = "com.dawnwell.pandafalls."
    static let starter = ShopItem(id: prefix + "starter", art: "offer_bundle", gems: 150, coins: 1500,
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
    static var all: [ShopItem] { [starter] + gemPacks }
    static func find(_ id: String) -> ShopItem? { all.first { $0.id == id } }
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
            if let ps = try? await Product.products(for: ShopItem.all.map(\.id)) {
                products = Dictionary(uniqueKeysWithValues: ps.map { ($0.id, $0) })
            }
            for await r in StoreKit.Transaction.unfinished { await handle(r) }
        }
    }

    func price(_ item: ShopItem) -> String { products[item.id]?.displayPrice ?? item.fallbackPrice }

    func buy(_ item: ShopItem) async {
        guard busy == nil else { return }
        guard let p = products[item.id] else { Router.shared.say(L("store_off")); return }
        busy = item.id
        defer { busy = nil }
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

    /// Restore: the starter pack is non-consumable; gems were spent and can't come back.
    func restore() async {
        try? await AppStore.sync()
        for await r in StoreKit.Transaction.currentEntitlements { await handle(r) }
        Router.shared.say(L("restored"))
    }

    private func handle(_ r: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let t) = r else { return }
        if t.revocationDate == nil, let item = ShopItem.find(t.productID) { grant(item, tx: String(t.id), price: t.price) }
        await t.finish()
    }

    private func grant(_ item: ShopItem, tx: String, price: Decimal?) {
        let pl = Player.shared
        guard !pl.save.grantedTx.contains(tx) else { return }
        pl.update { s in
            s.grantedTx.append(tx)
            if s.grantedTx.count > 200 { s.grantedTx.removeFirst(s.grantedTx.count - 200) }
            s.gems += item.gems
            s.coins += item.coins
            for (k, v) in item.boosters { s.boosters[k, default: 0] += v }
            if item.unlimitedHours > 0 { s.unlimitedUntil = max(s.unlimitedUntil, Date()).addingTimeInterval(item.unlimitedHours * 3600) }
            if item.id == ShopItem.starter.id { s.starterBought = true }
            s.paidCount += 1
        }
        Sound.shared.play(.coin)
        withAnimation(.easeInOut(duration: 0.25)) { Router.shared.offer = false; Router.shared.reward = item }
        let usd = price.map { NSDecimalNumber(decimal: $0).doubleValue } ?? 0
        Track.log("iap_purchase", ["item": short(item.id), "value": usd, "paid_count": pl.save.paidCount,
                                   "level": pl.save.level])
        Track.setUser("payer", "yes")
    }

    private func short(_ id: String) -> String { id.replacingOccurrences(of: ShopItem.prefix, with: "") }
}
