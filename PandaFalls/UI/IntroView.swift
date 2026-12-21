//
//  IntroView.swift
//  First-launch story: three Gemini frames (story_1…3), one line each.
//  Tap anywhere or "Next" to go on, "Skip" at any time. Frames cross-fade
//  and drift very slowly (no jumps). Ends on level 1.
//

import SwiftUI

struct IntroView: View {
    var done: () -> Void
    @State private var page = 0
    @State private var drift = false
    private let pages = 3

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width, 500)
            ZStack {
                Color.black.ignoresSafeArea()
                ForEach(0..<pages, id: \.self) { i in
                    Backdrop("story_\(i + 1)")
                        .scaleEffect(drift && page == i ? 1.06 : 1.0)
                        .animation(.easeInOut(duration: 7), value: drift)
                        .opacity(page == i ? 1 : 0)
                        .animation(.easeInOut(duration: 0.6), value: page)
                }
                VStack(spacing: 14) {
                    HStack {
                        Spacer()
                        Button(action: finish) {
                            ZStack {
                                Stretch("btn_brown", cap: 0.3)
                                GameText(L("intro_skip"), size: 15)
                            }
                            .frame(width: 128, height: 44)
                        }
                        .buttonStyle(PressStyle())
                    }
                    .padding(.horizontal, 16)
                    Spacer()
                    ZStack {
                        Stretch("panel_parchment_small", cap: 0.3)
                        Text(L("intro_\(page + 1)"))
                            .font(Theme.font(19))
                            .foregroundColor(Theme.ink)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 18)
                            .id(page)
                            .transition(.opacity)
                    }
                    .frame(width: w - 32, height: 120)
                    // page marker: brass dots (art), or the page number until that art is in the bundle
                    if Art.image("dot_on") != nil {
                        HStack(spacing: 8) {
                            ForEach(0..<pages, id: \.self) { i in
                                Sprite(i == page ? "dot_on" : "dot_off").frame(width: 14, height: 14)
                            }
                        }
                    } else {
                        GameText("\(page + 1)/\(pages)", size: 14)
                    }
                    ArtButton(art: "btn_green",
                              title: L(page == pages - 1 ? "intro_go" : "intro_next"),
                              width: min(260, w - 32), height: 76,
                              action: next)
                }
                .padding(.bottom, 24)
                .frame(width: geo.size.width)
            }
            .contentShape(Rectangle())
            .onTapGesture { next() }
        }
        .onAppear {
            Track.log("tutorial_step", ["step": "intro_1"])
            drift = true
        }
    }

    private func next() {
        Haptic.tap()
        if page < pages - 1 {
            drift = false
            withAnimation(.easeInOut(duration: 0.6)) { page += 1 }
            Track.log("tutorial_step", ["step": "intro_\(page + 1)"])
            DispatchQueue.main.async { drift = true }
        } else {
            finish()
        }
    }

    private func finish() {
        Track.log("tutorial_step", ["step": page == pages - 1 ? "intro_done" : "intro_skip_\(page + 1)"])
        Player.shared.update { $0.introSeen = true }
        done()
    }
}
