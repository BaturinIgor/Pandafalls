//
//  Art.swift
//  Every picture on screen comes from Igor's Gemini art (Resources/Art, cut by tools/cut_art.py).
//  Code never draws art: no shapes, no SF Symbols, no emoji. Missing art shows nothing.
//

import SwiftUI
import UIKit

enum Art {
    private static let cache: NSCache<NSString, UIImage> = {
        // limited by decoded bytes, not count: a few full-screen island JPGs are 4 MB each
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 80 << 20
        return c
    }()

    static func image(_ name: String) -> UIImage? {
        if let i = cache.object(forKey: name as NSString) { return i }
        let bundle = Bundle(for: BundleToken.self)
        let path = bundle.path(forResource: name, ofType: "png", inDirectory: "Art")
            ?? bundle.path(forResource: name, ofType: "jpg", inDirectory: "Art")
        guard let p = path, let raw = UIImage(contentsOfFile: p) else { return nil }
        // decode once here instead of on every first draw
        let img = raw.preparingForDisplay() ?? raw
        let px = Int(img.size.width * img.scale * img.size.height * img.scale)
        cache.setObject(img, forKey: name as NSString, cost: px * 4)
        return img
    }

    /// Decodes pictures ahead of their first frame, off the main thread (NSCache is thread-safe).
    /// The win popup's art decoded on the frame it appeared: a 140–220 ms stall (CPU runs, round 18).
    static func warm(_ names: [String]) {
        DispatchQueue.global(qos: .utility).async { for n in names { _ = image(n) } }
    }

    static func aspect(_ name: String) -> CGFloat {
        guard let i = image(name), i.size.height > 0 else { return 1 }
        return i.size.width / i.size.height
    }
}

private final class BundleToken {}

/// A sprite, scaled to fit.
struct Sprite: View {
    let name: String
    var stretch = false
    init(_ name: String, stretch: Bool = false) { self.name = name; self.stretch = stretch }

    var body: some View {
        // pictures say nothing to VoiceOver: the words come from the control they sit in (Ax.swift)
        if let i = Art.image(name) {
            if stretch {
                Image(uiImage: i).resizable().interpolation(.high).accessibilityHidden(true)
            } else {
                Image(uiImage: i).resizable().interpolation(.high).scaledToFit().accessibilityHidden(true)
            }
        } else {
            Color.clear
        }
    }
}

/// A framed piece of art (panel, plank, button) stretched without bending its corners.
struct Stretch: View {
    let name: String
    var cap: CGFloat = 0.32

    init(_ name: String, cap: CGFloat = 0.32) { self.name = name; self.cap = cap }

    var body: some View {
        GeometryReader { g in
            if let i = Art.image(name), let cg = i.cgImage, g.size.height > 0 {
                // Re-scale the art so its height equals the frame height: the caps keep their
                // proportions and only the middle stretches sideways (wide buttons, long plaques).
                let px = CGFloat(cg.height)
                let scaled = UIImage(cgImage: cg, scale: max(0.01, px / g.size.height), orientation: .up)
                // caps never wider than the frame allows (a tall panel would otherwise spill past its frame)
                let w = min(scaled.size.width * cap, g.size.width * 0.45), h = scaled.size.height * 0.45
                Image(uiImage: scaled)
                    .resizable(capInsets: EdgeInsets(top: h, leading: w, bottom: h, trailing: w), resizingMode: .stretch)
                    .interpolation(.high)
                    .frame(width: g.size.width, height: g.size.height)
            } else {
                Color.clear
            }
        }
    }
}

/// Full-screen background: fills the screen without widening the layout (lesson from Bug Restorers).
struct Backdrop: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        Color.clear
            .overlay(
                Group {
                    if let i = Art.image(name) {
                        Image(uiImage: i).resizable().scaledToFill()
                    }
                }
            )
            .clipped()
            .ignoresSafeArea()
    }
}

/// The island picture shown whole (zoomed out): fitted to the width, with the same picture
/// blurred behind it so the bands above and below blend in instead of cropping the island.
struct IslandBackdrop: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        ZStack {
            // a small pre-blurred copy (tools/blur_islands.py): no live full-screen blur on the phone
            if Art.image(name + "_blur") != nil {
                Backdrop(name + "_blur")
            } else {
                Backdrop(name).blur(radius: 24).scaleEffect(1.1)
            }
            if let i = Art.image(name) {
                Image(uiImage: i).resizable().scaledToFit()
                    .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.06),
                                                 .init(color: .black, location: 0.94), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
            }
        }
        .clipped()
        .ignoresSafeArea()
    }
}
