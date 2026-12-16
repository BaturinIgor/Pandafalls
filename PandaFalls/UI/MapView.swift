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
    static func spot(_ i: Int) -> CGPoint {
        let t = Double(i) / Double(perPage - 1)
        return CGPoint(x: 0.5 + 0.27 * sin(t * .pi * 2.6), y: 0.93 - t * 0.84)
    }

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 520)
            let first = page * Self.perPage + 1
            ZStack {
                Backdrop("bg_world_\(min(Island.count, page * Self.perPage / 24 + 1))")
                    .id(page / 3)
                    .transition(.opacity)
                VStack(spacing: 8) {
                    header(width: w - Theme.margin * 2, first: first)
                        .padding(.top, 4)
                    GeometryReader { pg in
                        ZStack {
                            ForEach(0..<Self.perPage, id: \.self) { i in
                                let p = Self.spot(i)
                                node(first + i)
                                    .position(x: p.x * pg.size.width, y: p.y * pg.size.height)
                            }
                        }
                        .id(page)
                        .transition(.opacity)
                    }
                    pager(width: w - Theme.margin * 2)
                        .padding(.bottom, 8)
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
            Button { Sound.shared.play(.tick); Router.shared.go(.home) } label: {
                Sprite("btn_back").frame(width: 52, height: 52)
            }
            .buttonStyle(PressStyle())
            Spacer(minLength: 0)
            ZStack {
                Stretch("plaque", cap: 0.3)
                GameText(L("levels_range", first, first + Self.perPage - 1), size: 18)
            }
            .frame(width: 210, height: 50)
            Spacer(minLength: 0)
            Color.clear.frame(width: 52, height: 52)
        }
        .frame(width: width)
    }

    private func pager(width: CGFloat) -> some View {
        let last = (player.save.level - 1) / Self.perPage
        return HStack(spacing: 24) {
            arrow(-1, ok: page > 0)
            ArtButton(art: "btn_green", title: L("play"), subtitle: L("level_n", player.save.level),
                      width: 190, height: 70) { open(player.save.level) }
            arrow(1, ok: page < last + 1)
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
            : "node_locked"
        Button { tap(n) } label: {
            VStack(spacing: -6) {
                ZStack {
                    Sprite(art)
                    if n <= cur { GameText("\(n)", size: 22) }
                }
                .frame(width: n == cur ? 78 : 64, height: n == cur ? 78 : 64)
                .saturation(n > cur ? 0 : 1)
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
                    Sprite("panda_master").frame(width: 58, height: 58).offset(y: -48)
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
        guard Player.shared.hasLives else { Router.shared.openLives("map"); return }
        if n < player.save.level { Track.log("replay_start", ["level": n, "best": player.save.best[String(n)] ?? 0]) }
        Router.shared.go(.level(n))
    }
}
