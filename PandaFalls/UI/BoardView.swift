//
//  BoardView.swift
//  The level board: the island under the grid, the tiles, the water front, the hint hand.
//

import SwiftUI

/// The board island: the wide art for boards at least as wide as tall, the tall (3:4) art for
/// taller boards, so the tiles fill the plaza. `inner` = where the flat stone sits, measured on the art.
enum BoardArt {
    static func name(_ w: Int, _ h: Int) -> String {
        h > w && Art.image("board_island_tall") != nil ? "board_island_tall" : "board_island"
    }
    static func inner(_ name: String) -> CGRect {
        name == "board_island_tall" ? CGRect(x: 0.157, y: 0.109, width: 0.696, height: 0.680)
                                    : CGRect(x: 0.13, y: 0.115, width: 0.74, height: 0.695)
    }
    static func aspect(_ name: String) -> CGFloat { Art.aspect(name) }
}

struct BoardView: View {
    @ObservedObject var session: GameSession
    let size: CGSize   // space available for the whole island
    @State private var lastWet = 0
    /// bumps after 8 s without a move: the spring and the unfilled goals breathe once (where to start, where to go)
    @State private var nudge = 0
    @State private var nudgeAtMove = 0
    @Environment(\.loopsOn) private var loopsOn

    var body: some View {
        let b = session.board
        // The tiles are the game: they take the full width (16 pt margins) or the full
        // free height. The island art is then stretched so its plaza hugs the grid exactly (no empty
        // stone around the tiles); its grass and rock spill under the bars and off the screen sides.
        let art = BoardArt.name(b.w, b.h)
        let inner = BoardArt.inner(art)
        let tile = floor(min((size.width - 2 * Theme.margin) / CGFloat(b.w), (size.height - 8) / CGFloat(b.h)))
        let gridW = tile * CGFloat(b.w), gridH = tile * CGFloat(b.h)
        let pad = tile * 0.08
        let islandW = (gridW + pad * 2) / inner.width, islandH = (gridH + pad * 2) / inner.height
        let plazaDX = (inner.midX - 0.5) * islandW
        let plazaDY = (inner.midY - 0.5) * islandH

        ZStack {
            Sprite(art, stretch: true).frame(width: islandW, height: islandH)
                .offset(x: -plazaDX, y: -plazaDY)
                .allowsHitTesting(false)
            // one seamless paved floor under the whole grid: it never turns, only the channels do
            // a little wider than the grid, so the paving reaches the plaza's stone rim with no bare strip
            FloorPaving(tile: tile)
                .frame(width: gridW + tile * 0.3, height: gridH + tile * 0.3)
                .clipShape(RoundedRectangle(cornerRadius: tile * 0.12, style: .continuous))
                .allowsHitTesting(false)
            grid(tile: tile)
                .frame(width: gridW, height: gridH)
            // goal bursts and first-water sparkles live in one layer above every tile, so a burst
            // is never hidden under the neighbours to its right and below
            BoardFX(session: session, tile: tile)
                .frame(width: gridW, height: gridH)
                .allowsHitTesting(false)
            // win: the plaza overflows and a waterfall pours over its lower edge, in view
            // (the stretched island's own underside is hidden under the booster shelf)
            if session.state == .won {
                // a wide fall, under the column of the goal that filled last (kept inside the plaza)
                let fw = min(gridW * 0.4, 170)
                let col = CGFloat(session.lastFilled?.x ?? b.w / 2) + 0.5
                let fx = max(-(gridW - fw) / 2, min((gridW - fw) / 2, col * tile - gridW / 2))
                EdgeFall(width: fw, gold: LevelKind.of(session.def.id) == .golden)
                    .offset(x: fx, y: gridH / 2 - tile * 0.3)   // EdgeFall already drops itself by half its height
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size.width, height: size.height)
        .onChange(of: session.flow.wet.count) { n in
            // the water runs on into new channels: a soft bubbling, once per move
            if n > lastWet, session.state == .playing || session.state == .won {
                Sound.shared.play(.water, volume: 0.55)
            }
            lastWet = n
        }
        .onAppear { lastWet = session.flow.wet.count }
        .task(id: loopsOn) {
            // one short sleep loop, cancelled with the board (and restarted when popups come and go)
            TapCombo.reset()
            var lastNudge = Date()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard session.state == .playing, loopsOn, !Motion.calm, session.hint == nil else { continue }
                // at most 3 reminders per pause (8 s, then 16 s, then 32 s): an idle board must go quiet
                // (both numbers can be changed from Remote Config without a build)
                let after = Double(Nudge.afterSeconds)
                if TapCombo.idle < after { nudgeAtMove = nudge }    // a move started a new pause
                let since = nudge - nudgeAtMove
                if since < Nudge.perPause, TapCombo.idle >= after, Date().timeIntervalSince(lastNudge) >= after * pow(2, Double(since)) {
                    lastNudge = Date(); nudge += 1
                }
            }
        }
    }

