//
//  study_timerApp.swift
//  study-timer
//
//  Created by Rishi Govind on 13/03/2026.
//

import SwiftUI
import SwiftData

@main
struct study_timerApp: App {
    @StateObject private var timerVM = TimerViewModel()
    @StateObject private var statsVM = StatsViewModel()
    @StateObject private var theme = ThemeManager()
    @State private var hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([StudySession.self, TaskLabel.self, FocusProfile.self, StudyTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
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
            .modelContainer(sharedModelContainer)
            .preferredColorScheme(theme.colorScheme)
            .tint(theme.accentTheme.color)
            .onAppear {
                let context = sharedModelContainer.mainContext
                timerVM.configure(modelContext: context)
                statsVM.configure(modelContext: context)
                NotificationService.shared.requestPermission()
                // Restore timer state if app was killed
                timerVM.restorePersistedState()
                // Init watch connectivity
                _ = WatchConnectivityService.shared
                // Pull any iCloud settings
                if let cloudSettings = CloudSyncService.shared.pullSettings() {
                    timerVM.settings = cloudSettings
                }
                // Schedule daily reminder if enabled
                DailyReminderService.shared.scheduleReminder()
                // Register Home Screen Quick Actions
                QuickActionsHandler.shared.registerShortcuts()
            }
        }
    }
}
