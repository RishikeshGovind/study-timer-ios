//
//  StudySession.swift
//  study-timer
//
//  Focus Study Timer – Persisted study session record (SwiftData).
//

import Foundation
import SwiftData

/// The phase of a Pomodoro cycle.
enum SessionType: String, Codable {
    case study
    case shortBreak
    case longBreak
}

/// A single completed (or abandoned) study / break session.
@Model
final class StudySession {
    var id: UUID
    var type: String           // SessionType rawValue
    var startDate: Date
    var endDate: Date
    var durationSeconds: Int   // planned duration
    var completedSeconds: Int  // actual focused seconds
    var wasCompleted: Bool
    var taskLabelName: String? // optional subject tag

    // Intention & Reflection
    var intention: String?       // what the student planned to accomplish
    var reflectionGoalMet: Int?  // 0 = no, 1 = partially, 2 = yes
    var focusRating: Int?        // 1-5 self-rated focus quality
    var reflectionNote: String?  // optional free-text note

    // Distraction tracking
    var distractions: String?    // comma-separated distraction tags logged during pauses

    init(type: SessionType,
         startDate: Date,
         endDate: Date = Date(),
         durationSeconds: Int,
         completedSeconds: Int,
         wasCompleted: Bool,
         taskLabelName: String? = nil,
         intention: String? = nil) {
        self.id = UUID()
        self.type = type.rawValue
        self.startDate = startDate
        self.endDate = endDate
        self.durationSeconds = durationSeconds
        self.completedSeconds = completedSeconds
        self.wasCompleted = wasCompleted
        self.taskLabelName = taskLabelName
        self.intention = intention
    }

    var sessionType: SessionType {
        SessionType(rawValue: type) ?? .study
    }
}
