//
//  AdPolicyManager.swift
//  study-timer
//
//  Focus Study Timer – Centralized ad policy with UX-safe caps.
//

import Foundation
import Combine
import StoreKit

/// Screen locations where banner ads are allowed.
enum AdPlacement {
    case statsDashboard
    case sessionHistory
    case settings
}

/// Shared premium access state persisted in UserDefaults.
@MainActor
final class PremiumAccess: ObservableObject {
    static let shared = PremiumAccess()

    @Published private(set) var isPremium: Bool

    private let key = "com.focusstudytimer.premium.active"

    private init() {
        self.isPremium = UserDefaults.standard.bool(forKey: key)
    }

    func setPremium(_ enabled: Bool) {
        guard isPremium != enabled else { return }
        isPremium = enabled
        UserDefaults.standard.set(enabled, forKey: key)
    }

    /// Refresh from StoreKit entitlements so premium users stay ad-free across launches.
    func refreshEntitlements() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == PremiumProduct.premium.rawValue {
                setPremium(true)
                return
            }
        }
        setPremium(false)
    }
}

/// Ad pacing and placement decisions designed to protect focus UX.
@MainActor
final class AdPolicyManager: ObservableObject {
    static let shared = AdPolicyManager()

    private enum Keys {
        static let installDate = "com.focusstudytimer.ads.installDate"
        static let foregroundUsageSeconds = "com.focusstudytimer.ads.foregroundUsageSeconds"
        static let foregroundSessionStartedAt = "com.focusstudytimer.ads.foregroundSessionStartedAt"
    }

    private let defaults = UserDefaults.standard
    private let calendar = Calendar.current

    // Policy knobs
    private let usageMinutesPerInterstitial = 15
    private let onboardingGraceDays = 3

    private init() {
        if defaults.object(forKey: Keys.installDate) == nil {
            defaults.set(Date(), forKey: Keys.installDate)
        }
    }

    func shouldShowBanner(on placement: AdPlacement) -> Bool {
        let _ = placement
        return false
    }

    /// Track foreground usage so ad pacing is based on active app time.
    func appDidBecomeActive() {
        guard defaults.object(forKey: Keys.foregroundSessionStartedAt) == nil else { return }
        defaults.set(Date(), forKey: Keys.foregroundSessionStartedAt)
    }

    /// Stop foreground usage tracking when app is no longer active.
    func appWillResignActive() {
        flushForegroundUsage()
    }

    /// Record one completed *study* session and decide if an interstitial can be shown.
    func shouldShowInterstitialAfterCompletedStudySession() -> Bool {
        guard AdConfig.adsEnabled else { return false }
        guard !PremiumAccess.shared.isPremium else { return false }
        guard !isInGracePeriod else { return false }

        flushForegroundUsage()

        let usage = defaults.double(forKey: Keys.foregroundUsageSeconds)
        let threshold = TimeInterval(usageMinutesPerInterstitial * 60)
        return usage >= threshold
    }

    func recordInterstitialShown() {
        defaults.set(0, forKey: Keys.foregroundUsageSeconds)
        defaults.set(Date(), forKey: Keys.foregroundSessionStartedAt)
    }

    private var isInGracePeriod: Bool {
        guard let installDate = defaults.object(forKey: Keys.installDate) as? Date else {
            return false
        }
        guard let threshold = calendar.date(byAdding: .day, value: onboardingGraceDays, to: installDate) else {
            return false
        }
        return Date() < threshold
    }

    private func flushForegroundUsage() {
        guard let started = defaults.object(forKey: Keys.foregroundSessionStartedAt) as? Date else {
            return
        }
        let elapsed = max(0, Date().timeIntervalSince(started))
        let total = defaults.double(forKey: Keys.foregroundUsageSeconds) + elapsed
        defaults.set(total, forKey: Keys.foregroundUsageSeconds)
        defaults.removeObject(forKey: Keys.foregroundSessionStartedAt)
    }
}
