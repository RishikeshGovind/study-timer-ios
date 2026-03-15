//
//  StudyTask.swift
//  study-timer
//
//  Focus Study Timer – A queued study task for the session planner.
//

import Foundation
import SwiftData

@Model
final class StudyTask {
    var id: UUID
    var title: String
    var estimatedMinutes: Int
    var actualMinutes: Int
    var isCompleted: Bool
    var sortOrder: Int
    var createdAt: Date
    var subjectName: String?

    init(title: String,
         estimatedMinutes: Int = 25,
         sortOrder: Int = 0,
         subjectName: String? = nil) {
        self.id = UUID()
        self.title = title
        self.estimatedMinutes = estimatedMinutes
        self.actualMinutes = 0
        self.isCompleted = false
        self.sortOrder = sortOrder
        self.createdAt = Date()
        self.subjectName = subjectName
    }
}
