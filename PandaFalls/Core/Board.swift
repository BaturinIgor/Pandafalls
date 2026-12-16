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
    /// leaky channel (opens like a straight): if water reaches it the level can't be won, so turn it away
    case leak = "L"
    /// sluice gate (a straight that doesn't turn): closed blocks the water, a tap opens or closes it
    case gate = "g", gateOpen = "h"

    /// openings at rotation 0
    var baseOpenings: Set<Dir> {
        switch self {
        case .straight, .leak, .gateOpen: return [.left, .right]
        case .gate: return []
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
    var isGate: Bool { self == .gate || self == .gateOpen }
}

struct Tile: Equatable {
    var kind: TileKind
    var rotation: Int
    var fixed: Bool = false
    /// ice layers: each tap breaks one layer instead of turning the tile
    var ice: Int = 0
    /// fog hides the tile until water flows next to it (or it is tapped)
    var fog: Bool = false

    var turnable: Bool { kind.canTurn && !fixed }

    func openings(_ r: Int? = nil) -> Set<Dir> {
        let rr = r ?? rotation
        return Set(kind.baseOpenings.map { $0.turned(rr) })
    }

    /// Parses "c3", "s0!", "P0", "c1*" (1 ice layer), "t2**" (2 layers), "s0?" (fog).
    init?(code: Substring) {
        guard let k = code.first.flatMap({ TileKind(rawValue: $0) }) else { return nil }
        kind = k
        let rest = code.dropFirst()
        rotation = Int(rest.filter(\.isNumber)) ?? 0
        fixed = rest.contains("!")
        ice = rest.filter { $0 == "*" }.count
        fog = rest.contains("?")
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
        /// leak tiles the water reached: while any, the level is not won
        var leaking: Set<Cell> = []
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
                if nt.kind.isGoal { f.filled.insert(n) }
                else if nt.kind == .leak { f.wet.insert(n); f.leaking.insert(n) }   // drains, goes no further
                else { f.wet.insert(n); queue.append(n) }
            }
        }
        return f
    }

    var isSolved: Bool { let f = flow(); return Set(goalCells) == f.filled && f.leaking.isEmpty }

    /// A tap: breaks one ice layer, or turns the tile. Returns true if it turned.
    @discardableResult
    mutating func turn(_ c: Cell) -> Bool {
        guard inside(c), self[c].turnable else { return false }
        if self[c].fog { self[c].fog = false; return false }   // first tap only reveals
        if self[c].ice > 0 { self[c].ice -= 1; return false }
        if self[c].kind.isGate { self[c].kind = self[c].kind == .gate ? .gateOpen : .gate; return false }
        self[c].rotation = (self[c].rotation + 1) % 4
        return true
    }

    /// Boosters melt ice at once.
    mutating func melt(_ c: Cell) { if inside(c) { self[c].ice = 0; self[c].fog = false } }

    /// Fog lifts next to the water.
    mutating func liftFog(near wet: Set<Cell>) {
        for c in wet {
            for d in Dir.allCases {
                let n = Cell(y: c.y + d.dy, x: c.x + d.dx)
                if inside(n) && self[n].fog { self[n].fog = false }
            }
        }
    }
}
