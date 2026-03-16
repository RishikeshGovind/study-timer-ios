//
//  AdBannerView.swift
//  study-timer
//
//  Focus Study Timer – Google AdMob banner integration via UIViewRepresentable.
//  Replace the test ad unit ID with your real one before release.
//

import SwiftUI
import Combine
#if canImport(GoogleMobileAds)
import GoogleMobileAds
import UIKit
#endif

// MARK: - Ad Configuration

/// Centralized ad configuration.
enum AdConfig {
    /// Set to false during development to show placeholder instead of real ads.
    static let adsEnabled = true

    /// AdMob App ID configured in AdMob console.
    /// Also add the same value to Info.plist as GADApplicationIdentifier.
    static let appID = "ca-app-pub-3384711808308668~3009751498"

    /// AdMob banner unit ID. Replace with your real ID before publishing.
    /// Test ID: ca-app-pub-3940256099942544/2934735716
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2934735716"

    /// Interstitial unit used after completed study sessions.
    static let interstitialAdUnitID = "ca-app-pub-3384711808308668/1836270629"
}

// MARK: - Placeholder Banner (no SDK dependency)

/// A simple ad placeholder that works without the AdMob SDK.
/// Replace this with the real GADBannerView UIViewRepresentable when you add the SDK.
struct AdBannerView: View {
    let placement: AdPlacement

    @ObservedObject private var adPolicy = AdPolicyManager.shared
    @ObservedObject private var premium = PremiumAccess.shared

    init(placement: AdPlacement) {
        self.placement = placement
    }

    var body: some View {
        if adPolicy.shouldShowBanner(on: placement) {
            HStack {
                Image(systemName: "megaphone.fill")
                    .foregroundStyle(.white.opacity(0.5))
                Text("Ad Space")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal)
        }
    }
}

// MARK: - Interstitial Ad Helper

#if canImport(GoogleMobileAds)
@MainActor
final class InterstitialAdManager: NSObject, ObservableObject, FullScreenContentDelegate {
    static let shared = InterstitialAdManager()

    private var interstitialAd: InterstitialAd?
    private var isLoading = false

    private override init() {
        super.init()
        preloadIfNeeded()
    }

    /// Preload one interstitial so it is ready when policy allows showing.
    func preloadIfNeeded() {
        guard AdConfig.adsEnabled else { return }
        guard !PremiumAccess.shared.isPremium else { return }
        guard interstitialAd == nil else { return }
        guard !isLoading else { return }

        isLoading = true
        InterstitialAd.load(
            with: AdConfig.interstitialAdUnitID,
            request: Request()
        ) { [weak self] ad, error in
            guard let self else { return }
            self.isLoading = false

            if let error {
                print("[AdManager] Interstitial load failed: \(error.localizedDescription)")
                return
            }

            self.interstitialAd = ad
            self.interstitialAd?.fullScreenContentDelegate = self
        }
    }

    /// Call this after each completed *study* session.
    func onCompletedStudySession() {
        guard AdPolicyManager.shared.shouldShowInterstitialAfterCompletedStudySession() else { return }

        guard let root = topViewController(), let ad = interstitialAd else {
            preloadIfNeeded()
            return
        }

        ad.present(from: root)
        interstitialAd = nil
        AdPolicyManager.shared.recordInterstitialShown()
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        preloadIfNeeded()
    }

    func ad(
        _ ad: FullScreenPresentingAd,
        didFailToPresentFullScreenContentWithError error: Error
    ) {
        print("[AdManager] Interstitial present failed: \(error.localizedDescription)")
        preloadIfNeeded()
    }

    private func topViewController(
        from root: UIViewController? = UIApplication.shared
            .connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    ) -> UIViewController? {
        if let nav = root as? UINavigationController {
            return topViewController(from: nav.visibleViewController)
        }
        if let tab = root as? UITabBarController {
            return topViewController(from: tab.selectedViewController)
        }
        if let presented = root?.presentedViewController {
            return topViewController(from: presented)
        }
        return root
    }
}
#else
@MainActor
final class InterstitialAdManager: ObservableObject {
    static let shared = InterstitialAdManager()

    private init() {}

    func preloadIfNeeded() {
        // No-op until GoogleMobileAds package is added.
    }

    /// Call this after each completed *study* session.
    func onCompletedStudySession() {
        if AdPolicyManager.shared.shouldShowInterstitialAfterCompletedStudySession() {
            print("[AdManager] GoogleMobileAds SDK not installed yet")
        }
    }
}
#endif

#Preview {
    VStack {
        Spacer()
        AdBannerView(placement: .statsDashboard)
    }
}
