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

    func testEveryProductIdIsUnique() {
        XCTAssertEqual(Set(ShopItem.all.map(\.id)).count, ShopItem.all.count)
    }
}
