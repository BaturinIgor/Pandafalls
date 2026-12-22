//
//  Components.swift
//  HUD pills, round icon buttons, the big art buttons, the island progress bar.
//  Fixed widths everywhere: numbers change, the layout does not.
//

import SwiftUI

/// Currency pill: wooden pill art, icon on the left cap, number in a fixed-width slot.
struct CurrencyPill: View {
    let icon: String
    let value: String
    var width: CGFloat = 112
    /// Number drawn on top of the icon (lives count), so the pill itself only holds the timer.
    var badge: String? = nil
    @ObservedObject private var fly = Fly.shared
    @State private var hop = false

    var body: some View {
        // the pill art at its own 446:167 shape: icon centred in its round socket (x 0.168),
        // value in the plank, a bigger copy of the art's own "+" on the right end
        let h = width * 167 / 446
        ZStack(alignment: .leading) {
            Sprite("pill_plus").frame(width: width, height: h)
            ZStack {
                Sprite(icon).frame(width: width * 0.3, height: width * 0.3)
                if let badge {
                    GameText(badge, size: width * 0.15, color: .white, outline: Theme.ink)
                        .frame(width: width * 0.3)
                }
            }
            .frame(width: width * 0.3, height: h)
            // a coin or gem lands: the icon hops (squash and spring back)
            .scaleEffect(hop ? 1.28 : 1)
            .offset(x: width * (0.168 - 0.15))
            GameText(value, size: width * 0.15, color: Theme.ink, outline: Theme.cream.opacity(0.9))
                .frame(width: width * 0.44)
                .offset(x: width * 0.34)
            Sprite("pill_plus_btn")
                .frame(width: h * 1.0, height: h * 1.0)
                .offset(x: width * 0.9 - h * 0.5)
        }
        .frame(width: width, height: h)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Ax.pill(icon: icon, badge: badge, value: value))
        .accessibilityAddTraits(.isButton)
        .modifier(FlyTarget(icon: icon))
        .onChange(of: fly.landed[icon] ?? 0) { _ in
            guard !Motion.still else { return }   // Reduce Motion: the number changes, nothing hops
            withAnimation(.spring(response: 0.14, dampingFraction: 0.5)) { hop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { hop = false }
            }
        }
    }
}

/// Round wooden button with an icon, optional caption under it and a red dot when something waits.
struct RoundButton: View {
    let icon: String
    var caption: String? = nil
    var size: CGFloat = 64
    var dot = false
    var enabled = true
    /// what VoiceOver says when the button has no caption
    var label: String? = nil
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack {
                    Sprite("btn_round_gold")
                    Sprite(icon).padding(size * 0.2)
                    if dot {
                        Sprite("dot_alert").frame(width: size * 0.32, height: size * 0.32)
                            .offset(x: size * 0.36, y: -size * 0.36)
                    }
                }
                .frame(width: size, height: size)
                .saturation(enabled ? 1 : 0)
                .opacity(enabled ? 1 : 0.75)
                if let c = caption {
                    GameText(c, size: 12).frame(width: size + 20)
                }
            }
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label ?? caption ?? "")
    }
}

/// Big art button (btn_green, btn_orange...) with one or two lines of text.
struct ArtButton: View {
    let art: String
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var width: CGFloat = 260
    var height: CGFloat = 84
    var enabled = true
    /// said in a toast when a greyed button is tapped (never a silent tap)
    var whyDisabled: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: {
            // every art button answers with the soft tick (round 18: Retry, Leave, +3 for a video were silent)
            if enabled { Sound.shared.play(.tick, volume: 0.5); action() } else if let w = whyDisabled { Router.shared.say(w); Haptic.tap() }
        }) {
            ZStack {
                Stretch(enabled ? art : "btn_grey", cap: 0.3)
                HStack(spacing: 8) {
                    if let i = icon { Sprite(i).frame(width: height * 0.5, height: height * 0.5).saturation(enabled ? 1 : 0) }
                    VStack(spacing: 0) {
                        GameText(title, size: height * (subtitle == nil ? 0.34 : 0.3))
                            .lineLimit(1).minimumScaleFactor(0.6)
                        if let s = subtitle { GameText(s, size: max(12, height * 0.22)).lineLimit(1).minimumScaleFactor(0.7) }
                    }
                }
                .padding(.horizontal, height * 0.3)
            }
            .frame(width: width, height: height)
        }
        .buttonStyle(PressStyle())
    }
}

/// Island restoration bar: the track art at its own 3.3 : 1 shape, the green fill inside it,
/// island badge on the left end, chest on the right end (both overlapping the track ends).
struct IslandProgress: View {
    let step: Int
    let total: Int
    var width: CGFloat = 300

    var body: some View {
        let trackW = width * 0.78
        let trackH = trackW / 3.3
        let p = CGFloat(step) / CGFloat(max(1, total))
        let badge = trackH * 1.25
        HStack(spacing: -badge * 0.35) {
            Sprite("progress_island").frame(width: badge, height: badge).zIndex(1)
            ZStack {
                Sprite("progress_track").frame(width: trackW, height: trackH)
                Sprite("progress_fill")
                    .frame(width: trackW * 0.84, height: trackW * 0.84 / 4.55)
                    .mask(alignment: .leading) { Rectangle().frame(width: trackW * 0.84 * p) }
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: step)
                GameText("\(step)/\(total)", size: max(13, trackH * 0.34))
            }
            Sprite("progress_chest").frame(width: badge * 1.05, height: badge * 1.05).bob(3).zIndex(1)
        }
        .frame(width: width, height: badge * 1.05)
    }
}

/// Dimmed scrim behind popups (art-free: a plain dark veil, not a drawn object).
struct Scrim: View {
    var body: some View { Color.black.opacity(0.45).ignoresSafeArea() }
}
