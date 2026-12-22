//
//  GameSession.swift
//  One level being played: board, moves, flow, result, boosters.
//

import Foundation
import Combine

final class GameSession: ObservableObject {
    enum State: Equatable { case playing, won, lost }

    /// the level; its stored solution is replaced by a found way round when a counting tile leaves it
    private(set) var def: LevelDef
    @Published private(set) var board: Board
    @Published private(set) var flow: Board.Flow
    @Published private(set) var movesLeft: Int
    @Published private(set) var state: State = .playing
    /// Total quarter turns per cell for the rotation animation (never wraps, so it never spins back).
    @Published private(set) var spins: [Int]
    @Published private(set) var hint: Cell?
    /// the glow came from a paid compass (a free idle/tutorial glow never blocks the compass)
    private var hintPaid = false
    @Published private(set) var extraMovesBought = 0
    /// Every move the player was given (start + bought + video), for analytics.
    private(set) var movesGranted = 0
    /// Bumped whenever a goal fills, for the burst animation.
    @Published private(set) var lastFilled: Cell?
    /// a counting tile that ran out of turns in the wrong position (the level offers a free restart)
    @Published private(set) var jammed: Cell?
    /// the deep search for "can this still be won" is running; its answer comes within a few seconds
    @Published private(set) var jamPending = false

    init(def: LevelDef, bonus: Int = 0) {
        self.def = def
        let b = def.board
        var bb = b
        let f0 = bb.flow()
        bb.liftFog(near: f0.wet)
        board = bb
        flow = f0
        movesLeft = def.moves + bonus
        movesGranted = def.moves + bonus
        spins = b.tiles.map { $0.rotation }
    }

    var goalsLeft: [(TileKind, Int)] {
        def.goals.map { kind, total in
            let done = flow.filled.filter { board[$0].kind == kind }.count
            return (kind, max(0, total - done))
        }
    }

    private var jamCheck = 0

    /// "The tile is stuck" only when it is proven. A short search answers at the tap (a few ms); a board it
    /// cannot finish is searched deeper off the main thread, and the verdict arrives if the counting tiles
    /// have not changed meanwhile. Until then, and if the deep search gives up too, nothing is claimed.
    /// after the solution changed: a free pointer goes away (the next one is fresh); a paid one stays
    /// unless its tile already stands right
    private func dropStaleHint() {
        guard let h = hint else { return }
        if !hintPaid || def.isRight(board, h) { hint = nil }
    }

