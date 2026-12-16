//
//  Rating.swift
//  The App Store rating ask, only at a happy moment: right after a build cinema,
//  from level 12 on, at most once per app version and never twice within 30 days.
//

import StoreKit
import UIKit

enum Rating {
    private static let lastKey = "rating_last_ask"
    private static let versionKey = "rating_last_version"

    static func askAfterBuild() {
        let d = UserDefaults.standard
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        guard Player.shared.save.level >= 12, d.string(forKey: versionKey) != version else { return }
        let last = d.double(forKey: lastKey)
        guard Date().timeIntervalSince1970 - last > 30 * 86400 else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene else { return }
        d.set(Date().timeIntervalSince1970, forKey: lastKey)
        d.set(version, forKey: versionKey)
        Track.log("rating_ask", ["level": Player.shared.save.level])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
}
