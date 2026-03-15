//
//  SpacedRepetitionService.swift
//  study-timer
//
//  Focus Study Timer – Analyzes subject study history and suggests
//  which subjects need review based on the forgetting curve.
//

import Foundation
import SwiftData
import UserNotifications

@MainActor
final class SpacedRepetitionService {

    /// A subject that may need review.
    struct SubjectNudge: Identifiable {
        let id = UUID()
        let subject: String
        let daysSinceLastStudy: Int
        let urgency: Urgency

        enum Urgency: Comparable {
            case low      // 2-3 days
            case medium   // 4-6 days
            case high     // 7+ days

            var label: String {
                switch self {
                case .low:    return "Good"
                case .medium: return "Review soon"
                case .high:   return "Overdue"
                }
            }

            var icon: String {
                switch self {
                case .low:    return "checkmark.circle.fill"
                case .medium: return "exclamationmark.triangle.fill"
                case .high:   return "flame.fill"
                }
            }

            var colorName: String {
                switch self {
                case .low:    return "green"
                case .medium: return "orange"
                case .high:   return "red"
                }
            }
        }
    }

    /// Analyze all study sessions and return subjects that need review.
    static func analyze(modelContext: ModelContext) -> [SubjectNudge] {
        let predicate = #Predicate<StudySession> { $0.type == "study" }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate, sortBy: [SortDescriptor(\.startDate, order: .reverse)])
        let allSessions = (try? modelContext.fetch(descriptor)) ?? []

        // Find the most recent session date for each subject
        var latestBySubject: [String: Date] = [:]
        for session in allSessions {
            let name = session.taskLabelName ?? "General"
            if latestBySubject[name] == nil {
                latestBySubject[name] = session.startDate
            }
        }

        let today = Calendar.current.startOfDay(for: Date())
        var nudges: [SubjectNudge] = []

        for (subject, lastDate) in latestBySubject {
            let daysSince = Calendar.current.dateComponents([.day], from: lastDate, to: today).day ?? 0

            let urgency: SubjectNudge.Urgency
            if daysSince >= 7 {
                urgency = .high
            } else if daysSince >= 4 {
                urgency = .medium
            } else if daysSince >= 2 {
                urgency = .low
            } else {
                continue // studied recently, no nudge needed
            }

            nudges.append(SubjectNudge(subject: subject, daysSinceLastStudy: daysSince, urgency: urgency))
        }

        return nudges.sorted { $0.urgency > $1.urgency }
    }

    /// Schedule a local notification for the most overdue subject.
    static func scheduleNudgeNotification(modelContext: ModelContext) {
        let nudges = analyze(modelContext: modelContext)
        guard let top = nudges.first, top.urgency >= .medium else { return }

        let content = UNMutableNotificationContent()
        content.title = "Time to review \(top.subject)"
        content.body = "You haven't studied \(top.subject) in \(top.daysSinceLastStudy) days. The forgetting curve says now is ideal!"
        content.sound = .default

        // Fire tomorrow at 9 AM
        var dateComps = DateComponents()
        dateComps.hour = 9
        dateComps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComps, repeats: false)
        let request = UNNotificationRequest(identifier: "spacedRepetition_\(top.subject)", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }
}
