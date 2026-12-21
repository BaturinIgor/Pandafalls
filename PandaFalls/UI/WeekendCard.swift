//
//  WeekendCard.swift
//  The weekend event (Core/Weekend.swift) on screen: a home side card with the event's sign, name
//  and a countdown, the popup that explains it, and the second "remind you?" popup of the
//  expedition. Everything is put together from art that is already in Resources/Art.
//

import SwiftUI

enum WeekendArt {
    /// the event's sign: the thing that is doubled or free (existing currency and booster art)
    static func icon(_ kind: WeekendEvent.Kind, save: PlayerSave) -> String {
        switch kind {
        case .shellsX2: return Expedition.theme(save).currencyM
        case .coinsX2: return "cur_coins"
        case .freeCompass: return "bst_compass"
        }
    }
}

/// A countdown as H:MM:SS (the same in every language). Every character stands in its own cell of
/// a fixed width, so the digits do not shift as they change, and the box around them always has
/// the same size: room for three hour digits (a whole week is 168 h).
struct Countdown: View {
    let seconds: Int
    var size: CGFloat = 13

    var body: some View {
        let t = max(0, seconds)
        let text = "\(min(999, t / 3600)):" + String(format: "%02d:%02d", t % 3600 / 60, t % 60)
        HStack(spacing: 0) {
            ForEach(Array(Array(text).enumerated()), id: \.offset) { _, ch in
                // its own size inside the cell: a glyph is never squeezed or cut
                GameText(String(ch), size: size)
                    .fixedSize()
                    .frame(width: size * (ch == ":" ? Self.colon : Self.digit))
            }
        }
        .frame(width: Self.width(size))
    }

    private static let digit: CGFloat = 0.68
    private static let colon: CGFloat = 0.36
    /// 7 digit cells and 2 colons
    static func width(_ size: CGFloat) -> CGFloat { size * (digit * 7 + colon * 2) }
}

/// Home side card of the weekend event: bright while it runs (time left), grey between two
/// weekends (time until it starts, and the popup says so). Nothing is shown only when no event is
/// set in Remote Config at all.
struct WeekendCard: View {
    @ObservedObject private var player = Player.shared
    @State private var now = Date()

    var body: some View {
        Group {
            if let e = Weekend.event {
                card(e)
                    .task {
                        // one sleep loop that lives and dies with the card (a Timer kept in the view
                        // would start over on every redraw of home, and home redraws every second
                        // while lives refill)
                        var ticks = 0
                        while !Task.isCancelled {
                            let t = Date()
                            now = t
                            if ticks % 30 == 0 { Weekend.track(now: t) }
                            ticks += 1
                            try? await Task.sleep(nanoseconds: 1_000_000_000)
                        }
                    }
            }
        }
    }

    private func card(_ e: WeekendEvent) -> some View {
        let on = e.active(now)
        let until = on ? e.end(after: now) : e.start(after: now)
        return Button {
            Sound.shared.play(.tick)
            Track.log("event_open", ["event": "weekend_" + e.kind.rawValue, "active": on ? 1 : 0])
            withAnimation(.easeInOut(duration: 0.25)) { Router.shared.weekend = e }
        } label: {
            VStack(spacing: 12) {
                ZStack(alignment: .bottom) {
                    Sprite("event_card").frame(width: 76, height: 92)
                    // the sign of the event over the card's picture
                    Sprite(WeekendArt.icon(e.kind, save: player.save))
                        .frame(width: 46, height: 46)
                        .offset(y: -34)
                    ZStack {
                        Stretch("label_timer", cap: 0.3)
                        Countdown(seconds: Int(until.timeIntervalSince(now)), size: 13)
                    }
                    .frame(width: 84, height: 28)
                    .offset(y: 10)
                }
                .frame(width: 84, height: 92)
                .saturation(on ? 1 : 0.25).opacity(on ? 1 : 0.85)
                GameText(L(e.kind.nameKey), size: 12, lines: 2)
                    .frame(width: 92)
            }
            .frame(width: 92)
        }
        .buttonStyle(PressStyle())
        .pulse(0.05, active: on)
    }
}

/// What the weekend event gives and how long it lasts (or when it starts). Our own popup.
struct WeekendPopup: View {
    let event: WeekendEvent
    let close: () -> Void
    @ObservedObject private var player = Player.shared
    @State private var now = Date()

    var body: some View {
        let on = event.active(now)
        let until = on ? event.end(after: now) : event.start(after: now)
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 10) {
                GameText(L(event.kind.nameKey), size: 24, title: true, lines: 2)
                    .frame(width: 256)
                ZStack {
                    Sprite("fx_ring").opacity(on ? 0.6 : 0)
                    Sprite(WeekendArt.icon(event.kind, save: player.save)).padding(14)
                }
                .frame(width: 110, height: 110)
                .saturation(on ? 1 : 0.25)
                Text(L(event.kind.textKey))
                    .font(Theme.font(16)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(width: 250).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 2) {
                    GameText(L(on ? "wk_ends_in" : "wk_starts_in"), size: 14, color: Theme.ink, outline: Theme.cream)
                        .frame(width: 250)
                    ZStack {
                        Stretch("label_timer", cap: 0.3)
                        HStack(spacing: 4) {
                            Sprite("cur_clock").frame(width: 24, height: 24)
                            Countdown(seconds: Int(until.timeIntervalSince(now)), size: 16)
                        }
                    }
                    .frame(width: 170, height: 42)
                }
                ArtButton(art: "btn_green", title: L("got_it"), width: 220, height: 60) {
                    Sound.shared.play(.tick)
                    close()
                }
            }
            .padding(.vertical, 22)
        }
        .frame(width: 320, height: 460)
        .task {
            while !Task.isCancelled {
                now = Date()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }
}

/// The second "remind you?" popup, after the first claimed chapter (the first one, on home, was
/// answered "not now"). Same look as `NotifyPopup`; "Yes" leads to the system question.
struct PushAskPopup: View {
    let answer: (Bool) -> Void
    var body: some View {
        ZStack {
            Stretch("panel_parchment", cap: 0.3)
            VStack(spacing: 12) {
                GameText(L("notify_title"), size: 26, title: true)
                    .frame(width: 256)
                Sprite("panda_letter").frame(width: 120, height: 150)
                Text(L("notify2_text"))
                    .font(Theme.font(16)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(width: 240).fixedSize(horizontal: false, vertical: true)
                ArtButton(art: "btn_green", title: L("yes"), width: 220, height: 60) { answer(true) }
                ArtButton(art: "btn_blue", title: L("not_now"), width: 220, height: 50) { answer(false) }
            }
            .padding(.vertical, 22)
        }
        .frame(width: 310, height: 440)
    }
}
