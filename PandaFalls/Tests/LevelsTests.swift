import XCTest
@testable import PandaFalls

final class LevelsTests: XCTestCase {

    func testLevelsLoad() {
        XCTAssertGreaterThanOrEqual(LevelStore.shared.levels.count, 100)
    }

    /// Every level: the start is not solved, the stored solution solves it, and it fits in the moves.
    /// The goal bar art has three sockets: no level may ask for more than three kinds of goal.
    func testAtMostThreeGoalKinds() {
        for def in LevelStore.shared.levels {
            XCTAssertLessThanOrEqual(def.goals.count, 3, "level \(def.id)")
        }
    }

    func testEveryLevelIsSolvable() {
        for def in LevelStore.shared.levels {
            var b = def.board
            XCTAssertEqual(b.tiles.count, def.w * def.h, "level \(def.id) size")
            XCTAssertFalse(b.isSolved, "level \(def.id) starts solved")
            XCTAssertFalse(def.goals.isEmpty, "level \(def.id) has no goal")
            var turns = 0
            // Only the tiles on the water path need turning; decoys may stay as they are.
            for c in def.pathCells(b) {
                var guardN = 0
                while !def.isRight(b, c) && guardN < 8 { b.turn(c); turns += 1; guardN += 1 }
            }
            XCTAssertTrue(b.isSolved, "level \(def.id) solution does not solve it")
            XCTAssertLessThanOrEqual(turns, def.moves, "level \(def.id) needs \(turns) > \(def.moves) moves")
        }
    }

    /// Playing the hint + free turn over and over always ends in a win (the boosters never dead-end).
    func testFixOneAlwaysWins() {
        for n in [1, 2, 5, 20, 60, 61, 91, 120, 121, 122, 141, 150, 171, 200, 201, 250, 290, 300] {
            guard let def = LevelStore.shared.level(n) else { continue }
            let s = GameSession(def: def)
            var steps = 0
            while s.state == .playing && steps < 200 { _ = s.fixOne(); steps += 1 }
            XCTAssertEqual(s.state, .won, "level \(n)")
        }
    }

    /// Counting tile: "c0^2" turns twice, then stays; the booster still moves it and spends nothing.
    func testCountingTileRunsOutAndJams() {
        // spring, then a corner that must open left and down (rotation 0), pond below the corner
        let def = LevelDef(id: 0, w: 2, h: 2, moves: 9, need: 1, tiles: ["S2 c3^2", "R0 P0"], sol: ["2 0", "0 0"])
        let s = GameSession(def: def)
        let c = Cell(y: 0, x: 1)
        XCTAssertTrue(s.board[c].counted)
        XCTAssertEqual(s.board[c].count, 2)
        XCTAssertNil(s.jammed)
        s.tap(c)                                   // rotation 0: right, the level is won with one turn
        XCTAssertEqual(s.state, .won)

        // over-turned: one turn too many, no turns left, the wrong way round
        let s2 = GameSession(def: LevelDef(id: 0, w: 2, h: 2, moves: 9, need: 1, tiles: ["S2 c2^2", "R0 P0"], sol: ["2 0", "0 0"]))
        s2.tap(c); s2.tap(c)                       // 2 → 3 → 0 would be right, but that takes exactly two: right now
        XCTAssertEqual(s2.state, .won)
        let s3 = GameSession(def: LevelDef(id: 0, w: 2, h: 2, moves: 9, need: 1, tiles: ["S2 c1^2", "R0 P0"], sol: ["2 0", "0 0"]))
        XCTAssertNotNil(LevelDef(id: 0, w: 2, h: 2, moves: 9, need: 1, tiles: ["S2 c1^2", "R0 P0"], sol: ["2 0", "0 0"]).jammed(s3.board),
                        "needs 3 turns with 2 left: jammed from the start")
        s3.tap(c); s3.tap(c)
        XCTAssertEqual(s3.board[c].count, 0)
        XCTAssertFalse(s3.board[c].turnable)
        XCTAssertEqual(s3.jammed, c)
        let left = s3.movesLeft
        s3.tap(c)                                  // stuck: a tap does nothing and costs nothing
        XCTAssertEqual(s3.movesLeft, left)
        XCTAssertEqual(s3.state, .playing)
        XCTAssertTrue(s3.fixOne())                 // the booster turns it home without spending a turn
        XCTAssertEqual(s3.state, .won)
        XCTAssertEqual(s3.board[c].count, 0)
    }

