//
//  Levels.swift
//  Loads Resources/levels.json (made by tools/gen_levels.py). Every level carries its intended
//  solution ("sol"), used by the compass hint and by the tests that prove each level is solvable.
//

import Foundation

struct LevelDef: Decodable, Equatable {
    /// the level's number; a repeated late level past the last one carries its own number
    var id: Int
    let w: Int
    let h: Int
    let moves: Int
    let need: Int
    let tiles: [String]
    let sol: [String]
    /// mechanics on this level ("ice", "leak", "fog"), for the first-time intro popup
    var mech: [String]? = nil

    var board: Board {
        let t = tiles.flatMap { $0.split(separator: " ").compactMap { Tile(code: $0) } }
        return Board(w: w, h: h, tiles: t)
    }

    var solution: [Int] {
        sol.flatMap { $0.split(separator: " ").compactMap { Int($0) } }
    }

    /// A rotation is right if the tile's openings match the solution's (a straight has two right ones).
    func isRight(_ board: Board, _ c: Cell) -> Bool {
        let t = board[c]
        if t.kind.isGate { return t.kind == .gateOpen }
        let want = solution[c.y * w + c.x]
        return t.openings() == t.openings(want)
    }

    /// Cells on the intended water path (channels that must be turned right), springs excluded.
    func pathCells(_ board: Board) -> [Cell] {
        var solved = board
        for c in board.allCells where board[c].settable {
            if board[c].kind.isGate { solved[c].kind = .gateOpen } else { solved[c].rotation = solution[c.y * w + c.x] }
        }
        let f = solved.flow()
        // leaks count too: in the solution they are turned away from the water
        return board.allCells.filter { (f.wet.contains($0) || board[$0].kind == .leak) && board[$0].settable }
    }

    /// A counting tile on the intended path that can no longer reach its right position with the turns it has left.
    func offSolution(_ board: Board) -> Cell? {
        pathCells(board).first { c in
            let t = board[c]
            guard t.counted, !isRight(board, c) else { return false }
            let want = t.openings(solution[c.y * w + c.x])
            return !(1...max(1, t.count)).contains { $0 <= t.count && t.openings(t.rotation + $0) == want }
        }
    }

    /// "The tile is stuck": a counting tile has left the stored solution AND the board can no longer be won
    /// by any other route either (round 18: the stored solution is only one way; 74 of 308 verdicts were false).
    func jammed(_ board: Board) -> Cell? {
        guard let c = offSolution(board) else { return nil }
        // only a proven dead end is called one: when the search gives up, the game says nothing
        // (re-score of round 18: at least 3 boards the search could not finish were still winnable)
        return canStillWin(board) == false ? c : nil
    }

    /// Can the board still be won by any route? The stored solution is tried first. `nil` = search gave up.
    func canStillWin(_ board: Board, limit: Int = 20_000) -> Bool? {
        let like: [Set<Dir>] = board.allCells.map { cell in
            let t = board[cell]
            if t.kind.isGate { return Tile(kind: .gateOpen, rotation: t.rotation).openings() }
            return t.settable ? t.openings(solution[cell.y * w + cell.x]) : t.openings()
        }
        return board.solvable(limit: limit, prefer: like)
    }

    /// Goal counts by kind, for the goal bar.
    var goals: [(TileKind, Int)] {
        let b = board
        var out: [(TileKind, Int)] = []
        for k in [TileKind.pond, .garden, .honeyPot, .mill] {
            let n = b.allCells.filter { b[$0].kind == k }.count
            if n > 0 { out.append((k, n)) }
        }
        return out
    }
}

final class LevelStore {
    static let shared = LevelStore()
    let levels: [LevelDef]

    private struct File: Decodable { let levels: [LevelDef] }

    init(bundle: Bundle = .main) {
        if let url = bundle.url(forResource: "levels", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let f = try? JSONDecoder().decode(File.self, from: data) {
            levels = f.levels
        } else {
            levels = []
        }
    }

    /// The mechanic level n introduces (it is the first level that has it), if any.
    func introMechanic(_ n: Int) -> String? {
        guard n >= 1, n <= levels.count else { return nil }
        for m in levels[n - 1].mech ?? [] where levels.first(where: { ($0.mech ?? []).contains(m) })?.id == n {
            return m
        }
        return nil
    }

    /// Does level n (the one the player sees, repeats included) use this mechanic?
    func has(_ mech: String, _ n: Int) -> Bool { (level(n)?.mech ?? []).contains(mech) }

    /// Level n (1-based). Past the last one the late levels repeat, so the game never runs dry.
    func level(_ n: Int) -> LevelDef? {
        guard !levels.isEmpty else { return nil }
        if n <= levels.count { return levels[max(0, n - 1)] }
        let tail = min(60, levels.count)
        var d = levels[levels.count - tail + (n - levels.count - 1) % tail]
        d.id = n   // golden / boss / offers follow the level number the player sees
        return d
    }
}
