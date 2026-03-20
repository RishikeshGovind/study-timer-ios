//
//  StudySessionAnalytics.swift
//  study-timer
//
//  Shared analytics helpers for study-session derived stats.
//

import Foundation

enum StudySessionAnalytics {
    /// Counts the active streak ending on `referenceDate`.
    /// A streak day requires at least one completed study session.
    static func activeStreak(
        from sessions: [StudySession],
        referenceDate: Date = AppClock.now,
        calendar: Calendar = .current
    ) -> Int {
        let completedDays = Set(
            sessions
                .filter { $0.type == "study" && $0.wasCompleted }
                .map { calendar.startOfDay(for: $0.startDate) }
        )

        var streak = 0
        var cursor = calendar.startOfDay(for: referenceDate)

        while completedDays.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        return streak
    }
}
