//
//  ClockTests.swift
//  Turning the device clock back or forth must not pay out lives or gifts.
//

import XCTest
@testable import PandaFalls

final class ClockTests: XCTestCase {
    private var saved: PlayerSave!
    override func setUp() { saved = Player.shared.save }
    override func tearDown() { Player.shared.replace(saved) }

    func testGiftNotTwiceWhenClockGoesBack() {
        var s = PlayerSave(); s.level = 10
        Player.shared.replace(s)
        let now = Date()
        XCTAssertNotNil(Player.shared.claimGift(now: now))
        XCTAssertNil(Player.shared.claimGift(now: now.addingTimeInterval(-86_400)), "yesterday again")
        XCTAssertNil(Player.shared.claimGift(now: now), "same day again")
        XCTAssertNotNil(Player.shared.claimGift(now: now.addingTimeInterval(86_400)), "next day")
    }

    func testFutureLivesStampIsCut() {
        var s = PlayerSave(); s.lives = 2; s.livesStamp = Date().addingTimeInterval(5 * 86_400)
        Player.shared.replace(s)
        let now = Date()
        Player.shared.refillLives(now: now)
        XCTAssertLessThanOrEqual(Player.shared.save.livesStamp, now)
        Player.shared.refillLives(now: now.addingTimeInterval(Player.lifeSeconds + 1))
        XCTAssertEqual(Player.shared.save.lives, 3, "a life comes back after the normal wait")
    }

    func testUnlimitedFarAheadIsCut() {
        var s = PlayerSave(); s.lives = 0; s.unlimitedUntil = Date().addingTimeInterval(6 * 86_400)
        Player.shared.replace(s)
        Player.shared.refillLives()
        XCTAssertLessThanOrEqual(Player.shared.save.unlimitedUntil, Date().addingTimeInterval(3601))
    }
}

final class OfferTests: XCTestCase {
    func testPiggyOpensWithSavedGems() {
        var s = PlayerSave()
        s.piggy = 400
        let gems = s.gems
        Store.add(.piggyJug, to: &s)
        XCTAssertEqual(s.gems, gems + 400)
        XCTAssertEqual(s.piggy, 0)
        XCTAssertEqual(s.piggyLast, 400)
    }

    func testBackpackGivesShells() {
        var s = PlayerSave()
        Store.add(.backpack, to: &s)
        XCTAssertEqual(s.expShells, 150)
        XCTAssertEqual(s.boosters["hammer"], 1 + 2)
    }

    func testJugRefundTakesBackWhatItGave() {
        var s = PlayerSave()
        s.piggy = 1500
        let gems = s.gems
        Store.add(.piggyJug, to: &s, tx: "t1")
        XCTAssertEqual(s.gems, gems + 1500)
        s.piggy = 300   // the jug fills again after the purchase
        Store.remove(.piggyJug, tx: "t1", from: &s)
        XCTAssertEqual(s.gems, gems)
    }

    func testEveryProductRefundsToTheStart() {
        for item in ShopItem.all {
            var s = PlayerSave()
            s.piggy = 500
            let before = s
            Store.add(item, to: &s, tx: "t")
            Store.remove(item, tx: "t", from: &s)
            XCTAssertEqual(s.gems, before.gems, item.id)
            XCTAssertEqual(s.coins, before.coins, item.id)
            XCTAssertEqual(s.expShells, before.expShells, item.id)
            XCTAssertEqual(s.boosters, before.boosters, item.id)
        }
    }

    func testCloudMergeUsesTheJugThisPhoneOpened() {
        var local = PlayerSave()
        local.piggy = 800
        Store.add(.piggyJug, to: &local, tx: "t9")
        local.grantedTx.append("t9"); local.paidLog["t9"] = ShopItem.piggyJug.id
        var cloud = PlayerSave()
        cloud.piggy = 1500   // the cloud copy's jug is not what was bought
        let m = Cloud.merge(cloud: cloud, local: local)
        XCTAssertEqual(m.gems, cloud.gems + 800)
        var refunded = local
        refunded.grantedTx.append("rt9")
        let m2 = Cloud.merge(cloud: cloud, local: refunded)
        XCTAssertEqual(m2.gems, cloud.gems)
    }

    func testEveryProductIdIsUnique() {
        XCTAssertEqual(Set(ShopItem.all.map(\.id)).count, ShopItem.all.count)
    }

    func testClockBackDoesNotHideTheExpedition() {
        var s = PlayerSave(); s.level = 30
        let now = Date()
        s.expStart = now.addingTimeInterval(20 * 86_400); s.expShells = 40
        Player.shared.replace(s)
        Player.shared.startExpeditionIfNeeded(now: now)
        XCTAssertLessThanOrEqual(Player.shared.save.expStart, now)
        XCTAssertEqual(Player.shared.save.expShells, 40, "shells kept")
    }

    func testBoughtBoostersAreNotLockedUntilTheirLesson() {
        var s = PlayerSave()
        Store.add(ShopItem.starter, to: &s, tx: "t1")
        // owning them unlocks them (LevelView); the lesson itself is NOT skipped
        for (k, v) in ShopItem.starter.boosters where v > 0 {
            XCTAssertGreaterThan(s.boosters[k] ?? 0, 0)
            XCTAssertFalse(s.introsSeen.contains("bst_" + k))
            XCTAssertTrue(s.introsSeen.contains("own_" + k), "bought: usable before its lesson")
        }
        // the starting stock alone unlocks nothing: lessons 5/8/12 keep them grey until then
        XCTAssertFalse(PlayerSave().introsSeen.contains { $0.hasPrefix("own_") })
    }

    func testCloudMergeDoesNotPayTwiceForATrimmedPurchase() {
        var cloud = PlayerSave(); cloud.gems = 0; cloud.paidLog["t9"] = ShopItem.starter.id
        var local = cloud; local.grantedTx = ["t9"]
        let m = Cloud.merge(cloud: cloud, local: local)
        XCTAssertEqual(m.gems, 0)
    }
}