    private func grid(tile: CGFloat) -> some View {
        let b = session.board
        return VStack(spacing: 0) {
            ForEach(0..<b.h, id: \.self) { y in
                HStack(spacing: 0) {
                    ForEach(0..<b.w, id: \.self) { x in
                        let c = Cell(y: y, x: x)
                        let k = b[c].kind
                        TileView(session: session, cell: c, size: tile,
                                 nudge: k == .spring || k.isTarget ? nudge : 0)
                    }
                }
            }
        }
    }
}

struct TileView: View {
    @ObservedObject var session: GameSession
    let cell: Cell
    let size: CGFloat
    var nudge = 0
    @State private var bump = false
    @State private var shake = false
    /// goal art pops when it fills; spring glows / goal art breathes when the player is idle.
    /// Only the goal's own picture scales: its inlets stay put, so no joint ever opens.
    @State private var pop = false
    @State private var popBoost: CGFloat = 0
    @State private var breathe = false

    var body: some View {
        let t = session.board[cell]
        let wet = session.flow.wet.contains(cell)
        let filled = session.flow.filled.contains(cell)
        let delay = Double(session.flow.order[cell] ?? 0) * 0.05
        let spin = session.spins[cell.y * session.board.w + cell.x]
        let golden = LevelKind.of(session.def.id) == .golden
        let honey = session.flow.honey.contains(cell)
        // capped arms in the art's own directions (board direction turned back by the tile's rotation)
        let localCaps = Self.caps(session.board, cell).map { $0.turned(-t.rotation) }

        ZStack {
            switch t.kind {
            case .spring:
                // round spring seen from above (art outlet points right): any turn looks right
                SourceSprite(gold: golden)
                    .rotationEffect(.degrees(Double(t.rotation + 2) * 90))
                    .brightness(breathe ? 0.12 : 0)
            case .pond:
                GoalInlets(session: session, cell: cell)
                ZStack {
                    Sprite("ov_pond_dry").opacity(golden && filled ? 0 : 1)
                    Sprite(golden ? "ov_pond_gold" : "ov_pond_wet").opacity(filled ? 1 : 0)
                        .scaleEffect(filled ? 1 : 0.6)
                        .animation(.easeOut(duration: 0.5).delay(delay), value: filled)
                }
                .scaleEffect(goalScale)
            case .garden:
                GoalInlets(session: session, cell: cell)
                ZStack {
                    Sprite("ov_garden")
                    Sprite("ov_flowers").opacity(filled ? 1 : 0)
                        .scaleEffect(filled ? 1 : 0.5)
                        .animation(.easeOut(duration: 0.55).delay(delay), value: filled)
                }
                .scaleEffect(goalScale)
            case .rock:
                // a boulder on the bare plaza: nothing flows through it
                Sprite("goal_rock").padding(6)
            case .mill:
                // the channels that come in end at a stone ring under the mill (they used to stop at a cut)
                if Art.image("mill_ring") != nil {
                    GoalInlets(session: session, cell: cell)
                    Sprite("mill_ring").frame(width: size * 0.94, height: size * 0.94)
                }
                MillSprite(on: filled, size: size)
            case .hive:
                HiveSprite(rotation: t.rotation, size: size)
            case .honeyPot:
                // own honey-pot art: empty honeycomb bowl, then the same bowl full of honey (cross-fade)
                GoalInlets(session: session, cell: cell)
                ZStack {
                    Sprite("ov_honeypot_dry")
                    Sprite("ov_honeypot_full").opacity(filled ? 1 : 0)
                        .scaleEffect(filled ? 1 : 0.92)
                        .animation(.easeOut(duration: 0.5).delay(delay), value: filled)
                }
                .scaleEffect(goalScale)
            default:
                ZStack {
                    ZStack {
                        // the channel alone (transparent around it) on the shared floor
                        Sprite("ch_dry_" + art(t.kind))
                        Sprite((honey ? "ch_honey_" : golden ? "ch_gold_" : "ch_wet_") + art(t.kind))
                            .opacity(wet ? 1 : 0)
                            .animation(.easeOut(duration: 0.18).delay(wet ? delay : 0), value: wet)
                        if wet {
                            // a soft glint runs along the wet path, cell after cell (no jumps)
                            WaterGlint(name: (honey ? "ch_honeywater_" : golden ? "ch_goldwater_" : "ch_water_") + art(t.kind),
                                       delay: delay * 2.4)
                        }
                    }
                    // an arm that meets nothing ends in a rounded stone end, not a flat cut. The ends live in
                    // the tile's own (turning) layer, so they turn with it. The end starts at 0.72 of the tile
                    // (past any bend) and the arm under it is cut from 0.75: the two overlap by 8 px of the
                    // very same pixels, so no hairline shows at the joint. No fade: the arm is cut in the
                    // same frame its end appears, the floor never blinks through.
                    .modifier(CapCut(caps: localCaps, size: size))
                    ForEach(localCaps, id: \.self) { d in
                        ZStack {
                            Sprite("ch_cap_dry")
                            Sprite(honey ? "ch_cap_honey" : golden ? "ch_cap_gold" : "ch_cap_wet").opacity(wet ? 1 : 0)
                                .animation(.easeOut(duration: 0.18).delay(wet ? delay : 0), value: wet)
                        }
                        .rotationEffect(.degrees(Double(d.rawValue - 1) * 90))
                    }
                    if t.kind.isGate, Art.image("ov_gate_shut") != nil {
                        // shut: the board stands across the channel; open: swung aside, the channel is free
                        ZStack {
                            Sprite("ov_gate_shut").opacity(t.kind == .gate ? 1 : 0)
                            Sprite("ov_gate_free").opacity(t.kind == .gateOpen ? 1 : 0)
                        }
                        .animation(.easeInOut(duration: 0.18), value: t.kind == .gate)
                    }
                }
                // 1.5 % larger: neighbouring channels overlap by a hair, no light seam across the water
                .scaleEffect(1.015)
                .rotationEffect(.degrees(Double(spin) * 90))
                // a springy quarter turn: it overshoots a hair and settles (a snappy "click" feel);
                // with Reduce Motion a plain turn
                .animation(Motion.still ? .easeInOut(duration: 0.22) : .spring(response: 0.28, dampingFraction: 0.62), value: spin)
            }
            if t.ice > 0 {
                // ice sits on top and does not turn; every tap breaks a layer
                ZStack {
                    // one layer: clear ice (the pipe reads through it); two: a thick frosted slab
                    Sprite(t.ice > 1 ? "ov_ice_slab_2" : "ov_ice_clear").opacity(t.ice > 1 ? 0.62 : 1)
                    if t.ice > 1 {
                        ZStack { Sprite("count_badge"); GameText("\(t.ice)", size: max(12, size * 0.2)) }
                            .frame(width: size * 0.36, height: size * 0.36)
                            .offset(x: size * 0.3, y: size * 0.3)
                    }
                }
                .transition(.opacity)
            }
            if session.flow.leaking.contains(cell) || session.flow.mixed.contains(cell) {
                LeakDrip(size: size)
            }
            if t.fog {
                Sprite("ov_fog").scaleEffect(1.12).transition(.opacity)
            }
            if t.fixed {
                // brass corner brackets and a padlock: this tile cannot be turned
                Sprite("ov_bolted_v2")
            }
            if t.counted {
                // counting tile: the turns it has left sit on top and do not turn with the channel;
                // out of turns it wears the same lock as a fixed tile
                CountMark(count: t.count, size: size, openings: t.openings())
                    .id("\(t.count)-\(t.rotation % 4)")
                    .transition(.opacity)
            }
            if session.hint == cell {
                HintMark(size: size)
            }
        }
        .frame(width: size, height: size)
        .animation(.easeOut(duration: 0.35), value: t.ice)
        .animation(.easeOut(duration: 0.2), value: t.count)
        .animation(.easeOut(duration: 0.6), value: t.fog)
        .offset(x: shake ? 3 : 0)
        .scaleEffect(bump ? 0.96 : 1)   // a soft press, the board never jumps
        .contentShape(Rectangle())
        .onTapGesture {
            guard session.state == .playing else { return }
            guard t.turnable || t.fog else {
                guard t.fixed || t.stuck else { return }   // springs, goals, rocks: nothing to say
                if t.stuck { Router.shared.say(L("no_turns")) }
                // a locked tile answers: a small shake and a soft tick, never silence
                Haptic.tap()
                Sound.shared.play(.tick, volume: 0.5)
                // an odd count ends on the far side; the way back is animated too (no 3 pt jump, round 18)
                withAnimation(.easeInOut(duration: 0.05).repeatCount(5, autoreverses: true)) { shake = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                    withAnimation(.easeOut(duration: 0.06)) { shake = false }
                }
                return
            }
            Haptic.tap()
            TapCombo.touch()
            if !Motion.still {
                withAnimation(.easeOut(duration: 0.07)) { bump = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.45)) { bump = false }
                }
            }
            let before = session.flow.wet.count
            let (fogged, iced, gate) = (t.fog, t.ice > 0, t.kind.isGate)
            session.tap(cell)
            // each mechanic answers in its own voice: fog puffs away, ice cracks, a gate knocks
            if fogged {
                Sound.shared.play(.poof, volume: 0.7)
            } else if iced {
                Sound.shared.play(.ice, volume: 0.55)
                if !Motion.still {
                    withAnimation(.easeInOut(duration: 0.04).repeatCount(3, autoreverses: true)) { shake = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        withAnimation(.easeOut(duration: 0.05)) { shake = false }
                    }
                }
            } else if gate {
                Sound.shared.play(.gate, volume: 0.6)
            } else {
                // the click climbs a note only when this turn sent the water further
                Sound.shared.play(.turn, volume: 0.6, step: TapCombo.next(gained: session.flow.wet.count > before))
            }
        }
        .onChange(of: filled) { f in
            guard f else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                // the water may have been turned away again in the meantime: celebrate only a goal still full
                guard session.flow.filled.contains(cell) else { return }
                // the goals answer in a rising row: each next one a note higher and a little bigger
                let mine = session.flow.order[cell] ?? 0
                let k = min(3, session.flow.filled.filter { (session.flow.order[$0] ?? 0) < mine }.count)
                popBoost = CGFloat(k) * 0.04
                if t.kind == .honeyPot { Sound.shared.play(.honey, volume: 0.8) } else { Sound.shared.play(.fill, step: k) }
                Haptic.thud()
                guard !Motion.still else { return }
                withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { pop = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) { pop = false }
                }
            }
        }
        .onChange(of: nudge) { _ in
            // idle reminder: the spring glows and the goals still waiting for water breathe
            guard t.kind == .spring || (t.kind.isTarget && !filled) else { return }
            // odd count: the loop ends where the value is, then eases back (no snap)
            withAnimation(.easeInOut(duration: 0.35).repeatCount(3, autoreverses: true)) { breathe = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
                withAnimation(.easeInOut(duration: 0.35)) { breathe = false }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Ax.tile(t, wet: wet, filled: filled))
        .accessibilityAddTraits(t.turnable || t.fog ? .isButton : [])
    }

    /// only the goal's own picture pops / breathes (its inlets stay joined to the channels)
    private var goalScale: CGFloat { pop ? 1.10 + popBoost : breathe ? 1.07 : 1 }

    private func art(_ k: TileKind) -> String {
        switch k {
        case .straight: return "straight"
        // prompt 309: the gate is its own overlay (big posts and a board); under an open one the channel is plain
        case .gateOpen: return Art.image("ov_gate_free") != nil ? "straight" : "gateup"
        case .gate: return "gate"
        case .leak: return "leak"
        case .corner: return "corner"
        case .tee: return "t"
        case .cross: return "cross"
        default: return "end"
        }
    }

    /// Arms of a plain channel that meet nothing (board edge, a closed side, a rock). A fogged
    /// neighbour is unknown, so its side is never capped (no peeking through the fog).
    static func caps(_ b: Board, _ c: Cell) -> [Dir] {
        let t = b[c]
        guard [.straight, .corner, .tee, .cross, .end, .leak, .gate, .gateOpen].contains(t.kind), !t.fog else { return [] }
        return Dir.allCases.filter { d in
            guard arms(t).contains(d) else { return false }
            let n = Cell(y: c.y + d.dy, x: c.x + d.dx)
            guard b.inside(n) else { return true }
            return !b[n].fog && !arms(b[n]).contains(d.opposite)
        }
    }

    /// The arms a tile shows. A closed gate lets no water through but its channel still has two arms.
    static func arms(_ t: Tile) -> Set<Dir> {
        t.kind == .gate ? Tile(kind: .gateOpen, rotation: t.rotation).openings() : t.openings()
    }
}

