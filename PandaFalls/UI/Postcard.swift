//
//  Postcard.swift
//  "Look at my island": the island picture inside Igor's postcard frame (Gemini art, prompt 301),
//  with the game's logo on the ribbon. Only ready pictures are put together; nothing is drawn.
//

import UIKit

enum Postcard {
    static let link = URL(string: "https://apps.apple.com/app/id6847880330?ct=share")!
    /// the transparent window of postcard_frame.png (895 x 1120), a little wider than the hole itself
    private static let window = CGRect(x: 146, y: 175, width: 602, height: 804)
    private static let ribbon = CGRect(x: 350, y: 82, width: 194, height: 104)

    static func image(island: String) -> UIImage? {
        guard let frame = Art.image("postcard_frame"), let pic = Art.image(island) else { return nil }
        let size = CGSize(width: 895, height: 1120)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            // the island fills the window (cut at the top and bottom, where the picture is sky and cloud)
            let k = window.width / pic.size.width
            let h = pic.size.height * k
            ctx.cgContext.saveGState()
            ctx.cgContext.clip(to: window)
            pic.draw(in: CGRect(x: window.minX, y: window.midY - h * 0.52, width: window.width, height: h))
            ctx.cgContext.restoreGState()
            frame.draw(in: CGRect(origin: .zero, size: size))
            if let logo = Art.image("logo") {
                let s = min(ribbon.width / logo.size.width, ribbon.height / logo.size.height)
                let w = logo.size.width * s, lh = logo.size.height * s
                logo.draw(in: CGRect(x: ribbon.midX - w / 2, y: ribbon.midY - lh / 2, width: w, height: lh))
            }
        }
    }

    /// the system share sheet with the postcard and the game's link
    static func share(island: String, number: Int) {
        guard let img = image(island: island),
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              var top = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        while let p = top.presentedViewController { top = p }
        let vc = UIActivityViewController(activityItems: [img, link], applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = top.view
        vc.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        vc.completionWithItemsHandler = { activity, done, _, _ in
            if done { Track.log("share", ["content_type": "island_postcard", "item_id": number, "method": activity?.rawValue ?? ""]) }
        }
        Track.log("share_open", ["island": number])
        top.present(vc, animated: true)
    }
}
