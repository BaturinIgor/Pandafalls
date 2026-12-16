//
//  PandaFallsApp.swift
//

import SwiftUI

@main
struct PandaFallsApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
                .statusBarHidden(false)
        }
    }
}

/// Which screen is on top. Screens change with a plain fade (lesson from Жуки: no slides, no system navigation).
enum Screen: Equatable {
    case home
    case level(Int)
}

final class Router: ObservableObject {
    static let shared = Router()
    @Published var screen: Screen = .home
    /// Text of the short toast at the bottom ("Скоро", "Нужно ещё 2").
    @Published var toast: String?
    private var toastTask: Task<Void, Never>?

    func go(_ s: Screen) {
        withAnimation(.easeInOut(duration: 0.3)) { screen = s }
    }

    func say(_ text: String) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { self.toast = nil }
        }
    }
}

struct RootView: View {
    @StateObject private var router = Router.shared

    var body: some View {
        ZStack {
            Color(red: 0.651, green: 0.820, blue: 0.925).ignoresSafeArea()
            switch router.screen {
            case .home:
                HomeView()
                    .transition(.opacity)
            case .level(let n):
                LevelScreen(level: n)
                    .id(n)
                    .transition(.opacity)
            }
            if let t = router.toast {
                VStack {
                    Spacer()
                    Toast(text: t).padding(.bottom, 120)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
    }
}

/// Small wooden plaque with one line of text.
struct Toast: View {
    let text: String
    var body: some View {
        ZStack {
            Stretch("plaque", cap: 0.3)
            GameText(text, size: 18).padding(.horizontal, 22)
        }
        .frame(width: 280, height: 56)
    }
}