/// The turns a counting tile has left. Art `ov_count_1…3` (a brass bracket with gems) when it is in
/// the bundle; until then the number on the game's own round badge. At zero: the lock of a fixed tile.
struct CountMark: View {
    let count: Int
    let size: CGFloat
    /// where the channel opens right now: the mark goes to a corner the channel does not use
    var openings: Set<Dir> = []

    /// quarter turns clockwise from the art's own corner (top right): the first corner whose two sides are
    /// both closed, else one with its top or bottom side closed (round 18: the mark lay on the channel)
    private var corner: Int {
        let sides: [(Dir, Dir)] = [(.top, .right), (.right, .bottom), (.bottom, .left), (.left, .top)]
        if let k = sides.firstIndex(where: { !openings.contains($0.0) && !openings.contains($0.1) }) { return k }
        if let k = sides.firstIndex(where: { !openings.contains($0.0) || !openings.contains($0.1) }) { return k }
        return 0
    }

    var body: some View {
        if Art.image("ov_count_1") != nil {
            // the brass corner with its medallion; the number of turns left is written on it (the drawn drops
            // are too small to count on a phone). At zero the number is grey: it will not turn any more.
            let k = corner
            // prompt 307: a corner with an EMPTY medallion made for the number (the old one carried drops)
            let framed = Art.image("ov_count_frame") != nil
            let scale: CGFloat = framed ? 0.85 : 1.2
            let anchors: [UnitPoint] = [.topTrailing, .bottomTrailing, .bottomLeading, .topLeading]
            // the medallion's centre in the art, from the art's own corner
            let dx = (framed ? 0.316 : 0.22) * scale * size, dy = (framed ? 0.317 : 0.215) * scale * size
            let spots: [CGPoint] = [CGPoint(x: size - dx, y: dy), CGPoint(x: size - dy, y: size - dx),
                                    CGPoint(x: dx, y: size - dy), CGPoint(x: dy, y: dx)]
            ZStack {
                Sprite(framed ? "ov_count_frame" : "ov_count_\(max(1, min(3, count)))")
                    .saturation(count > 0 ? 1 : 0.25)
                    .rotationEffect(.degrees(Double(k) * 90))
                    .scaleEffect(scale, anchor: anchors[k])
                GameText("\(max(0, count))", size: max(13, size * 0.24),
                         color: count > 0 ? Theme.cream : Color(white: 0.78))
                    .position(spots[k])
            }
            .frame(width: size, height: size)
        } else {
            ZStack { Sprite("count_badge"); GameText("\(count)", size: max(12, size * 0.2)) }
                .frame(width: size * 0.36, height: size * 0.36)
                .offset(x: size * 0.3, y: -size * 0.3)
        }
    }
}

