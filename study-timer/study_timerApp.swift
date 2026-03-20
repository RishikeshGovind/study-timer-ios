//
//  study_timerApp.swift
//  study-timer
//
//  Created by Rishi Govind on 13/03/2026.
//

import SwiftUI
import SwiftData
import UIKit
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

@main
struct study_timerApp: App {
    @StateObject private var timerVM = TimerViewModel()
    @StateObject private var statsVM = StatsViewModel()
    @StateObject private var theme = ThemeManager()
    @State private var hasCompletedOnboarding = AppRuntime.isScreenshotMode || UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    private let modelContainerState = ModelContainerState.load()

    var body: some Scene {
        WindowGroup {
            switch modelContainerState {
            case .available(let container):
                Group {
                    if hasCompletedOnboarding {
                        ContentView()
                            .environmentObject(timerVM)
                            .environmentObject(statsVM)
                            .environmentObject(theme)
                    } else {
                        OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
                    }
                }
                .modelContainer(container)
                .preferredColorScheme(theme.colorScheme)
                .tint(theme.accentTheme.color)
                .onAppear {
                    let context = container.mainContext
                    AppStoreScreenshotSeeder.applyDemoDefaults()
                    AppStoreScreenshotSeeder.seedIfNeeded(into: context, referenceDate: AppClock.now)
                    timerVM.configure(modelContext: context)
                    statsVM.configure(modelContext: context)
#if canImport(GoogleMobileAds)
                    MobileAds.shared.start(completionHandler: nil)
#endif
                    InterstitialAdManager.shared.preloadIfNeeded()
                    AdPolicyManager.shared.appDidBecomeActive()
                    Task { await PremiumAccess.shared.refreshEntitlements() }
                    // Restore timer state if app was killed
                    timerVM.restorePersistedState()
                    // Init watch connectivity
                    _ = WatchConnectivityService.shared
                    // Pull any iCloud settings only when the capability is wired.
                    if AppCapabilities.supportsICloudSync,
                       let cloudSettings = CloudSyncService.shared.pullSettings() {
                        timerVM.applySyncedSettings(cloudSettings)
                    }
                    // Schedule daily reminder if enabled
                    DailyReminderService.shared.scheduleReminder()
                    // Register Home Screen Quick Actions
                    QuickActionsHandler.shared.registerShortcuts()
                    statsVM.refresh()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    AdPolicyManager.shared.appDidBecomeActive()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                    AdPolicyManager.shared.appWillResignActive()
                }
            case .failed(let message):
                ModelContainerFailureView(message: message)
                    .preferredColorScheme(.dark)
                    .tint(.blue)
            }
        }
    }
}

private enum ModelContainerState {
    case available(ModelContainer)
    case failed(String)

    static func load() -> ModelContainerState {
        let schema = Schema([StudySession.self, TaskLabel.self, FocusProfile.self, StudyTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: AppRuntime.isScreenshotMode)

        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            AppStoreScreenshotSeeder.applyDemoDefaults()
            AppStoreScreenshotSeeder.seedIfNeeded(into: container.mainContext, referenceDate: AppClock.now)
            return .available(container)
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}

private struct ModelContainerFailureView: View {
    let message: String

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.10, blue: 0.16), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.white)

                Text("Focus Timer needs to finish setup before it can open.")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Please relaunch the app. If the issue continues, reinstall the build or contact support.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))

                Text(message)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(24)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(24)
        }
    }
}
