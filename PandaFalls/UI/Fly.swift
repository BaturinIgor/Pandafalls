//
//  Fly.swift
//  Currency flies to its counter: after a purchase, a chest or a gift the coins / gems leave the
//  popup one by one, land on the HUD pill and the number there counts up as they land.
//  The amount is credited at once (saves stay honest); the pills only show it late ("pending").
//

import SwiftUI

final class Fly: ObservableObject {
    static let shared = Fly()

    struct Bit: Identifiable, Equatable {
        let id = UUID()
        let icon: String
        let from: CGPoint
        let to: CGPoint
        let delay: Double
        /// sideways swing of the arc (each bit takes its own curve, like a flock)
        let swing: CGFloat
    }

    /// amount already credited but not yet shown in the pills, by pill icon ("cur_coin", "cur_gem")
    @Published private(set) var pending: [String: Int] = [:]
    /// the pieces in the air live in their own object: only the layer that draws them redraws
    /// when one takes off or lands, not every screen that shows a counter
    final class Air: ObservableObject { @Published fileprivate(set) var bits: [Bit] = [] }
    let air = Air()
    /// bits landed per pill icon: the pill hops each time one arrives
    @Published private(set) var landed: [String: Int] = [:]
    /// global centre of each pill's icon; the last pill to appear wins (shop over home)
    private var targets: [String: [(UUID, CGPoint)]] = [:]

    /// what a pill shows: the real balance minus what is still in the air
    func shown(_ icon: String, _ real: Int) -> Int { max(0, real - (pending[icon] ?? 0)) }

    func setTarget(_ icon: String, id: UUID, _ p: CGPoint) {
        var l = targets[icon, default: []].filter { $0.0 != id }
        l.append((id, p)); targets[icon] = l
    }
    func dropTarget(_ icon: String, id: UUID) { targets[icon]?.removeAll { $0.0 == id } }

    /// Holds an amount back from the pills until `launch` flies it in.
    func hold(_ icon: String, _ n: Int) {
        guard n > 0, !Services.isTesting else { return }
        pending[icon, default: 0] += n
    }

    /// Something is waiting to fly in (home holds its own popups back until it has landed).
    func waiting(_ icons: [String]) -> Bool { icons.contains { (pending[$0] ?? 0) > 0 } }

    /// Shows held amounts at once, with no flight: a shop or a "buy lives" popup must never show
    /// less than the player really has.
    func settle(_ icons: [String] = ["cur_coin", "cur_gem", "cur_star"]) {
        for icon in icons where pending[icon] != nil && !air.bits.contains(where: { $0.icon == icon }) { pending[icon] = nil }
    }

    /// Flies everything held for these icons from `from` (global point) to the pills.
    func launch(_ icons: [String], from: CGPoint) {
        for (k, icon) in icons.enumerated() {
            guard let total = pending[icon], total > 0 else { continue }
            guard let to = targets[icon]?.last?.1 else { pending[icon] = nil; continue }
            // a small reward (3 stars) flies as 3 pieces, never as empty extras
            let n = max(1, min(10, max(min(total, 4), total / 50)))
            var left = total
            for i in 0..<n {
                let share = i == n - 1 ? left : total / n
                left -= share
                let jitter = CGPoint(x: from.x + CGFloat.random(in: -40...40), y: from.y + CGFloat.random(in: -30...30))
                let delay = Double(k) * 0.25 + Double(i) * 0.07
                let b = Bit(icon: icon, from: jitter, to: to, delay: delay, swing: CGFloat.random(in: -90...90))
                air.bits.append(b)
                DispatchQueue.main.asyncAfter(deadline: .now() + delay + Bit.flight) { [weak self] in
                    guard let self else { return }
                    self.pending[icon] = max(0, (self.pending[icon] ?? 0) - share)
                    if self.pending[icon] == 0 { self.pending[icon] = nil }
                    self.air.bits.removeAll { $0.id == b.id }
                    self.landed[icon, default: 0] += 1
                    // each coin chimes a note higher than the one before (pentatonic, then stays on top)
                    Sound.shared.play(.coin, volume: 0.35, step: i)
                    if i % 3 == 0 || i == n - 1 { Haptic.tap() }   // a few taps, not one per coin
                }
            }
        }
    }
}

extension Fly.Bit { static let flight = 0.65 }
extension Fly {
    static var screenCentre: CGPoint { let b = UIScreen.main.bounds; return CGPoint(x: b.midX, y: b.midY - 40) }
    /// where the Play button sits on home: what a level paid comes back from there
    static var playButton: CGPoint { let b = UIScreen.main.bounds; return CGPoint(x: b.midX, y: b.maxY - 190) }
}

/// Draws the bits in flight; sits on top of everything and never takes taps.
struct FlyLayer: View {
    @ObservedObject private var air = Fly.shared.air
    var body: some View {
        GeometryReader { g in
            let o = g.frame(in: .global).origin
            ZStack {
                ForEach(air.bits) { b in
                    FlyBitView(bit: b, origin: o)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct FlyBitView: View {
    let bit: Fly.Bit
    let origin: CGPoint
    @State private var gone = false
    var body: some View {
        Sprite(bit.icon)
            .frame(width: 34, height: 34)
            .scaleEffect(gone ? 0.7 : 1.15)
            // a coin may tumble; a gem only tilts a little (a spinning gem reads as a glitch)
            .rotationEffect(.degrees(gone && !Motion.still ? Double(bit.swing) * (bit.icon == "cur_gem" ? 0.22 : 2) : 0))
            .modifier(FlyArc(t: gone ? 1 : 0, from: CGPoint(x: bit.from.x - origin.x, y: bit.from.y - origin.y),
                             to: CGPoint(x: bit.to.x - origin.x, y: bit.to.y - origin.y), swing: bit.swing))
            .onAppear {
                withAnimation(.easeIn(duration: Fly.Bit.flight).delay(bit.delay)) { gone = true }
            }
    }
}

/// A curved flight (quadratic curve bowing up and to the side), evaluated every frame.
private struct FlyArc: ViewModifier, Animatable {
    var t: CGFloat
    let from: CGPoint
    let to: CGPoint
    let swing: CGFloat
    var animatableData: CGFloat { get { t } set { t = newValue } }
    func body(content: Content) -> some View {
        let c = CGPoint(x: (from.x + to.x) / 2 + swing, y: min(from.y, to.y) - 60)
        let u = 1 - t
        let x = u * u * from.x + 2 * u * t * c.x + t * t * to.x
        let y = u * u * from.y + 2 * u * t * c.y + t * t * to.y
        return content.position(x: x, y: y)
    }
}

/// Registers a pill's icon centre as the landing point for its currency.
struct FlyTarget: ViewModifier {
    let icon: String
    /// where the icon sits across the view (a pill's round socket is at 0.168)
    var anchor: CGFloat = 0.168
    @State private var id = UUID()
    func body(content: Content) -> some View {
        content.background(
            GeometryReader { g in
                let f = g.frame(in: .global)
                Color.clear
                    .onAppear { Fly.shared.setTarget(icon, id: id, CGPoint(x: f.minX + f.width * anchor, y: f.midY)) }
                    .onChange(of: f) { f in Fly.shared.setTarget(icon, id: id, CGPoint(x: f.minX + f.width * anchor, y: f.midY)) }
                    .onDisappear { Fly.shared.dropTarget(icon, id: id) }
            }
        )
    }
}
