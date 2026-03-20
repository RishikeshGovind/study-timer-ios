//
//  AppStoreScreenshotSeeder.swift
//  study-timer
//
//  Generates realistic seeded data for App Store screenshots.
//

import Foundation
import SwiftData

@MainActor
enum AppStoreScreenshotSeeder {
    static func seedIfNeeded(into context: ModelContext, referenceDate: Date = AppClock.now) {
        guard AppRuntime.isScreenshotMode else { return }

        let existingDescriptor = FetchDescriptor<StudySession>()
        if let existing = try? context.fetchCount(existingDescriptor), existing > 0 {
            return
        }

        seedLabels(into: context)
        seedProfiles(into: context)
        seedPlannerTasks(into: context)
        seedSessions(into: context, referenceDate: referenceDate)

        try? context.save()
    }

    static func applyDemoDefaults() {
        guard AppRuntime.isScreenshotMode else { return }

        let settings = TimerSettings(
            clockStyle: .ring,
            studyMinutes: 50,
            shortBreakMinutes: 10,
            longBreakMinutes: 20,
            sessionsBeforeLongBreak: 4,
            autoStartNextSession: false,
            dailyGoalMinutes: 180
        )
        settings.save()

        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set(false, forKey: "dailyReminderEnabled")
        UserDefaults.standard.set(false, forKey: "com.focusstudytimer.premium.active")
    }

    private static func seedLabels(into context: ModelContext) {
        let labels: [(String, String)] = [
            ("Algorithms", "5B8CFF"),
            ("Physics", "B06CFF"),
            ("Biology", "4FD7C7"),
            ("Writing", "FF9D57"),
            ("French", "FF6B8A")
        ]

        for (name, colorHex) in labels {
            context.insert(TaskLabel(name: name, colorHex: colorHex))
        }
    }

    private static func seedProfiles(into context: ModelContext) {
        let profiles = [
            FocusProfile(name: "Deep Work", studyMinutes: 50, shortBreakMinutes: 10, longBreakMinutes: 20, sessionsBeforeLongBreak: 4),
            FocusProfile(name: "Sprint Review", studyMinutes: 25, shortBreakMinutes: 5, longBreakMinutes: 15, sessionsBeforeLongBreak: 4),
            FocusProfile(name: "Exam Prep", studyMinutes: 45, shortBreakMinutes: 10, longBreakMinutes: 20, sessionsBeforeLongBreak: 3)
        ]

        for profile in profiles {
            context.insert(profile)
        }
    }

    private static func seedPlannerTasks(into context: ModelContext) {
        let tasks = [
            StudyTask(title: "Revise graph algorithms", estimatedMinutes: 50, sortOrder: 0, subjectName: "Algorithms"),
            StudyTask(title: "Finish lab report summary", estimatedMinutes: 30, sortOrder: 1, subjectName: "Physics"),
            StudyTask(title: "Review cell transport flashcards", estimatedMinutes: 25, sortOrder: 2, subjectName: "Biology"),
            StudyTask(title: "Draft scholarship essay intro", estimatedMinutes: 35, sortOrder: 3, subjectName: "Writing"),
            StudyTask(title: "Practice French speaking prompts", estimatedMinutes: 20, sortOrder: 4, subjectName: "French")
        ]

        tasks[0].isCompleted = true
        tasks[0].actualMinutes = 48
        tasks[1].actualMinutes = 20

        for task in tasks {
            context.insert(task)
        }
    }

    private static func seedSessions(into context: ModelContext, referenceDate: Date) {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: referenceDate)
        let subjects = ["Algorithms", "Physics", "Biology", "Writing", "French"]

        for offset in 0..<30 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { continue }

            // Keep the last 12 days active for a strong current streak.
            let shouldStudyToday = offset < 12 || offset % 4 != 0
            guard shouldStudyToday else { continue }

            let sessionCount: Int
            switch offset % 5 {
            case 0: sessionCount = 3
            case 1, 2: sessionCount = 2
            default: sessionCount = 1
            }

            for sessionIndex in 0..<sessionCount {
                let startHour = 7 + (sessionIndex * 3) + (offset % 2)
                guard let startDate = calendar.date(bySettingHour: startHour, minute: 20, second: 0, of: day) else {
                    continue
                }

                let plannedMinutes = sessionIndex == 0 ? 50 : (sessionIndex == 1 ? 40 : 30)
                let completionDelta = (offset + sessionIndex) % 6 == 0 ? 5 : 0
                let completedMinutes = max(plannedMinutes - completionDelta, 20)
                let wasCompleted = completionDelta == 0
                let endDate = startDate.addingTimeInterval(TimeInterval(completedMinutes * 60))
                let subject = subjects[(offset + sessionIndex) % subjects.count]

                let session = StudySession(
                    type: .study,
                    startDate: startDate,
                    endDate: endDate,
                    durationSeconds: plannedMinutes * 60,
                    completedSeconds: completedMinutes * 60,
                    wasCompleted: wasCompleted,
                    outcome: wasCompleted ? .timerCompleted : .finishedEarly,
                    earnedCycleCredit: wasCompleted,
                    taskLabelName: subject,
                    intention: intention(for: subject, offset: offset)
                )

                session.focusRating = 3 + ((offset + sessionIndex) % 3)
                session.reflectionGoalMet = wasCompleted ? 2 : 1
                session.reflectionNote = reflection(for: subject, wasCompleted: wasCompleted, offset: offset)
                if (offset + sessionIndex) % 7 == 0 {
                    session.distractions = "Phone,Noise"
                }

                context.insert(session)
            }
        }
    }

    private static func intention(for subject: String, offset: Int) -> String {
        switch (subject, offset % 3) {
        case ("Algorithms", _):
            return "Finish one graph problem set and review mistakes."
        case ("Physics", _):
            return "Work through motion equations and summarize key formulas."
        case ("Biology", _):
            return "Revise one chapter and quiz key concepts from memory."
        case ("Writing", _):
            return "Draft a focused section and tighten weak sentences."
        default:
            return "Practice recall and speaking confidence for 20 minutes."
        }
    }

    private static func reflection(for subject: String, wasCompleted: Bool, offset: Int) -> String {
        if wasCompleted {
            return offset % 2 == 0
                ? "Strong focus today. The session felt clear and manageable."
                : "Good momentum overall. I should keep this same structure tomorrow."
        }

        return "Stopped a little early, but the material still moved forward."
    }
}
