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

    var body: some View {
        ZStack(alignment: .leading) {
            Sprite("pill_plus").frame(width: width, height: width * 0.27)
            Sprite(icon).frame(width: width * 0.34, height: width * 0.34).offset(x: -width * 0.04)
            GameText(value, size: width * 0.15, color: Theme.ink, outline: Theme.cream.opacity(0.9))
                .frame(width: width * 0.52)
                .offset(x: width * 0.28)
        }
        .frame(width: width, height: width * 0.34)
    }
}

/// Round wooden button with an icon, optional caption under it and a red dot when something waits.
struct RoundButton: View {
    let icon: String
    var caption: String? = nil
    var size: CGFloat = 64
    var dot = false
    var enabled = true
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
    var action: () -> Void

    var body: some View {
        Button(action: { if enabled { action() } }) {
            ZStack {
                Stretch(enabled ? art : "btn_grey", cap: 0.3)
                HStack(spacing: 8) {
                    if let i = icon { Sprite(i).frame(width: height * 0.5, height: height * 0.5) }
                    VStack(spacing: 0) {
                        GameText(title, size: height * 0.34)
                        if let s = subtitle { GameText(s, size: height * 0.18) }
                    }
                }
                .padding(.horizontal, height * 0.3)
            }
            .frame(width: width, height: height)
        }
        .buttonStyle(PressStyle())
    }
}

/// Island restoration bar: track art, green fill clipped to progress, island badge left, chest right.
struct IslandProgress: View {
    let step: Int
    let total: Int
    var width: CGFloat = 300

    var body: some View {
        let h = width * 0.15
        let p = CGFloat(step) / CGFloat(max(1, total))
        ZStack {
            Sprite("progress_track").frame(width: width, height: h * 1.0)
            Sprite("progress_fill")
                .frame(width: width * 0.8, height: h * 0.46)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: width * 0.8 * p)
                }
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: step)
            GameText("\(step)/\(total)", size: h * 0.36)
            Sprite("progress_island").frame(width: h * 1.25, height: h * 1.25).offset(x: -width / 2)
            Sprite("progress_chest").frame(width: h * 1.3, height: h * 1.3).offset(x: width / 2).bob(3)
        }
        .frame(width: width + h * 1.3, height: h * 1.4)
    }
}

/// Dimmed scrim behind popups (art-free: a plain dark veil, not a drawn object).
struct Scrim: View {
    var body: some View { Color.black.opacity(0.45).ignoresSafeArea() }
}