    /// No counting tile sits under ice or fog, on a gate or a leak, and each can reach its solution.
    func testCountingTilesAreFair() {
        for def in LevelStore.shared.levels {
            let b = def.board
            for c in b.allCells where b[c].counted {
                XCTAssertEqual(b[c].ice, 0, "level \(def.id)")
                XCTAssertFalse(b[c].fog, "level \(def.id)")
                XCTAssertTrue((1...3).contains(b[c].count), "level \(def.id) count \(b[c].count)")
            }
            XCTAssertNil(def.jammed(b), "level \(def.id) starts jammed")
        }
    }

    /// Round 18: "the tile is stuck" must be true. Level 121's counting corner turned twice leaves the
    /// stored solution, but the water can still go round: no jam. And the solver agrees every level can be won.
    /// The way round becomes the level's solution: hints must lead along a route that exists.
    func testDetourBecomesTheSolutionTheHintsFollow() {
        let def = LevelStore.shared.level(121)!
        var b = def.board
        let c = Cell(y: 3, x: 2)
        b.turn(c); b.turn(c)
        guard let d = def.rerouted(b) else { return XCTFail("level 121: a way round exists but was not adopted") }
        XCTAssertNil(d.offSolution(b), "no counting tile is off the new way")
        var solved = b
        for cell in b.allCells where b[cell].settable && !b[cell].kind.isGate { solved[cell].rotation = d.solution[cell.y * d.w + cell.x] }
        for cell in b.allCells where b[cell].kind.isGate && b[cell].settable { solved[cell].kind = .gateOpen }
        XCTAssertTrue(solved.isSolved, "turning every tile the new way wins the level")
        let s = GameSession(def: def)
        s.tap(c); s.tap(c)
        XCTAssertNil(s.jammed)
        XCTAssertNil(s.def.offSolution(s.board), "the session follows the way round")
    }

    func testDetourOnLevel121IsNotAJamAndEveryLevelStartsWinnable() {
        let def = LevelStore.shared.level(121)!
        var b = def.board
        let c = Cell(y: 3, x: 2)
        XCTAssertTrue(b[c].counted)
        b.turn(c); b.turn(c)
        XCTAssertNotNil(def.offSolution(b), "the corner has left the stored solution")
        XCTAssertNil(def.jammed(b), "but the level can still be won another way")
        for d in LevelStore.shared.levels {
            XCTAssertEqual(d.canStillWin(d.board), true, "level \(d.id)")
        }
    }

    func testLevelsPastTheEndRepeat() {
        let count = LevelStore.shared.levels.count
        XCTAssertNotNil(LevelStore.shared.level(count + 500))
    }
}

final class FlowTests: XCTestCase {

    private func board(_ rows: [String]) -> Board {
        let t = rows.flatMap { $0.split(separator: " ").compactMap { Tile(code: $0) } }
        return Board(w: rows[0].split(separator: " ").count, h: rows.count, tiles: t)
    }

    func testStraightLineFillsPond() {
        // spring opening right (rotation 2 turns "left" to "right"), straight, pond
        let b = board(["S2 s0 P0"])
        XCTAssertTrue(b.isSolved)
        XCTAssertEqual(b.flow().filled, [Cell(y: 0, x: 2)])
    }

    func testTurnedStraightBlocks() {
        var b = board(["S2 s1 P0"])
        XCTAssertFalse(b.isSolved)
        b.turn(Cell(y: 0, x: 1))
        XCTAssertTrue(b.isSolved)
    }

    func testFixedTileDoesNotTurn() {
        var b = board(["S2 s1! P0"])
        b.turn(Cell(y: 0, x: 1))
        XCTAssertEqual(b[Cell(y: 0, x: 1)].rotation, 1)
    }

    func testMovesRunOutLoses() {
        let def = LevelDef(id: 0, w: 3, h: 1, moves: 1, need: 1, tiles: ["S2 s1 P0"], sol: ["2 0 0"])
        let s = GameSession(def: def)
        s.tap(Cell(y: 0, x: 0)) // spring: not turnable, no move spent
        XCTAssertEqual(s.movesLeft, 1)
        s.tap(Cell(y: 0, x: 1))
        XCTAssertEqual(s.state, .won)
    }

    func testOutOfMovesIsALoss() {
        // s1 needs two turns to face the pond; one move only -> lost (level id 50: not a lesson level)
        let def = LevelDef(id: 50, w: 3, h: 1, moves: 1, need: 1, tiles: ["S2 c0 P0"], sol: ["2 0 0"])
        let s = GameSession(def: def)
        s.tap(Cell(y: 0, x: 1))
        XCTAssertEqual(s.state, .lost)
    }

