//
//  StudyTimerIntents.swift
//  study-timer
//
//  Focus Study Timer – App Intents for Siri Shortcuts.
//

import AppIntents

// MARK: - Start Study Session Intent

struct StartStudyIntent: AppIntent {
    static var title: LocalizedStringResource = "Start Study Session"
    static var description = IntentDescription("Start a focused Pomodoro study session.")
    static var openAppWhenRun = true

    @Parameter(title: "Duration (minutes)", default: 25)
    var durationMinutes: Int

    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Post notification so the app picks it up
        await MainActor.run {
            NotificationCenter.default.post(
                name: .siriStartStudy,
                object: nil,
                userInfo: ["minutes": durationMinutes]
            )
        }
        return .result(dialog: "Starting a \(durationMinutes)-minute study session. Stay focused!")
    }
}

// MARK: - Pause Study Intent

struct PauseStudyIntent: AppIntent {
    static var title: LocalizedStringResource = "Pause Study Session"
    static var description = IntentDescription("Pause the current study timer.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run {
            NotificationCenter.default.post(name: .siriPauseStudy, object: nil)
        }
        return .result(dialog: "Study session paused.")
    }
}

// MARK: - Today's Study Stats Intent

struct TodayStatsIntent: AppIntent {
    static var title: LocalizedStringResource = "How Much Did I Study Today?"
    static var description = IntentDescription("Get today's study time and sessions completed.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let defaults = UserDefaults.standard
        let minutes = defaults.integer(forKey: "siri_todayStudyMinutes")
        let sessions = defaults.integer(forKey: "siri_todaySessions")

        if minutes == 0 && sessions == 0 {
            return .result(dialog: "You haven't studied yet today. Time to get started!")
        }

        let hours = minutes / 60
        let mins = minutes % 60
        let timeStr = hours > 0 ? "\(hours) hours and \(mins) minutes" : "\(mins) minutes"
        return .result(dialog: "You've studied for \(timeStr) today with \(sessions) completed sessions.")
    }
}

// MARK: - Shortcuts Provider

struct StudyTimerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartStudyIntent(),
            phrases: [
                "Start studying with \(.applicationName)",
                "Begin a study session in \(.applicationName)",
                "Start focus timer in \(.applicationName)"
            ],
            shortTitle: "Start Study",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: TodayStatsIntent(),
            phrases: [
                "How much did I study today with \(.applicationName)",
                "Show my study stats in \(.applicationName)"
            ],
            shortTitle: "Today's Stats",
            systemImageName: "chart.bar.fill"
        )
    }
}

// MARK: - Notification names

extension Notification.Name {
    static let siriStartStudy = Notification.Name("siriStartStudy")
    static let siriPauseStudy = Notification.Name("siriPauseStudy")
}
