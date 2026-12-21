//
//  Ads.swift
//  Rewarded ads only (Igor, Dec 16: no interstitials at launch). Consent first (UMP), then ATT,
//  then the SDK starts and one rewarded ad is kept loaded. Without the SDK every call fails softly.
//  GoogleMobileAds v12+ Swift names (RewardedAd, Request, MobileAds.shared); UMP 3.x names.
//

import Foundation
import UIKit
import Combine
import AppTrackingTransparency
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif
#if canImport(UserMessagingPlatform)
import UserMessagingPlatform
#endif

enum AdUnit {
    #if DEBUG
    static let rewarded = "ca-app-pub-3940256099942544/1712485313"      // Google test unit
    #else
    static let rewarded = "ca-app-pub-9867750696429328/4254817926"
    #endif
    /// Ready for later; interstitials are switched off.
    static let interstitialEnabled = false
}

final class Ads: NSObject, ObservableObject {
    static let shared = Ads()
    @Published private(set) var rewardedReady = false
    private var retryDelay: Double = 30
    private var started = false
    private var onReward: ((Bool) -> Void)?
    private var earned = false

    #if canImport(GoogleMobileAds)
    private var rewarded: RewardedAd?
    #endif

    /// Consent form (EU etc.) → SDK start. Called once at launch.
    private var bootstrapping = false
    func bootstrap() {
        guard !Services.isTesting, !started, !bootstrapping else { return }
        bootstrapping = true
        #if canImport(UserMessagingPlatform)
        let params = RequestParameters()
        ConsentInformation.shared.requestConsentInfoUpdate(with: params) { [weak self] _ in
            DispatchQueue.main.async {
                guard let vc = Self.topVC() else { self?.startIfAllowed(); return }
                ConsentForm.loadAndPresentIfRequired(from: vc) { _ in
                    DispatchQueue.main.async { self?.startIfAllowed() }
                }
            }
        }
        #else
        startIfAllowed()
        #endif
    }

    private func startIfAllowed() {
        bootstrapping = false
        #if canImport(UserMessagingPlatform)
        guard ConsentInformation.shared.canRequestAds else { return }
        #endif
        guard !started else { return }
        started = true
        #if canImport(GoogleMobileAds)
        // the game looks like a children's game: only ads rated for everyone
        MobileAds.shared.requestConfiguration.maxAdContentRating = .general
        MobileAds.shared.start { [weak self] _ in self?.load() }
        #endif
    }

    /// "Privacy" in Settings: Google's form to change the ad consent (required for EU players).
    func showPrivacyOptions() {
        #if canImport(UserMessagingPlatform)
        guard let vc = Self.topVC() else { return }
        ConsentForm.presentPrivacyOptionsForm(from: vc) { _ in }
        #endif
    }

    /// App Tracking Transparency: asked once, after the player has won a few levels (not at first launch).
    /// The question is never thrown over a level: the home screen shows our own popup first
    /// (`AttPopup`), and only its "Continue" opens the system one.
    var trackingUndecided: Bool {
        !Services.isTesting && ATTrackingManager.trackingAuthorizationStatus == .notDetermined
    }
    static let trackingFromLevel = 7   // level 6 is won
    func askTracking() {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        ATTrackingManager.requestTrackingAuthorization { s in
            Track.log("att_result", ["status": Int(s.rawValue)])
        }
    }

    /// Back in the app: start the SDK if an offline launch never did, reload a missing ad now.
    func wake() {
        guard !Services.isTesting else { return }
        if !started { bootstrap(); return }
        if !rewardedReady && !loading { retryDelay = 30; load() }
    }
    private var loading = false

    private func load() {
        loading = true
        #if canImport(GoogleMobileAds)
        RewardedAd.load(with: AdUnit.rewarded, request: Request()) { [weak self] ad, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.loading = false
                if let ad {
                    ad.fullScreenContentDelegate = self
                    // ad revenue goes to analytics (Firebase links it to LTV / ROAS)
                    ad.paidEventHandler = { value in
                        // own name: Firebase may already log "ad_impression" itself for linked AdMob (no double count)
                        Track.log("ad_paid", ["ad_platform": "admob", "ad_format": "rewarded",
                                                    "value": value.value.doubleValue, "currency": value.currencyCode,
                                                    "precision": value.precision.rawValue])
                    }
                    self.rewarded = ad
                    self.rewardedReady = true
                    self.retryDelay = 30
                } else {
                    self.rewardedReady = false
                    Track.log("ad_load_fail", ["error": String(describing: error?.localizedDescription ?? "").prefix(90).description])
                    // back off 30 → 60 → … ≤ 600 s (offline must not retry every 30 s forever)
                    let wait = self.retryDelay
                    self.retryDelay = min(600, self.retryDelay * 2)
                    DispatchQueue.main.asyncAfter(deadline: .now() + wait) { self.load() }
                }
            }
        }
        #endif
    }

    /// Shows a rewarded ad. `done(true)` only when the reward was earned.
    func showRewarded(placement: String, done: @escaping (Bool) -> Void) {
        #if canImport(GoogleMobileAds)
        // a second tap while a video is up must not replace the first callback (the reward would be lost)
        guard onReward == nil else { return }
        guard let ad = rewarded, let vc = Self.topVC() else {
            Track.ad("not_ready", placement: placement)
            done(false); return
        }
        Track.ad("show", placement: placement)
        earned = false
        onReward = { ok in
            if ok { Track.ad("reward", placement: placement) }
            done(ok)
        }
        ad.present(from: vc) { [weak self] in self?.earned = true }
        #else
        done(false)
        #endif
    }

    static func topVC() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive } ?? UIApplication.shared.connectedScenes.first as? UIWindowScene
        var vc = scene?.windows.first { $0.isKeyWindow }?.rootViewController ?? scene?.windows.first?.rootViewController
        while let p = vc?.presentedViewController { vc = p }
        return vc
    }
}

#if canImport(GoogleMobileAds)
extension Ads: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        rewarded = nil
        rewardedReady = false
        let ok = earned
        DispatchQueue.main.async { self.onReward?(ok); self.onReward = nil }
        load()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        rewarded = nil
        rewardedReady = false
        DispatchQueue.main.async { self.onReward?(false); self.onReward = nil }
        load()
    }
}
#endif