    func testFirstLevelsAddMovesInsteadOfLosing() {
        let def = LevelDef(id: 1, w: 3, h: 1, moves: 1, need: 1, tiles: ["S2 c0 P0"], sol: ["2 0 0"])
        let s = GameSession(def: def)
        s.tap(Cell(y: 0, x: 1))
        XCTAssertEqual(s.state, .playing)
        XCTAssertEqual(s.movesLeft, 4)
    }
}

final class PlayerTests: XCTestCase {

    private func fresh() -> Player {
        let d = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        return Player(defaults: d, key: "t")
    }

    func testWinGivesStarAndCoins() {
        let p = fresh()
        p.win(level: 1, movesLeft: 3, total: 10)
        XCTAssertEqual(p.save.level, 2)
        XCTAssertEqual(p.save.stars, 2)   // 3 of 10 slack left: 30 % -> 2 stars
        XCTAssertEqual(p.save.coins, 200 + 16)
    }

    func testBuildSpendsStarsAndFinishesIsland() {
        let p = fresh()
        XCTAssertFalse(p.build())
        p.update { $0.stars = 100 }
        for _ in 0..<Island.steps { XCTAssertTrue(p.build()) }
        XCTAssertNil(p.nextStepCost)
        p.nextIsland()
        XCTAssertEqual(p.save.island, 2)
        XCTAssertEqual(p.save.islandStep, 0)
    }

    func testLivesRefill() {
        let p = fresh()
        let t0 = Date()
        p.loseLife(now: t0)
        p.loseLife(now: t0)
        XCTAssertEqual(p.save.lives, 3)
        p.refillLives(now: t0.addingTimeInterval(Player.lifeSeconds + 1))
        XCTAssertEqual(p.save.lives, 4)
        p.refillLives(now: t0.addingTimeInterval(Player.lifeSeconds * 3))
        XCTAssertEqual(p.save.lives, 5)
    }

    /// Regression (round 5): launch must never spend gems (the paid refill once shadowed the timer refill).
    func testFreshPlayerKeepsStartingGems() {
        let d = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let p1 = Player(defaults: d, key: "t")
        XCTAssertEqual(p1.save.gems, 100)
        p1.loseLife(now: Date())
        let p2 = Player(defaults: d, key: "t")   // second launch, one life missing
        XCTAssertEqual(p2.save.gems, 100)
    }

    func testBuyFullLivesNeverChargesWhenFull() {
        let p = fresh()
        XCTAssertFalse(p.buyFullLives())
        XCTAssertEqual(p.save.gems, 100)
        p.loseLife(now: Date())
        XCTAssertTrue(p.buyFullLives())
        XCTAssertEqual(p.save.gems, 100 - Prices.refill(missing: 1))   // one life missing: 12 gems, not 60
        XCTAssertEqual(p.save.lives, Player.maxLives)
    }

    func testUnlimitedHour() {
        let p = fresh()
        XCTAssertTrue(p.buyUnlimitedHour())
        XCTAssertTrue(p.unlimited)
        XCTAssertEqual(p.save.gems, 100 - Prices.unlimited1h)
        XCTAssertFalse(p.buyUnlimitedHour())   // 10 gems left
    }

    func testPlus5PriceLadder() {
        XCTAssertEqual((0..<5).map(Prices.plus5), [50, 90, 150, 150, 150])
    }

    /// Gold and honey water look alike, and a lesson should not hide under a golden level.
    func testGoldenLevelsNeverTeachOrCarryHoney() {
        for n in 1...LevelStore.shared.levels.count + 60 where LevelKind.of(n) == .golden {
            XCTAssertFalse(LevelStore.shared.has("honey", n), "level \(n) is golden and has honey")
            XCTAssertNil(LevelStore.shared.introMechanic(n), "level \(n) is golden and teaches a mechanic")
            XCTAssertFalse(LevelKind.boosterLessonLevels.contains(n), "level \(n) is golden and teaches a booster")
        }
        XCTAssertEqual(LevelKind.of(28), .golden)
    }

    /// 1.1: the safety net after losses in a row, and what coins can buy.
    func testSafetyNetGrowsAndStops() {
        // levels up to 40: from the first loss; later: from the second
        XCTAssertEqual((0...5).map { Player.safetyMoves(level: 10, losses: $0) }, [0, 3, 6, 9, 9, 9])
        XCTAssertEqual((0...5).map { Player.safetyMoves(level: 90, losses: $0) }, [0, 0, 3, 6, 9, 9])
    }

