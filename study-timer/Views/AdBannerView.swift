//
//  AdBannerView.swift
//  study-timer
//
//  Focus Study Timer – Google AdMob banner integration via UIViewRepresentable.
//  Replace the test ad unit ID with your real one before release.
//

import SwiftUI
import Combine

// MARK: - Ad Configuration

/// Centralized ad configuration.
enum AdConfig {
    /// Set to false during development to show placeholder instead of real ads.
    static let adsEnabled = true

    /// AdMob banner unit ID. Replace with your real ID before publishing.
    /// Test ID: ca-app-pub-3940256099942544/2934735716
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2934735716"
}

// MARK: - Placeholder Banner (no SDK dependency)

/// A simple ad placeholder that works without the AdMob SDK.
/// Replace this with the real GADBannerView UIViewRepresentable when you add the SDK.
struct AdBannerView: View {
    var body: some View {
        if AdConfig.adsEnabled {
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

/// Placeholder for interstitial ad management.
/// Replace with real GADInterstitialAd logic when you integrate AdMob SDK.
@MainActor
final class InterstitialAdManager: ObservableObject {
    static let shared = InterstitialAdManager()

    private var sessionsSinceLastAd = 0
    private let showAdEveryNSessions = 3

    private init() {}

    /// Call this after each completed session. Shows an ad every N sessions.
    func onSessionComplete() {
        sessionsSinceLastAd += 1
        if sessionsSinceLastAd >= showAdEveryNSessions {
            sessionsSinceLastAd = 0
            showInterstitial()
        }
    }

    private func showInterstitial() {
        // TODO: When AdMob SDK is integrated, present a GADInterstitialAd here.
        // For now this is a no-op placeholder.
        print("[AdManager] Would show interstitial ad")
    }
}

#Preview {
    VStack {
        Spacer()
        AdBannerView()
    }
}
