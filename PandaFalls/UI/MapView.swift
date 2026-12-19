//
//  MapView.swift
//  Level map: pages of 10 levels on a winding path over the world's sky (no scrolling; own arrows,
//  fade between pages). Finished levels show their best stars and can be replayed for more.
//

import SwiftUI

struct MapView: View {
    @ObservedObject private var player = Player.shared
    @State private var page = (Player.shared.save.level - 1) / MapView.perPage

    static let perPage = 10
    /// node centres on the page (0...1), first level at the bottom, winding up like a path
    /// Platform centres on Igor's map pictures (map_world_1…5, 756×1344), level 1 at the bottom.
    static let spots: [[CGPoint]] = [
        [CGPoint(x: 0.492, y: 0.841), CGPoint(x: 0.622, y: 0.748), CGPoint(x: 0.787, y: 0.662), CGPoint(x: 0.582, y: 0.588), CGPoint(x: 0.344, y: 0.543), CGPoint(x: 0.251, y: 0.458), CGPoint(x: 0.470, y: 0.398), CGPoint(x: 0.721, y: 0.346), CGPoint(x: 0.622, y: 0.257), CGPoint(x: 0.489, y: 0.190)],
        [CGPoint(x: 0.430, y: 0.841), CGPoint(x: 0.615, y: 0.766), CGPoint(x: 0.761, y: 0.685), CGPoint(x: 0.496, y: 0.629), CGPoint(x: 0.225, y: 0.573), CGPoint(x: 0.357, y: 0.487), CGPoint(x: 0.615, y: 0.428), CGPoint(x: 0.800, y: 0.353), CGPoint(x: 0.615, y: 0.286), CGPoint(x: 0.470, y: 0.190)],
        [CGPoint(x: 0.410, y: 0.844), CGPoint(x: 0.622, y: 0.770), CGPoint(x: 0.807, y: 0.699), CGPoint(x: 0.615, y: 0.625), CGPoint(x: 0.377, y: 0.565), CGPoint(x: 0.231, y: 0.487), CGPoint(x: 0.489, y: 0.428), CGPoint(x: 0.741, y: 0.365), CGPoint(x: 0.608, y: 0.294), CGPoint(x: 0.430, y: 0.219)],
        [CGPoint(x: 0.377, y: 0.826), CGPoint(x: 0.608, y: 0.755), CGPoint(x: 0.813, y: 0.681), CGPoint(x: 0.688, y: 0.606), CGPoint(x: 0.423, y: 0.562), CGPoint(x: 0.251, y: 0.487), CGPoint(x: 0.509, y: 0.417), CGPoint(x: 0.708, y: 0.350), CGPoint(x: 0.489, y: 0.290), CGPoint(x: 0.331, y: 0.223)],
        [CGPoint(x: 0.443, y: 0.837), CGPoint(x: 0.648, y: 0.763), CGPoint(x: 0.807, y: 0.681), CGPoint(x: 0.602, y: 0.614), CGPoint(x: 0.364, y: 0.573), CGPoint(x: 0.231, y: 0.495), CGPoint(x: 0.483, y: 0.432), CGPoint(x: 0.734, y: 0.376), CGPoint(x: 0.635, y: 0.298), CGPoint(x: 0.489, y: 0.216)]
    ]
    static let artSize = CGSize(width: 756, height: 1344)

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            let first = page * Self.perPage + 1
            let world = page % Self.spots.count
            ZStack {
                // the picture fills the whole screen; the level buttons stand on its stone platforms
                GeometryReader { full in
                    let s = max(full.size.width / Self.artSize.width, full.size.height / Self.artSize.height)
                    ZStack {
                        Backdrop("map_world_\(world + 1)")
                        // a few leaves drift across the sky on the wind (slow, endless, off in Low Power)
                        DriftingLeaves(size: full.size).allowsHitTesting(false)
                        ForEach(0..<Self.perPage, id: \.self) { i in
                            let p = Self.spots[world][i]
                            node(first + i)
                                .position(x: full.size.width / 2 + (p.x - 0.5) * Self.artSize.width * s,
                                          y: full.size.height / 2 + (p.y - 0.5) * Self.artSize.height * s - 14)
                        }
                    }
                    .id(page)
                    .transition(.opacity)
                }
                .ignoresSafeArea()
                VStack {
                    header(width: w - Theme.margin * 2, first: first)
                        .padding(.top, 4)
                    Spacer()
                }
                .frame(width: w)
                .frame(maxWidth: .infinity)
            }
            .animation(.easeInOut(duration: 0.3), value: page)
        }
        .onAppear { Sound.shared.music("home"); Track.log("map_open", ["page": page + 1]) }
    }

    private func header(width: CGFloat, first: Int) -> some View {
        HStack {
            // home is a house, page arrows are arrows: they never look alike
            Button { Sound.shared.play(.tick); Router.shared.go(.home) } label: {
                ZStack { Sprite("btn_round_brown"); Sprite("ic_home").padding(9) }
                    .frame(width: 52, height: 52)
            }
            .buttonStyle(PressStyle())
            Spacer(minLength: 0)
            arrow(-1, ok: page > 0)
            ZStack {
                Stretch("plaque", cap: 0.3)
                GameText(L("levels_range", first, first + Self.perPage - 1), size: 16)
            }
            .frame(width: 168, height: 50)
            arrow(1, ok: page < (player.save.level - 1) / Self.perPage + 1)
        }
        .frame(width: width)
    }

    private func arrow(_ d: Int, ok: Bool) -> some View {
        Button {
            guard ok else { Router.shared.say(L("map_later")); return }
            Sound.shared.play(.tick); page += d
        } label: {
            Sprite("btn_back").frame(width: 52, height: 52)
                .scaleEffect(x: d > 0 ? -1 : 1, y: 1)
                .saturation(ok ? 1 : 0).opacity(ok ? 1 : 0.5)
        }
        .buttonStyle(PressStyle())
    }

    @ViewBuilder
    private func node(_ n: Int) -> some View {
        let cur = player.save.level
        let done = n < cur
        let kind = LevelKind.of(n)
        let art = done ? (kind == .boss ? "node_boss" : "node_done")
            : n == cur ? (kind == .boss ? "node_boss" : "node_current")
            : (kind == .boss ? "node_boss_locked" : "node_locked")
        Button { tap(n) } label: {
            VStack(spacing: -6) {
                ZStack {
                    Sprite(art)
                    GameText("\(n)", size: n > cur ? 18 : 22).opacity(n > cur ? 0.8 : 1).offset(y: n > cur ? -4 : 0)
                }
                .frame(width: n == cur ? 78 : 64, height: n == cur ? 78 : 64)
                .saturation(n > cur && kind != .boss ? 0 : 1)
                if done {
                    let b = player.save.best[String(n)] ?? 0
                    HStack(spacing: 0) {
                        ForEach(1...3, id: \.self) { i in
                            Sprite(i <= b ? "star_gold_\(i)" : "star_empty_\(i)").frame(width: 20, height: 20)
                        }
                    }
                }
            }
            .overlay(alignment: .top) {
                if n == cur {
                    Sprite("panda_master").frame(width: 58, height: 58).bob(4, period: 1.3).offset(y: -48)
                }
            }
        }
        .buttonStyle(PressStyle())
        .modifier(Pulse(amount: 0.05, active: n == cur))
    }

    private func tap(_ n: Int) {
        Sound.shared.play(.tick)
        if n > player.save.level { Router.shared.say(L("map_locked", player.save.level)); return }
        open(n)
    }

    private func open(_ n: Int) {
        Player.shared.refillLives()
        guard Player.shared.hasLives else { Router.shared.openLives("map"); return }
        if n < player.save.level { Track.log("replay_start", ["level": n, "best": player.save.best[String(n)] ?? 0]) }
        Router.shared.go(.level(n))
    }
}