/// One layer above the whole grid for the short celebrations: a sparkle the FIRST time water
/// reaches a channel this level (never on a leak), and the ring / sparkles / drops of a goal
/// that fills. Each effect re-checks at its start that the water is still there.
struct BoardFX: View {
    @ObservedObject var session: GameSession
    let tile: CGFloat
    struct Item: Identifiable { let id = UUID(); let cell: Cell; let delay: Double; let goal: Bool }
    @State private var items: [Item] = []
    @State private var lastWet: Set<Cell> = []
    @State private var lastFilled: Set<Cell> = []
    @State private var seen: Set<Cell> = []

    var body: some View {
        let golden = LevelKind.of(session.def.id) == .golden
        ZStack {
            ForEach(items) { it in
                FXBurst(goal: it.goal,
                        drop: golden || session.board[it.cell].kind == .honeyPot ? "cf_spark" : "cf_drop",
                        size: tile, delay: it.delay,
                        valid: { it.goal ? session.flow.filled.contains(it.cell) : session.flow.wet.contains(it.cell) },
                        done: { items.removeAll { $0.id == it.id } })
                    .position(x: (CGFloat(it.cell.x) + 0.5) * tile, y: (CGFloat(it.cell.y) + 0.5) * tile)
            }
        }
        .onAppear { lastWet = session.flow.wet; lastFilled = session.flow.filled; seen = session.flow.wet }
        .onChange(of: session.flow.wet) { w in
            defer { lastWet = w }
            guard session.state == .playing || session.state == .won, !Motion.still else { return }
            let b = session.board
            let fresh = w.subtracting(lastWet).subtracting(seen).filter {
                !b[$0].kind.isTarget && b[$0].kind != .spring && !session.flow.leaking.contains($0)
            }
            seen.formUnion(fresh)
            for c in fresh { items.append(Item(cell: c, delay: Double(session.flow.order[c] ?? 0) * 0.05, goal: false)) }
        }
        .onChange(of: session.flow.filled) { f in
            defer { lastFilled = f }
            guard session.state == .playing || session.state == .won else { return }
            for c in f.subtracting(lastFilled) {
                items.append(Item(cell: c, delay: Double(session.flow.order[c] ?? 0) * 0.05, goal: true))
            }
        }
        .onChange(of: session.state) { s in
            // the win: once the water has reached the last goal a wave of sparkles runs down the
            // whole waterway, from the spring to the goals (one sparkle per channel, 0.03 s apart)
            guard s == .won, Juice.shows, !Motion.still else { return }
            let b = session.board, f = session.flow
            let arrive = Double(b.goalCells.compactMap { f.order[$0] }.max() ?? 0) * 0.05 + 0.55
            for c in f.wet where !b[c].kind.isTarget && !f.leaking.contains(c) {
                items.append(Item(cell: c, delay: arrive + Double(f.order[c] ?? 0) * 0.03, goal: false))
            }
        }
    }
}

