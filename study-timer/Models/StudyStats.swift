//
//  StudyStats.swift
//  study-timer
//
//  Focus Study Timer – Aggregated statistics model.
//

import Foundation

/// A lightweight value type used by the Stats dashboard.
struct DailyStudyStats: Identifiable {
    let id = UUID()
    let date: Date
    var totalStudySeconds: Int
    var completedSessions: Int
}

/// Overall statistics snapshot.
struct StudyStats {
    var todayStudySeconds: Int = 0
    var todayCompletedSessions: Int = 0
    var weeklyData: [DailyStudyStats] = []
    var currentStreak: Int = 0

    // MARK: - Formatted helpers

    var todayStudyTimeFormatted: String {
        let hours = todayStudySeconds / 3600
        let minutes = (todayStudySeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}