/// Three Gemini leaves crossing the map on the wind, each on its own slow path and timing.
/// repeatForever on an offset only: drawn by the render server, no per-frame body work.
struct DriftingLeaves: View {
    let size: CGSize
    @Environment(\.loopsOn) private var loopsOn
    @State private var go = false
    private let paths: [(art: String, y0: CGFloat, y1: CGFloat, dur: Double, delay: Double, spin: Double)] = [
        ("fx_leaf", 0.22, 0.42, 11, 0, 300),
        ("fx_leaf2", 0.55, 0.68, 14, 4, -260),
        ("fx_leaf", 0.75, 0.62, 12.5, 8, 220)
    ]
    var body: some View {
        ZStack {
            ForEach(0..<paths.count, id: \.self) { i in
                let p = paths[i]
                Sprite(p.art).frame(width: 30, height: 30)
                    .rotationEffect(.degrees(go ? p.spin : 0))
                    .position(x: go ? size.width + 40 : -40, y: size.height * (go ? p.y1 : p.y0))
                    .animation(go ? .linear(duration: p.dur).delay(p.delay).repeatForever(autoreverses: false) : nil, value: go)
            }
        }
        .frame(width: size.width, height: size.height)
        .opacity(go ? 0.9 : 0)
        .onAppear { run() }
        .onChange(of: loopsOn) { _ in run() }
    }
    private func run() {
        let on = loopsOn && !Motion.calm
        var t = Transaction(); t.disablesAnimations = !on
        withTransaction(t) { go = on }
    }
}