/// One celebration: a sparkle (channel) or ring + sparkles + drops (goal). Waits its turn in the
/// flow order, skips itself if the water is gone by then, removes itself when finished.
struct FXBurst: View {
    let goal: Bool
    let drop: String
    let size: CGFloat
    let delay: Double
    let valid: () -> Bool
    let done: () -> Void
    @State private var t: CGFloat = 0
    @State private var on = false

    var body: some View {
        ZStack {
            if goal {
                Sprite("fx_ring").frame(width: size, height: size).scaleEffect(0.5 + t * 1.6)
                if !Motion.still {
                    ForEach(0..<6, id: \.self) { i in
                        let a = Double(i) / 6 * 2 * .pi
                        Sprite("fx_sparkle_a").frame(width: size * 0.25, height: size * 0.32)
                            .offset(x: CGFloat(cos(a)) * size * t, y: CGFloat(sin(a)) * size * t)
                    }
                    ForEach(0..<5, id: \.self) { i in
                        let dx = CGFloat(i - 2) * 0.32
                        Sprite(drop).frame(width: size * 0.16, height: size * 0.2)
                            .modifier(SplashArc(t: t, dx: dx * size, up: (1.0 - CGFloat(abs(i - 2)) * 0.18) * size,
                                                fall: size * 0.25))
                    }
                }
            } else {
                Sprite("fx_sparkle_b")
                    .frame(width: size * 0.42, height: size * 0.5)
                    .scaleEffect(0.3 + t * 0.8)
                    .rotationEffect(.degrees(Double(t) * 70))
            }
        }
        .opacity(Double(1 - t))
        .opacity(on ? 1 : 0)
        .onAppear {
            let length = goal ? 0.8 : 0.45
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard valid() else { done(); return }
                on = true
                withAnimation(.easeOut(duration: length)) { t = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + length + 0.05) { done() }
            }
        }
    }
}

