//
//  Theme.swift
//  Fonts, text with a soft outline, the press feel of every button, small animation helpers.
//

import SwiftUI
import UIKit

enum Theme {
    static let ink = Color(red: 0.33, green: 0.19, blue: 0.09)          // dark wood brown
    static let cream = Color(red: 1.0, green: 0.96, blue: 0.86)
    static let outline = Color(red: 0.27, green: 0.15, blue: 0.07)
    static let margin: CGFloat = 16

    /// scripts the bundled fonts don't draw: the system's own heavy face instead of a thin per-glyph fallback
    static var systemScript: Bool { ["ar", "th", "ja", "ko", "zh-Hans", "zh-Hant"].contains(Loc.lang) }

    static func font(_ size: CGFloat) -> Font {
        !systemScript && UIFont(name: "Nunito-Black", size: size) != nil ? .custom("Nunito-Black", fixedSize: size)
            : .system(size: size, weight: .heavy, design: .rounded)
    }

    static func title(_ size: CGFloat) -> Font {
        // the title face has no Vietnamese marks: Nunito there
        !systemScript && Loc.lang != "vi" && UIFont(name: "YesevaOne-Regular", size: size) != nil
            ? .custom("YesevaOne-Regular", fixedSize: size) : font(size)
    }
}

/// Game text: cream letters with a dark wood outline (8 offset copies, crisp at any size).
struct GameText: View {
    let text: String
    var size: CGFloat = 20
    var color: Color = Theme.cream
    var outline: Color = Theme.outline
    var title = false
    var lines = 1
    var align: TextAlignment = .center

    init(_ text: String, size: CGFloat = 20, color: Color = Theme.cream, outline: Color = Theme.outline, title: Bool = false,
         lines: Int = 1, align: TextAlignment = .center) {
        self.text = text; self.size = size; self.color = color; self.outline = outline; self.title = title
        self.lines = lines; self.align = align
    }

    var body: some View {
        let f = title ? Theme.title(size) : Theme.font(size)
        let w = max(1.2, size / 11)
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) * .pi / 4
                Text(text).font(f).foregroundColor(outline)
                    .offset(x: CGFloat(cos(a)) * w, y: CGFloat(sin(a)) * w)
                    .accessibilityHidden(true)   // the outline copies: VoiceOver read every text 9 times
            }
            Text(text).font(f).foregroundColor(color)
        }
        .lineLimit(lines)
        .multilineTextAlignment(align)
        .minimumScaleFactor(max(0.6, min(1, 12 / max(size, 1))))   // never below 12 pt
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Squash on press, spring back: every tappable thing in the game uses it.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

/// Endless idle loops stop in Low Power mode, with Reduce Motion, and wherever a parent sets
/// `.loops(false)` (the board under a win/lose popup), so a still screen costs no CPU or GPU.
enum Motion {
    /// also off when Remote Config `juice` says "no idle motion" (a switch against heat without a new build)
    static var calm: Bool { UIAccessibility.isReduceMotionEnabled || ProcessInfo.processInfo.isLowPowerModeEnabled || !Juice.idle }
    /// Reduce Motion only: one-shot effects become plain fades (no springs, bounces, flights, spins)
    static var still: Bool { UIAccessibility.isReduceMotionEnabled }

    /// Starts `set(true)` on a repeating animation, or puts the value back at rest without animation.
    static func drive(_ run: Bool, _ animation: Animation, _ set: @escaping (Bool) -> Void) {
        if run && !calm {
            withAnimation(animation) { set(true) }
        } else {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { set(false) }
        }
    }
}

/// A run of GOOD turns: every turn that sends the water further climbs one note higher; a turn
/// that gains nothing drops back to the first note (fast tapping alone is never rewarded,
/// every tap costs a move). `last` also tells the board how long the player has been idle.
enum TapCombo {
    static private(set) var last = Date()
    static private(set) var run = 0
    static func touch() { last = Date() }
    /// after the move: did the water reach more cells? returns the note step for the click
    static func next(gained: Bool) -> Int {
        run = gained ? min(run + 1, 5) : 0
        return run
    }
    static func reset() { last = Date(); run = 0 }
    static var idle: TimeInterval { Date().timeIntervalSince(last) }
}

private struct LoopsOnKey: EnvironmentKey { static let defaultValue = true }
extension EnvironmentValues {
    var loopsOn: Bool {
        get { self[LoopsOnKey.self] }
        set { self[LoopsOnKey.self] = newValue }
    }
}

