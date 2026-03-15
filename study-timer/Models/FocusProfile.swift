//
//  FocusProfile.swift
//  study-timer
//
//  Focus Study Timer – Named timer presets (SwiftData).
//

import Foundation
import SwiftData

/// A saved focus profile / preset with custom durations.
@Model
final class FocusProfile {
    var id: UUID
    var name: String
    var studyMinutes: Int
    var shortBreakMinutes: Int
    var longBreakMinutes: Int
    var sessionsBeforeLongBreak: Int
    var createdAt: Date

    init(name: String,
         studyMinutes: Int = 25,
         shortBreakMinutes: Int = 5,
         longBreakMinutes: Int = 15,
         sessionsBeforeLongBreak: Int = 4) {
        self.id = UUID()
        self.name = name
        self.studyMinutes = studyMinutes
        self.shortBreakMinutes = shortBreakMinutes
        self.longBreakMinutes = longBreakMinutes
        self.sessionsBeforeLongBreak = sessionsBeforeLongBreak
        self.createdAt = Date()
    }

    /// Convert this profile to TimerSettings.
    var asTimerSettings: TimerSettings {
        TimerSettings(
            studyMinutes: studyMinutes,
            shortBreakMinutes: shortBreakMinutes,
            longBreakMinutes: longBreakMinutes,
            sessionsBeforeLongBreak: sessionsBeforeLongBreak
        )
    }
}