/// A drop thrown out of a goal: flies sideways, up and back down (a real arc, animated per frame).
struct SplashArc: ViewModifier, Animatable {
    var t: CGFloat
    let dx: CGFloat
    let up: CGFloat
    let fall: CGFloat
    var animatableData: CGFloat { get { t } set { t = newValue } }
    func body(content: Content) -> some View {
        content.offset(x: dx * t, y: -up * sin(t * .pi) + fall * t)
    }
}

/// Spring: the Gemini gushing-water frames, cross-faded slowly so the source flows instead of jumping.
struct SourceSprite: View {
    var gold = false
    @Environment(\.loopsOn) private var loopsOn
    @ObservedObject private var motion = MotionWatch.shared
    @State private var a = false
    var body: some View {
        ZStack {
            Sprite(gold ? "source_round_gold" : "source_round")
            // the pool shimmers, breathing slowly
            Sprite(gold ? "source_round_gold" : "source_round").brightness(0.08).opacity(a ? 0.35 : 0)
        }
        .task(id: loopsOn && !motion.calm) { await IdleBurst.run(loopsOn: loopsOn, half: 0.9, beats: 3, rest: 3) { a = $0 } }
    }
}

/// Goal tiles: a stone inlet runs from every neighbour whose channel opens into the goal,
/// so the water visibly arrives instead of stopping at the tile edge. Wet once the flow reaches it.
struct GoalInlets: View {
    @ObservedObject var session: GameSession
    let cell: Cell
    var body: some View {
        let b = session.board
        ZStack {
            ForEach(Dir.allCases, id: \.rawValue) { d in
                let n = Cell(y: cell.y + d.dy, x: cell.x + d.dx)
                if b.inside(n), b[n].openings().contains(d.opposite), !b[n].kind.isTarget {
                    let wet = session.flow.wet.contains(n)
                    // art enters from the left edge; left = 0°, top = 90°, right = 180°, bottom = 270°
                    let deg = Double((d.rawValue + 1) % 4) * 90
                    ZStack {
                        Sprite("ov_inlet_dry")
                        // the liquid matches the channel that feeds it: water, gold (golden level) or honey
                        Sprite(session.flow.honey.contains(n) ? "ov_inlet_honey"
                               : LevelKind.of(session.def.id) == .golden ? "ov_inlet_gold" : "ov_inlet_wet")
                            .opacity(wet ? 1 : 0)
                            .animation(.easeOut(duration: 0.4), value: wet)
                    }
                    .scaleEffect(1.015)
                    .rotationEffect(.degrees(deg))
                }
            }
        }
    }
}

/// Compass hint: golden dashed frame + tapping hand.
struct HintMark: View {
    let size: CGFloat
    var body: some View {
        ZStack {
            Sprite("ov_hint_frame").pulse(0.08)
            PawTap(size: size)
        }
        .allowsHitTesting(false)
    }
}