/// Low Power mode and Reduce Motion can change while a screen is open: the idle loops watch this
/// and stop or start with the switch, not only when the screen is opened again.
final class MotionWatch: ObservableObject {
    static let shared = MotionWatch()
    @Published private(set) var calm = Motion.calm
    private var tokens: [NSObjectProtocol] = []
    private init() {
        let nc = NotificationCenter.default
        for n in [Notification.Name.NSProcessInfoPowerStateDidChange, UIAccessibility.reduceMotionStatusDidChangeNotification] {
            tokens.append(nc.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in
                let now = Motion.calm
                if self?.calm != now { self?.calm = now }
            })
        }
    }
}

/// Idle life in short bursts: a few beats, then a rest. An endless SwiftUI loop is computed in the
/// app every frame (CPU, heat); a burst of ~1.5 s then 5 s of rest costs about a quarter.
/// Stops in Low Power / Reduce Motion and under `.loops(false)`.
/// Every burst after the first starts on a shared beat (every `cycle` s by the wall clock), so the
/// pulses, the bobbing and the spring's shimmer move together and the screen then stands still
/// together: a still screen is what lets the phone rest.
enum IdleBurst {
    static let cycle: Double = 8
    /// seconds until the next shared beat
    static func untilBeat(_ now: Date = Date()) -> Double {
        let t = now.timeIntervalSinceReferenceDate
        return cycle - t.truncatingRemainder(dividingBy: cycle)
    }
    /// runs `beats` half-cycles (odd: ends away from rest), eases back, rests until a shared beat
    /// at least `rest` s away, repeats
    static func run(loopsOn: Bool, half: Double, beats: Int = 3, rest: Double, set: @escaping (Bool) -> Void) async {
        while !Task.isCancelled {
            if loopsOn && !Motion.calm {
                await MainActor.run { withAnimation(.easeInOut(duration: half).repeatCount(beats, autoreverses: true)) { set(true) } }
                try? await Task.sleep(nanoseconds: UInt64(Double(beats) * half * 1e9))
                if Task.isCancelled { return }
                await MainActor.run { withAnimation(.easeInOut(duration: half)) { set(false) } }
                // back at rest, then wait for the beat (skipping beats closer than the rest asked for)
                try? await Task.sleep(nanoseconds: UInt64(half * 1e9))
                var wait = untilBeat()
                while wait < rest - 0.5 { wait += cycle }
                try? await Task.sleep(nanoseconds: UInt64(wait * 1e9))
            } else {
                await MainActor.run { var t = Transaction(); t.disablesAnimations = true; withTransaction(t) { set(false) } }
                return
            }
        }
    }
}

/// Gentle pulse (for the main call to action), in bursts.
struct Pulse: ViewModifier {
    var amount: CGFloat = 0.05
    var active = true
    @Environment(\.loopsOn) private var loopsOn
    @ObservedObject private var motion = MotionWatch.shared
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(on ? 1 + amount : 1)
            .task(id: active && loopsOn && !motion.calm) {
                guard active else { on = false; return }
                await IdleBurst.run(loopsOn: loopsOn, half: 0.45, beats: 3, rest: 5) { on = $0 }
            }
    }
}

/// Bob up and down (idle life for characters and bubbles), in bursts.
struct Bob: ViewModifier {
    var height: CGFloat = 6
    var period: Double = 1.6
    @Environment(\.loopsOn) private var loopsOn
    @ObservedObject private var motion = MotionWatch.shared
    @State private var up = false

    func body(content: Content) -> some View {
        content
            .offset(y: up ? -height : 0)
            .task(id: loopsOn && !motion.calm) {
                await IdleBurst.run(loopsOn: loopsOn, half: period / 2, beats: 3, rest: max(5, period * 3)) { up = $0 }
            }
    }
}

extension View {
    /// Switches every idle loop below on or off.
    func loops(_ on: Bool) -> some View { environment(\.loopsOn, on) }
}

extension View {
    func pulse(_ amount: CGFloat = 0.05, active: Bool = true) -> some View { modifier(Pulse(amount: amount, active: active)) }
    func bob(_ h: CGFloat = 6, period: Double = 1.6) -> some View { modifier(Bob(height: h, period: period)) }
}

enum Haptic {
    /// the player's own switch in Settings ("Vibration")
    private static var on: Bool { Player.shared.save.haptics }
    static func tap() { if on { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func thud() { if on { UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }
    static func win() { if on { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
}
