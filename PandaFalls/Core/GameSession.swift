//
//  GameSession.swift
//  One level being played: board, moves, flow, result, boosters.
//

import Foundation
import Combine

final class GameSession: ObservableObject {
    enum State: Equatable { case playing, won, lost }

    let def: LevelDef
    @Published private(set) var board: Board
    @Published private(set) var flow: Board.Flow
    @Published private(set) var movesLeft: Int
    @Published private(set) var state: State = .playing
    /// Total quarter turns per cell for the rotation animation (never wraps, so it never spins back).
    @Published private(set) var spins: [Int]
    @Published private(set) var hint: Cell?
    @Published private(set) var extraMovesBought = 0
    /// Bumped whenever a goal fills, for the burst animation.
    @Published private(set) var lastFilled: Cell?

    init(def: LevelDef) {
        self.def = def
        let b = def.board
        board = b
        flow = b.flow()
        movesLeft = def.moves
        spins = b.tiles.map { $0.rotation }
    }

    var goalsLeft: [(TileKind, Int)] {
        def.goals.map { kind, total in
            let done = flow.filled.filter { board[$0].kind == kind }.count
            return (kind, max(0, total - done))
        }
    }

    func tap(_ c: Cell) {
        guard state == .playing, board[c].turnable, movesLeft > 0 else { return }
        let before = flow.filled
        board.turn(c)
        spins[c.y * board.w + c.x] += 1
        movesLeft -= 1
        if hint == c { hint = nil }
        flow = board.flow()
        if let new = flow.filled.subtracting(before).first { lastFilled = new }
        if board.isSolved {
            state = .won
        } else if movesLeft == 0 {
            state = .lost
        }
    }

    /// Compass: points at one path tile that is still wrong.
    func showHint() -> Bool {
        guard state == .playing else { return false }
        let wrong = def.pathCells(board).filter { !def.isRight(board, $0) }
        guard let c = wrong.min(by: { (flow.order[$0] ?? 99, $0.y) < (flow.order[$1] ?? 99, $1.y) }) ?? wrong.first else { return false }
        hint = c
        return true
    }

    /// Free turn of the hinted (or any wrong) tile to its right rotation, no move spent.
    func fixOne() -> Bool {
        guard state == .playing else { return false }
        let wrong = def.pathCells(board).filter { !def.isRight(board, $0) }
        guard let c = hint.flatMap({ wrong.contains($0) ? $0 : nil }) ?? wrong.first else { return false }
        var guardN = 0
        while !def.isRight(board, c) && guardN < 4 {
            board.turn(c); spins[c.y * board.w + c.x] += 1; guardN += 1
        }
        hint = nil
        flow = board.flow()
        if board.isSolved { state = .won }
        return true
    }

    func buyMoves(_ n: Int = 5) {
        guard state == .lost else { return }
        movesLeft += n
        extraMovesBought += 1
        state = .playing
    }
}
