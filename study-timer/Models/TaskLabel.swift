//
//  TaskLabel.swift
//  study-timer
//
//  Focus Study Timer – User-defined subject / task labels for sessions.
//

import Foundation
import SwiftData

/// A user-created subject label (e.g. "Math", "Physics").
@Model
final class TaskLabel {
    var id: UUID
    var name: String
    var colorHex: String  // stored as hex for simplicity
    var createdAt: Date

    init(name: String, colorHex: String = "007AFF") {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.createdAt = Date()
    }
}
