//
//  LiveOpsTests.swift
//  1.1 LiveOps: expedition themes and repeat seasons, bonus chests past the top goal, weekend
//  events from Remote Config, the notification limit, the Remote Config switches.
//

import XCTest
@testable import PandaFalls

final class LiveOpsTests: XCTestCase {

    private func fresh() -> Player {
        let d = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        return Player(defaults: d, key: "t")
    }

    private var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    /// A moment in January 2026 by its UTC clock. The 5th is a Monday, the 9th a Friday, the 11th a Sunday.
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 1, day: day, hour: hour, minute: minute))!
    }

    // MARK: expedition themes

    static let july = Date(timeIntervalSince1970: 1_783_000_000)      // July 2026
    static let december = Date(timeIntervalSince1970: 1_798_000_000)  // late December 2026

    /// the App Store event card says "Winter Holiday": in December and January every running season shows it
    func testHolidayRepaintsARunningSeason() {
        var s = PlayerSave(); s.expTheme = "falls"
        XCTAssertEqual(Expedition.theme(s, now: Self.july, remote: "").id, "falls")
        XCTAssertEqual(Expedition.theme(s, now: Self.december, remote: "").id, "winter")
        XCTAssertEqual(Expedition.theme(s, now: Self.december, remote: "falls").id, "falls", "Remote Config can switch it off")
        XCTAssertEqual(Expedition.theme(s, now: Self.july, remote: "winter").id, "winter", "or on in any month")
        XCTAssertEqual(Expedition.theme(s, now: Self.july, remote: "summer").id, "falls", "an unknown name changes nothing")
    }

    func testDeepLinkTarget() {
        XCTAssertEqual(DeepLink.target(URL(string: "pandafalls://expedition")!), "expedition")
        XCTAssertEqual(DeepLink.target(URL(string: "PandaFalls://Expedition")!), "expedition")
        XCTAssertNil(DeepLink.target(URL(string: "https://example.com/expedition")!))
    }

    func testThemeByRunAndByRemoteConfig() {
        XCTAssertEqual(Expedition.pickTheme(run: 0, remote: nil).id, "falls")
        XCTAssertEqual(Expedition.pickTheme(run: 1, remote: "").id, "winter")
        XCTAssertEqual(Expedition.pickTheme(run: 2, remote: nil).id, "falls", "the themes take turns")
        XCTAssertEqual(Expedition.pickTheme(run: 3, remote: nil).id, "winter")
        XCTAssertEqual(Expedition.pickTheme(run: 0, remote: "winter").id, "winter", "Remote Config names the theme")
        XCTAssertEqual(Expedition.pickTheme(run: 1, remote: " Falls ").id, "falls")
        XCTAssertEqual(Expedition.pickTheme(run: 0, remote: "2").id, "winter", "or gives its number")
        XCTAssertEqual(Expedition.pickTheme(run: 1, remote: "summer").id, "winter", "an unknown name: by turns")
        XCTAssertEqual(Expedition.pickTheme(run: 1, remote: "0").id, "winter")
        XCTAssertEqual(Expedition.pickTheme(run: 1, remote: "9").id, "winter")
        XCTAssertEqual(Expedition.pickTheme(run: -3, remote: nil).id, "falls")
    }

    func testEveryThemeHasItsArt() {
        XCTAssertEqual(Set(Expedition.themes.map(\.id)).count, Expedition.themes.count)
        for t in Expedition.themes {
            XCTAssertEqual(t.currency.count, 3, t.id)
            XCTAssertEqual(t.chapters.count, 4, t.id)
            XCTAssertEqual(t.chapterKeys.count, 4, t.id)
            for a in t.currency + t.chapters + [t.prize] { XCTAssertNotNil(Art.image(a), "\(t.id): no art \(a)") }
        }
        XCTAssertNotNil(Art.image("goal_chest"), "the bonus chest")
        XCTAssertNotNil(Art.image("event_card"), "the weekend card")
    }

    /// The new strings live in tools/l10n/r18_liveops.json until the batch is run at merge time.
    func testLiveOpsStringsAreInTheTable() {
        var keys = ["exp_bonus_title", "notify2_text", "wk_ends_in", "wk_starts_in"]
        for t in Expedition.themes {
            keys += [t.titleKey, t.newKey, t.prizeKey, t.howKey, t.bonusKey, t.currencyKey, t.pushKey, t.backpackKey]
            keys += t.chapterKeys
        }
        for k in [WeekendEvent.Kind.shellsX2, .coinsX2, .freeCompass] { keys += [k.nameKey, k.textKey] }
        for k in keys {
            XCTAssertNotNil(Loc.table[k], "no string \(k): run tools/l10n_add.py tools/l10n/r18_liveops.json")
        }
    }

    func testSecondRunIsTheWinterThemeAndBothPrizesStay() {
        let p = fresh()
        p.update { $0.level = 9 }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.save.expTheme, "falls")
        XCTAssertEqual(Expedition.theme(p.save, now: Self.july, remote: "").prize, "prize_fountain")
        p.update { $0.expShells = 400 }
        for _ in 0..<5 { _ = p.claimChapter() }
        XCTAssertTrue(p.save.fountain)
        p.update { $0.expStart = Date().addingTimeInterval(-16.1 * 86_400) }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.save.expRun, 1)
        XCTAssertEqual(p.save.expTheme, "winter")
        XCTAssertEqual(Expedition.theme(p.save).currencyM, "gift_m")
        XCTAssertEqual(Expedition.themeNumber(p.save), 2)
        XCTAssertFalse(p.save.ownsPrize(Expedition.theme(p.save)))
        p.update { $0.expShells = 400 }
        let gems = p.save.gems
        for _ in 0..<5 { _ = p.claimChapter() }
        XCTAssertTrue(p.save.ownsPrize(Expedition.themes[1]), "the festive tree")
        XCTAssertTrue(p.save.fountain, "and the fountain: both stay")
        // run 1 pays 120 %: 24 + 48 + 60 gems, and no "100 gems instead of the prize" (the tree is new)
        XCTAssertEqual(p.save.gems, gems + 24 + 48 + 60)
    }

    func testOldSavesDecodeWithTheNewFields() throws {
        let old = #"{"level":12,"fountain":true,"expRun":1,"expShells":50}"#
        let s = try JSONDecoder().decode(PlayerSave.self, from: Data(old.utf8))
        XCTAssertEqual(s.level, 12)
        XCTAssertEqual(s.expTheme, "")
        XCTAssertEqual(s.expBonus, 0)
        XCTAssertTrue(s.expPrizes.isEmpty)
        XCTAssertFalse(s.notifyAsked2)
        XCTAssertEqual(Expedition.theme(s, now: Self.july, remote: "").id, "falls", "a season from before themes stays the first theme")
        XCTAssertTrue(s.ownsPrize(Expedition.themes[0]))
        XCTAssertFalse(s.ownsPrize(Expedition.themes[1]))
    }

    // MARK: repeat seasons

    func testRepeatRunsPayTwentyPercentMore() {
        XCTAssertEqual(Expedition.rewardPercent(run: 0), 100)
        XCTAssertEqual(Expedition.rewardPercent(run: 1), 120)
        XCTAssertEqual(Expedition.rewardPercent(run: 3), 160)
        XCTAssertEqual(Expedition.rewardPercent(run: 40), 200, "never more than double")
        XCTAssertEqual(Expedition.reward(0, run: 0).coins, 300)
        XCTAssertEqual(Expedition.reward(0, run: 1).coins, 360)
        XCTAssertEqual(Expedition.reward(1, run: 1).gems, 24)
        XCTAssertEqual(Expedition.reward(4, run: 2).coins, 1400)
        XCTAssertEqual(Expedition.reward(4, run: 2).gems, 70)
        XCTAssertEqual(Expedition.reward(0, run: 1).booster, "compass", "boosters stay one each")
        // a player on run 1 really gets it
        let p = fresh()
        p.update { $0.level = 9 }
        p.startExpeditionIfNeeded()
        p.update { $0.expRun = 1; $0.expShells = 40 }
        let coins = p.save.coins
        XCTAssertEqual(p.claimChapter()?.coins, 360)
        XCTAssertEqual(p.save.coins, coins + 360)
    }

    // MARK: bonus chests

    func testBonusChestsAfterTheTopGoal() {
        let p = fresh()
        p.update { $0.level = 9 }
        p.startExpeditionIfNeeded()
        p.update { $0.expShells = 400 + 59 }
        XCTAssertFalse(Expedition.bonusReady(p.save))
        XCTAssertNil(p.claimBonus(), "the grand prize comes first")
        for _ in 0..<5 { _ = p.claimChapter() }
        XCTAssertNil(p.claimBonus(), "59 above the top goal: not yet")
        XCTAssertEqual(Expedition.bonusProgress(p.save), 59)
        p.update { $0.expShells = 400 + 125 }
        let coins = p.save.coins, gems = p.save.gems
        XCTAssertTrue(Expedition.waiting(p.save))
        XCTAssertEqual(p.claimBonus()?.coins, 150)
        XCTAssertEqual(Expedition.bonusProgress(p.save), 65)
        XCTAssertEqual(p.claimBonus()?.gems, 10)
        XCTAssertNil(p.claimBonus(), "two chests for 125")
        XCTAssertEqual(p.save.coins, coins + 150)
        XCTAssertEqual(p.save.gems, gems + 10)
        XCTAssertEqual(p.save.expBonus, 2)
        XCTAssertEqual(Expedition.bonusProgress(p.save), 5)
        // an unopened chest is given when the next season starts, and the count starts again
        p.update { $0.expShells = 400 + 180; $0.expStart = Date().addingTimeInterval(-16.1 * 86_400) }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.save.coins, coins + 300)
        XCTAssertEqual(p.save.expBonus, 0)
        XCTAssertEqual(p.save.expShells, 0)
    }

    // MARK: weekend events

    func testWeekendWindowAcrossTheWeekBoundary() {
        let parsed = WeekendEvent.parse(#"{"type":"shells_x2","from":"Fri 18:00","to":"Mon 06:00"}"#)
        XCTAssertEqual(parsed?.kind, .shellsX2)
        XCTAssertEqual(parsed?.from, 4 * 1440 + 18 * 60)
        XCTAssertEqual(parsed?.to, 6 * 60)
        guard let e = parsed else { return XCTFail("did not parse") }
        XCTAssertFalse(e.active(at(9, 17, 59), calendar: utc), "Friday 17:59")
        XCTAssertTrue(e.active(at(9, 18), calendar: utc), "the start minute is inside")
        XCTAssertTrue(e.active(at(10, 0), calendar: utc), "midnight")
        XCTAssertTrue(e.active(at(11, 23, 59), calendar: utc), "Sunday night")
        XCTAssertTrue(e.active(at(12, 5, 59), calendar: utc), "Monday morning: over the week's end")
        XCTAssertFalse(e.active(at(12, 6), calendar: utc), "the end minute is outside")
        XCTAssertFalse(e.active(at(7, 12), calendar: utc), "Wednesday")
        XCTAssertEqual(e.end(after: at(10, 12), calendar: utc), at(12, 6))
        XCTAssertEqual(e.start(after: at(7, 12), calendar: utc), at(9, 18))
        XCTAssertEqual(e.start(after: at(10, 12), calendar: utc), at(16, 18), "next week's start")
    }

    func testWeekendWindowInsideADayAndOverMidnight() {
        let day = WeekendEvent.parse(#"{"type":"coins_x2","from":"Sat 10:00","to":"Sat 20:30"}"#)!
        XCTAssertEqual(day.kind, .coinsX2)
        XCTAssertFalse(day.active(at(10, 9, 59), calendar: utc))
        XCTAssertTrue(day.active(at(10, 10), calendar: utc))
        XCTAssertTrue(day.active(at(10, 20, 29), calendar: utc))
        XCTAssertFalse(day.active(at(10, 20, 30), calendar: utc))
        XCTAssertFalse(day.active(at(11, 12), calendar: utc), "Sunday")
        XCTAssertFalse(day.active(at(9, 12), calendar: utc), "Friday")

        let night = WeekendEvent.parse(#"{"type":"free_compass","from":"Sat 22:00","to":"Sun 02:00"}"#)!
        XCTAssertEqual(night.kind, .freeCompass)
        XCTAssertFalse(night.active(at(10, 21, 59), calendar: utc))
        XCTAssertTrue(night.active(at(10, 23), calendar: utc))
        XCTAssertTrue(night.active(at(11, 0), calendar: utc), "past midnight")
        XCTAssertTrue(night.active(at(11, 1, 59), calendar: utc))
        XCTAssertFalse(night.active(at(11, 2), calendar: utc))
        XCTAssertEqual(night.end(after: at(10, 23), calendar: utc), at(11, 2))
    }

    func testBadWeekendConfigMeansNoEvent() {
        let bad: [String?] = [
            nil, "", "weekend", "[]", "{}", "42",
            #"{"type":"shells_x2"}"#,
            #"{"type":"gems_x2","from":"Fri 18:00","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fry 18:00","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri 24:00","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri 18:60","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri 18","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri -1:00","to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri 18:00","to":"Fri 18:00"}"#,
            #"{"type":"coins_x2","from":5,"to":"Mon 06:00"}"#,
            #"{"type":"coins_x2","from":"Fri 18:00","to":"Mon 06:00""#,
            #"{"type":"coins_x2","from":"18:00 Fri","to":"Mon 06:00"}"#,
        ]
        for s in bad { XCTAssertNil(WeekendEvent.parse(s), s ?? "nil") }
        // the day's case and stray spaces are forgiven
        XCTAssertEqual(WeekendEvent.parse(#"{"type":"coins_x2","from":" fri  8:05 ","to":"MON 06:00"}"#)?.from, 4 * 1440 + 8 * 60 + 5)
        // unit tests read Remote Config defaults: no event, nothing doubled
        XCTAssertNil(Weekend.event)
        XCTAssertNil(Weekend.kind())
        XCTAssertEqual(Weekend.coinFactor, 1)
        XCTAssertFalse(Weekend.freeCompass)
    }

    func testWeekendDoublesShellsAndCoins() {
        XCTAssertEqual(Player.winCoins(movesLeft: 3, level: 1, event: nil), 16)
        XCTAssertEqual(Player.winCoins(movesLeft: 3, level: 1, event: .coinsX2), 32)
        XCTAssertEqual(Player.winCoins(movesLeft: 3, level: 1, event: .shellsX2), 16, "another event: no change")
        XCTAssertEqual(Player.winCoins(movesLeft: 0, level: 10, event: .coinsX2), 40, "a boss pays ×2, the event ×2 more")
        let p = fresh()
        p.win(level: 1, movesLeft: 3, total: 10, event: .coinsX2)
        XCTAssertEqual(p.save.coins, 200 + 32)
        p.update { $0.level = 8 }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.addShells(movesLeft: 9, level: 8, replay: false, event: .shellsX2), 12)
        XCTAssertEqual(p.addShells(movesLeft: 9, level: 8, replay: false, event: .coinsX2), 6)
        XCTAssertEqual(p.addShells(movesLeft: 9, level: 8, replay: false, event: nil), 6)
        XCTAssertEqual(p.addShells(movesLeft: 9, level: 8, replay: true, event: .shellsX2), 0, "replays still give none")
        XCTAssertEqual(p.save.expShells, 24)
    }

    // MARK: notifications

    func testNotificationLimitTwoADayThreeHoursApart() {
        let cal = utc
        func n(_ id: String, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Notify.Planned {
            Notify.Planned(id: id, at: at(day, hour, minute))
        }
        // three on one day, far apart: the least important one is dropped
        var out = Notify.throttle([n("a", 5, 10), n("b", 5, 14), n("c", 5, 18)], calendar: cal)
        XCTAssertEqual(out.map(\.id), ["a", "b"])
        // too close: the less important one moves to 3 hours after the other
        out = Notify.throttle([n("a", 5, 10), n("b", 5, 11)], calendar: cal)
        XCTAssertEqual(out, [n("a", 5, 10), n("b", 5, 13)])
        // importance decides, not the clock: the earlier but less important one moves
        out = Notify.throttle([n("a", 5, 12), n("b", 5, 10, 30)], calendar: cal)
        XCTAssertEqual(out, [n("a", 5, 12), n("b", 5, 15)])
        // moved into the night: 9:00 next morning instead
        out = Notify.throttle([n("a", 5, 20), n("b", 5, 21)], calendar: cal)
        XCTAssertEqual(out, [n("a", 5, 20), n("b", 6, 9)])
        // what was already shown today counts towards the two
        out = Notify.throttle([n("a", 5, 15), n("b", 5, 20)], fired: [at(5, 9), at(5, 12)], calendar: cal)
        XCTAssertTrue(out.isEmpty)
        out = Notify.throttle([n("a", 5, 13), n("b", 6, 10)], fired: [at(5, 12)], calendar: cal)
        XCTAssertEqual(out, [n("a", 5, 15), n("b", 6, 10)])
        // whatever comes in: never two within 3 hours, never three on one day
        let many = (0..<12).map { n("x\($0)", 5 + $0 / 6, 9 + $0 % 6 * 2) }
        out = Notify.throttle(many, calendar: cal)
        XCTAssertFalse(out.isEmpty)
        for (x, y) in zip(out, out.dropFirst()) {
            XCTAssertGreaterThanOrEqual(y.at.timeIntervalSince(x.at), Notify.gap)
        }
        for d in 5...7 {
            XCTAssertLessThanOrEqual(out.filter { cal.isDate($0.at, inSameDayAs: at(d, 12)) }.count, Notify.perDay)
        }
    }

    func testQuietHours() {
        XCTAssertEqual(Notify.quiet(at(5, 23), calendar: utc), at(6, 9))
        XCTAssertEqual(Notify.quiet(at(5, 3), calendar: utc), at(5, 9))
        XCTAssertEqual(Notify.quiet(at(5, 21, 59), calendar: utc), at(5, 21, 59))
    }

    func testSecondPushAskOnlyAfterNotNow() {
        XCTAssertTrue(Notify.askAgain(firstAsked: true, secondAsked: false, chaptersClaimed: 1, systemUndecided: true))
        XCTAssertFalse(Notify.askAgain(firstAsked: true, secondAsked: false, chaptersClaimed: 1, systemUndecided: false),
                       "iOS has an answer: never asked again")
        XCTAssertFalse(Notify.askAgain(firstAsked: true, secondAsked: true, chaptersClaimed: 3, systemUndecided: true), "once only")
        XCTAssertFalse(Notify.askAgain(firstAsked: true, secondAsked: false, chaptersClaimed: 0, systemUndecided: true))
        XCTAssertFalse(Notify.askAgain(firstAsked: false, secondAsked: false, chaptersClaimed: 1, systemUndecided: true),
                       "the first popup (after a build) comes first")
    }

    func testOnlyExpeditionNotificationsOpenTheExpedition() {
        XCTAssertTrue(Notify.opensExpedition("exp_new", level: 20))
        XCTAssertTrue(Notify.opensExpedition("exp_chapter", level: 8))
        XCTAssertTrue(Notify.opensExpedition("exp_end", level: 8))
        XCTAssertFalse(Notify.opensExpedition("lives", level: 20))
        XCTAssertFalse(Notify.opensExpedition("gift0", level: 20))
        XCTAssertFalse(Notify.opensExpedition("exp_new", level: 3), "not before the expedition opens")
    }

    // MARK: Remote Config switches

    func testLiveOpsSwitchesAreClamped() {
        XCTAssertEqual(Remote.clamp("juice", raw: "2", 0), 2)
        XCTAssertEqual(Remote.clamp("juice", raw: "3", 0), 0)
        XCTAssertEqual(Remote.clamp("juice", raw: "-1", 0), 0)
        XCTAssertEqual(Remote.clamp("nudge_after_s", raw: "1", 8), 8)
        XCTAssertEqual(Remote.clamp("nudge_after_s", raw: "20", 8), 20)
        XCTAssertEqual(Remote.clamp("nudge_max", raw: "0", 3), 0)
        XCTAssertEqual(Remote.clamp("nudge_max", raw: "50", 3), 3)
        XCTAssertEqual(Juice.level, .full)
        XCTAssertTrue(Juice.idle)
        XCTAssertTrue(Juice.shows)
        XCTAssertEqual(Nudge.afterSeconds, 8)
        XCTAssertEqual(Nudge.perPause, 3)
        XCTAssertEqual(Remote.variant(" B "), "B")
        XCTAssertEqual(Remote.variant("group_2-a"), "group_2-a")
        XCTAssertEqual(Remote.variant("bad group!"), "")
        XCTAssertEqual(Remote.variant(String(repeating: "a", count: 37)), "")
        XCTAssertEqual(Remote.variant(nil), "")
        for k in ["exp_theme", "weekend", "juice", "nudge_after_s", "nudge_max", "ab_group", "exp_goals"] {
            XCTAssertTrue(Remote.keys.contains(k), k)
        }
        // exp_goals: five rising numbers or the default
        XCTAssertEqual(Remote.parseInts("30,80,150,230,330", [40, 100, 180, 280, 400]), [30, 80, 150, 230, 330])
        XCTAssertEqual(Remote.parseInts("30,80,150,230", [40, 100, 180, 280, 400]), [40, 100, 180, 280, 400])
        XCTAssertEqual(Remote.parseInts("30,80,80,230,330", [40, 100, 180, 280, 400]), [40, 100, 180, 280, 400])
    }
}
