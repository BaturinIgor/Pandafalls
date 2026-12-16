//
//  Board.swift
//  Tiles, rotations and the water flow. Pure logic, no UI (unit-tested).
//
//  Rotation r = clockwise quarter turns from the art. Art openings at r = 0:
//  straight L-R, corner L-B, T L-R-B, cross all, dead end L, spring L.
//

import Foundation

enum Dir: Int, CaseIterable {
    case top = 0, right, bottom, left

    var dy: Int { [-1, 0, 1, 0][rawValue] }
    var dx: Int { [0, 1, 0, -1][rawValue] }
    var opposite: Dir { Dir(rawValue: (rawValue + 2) % 4)! }
    /// clockwise by `n` quarter turns
    func turned(_ n: Int) -> Dir { Dir(rawValue: ((rawValue + n) % 4 + 4) % 4)! }
}

enum TileKind: Character {
    case straight = "s", corner = "c", tee = "t", cross = "x", end = "e"
    case spring = "S", pond = "P", garden = "G", rock = "R"

    /// openings at rotation 0
    var baseOpenings: Set<Dir> {
        switch self {
        case .straight: return [.left, .right]
        case .corner: return [.left, .bottom]
        case .tee: return [.left, .right, .bottom]
        case .cross: return [.left, .right, .top, .bottom]
        case .end, .spring: return [.left]
        case .pond, .garden: return Set(Dir.allCases)
        case .rock: return []
        }
    }

    var isGoal: Bool { self == .pond || self == .garden }
    /// springs, goals and rocks never turn
    var canTurn: Bool {
        switch self {
        case .spring, .pond, .garden, .rock: return false
        default: return true
        }
    }
    var isChannel: Bool { canTurn || self == .spring }
}

struct Tile: Equatable {
    var kind: TileKind
    var rotation: Int
    var fixed: Bool = false

    var turnable: Bool { kind.canTurn && !fixed }

    func openings(_ r: Int? = nil) -> Set<Dir> {
        let rr = r ?? rotation
        return Set(kind.baseOpenings.map { $0.turned(rr) })
    }

    /// Parses "c3", "s0!", "P0".
    init?(code: Substring) {
        guard let k = code.first.flatMap({ TileKind(rawValue: $0) }) else { return nil }
        kind = k
        let rest = code.dropFirst()
        rotation = Int(rest.filter(\.isNumber)) ?? 0
        fixed = rest.contains("!")
    }

    init(kind: TileKind, rotation: Int, fixed: Bool = false) {
        self.kind = kind; self.rotation = rotation; self.fixed = fixed
    }
}

struct Cell: Hashable { let y: Int; let x: Int }

struct Board: Equatable {
    let w: Int
    let h: Int
    var tiles: [Tile]

    subscript(_ c: Cell) -> Tile {
        get { tiles[c.y * w + c.x] }
        set { tiles[c.y * w + c.x] = newValue }
    }

    func inside(_ c: Cell) -> Bool { c.y >= 0 && c.y < h && c.x >= 0 && c.x < w }

    var allCells: [Cell] { (0..<h).flatMap { y in (0..<w).map { Cell(y: y, x: $0) } } }
    var goalCells: [Cell] { allCells.filter { self[$0].kind.isGoal } }

    /// Water spread from every spring. `wet` = channel tiles reached, `filled` = goals reached,
    /// `order` = distance (in tiles) from the spring, used to animate the water front.
    struct Flow: Equatable {
        var wet: Set<Cell> = []
        var filled: Set<Cell> = []
        var order: [Cell: Int] = [:]
    }

    func flow() -> Flow {
        var f = Flow()
        var queue: [Cell] = allCells.filter { self[$0].kind == .spring }
        for s in queue { f.wet.insert(s); f.order[s] = 0 }
        var i = 0
        while i < queue.count {
            let c = queue[i]; i += 1
            let t = self[c]
            if t.kind.isGoal { continue }
            for d in t.openings() {
                let n = Cell(y: c.y + d.dy, x: c.x + d.dx)
                guard inside(n), f.order[n] == nil else { continue }
                let nt = self[n]
                guard nt.openings().contains(d.opposite) else { continue }
                f.order[n] = (f.order[c] ?? 0) + 1
                if nt.kind.isGoal { f.filled.insert(n) } else { f.wet.insert(n); queue.append(n) }
            }
        }
        return f
    }

    var isSolved: Bool { Set(goalCells) == flow().filled }

    mutating func turn(_ c: Cell) {
        guard inside(c), self[c].turnable else { return }
        self[c].rotation = (self[c].rotation + 1) % 4
    }
}
