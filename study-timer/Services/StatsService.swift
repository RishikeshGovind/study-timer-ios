//
//  StatsService.swift
//  study-timer
//
//  Focus Study Timer – Reads / writes StudySession records through SwiftData.
//

import Foundation
import SwiftData

/// Provides convenience methods to persist and query study sessions.
@MainActor
final class StatsService {
    private let modelContext: ModelContext

    /// The most recently inserted session (for reflection save-back).
    private(set) var lastInsertedSession: StudySession?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Write

    /// Record a completed (or abandoned) session.
    func recordSession(type: SessionType,
                       startDate: Date,
                       durationSeconds: Int,
                       completedSeconds: Int,
                       wasCompleted: Bool,
                       outcome: SessionOutcome? = nil,
                       earnedCycleCredit: Bool? = nil,
                       taskLabelName: String? = nil,
                       intention: String? = nil,
                       distractions: String? = nil) {
        let session = StudySession(
            type: type,
            startDate: startDate,
            endDate: Date(),
            durationSeconds: durationSeconds,
            completedSeconds: completedSeconds,
            wasCompleted: wasCompleted,
            outcome: outcome,
            earnedCycleCredit: earnedCycleCredit,
            taskLabelName: taskLabelName,
            intention: intention
        )
        session.distractions = distractions
        modelContext.insert(session)
        try? modelContext.save()
        lastInsertedSession = session
    }

    // MARK: - Read

    /// Fetch all study-type sessions for a given day.
    func studySessions(for date: Date) -> [StudySession] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        let predicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= start &&
            $0.startDate < end
        }

        let descriptor = FetchDescriptor<StudySession>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.startDate)]
        )

        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Build the aggregated stats snapshot.
    func buildStats() -> StudyStats {
        let today = AppClock.now
        let todaySessions = studySessions(for: today)

        let todayStudySeconds = todaySessions.reduce(0) { $0 + $1.completedSeconds }
        let todayCompleted = todaySessions.filter(\.wasCompleted).count

        // Weekly data (last 7 days)
        var weeklyData: [DailyStudyStats] = []
        let calendar = Calendar.current
        for offset in (0..<7).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let sessions = studySessions(for: day)
            let seconds = sessions.reduce(0) { $0 + $1.completedSeconds }
            let completed = sessions.filter(\.wasCompleted).count
            weeklyData.append(DailyStudyStats(
                date: day,
                totalStudySeconds: seconds,
                completedSessions: completed
            ))
        }

        let allPredicate = #Predicate<StudySession> { $0.type == "study" }
        let allDescriptor = FetchDescriptor<StudySession>(predicate: allPredicate)
        let allSessions = (try? modelContext.fetch(allDescriptor)) ?? []
        let streak = StudySessionAnalytics.activeStreak(from: allSessions, referenceDate: today, calendar: calendar)

        return StudyStats(
            todayStudySeconds: todayStudySeconds,
            todayCompletedSessions: todayCompleted,
            weeklyData: weeklyData,
            currentStreak: streak
        )
    }
}
