//
//  StudyTimerAttributes.swift
//  study-timer
//
//  Focus Study Timer – ActivityKit attributes for Live Activities.
//

import Foundation
import ActivityKit

/// Defines the static & dynamic data for the Live Activity.
struct StudyTimerAttributes: ActivityAttributes {
    /// Static context that doesn't change during the activity.
    public struct ContentState: Codable, Hashable {
        var remainingSeconds: Int
        var totalSeconds: Int
        var sessionLabel: String   // e.g. "Study", "Short Break"
        var isRunning: Bool
    }

    /// Fixed values set when the activity starts.
    var sessionType: String
    var startedAt: Date
}