/// Water dripping out of a leaky pipe that the flow reached (Gemini tear drops, moved by code).
struct LeakDrip: View {
    let size: CGFloat
    @Environment(\.loopsOn) private var loopsOn
    @ObservedObject private var motion = MotionWatch.shared
    @State private var t = [false, false, false]
    /// the spray out of the crack (three Gemini moments, cross-faded): 0 none, 1…3
    @State private var spray = 0
    private var hasSpray: Bool { Art.image("fx_leak_spray_1") != nil }
    var body: some View {
        if hasSpray { sprayBody } else { drops }
    }

    private var sprayBody: some View {
        ZStack {
            ForEach(1...3, id: \.self) { n in
                Sprite("fx_leak_spray_\(n)").opacity(spray == n ? 1 : 0)
            }
        }
        // the crack sits at (0.5, 0.81) of the picture: put it on the middle of the tile
        .frame(width: size * 0.95, height: size * 0.95)
        .offset(y: -size * 0.95 * 0.31)
        .allowsHitTesting(false)
        // a squirt, a splash, a puddle, then rest; with Reduce Motion / Low Power the puddle just lies there
        .task(id: loopsOn && !motion.calm) {
            guard loopsOn, !motion.calm else { spray = 3; return }
            while !Task.isCancelled {
                for (n, hold) in [(1, 0.28), (2, 0.36), (3, 0.9)] {
                    withAnimation(.easeInOut(duration: 0.18)) { spray = n }
                    try? await Task.sleep(nanoseconds: UInt64(hold * 1_000_000_000))
                    if Task.isCancelled { return }
                }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
            }
        }
    }

    private var drops: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Sprite(["fx_tear_a", "fx_tear_b", "fx_tear_c"][i])
                    .frame(width: size * 0.2, height: size * 0.28)
                    .offset(x: CGFloat(i - 1) * size * 0.22, y: t[i] ? size * 0.55 : size * 0.1)
                    .opacity(t[i] ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        // drops fall in short runs (three drops, 1.5 s of rest), never as an endless loop;
        // with Reduce Motion / Low Power the drops simply hang under the crack
        .task(id: loopsOn && !motion.calm) {
            func rest() { var tr = Transaction(); tr.disablesAnimations = true; withTransaction(tr) { t = [false, false, false] } }
            rest()
            guard loopsOn, !motion.calm else { return }
            while !Task.isCancelled {
                for i in 0..<3 { withAnimation(.easeIn(duration: 0.8).delay(Double(i) * 0.25)) { t[i] = true } }
                try? await Task.sleep(nanoseconds: 1_400_000_000)
                if Task.isCancelled { return }
                rest()
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
        }
    }
}


/// The signature win moment: a waterfall pours off the island's edge. Two Gemini frames swap
/// (the water shimmers), the stream is revealed top-down, the foam at the bottom bounces.
struct EdgeFall: View {
    let width: CGFloat
    var gold = false
    @State private var reveal: CGFloat = 0
    @State private var shimmer = false
    @State private var slide: CGFloat = 0
    @State private var slid = false

    var body: some View {
        let h = width * 512 / 297
        let name = gold ? "fall_gold_" : "fall_edge_"
        ZStack(alignment: .top) {
            // the two Gemini frames cross-fade (the water shimmers, nothing jumps)
            ZStack {
                Sprite(name + "0")
                Sprite(name + "1").opacity(shimmer ? 1 : 0)
            }
            .frame(width: width, height: h)
            .mask(alignment: .top) { Rectangle().frame(width: width * 1.2, height: h * reveal) }
            // the panda rides a leaf down the waterfall
            Sprite("panda_slide")
                .frame(width: width * 1.5, height: width * 1.5)
                .offset(x: width * 0.15, y: -width * 0.4 + slide * h * 0.85)
                .opacity(slide > 0 && !slid ? 1 : 0)
        }
        .frame(width: width, height: h, alignment: .top)
        .offset(y: h / 2)
        .onAppear {
            // a few shimmers while the panda slides, then the water rests (no endless loop under the popup)
            if !Motion.calm { withAnimation(.easeInOut(duration: 0.45).repeatCount(7, autoreverses: true)) { shimmer = true } }
            withAnimation(.easeIn(duration: 0.7).delay(0.25)) { reveal = 1 }
            withAnimation(.easeIn(duration: 1.6).delay(0.6)) { slide = 1 }
            // the panda has reached the pond: fade it out instead of leaving it hanging
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { withAnimation(.easeOut(duration: 0.3)) { slid = true } }
        }
    }
}

/// The water-only layer of a wet tile, brightened, fading in and out slowly. Each cell starts
/// a little later along the flow order, so a gentle glint travels down the whole channel.
struct WaterGlint: View {
    let name: String
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.loopsOn) private var loopsOn
    @State private var on = false
    var body: some View {
        // a few soft pulses when the water arrives, then it rests lit: no endless redraw on every tile
        Sprite(name)
            .opacity(on ? 0.35 : 0)
            .onAppear {
                guard !still, loopsOn, !Motion.calm else { on = true; return }
                withAnimation(.easeInOut(duration: 1.3).repeatCount(5, autoreverses: true).delay(delay)) { on = true }
            }
    }
}