    func testCoinContinueIsOnceAndOnlyFirst() {
        let def = LevelDef(id: 50, w: 3, h: 1, moves: 1, need: 1, tiles: ["S2 c0 P0"], sol: ["2 0 0"])
        let a = GameSession(def: def)
        a.tap(Cell(y: 0, x: 1))
        XCTAssertEqual(a.state, .lost)
        XCTAssertTrue(a.canContinueForCoins)
        a.buyMoves(5, coins: true)
        XCTAssertEqual(a.state, .playing)
        XCTAssertEqual(a.movesLeft, 5)
        XCTAssertFalse(a.canContinueForCoins)
        XCTAssertEqual(a.extraMovesBought, 0)   // the gem price ladder does not move
        XCTAssertEqual(a.ownMovesLeft, 0)       // bought moves earn no stars or coins
        // gems first: the coin way is gone for this attempt
        let b = GameSession(def: def)
        b.tap(Cell(y: 0, x: 1))
        b.buyMoves(5)
        XCTAssertFalse(b.canContinueForCoins)
    }

    func testSpendCoinsNeverGoesNegative() {
        let p = fresh()
        XCTAssertFalse(p.spendCoins(Prices.plus5Coins))
        XCTAssertEqual(p.save.coins, 200)
        p.update { $0.coins = 3000 }
        XCTAssertTrue(p.spendCoins(Prices.plus5Coins))
        XCTAssertEqual(p.save.coins, 3000 - 2500)
    }

    func testJugFillsSlowlyAndNeverShrinks() {
        let p = fresh()
        p.update { $0.level = 20 }
        p.win(level: 20, movesLeft: 3, total: 10)
        XCTAssertEqual(p.save.piggy, 10)
        p.update { $0.piggy = 700; $0.level = 21 }   // filled under the older, larger cap
        p.win(level: 21, movesLeft: 3, total: 10)
        XCTAssertEqual(p.save.piggy, 700)
    }

    func testPlus5PriceIsCapped() {
        for n in 0..<12 { XCTAssertLessThanOrEqual(Prices.plus5(n), 150) }
        XCTAssertEqual(Prices.plus5(0), 50)
    }