    private func checkJam() {
        jamCheck += 1
        jamPending = false
        guard let c = def.offSolution(board) else { jammed = nil; return }
        switch def.canStillWin(board, limit: 3_000) {
        case .some(true):
            jammed = nil
            // the old pointer may sit on a tile the new way does not use: drop it, the next hint is fresh
            if let d = def.rerouted(board) { def = d; dropStaleHint() }
        case .some(false): jammed = c
        case .none:
            jammed = nil
            // the lose popup waits for this answer (jamPending): nothing is sold on a board that may be dead
            jamPending = true
            let id = jamCheck, snapshot = board, level = def
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let verdict = level.canStillWin(snapshot, limit: 300_000)
                let detour = verdict == true ? level.rerouted(snapshot, limit: 300_000) : nil
                DispatchQueue.main.async {
                    guard let self = self, self.jamCheck == id else { return }
                    self.jamPending = false
                    guard self.state != .won else { return }
                    if verdict == false { self.jammed = c }
                    else if let d = detour { self.def = d; self.dropStaleHint() }
                }
            }
        }
    }

    func tap(_ c: Cell) {
        guard state == .playing, movesLeft > 0 else { return }
        // fog lifts on any tile, a locked one too (it just can't be turned after that)
        if board[c].fog && (board[c].turnable || board[c].fixed) {
            // revealing a fogged tile is free: the player must see it before turning it
            board[c].fog = false
            return
        }
        guard board[c].turnable else { return }
        let before = flow.filled
        if board.turn(c) { spins[c.y * board.w + c.x] += 1 }
        movesLeft -= 1
        if hint == c && def.isRight(board, c) { hint = nil }
        if board[c].counted { checkJam() }
        flow = board.flow()
        board.liftFog(near: flow.wet)
        if let new = flow.filled.subtracting(before).first { lastFilled = new }
        if board.isSolved {
            state = .won
        } else if movesLeft == 0 {
            if (1...2).contains(def.id) {
                // the first two levels teach; they can't be lost: quietly a few more moves
                movesLeft += 4; movesGranted += 4
            } else {
                state = .lost
            }
        }
    }

    /// Compass: points at one path tile that is still wrong.
    func showHint() -> Bool {
        guard state == .playing else { return false }
        if hintPaid, let h = hint, !def.isRight(board, h) { return false }   // already showing: don't spend another
        hint = nil
        // only a tile the player can still turn (a jammed counting tile is the "turn" booster's job)
        let wrong = def.pathCells(board).filter { !def.isRight(board, $0) && board[$0].turnable }
        guard let c = wrong.min(by: { (flow.order[$0] ?? 99, $0.y) < (flow.order[$1] ?? 99, $1.y) }) ?? wrong.first else { return false }
        hint = c
        hintPaid = true
        return true
    }

    /// Free turn of the hinted (or any wrong) tile to its right rotation, no move spent.
    func fixOne() -> Bool {
        guard state == .playing else { return false }
        let wrong = def.pathCells(board).filter { !def.isRight(board, $0) }
        // a jammed counting tile first: nothing else can move it
        guard let c = jammed.flatMap({ wrong.contains($0) ? $0 : nil })
                ?? hint.flatMap({ wrong.contains($0) ? $0 : nil }) ?? wrong.first else { return false }
        board.melt(c)
        if board[c].kind.isGate {
            board.turn(c)
        } else {
            var guardN = 0
            while !def.isRight(board, c) && guardN < 4 {
                if board.turnFree(c) { spins[c.y * board.w + c.x] += 1 }; guardN += 1
            }
        }
        hint = nil
        checkJam()
        flow = board.flow()
        board.liftFog(near: flow.wet)
        if board.isSolved { state = .won }
        return true
    }

    /// Hammer: sets up to 3 wrong path tiles right at once.
    func hammer() -> Bool {
        guard state == .playing else { return false }
        var fixed = 0
        for _ in 0..<3 where state == .playing {
            let wrong = def.pathCells(board).filter { !def.isRight(board, $0) }
            guard !wrong.isEmpty else { break }
            _ = fixOne(); fixed += 1
        }
        return fixed > 0
    }

    /// Lesson by doing (first counting tile): the paw points at a counting tile that still has to turn.
    /// Free, like the tutorial hint; it stays until that tile faces the right way.
    func pointAtCounting() {
        guard state == .playing, hint == nil else { return }
        hint = def.pathCells(board).first { board[$0].counted && board[$0].turnable && !def.isRight(board, $0) }
        hintPaid = false
    }

    /// Tutorial hint: free, no booster spent.
    func tutorialHint() {
        guard state == .playing else { return }
        let wrong = def.pathCells(board).filter { !def.isRight(board, $0) && board[$0].turnable }
        hint = wrong.min { (flow.order[$0] ?? 99, $0.y, $0.x) < (flow.order[$1] ?? 99, $1.y, $1.x) }
        hintPaid = false
    }

    private(set) var adContinues = 0
    var canContinueForAd: Bool { adContinues < 1 }
    /// +5 moves for coins: once per attempt, and only as the first bought continue
    private(set) var coinContinues = 0
    var canContinueForCoins: Bool { coinContinues < 1 && extraMovesBought == 0 && adContinues == 0 }
    /// Moves left out of the level's own budget (bought and video moves don't earn stars or coins).
    var ownMovesLeft: Int { max(0, movesLeft - (movesGranted - def.moves)) }

    func buyMoves(_ n: Int = 5, paid: Bool = true, coins: Bool = false) {
        guard state == .lost else { return }
        if coins { coinContinues += 1 } else if !paid { adContinues += 1 }
        movesLeft += n
        movesGranted += n
        if paid && !coins { extraMovesBought += 1 }
        state = .playing
    }
}