/// The panda's paw taps the tile: Gemini "point" and "tap" frames cross-faded with a small press.
struct PawTap: View {
    let size: CGFloat
    @Environment(\.loopsOn) private var loopsOn
    @State private var down = false
    var body: some View {
        ZStack {
            Sprite("paw_point").opacity(down ? 0 : 1)
            Sprite("paw_tap").opacity(down ? 1 : 0)
        }
        .frame(width: size * 0.95, height: size * 0.95)
        // the pad of the pointing toe sits on the middle of the tile
        .offset(x: size * 0.06, y: (down ? -0.36 : -0.44) * size)
        .allowsHitTesting(false)
        // three taps, 2.5 s of rest, again (never an endless loop). With Reduce Motion the paw
        // simply points: the picture alone is the instruction. Low Power keeps the taps: they teach.
        .task(id: loopsOn && !UIAccessibility.isReduceMotionEnabled) {
            var tr = Transaction(); tr.disablesAnimations = true
            withTransaction(tr) { down = false }
            guard loopsOn, !UIAccessibility.isReduceMotionEnabled else { return }
            while !Task.isCancelled {
                // 5 half-beats: down-up-down-up-down, then it lifts
                withAnimation(.easeInOut(duration: 0.4).repeatCount(5, autoreverses: true)) { down = true }
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                if Task.isCancelled { return }
                withAnimation(.easeInOut(duration: 0.4)) { down = false }
                try? await Task.sleep(nanoseconds: 2_900_000_000)
            }
        }
    }
}

/// Windmill on the board: Gemini body + blades; the blades turn while water runs through it.
struct MillSprite: View {
    let on: Bool
    let size: CGFloat
    @State private var angle: Double = 0
    var body: some View {
        ZStack {
            Sprite("windmill_body").frame(width: size * 0.62, height: size * 0.84).offset(y: size * 0.04)
            Sprite("windmill_blades").frame(width: size * 0.9, height: size * 0.9)
                .rotationEffect(.degrees(angle))
                .offset(y: -size * 0.16)
        }
        .onChange(of: on) { v in
            // a few turns when the water arrives, then a slow idle spin (not an endless fast loop)
            if v { withAnimation(.easeOut(duration: 2.4)) { angle += 720 } }
        }
        .onAppear { if on { angle = 0 } }
    }
}

/// Beehive spring. Uses the Gemini hive tile when it is in the art set; until then a honey-filled
/// dead-end channel (shows which way the honey leaves) with the honey drop on it.
struct HiveSprite: View {
    let rotation: Int
    let size: CGFloat
    var body: some View {
        if Art.image("hive_source") != nil {
            Sprite("hive_source").rotationEffect(.degrees(Double(rotation + 1) * 90))
        } else {
            ZStack {
                Sprite("ch_gold_end").rotationEffect(.degrees(Double(rotation) * 90))
                Sprite("goal_honey").frame(width: size * 0.34, height: size * 0.48)
            }
        }
    }
}

/// The plaza floor: Igor's seamless paving texture repeated, about 2.5 tiles per texture.
struct FloorPaving: View {
    let tile: CGFloat
    var body: some View {
        if let i = Art.image("floor_paving") {
            Rectangle().fill(ImagePaint(image: Image(uiImage: i), scale: tile * 2.5 / max(1, i.size.width)))
        } else {
            Color.clear
        }
    }
}

/// Cuts the last part (from 0.75 of the tile) of each capped arm, in the art's own directions.
/// No mask at all on tiles without an end (no extra render pass).
struct CapCut: ViewModifier {
    let caps: [Dir]
    let size: CGFloat
    func body(content: Content) -> some View {
        if caps.isEmpty {
            content
        } else {
            content.mask {
                ZStack {
                    Rectangle().frame(width: size * 1.1, height: size * 1.1)
                    ForEach(caps, id: \.self) { d in
                        Rectangle().frame(width: size * 0.32, height: size * 0.38)
                            .offset(x: size * 0.41).rotationEffect(.degrees(Double(d.rawValue - 1) * 90))
                            .blendMode(.destinationOut)
                    }
                }
                .compositingGroup()
            }
        }
    }
}