    func testExpeditionShellsAndChapters() {
        let p = fresh()
        p.update { $0.level = 7 }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.save.expStart, .distantPast, "no expedition before level 8")
        XCTAssertEqual(p.addShells(movesLeft: 5, level: 7, replay: false), 0)
        p.update { $0.level = 8 }
        p.startExpeditionIfNeeded()
        XCTAssertTrue(Expedition.active(p.save))
        XCTAssertEqual(p.addShells(movesLeft: 9, level: 8, replay: false), 6)
        XCTAssertEqual(p.addShells(movesLeft: 0, level: 8, replay: true), 0, "replays give no shells")
        XCTAssertNil(p.claimChapter(), "40 shells needed for chapter 1")
        p.update { $0.expShells = 400 }
        let gems = p.save.gems
        for _ in 0..<5 { XCTAssertNotNil(p.claimChapter()) }
        XCTAssertNil(p.claimChapter())
        XCTAssertTrue(p.save.fountain)
        XCTAssertEqual(p.save.gems, gems + 110)
        p.update { $0.expStart = Date().addingTimeInterval(-15 * 86_400) }
        XCTAssertFalse(Expedition.active(p.save), "14 days only")
        p.startExpeditionIfNeeded()
        XCTAssertFalse(Expedition.active(p.save), "2-day rest before the next run")
        p.update { $0.expStart = Date().addingTimeInterval(-16.1 * 86_400) }
        p.startExpeditionIfNeeded()
        XCTAssertTrue(Expedition.active(p.save), "a new run starts after the rest")
        XCTAssertEqual(p.save.expRun, 1)
        XCTAssertEqual(p.save.expShells, 0)
        XCTAssertTrue(p.save.fountain, "the prize stays")
    }

    func testReplayPaysOnlyNewStars() {
        let p = fresh()
        p.win(level: 1, movesLeft: 1, total: 10)          // 1 star
        let starsAfterFirst = p.save.stars
        p.win(level: 1, movesLeft: 9, total: 10)          // replay: 3 stars -> +2
        XCTAssertEqual(p.save.stars, starsAfterFirst + 2)
        p.win(level: 1, movesLeft: 9, total: 10)          // again 3: nothing more
        XCTAssertEqual(p.save.stars, starsAfterFirst + 2)
        XCTAssertEqual(p.save.level, 2)
        XCTAssertEqual(p.save.best["1"], 3)
    }
    func testUnclaimedChaptersAreGivenBeforeANewSeason() {
        let p = fresh()
        p.update { $0.level = 9 }
        p.startExpeditionIfNeeded()
        p.update { $0.expShells = 120 }            // chapters 1 and 2 reached, none claimed
        let gems = p.save.gems, coins = p.save.coins
        p.update { $0.expStart = Date().addingTimeInterval(-16.1 * 86_400) }
        p.startExpeditionIfNeeded()
        XCTAssertEqual(p.save.gems, gems + 20, "chapter 2 gems were given, not burnt")
        XCTAssertEqual(p.save.coins, coins + 300)
        XCTAssertEqual(p.save.expClaimed, 0)
        XCTAssertEqual(p.save.expGoals, [40, 100, 180, 280, 400], "the season keeps its own goals")
    }

    func testRepeatFountainPaysGems() {
        let p = fresh()
        p.update { $0.level = 9; $0.fountain = true }
        p.startExpeditionIfNeeded()
        p.update { $0.expShells = 400 }
        let gems = p.save.gems
        for _ in 0..<5 { _ = p.claimChapter() }
        XCTAssertEqual(p.save.gems, gems + 110 + 100)
    }

    func testStarChestOnlyAfterAllIslands() {
        let p = fresh()
        p.update { $0.stars = 100 }
        XCTAssertNil(p.openStarChest(), "islands still to build")
        p.update { $0.island = Island.count; $0.islandStep = Island.steps; $0.stars = 45 }
        let coins = p.save.coins
        XCTAssertNotNil(p.openStarChest())
        XCTAssertEqual(p.save.stars, 15)
        XCTAssertGreaterThan(p.save.coins, coins)
        XCTAssertNil(p.openStarChest(), "not enough stars left")
    }

    func testRemoteValuesAreClamped() {
        XCTAssertEqual(Remote.clamp("price_life", raw: "-5", 12), 12)
        XCTAssertEqual(Remote.clamp("price_life", raw: "0", 12), 12)
        XCTAssertEqual(Remote.clamp("price_life", raw: "15", 12), 15)
        XCTAssertEqual(Remote.clamp("exp_pause_days", raw: "-1", 2), 2)
        XCTAssertEqual(Remote.clamp("unknown", raw: "-3", 7), 7)
        XCTAssertEqual(Remote.parseInts("1,1,1,1,1", [40, 100, 180, 280, 400]), [40, 100, 180, 280, 400])
        XCTAssertEqual(Remote.parseInts("30,80,150,250,350", [40, 100, 180, 280, 400]), [30, 80, 150, 250, 350])
        XCTAssertEqual(Remote.parseInts("50,-1,150", [50, 90, 150]), [50, 90, 150])
    }

    func testCloudRestoreKeepsPurchasesAndDoesNotWinTwice() {
        var cloud = PlayerSave(); cloud.level = 30; cloud.gems = 10; cloud.rev = 50; cloud.grantedTx = ["1"]
        var local = PlayerSave(); local.level = 1; local.gems = 100; local.rev = 3
        local.grantedTx = ["2"]; local.paidLog = ["2": ShopItem.gemPacks[0].id]
        XCTAssertTrue(Cloud.cloudWins(cloud: cloud, local: local))
        let m = Cloud.merge(cloud: cloud, local: local)
        XCTAssertEqual(m.gems, 10 + ShopItem.gemPacks[0].gems, "the gems bought on this phone are kept")
        XCTAssertTrue(m.grantedTx.contains("1") && m.grantedTx.contains("2"))
        let p = fresh()
        p.replace(m)
        XCTAssertEqual(p.save.rev, 50)
        XCTAssertFalse(Cloud.cloudWins(cloud: cloud, local: p.save), "the same cloud copy never wins again")
        XCTAssertFalse(p.spendGems(-5), "no negative spend")
    }

    func testOpenArmsGetARoundedEnd() {
        // a straight between the board edge and a rock: both arms are capped; next to a fog, never
        let b = Board(w: 2, h: 1, tiles: [Tile(kind: .straight, rotation: 0), Tile(kind: .rock, rotation: 0)])
        XCTAssertEqual(Set(TileView.caps(b, Cell(y: 0, x: 0))), [.left, .right])
        var f = b; f.tiles[1] = Tile(kind: .straight, rotation: 0); f.tiles[1].fog = true
        XCTAssertEqual(TileView.caps(f, Cell(y: 0, x: 0)), [.left])
    }
}
