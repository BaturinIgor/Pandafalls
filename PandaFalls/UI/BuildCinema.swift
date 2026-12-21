//
//  BuildCinema.swift
//  Spending stars is a small show: the interface fades away, the camera flies to the part of the
//  island that changes, the old picture turns into the new one in a burst of Gemini sparkles, and
//  the camera flies back. ~2.6 s; a tap speeds it up, a second tap skips to the end.
//  The changed area is found by comparing the two Gemini island pictures, so every step of every
//  island zooms to the right place without hand-made coordinates.
//

import SwiftUI
import UIKit

struct BuildShot: Equatable {
    let old: String
    let new: String
    /// changed area, 0…1 in image space
    let rect: CGRect
}

enum ChangeFinder {
    /// Precomputed by tools/build_focus.py (no image diff on the main thread at the tap);
    /// anything missing there is computed once below and cached.
    private static var cache: [String: CGRect] = {
        guard let url = Bundle.main.url(forResource: "build_focus", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([String: [Double]].self, from: data) else { return [:] }
        var out: [String: CGRect] = [:]
        for (k, v) in raw where v.count == 4 { out[k] = CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
        return out
    }()

    /// Bounding box of what differs between two pictures (normalized), or the middle when unsure.
    static func rect(_ a: String, _ b: String) -> CGRect {
        let key = a + "|" + b
        if let r = cache[key] { return r }
        let fallback = CGRect(x: 0.3, y: 0.35, width: 0.4, height: 0.3)
        guard let ia = Art.image(a), let ib = Art.image(b),
              let pa = pixels(ia), let pb = pixels(ib) else { return fallback }
        var minX = W, minY = H, maxX = -1, maxY = -1, n = 0
        for y in 0..<H {
            for x in 0..<W {
                let i = (y * W + x) * 4
                let d = abs(Int(pa[i]) - Int(pb[i])) + abs(Int(pa[i + 1]) - Int(pb[i + 1])) + abs(Int(pa[i + 2]) - Int(pb[i + 2]))
                if d > 90 {
                    n += 1
                    minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
                }
            }
        }
        // too little or almost everything changed: no useful focus
        guard n > 6, n < W * H * 6 / 10 else { cache[key] = fallback; return fallback }
        var r = CGRect(x: CGFloat(minX) / CGFloat(W), y: CGFloat(minY) / CGFloat(H),
                       width: CGFloat(maxX - minX + 1) / CGFloat(W), height: CGFloat(maxY - minY + 1) / CGFloat(H))
        r = r.insetBy(dx: -0.04, dy: -0.03).intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        cache[key] = r
        return r
    }

    private static let W = 54, H = 96

    private static func pixels(_ img: UIImage) -> [UInt8]? {
        guard let cg = img.cgImage else { return nil }
        var buf = [UInt8](repeating: 0, count: W * H * 4)
        let ok: Bool = buf.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(data: raw.baseAddress, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))
            return true
        }
        return ok ? buf : nil
    }
}

struct BuildCinema: View {
    let shot: BuildShot
    let done: () -> Void

    @State private var zoom: CGFloat = 0
    @State private var reveal: Double = 0
    @State private var burst = 0
    @State private var phase = 0          // 0 flying in, 1 magic, 2 flying out, 3 finished
    @State private var token = UUID()

    var body: some View {
        GeometryReader { g in
            let S = g.size
            let focus = focusPoint(S)
            let z = targetZoom(S)
            ZStack {
                ZStack {
                    IslandBackdrop(shot.old)
                    IslandBackdrop(shot.new).opacity(reveal)
                }
                // Reduce Motion: the new building fades in where it stands, the island does not zoom
                .scaleEffect(Motion.still ? 1 : 1 + (z - 1) * zoom, anchor: UnitPoint(x: focus.x / max(1, S.width), y: focus.y / max(1, S.height)))
                // the magic happens on the changed spot, which zoom keeps under the same screen point
                BuildBurst(trigger: burst)
                    .position(focus)
                    .allowsHitTesting(false)
                Sprite("fx_ring")
                    .frame(width: 140, height: 140)
                    .scaleEffect(0.5 + reveal * 1.6)
                    .opacity(reveal > 0 && reveal < 1 ? 0.8 : 0)
                    .position(focus)
                    .allowsHitTesting(false)
            }
            .frame(width: S.width, height: S.height)
            .contentShape(Rectangle())
            .onTapGesture { skip() }
        }
        .ignoresSafeArea()
        .onAppear { run() }
    }

    private func imageFit(_ S: CGSize) -> (scale: CGFloat, size: CGSize) {
        let a = Art.image(shot.new)?.size ?? CGSize(width: 756, height: 1344)
        let s = min(S.width / max(1, a.width), S.height / max(1, a.height))
        return (s, CGSize(width: a.width * s, height: a.height * s))
    }

    private func focusPoint(_ S: CGSize) -> CGPoint {
        let f = imageFit(S)
        let ox = (S.width - f.size.width) / 2, oy = (S.height - f.size.height) / 2
        let p = CGPoint(x: ox + shot.rect.midX * f.size.width, y: oy + shot.rect.midY * f.size.height)
        // keep the focus a little inside the screen
        return CGPoint(x: min(max(p.x, S.width * 0.15), S.width * 0.85), y: min(max(p.y, S.height * 0.15), S.height * 0.85))
    }

    private func targetZoom(_ S: CGSize) -> CGFloat {
        let f = imageFit(S)
        let w = shot.rect.width * f.size.width, h = shot.rect.height * f.size.height
        let z = min(S.width * 0.75 / max(1, w), S.height * 0.55 / max(1, h))
        return min(2.0, max(1.25, z))
    }

    private func run() {
        let t = token
        withAnimation(.easeInOut(duration: 0.6)) { zoom = 1 }
        after(0.65, t) { magic() }
    }

    private func magic() {
        guard phase == 0 else { return }
        phase = 1
        let t = token
        Haptic.win()
        Sound.shared.play(.sparkle)
        Sound.shared.play(.reveal, volume: 0.5)
        burst += 1
        withAnimation(.easeInOut(duration: 0.9)) { reveal = 1 }
        after(1.6, t) { flyOut() }
    }

    private func flyOut() {
        guard phase == 1 else { return }
        phase = 2
        let t = token
        withAnimation(.easeInOut(duration: 0.55)) { zoom = 0 }
        after(0.6, t) { finish() }
    }

    private func finish() {
        guard phase < 3 else { return }
        phase = 3
        done()
    }

    /// first tap: jump to the reveal; next tap: leave at once
    private func skip() {
        token = UUID()
        switch phase {
        case 0:
            withAnimation(.easeOut(duration: 0.2)) { zoom = 1 }
            magicFast()
        case 1:
            withAnimation(.easeOut(duration: 0.2)) { reveal = 1 }
            phase = 2
            withAnimation(.easeInOut(duration: 0.35)) { zoom = 0 }
            after(0.35, token) { finish() }
        default:
            finish()
        }
    }

    private func magicFast() {
        phase = 1
        Haptic.win()
        Sound.shared.play(.sparkle)
        burst += 1
        withAnimation(.easeInOut(duration: 0.35)) { reveal = 1 }
        let t = token
        after(0.8, t) { flyOut() }
    }

    private func after(_ s: Double, _ t: UUID, _ f: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s) { if token == t { f() } }
    }
}
