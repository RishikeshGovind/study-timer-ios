//
//  LiveActivityService.swift
//  study-timer
//
//  Focus Study Timer – Manages Live Activities via ActivityKit.
//

import Foundation
import ActivityKit

/// Starts, updates, and ends the study-timer Live Activity.
final class LiveActivityService {
    static let shared = LiveActivityService()
    private init() {}

    private var currentActivity: Activity<StudyTimerAttributes>?

    /// Start a new Live Activity for the current session.
    func startActivity(sessionType: SessionType,
                       totalSeconds: Int,
                       remainingSeconds: Int) {
        guard AppCapabilities.supportsLiveActivities else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = StudyTimerAttributes(
            sessionType: sessionType.rawValue,
            startedAt: Date()
        )

        let state = StudyTimerAttributes.ContentState(
            remainingSeconds: remainingSeconds,
            totalSeconds: totalSeconds,
            sessionLabel: sessionType.label,
            isRunning: true
        )

        let content = ActivityContent(state: state, staleDate: nil)

        do {
            currentActivity = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        } catch {
            print("Failed to start Live Activity: \(error.localizedDescription)")
        }
    }

    /// Update the countdown.
    func updateActivity(remainingSeconds: Int,
                        totalSeconds: Int,
                        sessionLabel: String,
                        isRunning: Bool) {
        guard AppCapabilities.supportsLiveActivities else { return }
        let state = StudyTimerAttributes.ContentState(
            remainingSeconds: remainingSeconds,
            totalSeconds: totalSeconds,
            sessionLabel: sessionLabel,
            isRunning: isRunning
        )
        let content = ActivityContent(state: state, staleDate: nil)

        Task {
            await currentActivity?.update(content)
        }
    }

    /// End the current Live Activity.
    func endActivity() {
        guard AppCapabilities.supportsLiveActivities else {
            currentActivity = nil
            return
        }
        let finalState = StudyTimerAttributes.ContentState(
            remainingSeconds: 0,
            totalSeconds: 0,
            sessionLabel: "Done",
            isRunning: false
        )
        let content = ActivityContent(state: finalState, staleDate: nil)

        Task {
            await currentActivity?.end(content, dismissalPolicy: .default)
            currentActivity = nil
        }
    }
}

// MARK: - SessionType helpers

extension SessionType {
    var label: String {
        switch self {
        case .study:      return "Study"
        case .shortBreak: return "Short Break"
        case .longBreak:  return "Long Break"
        }
    }
}
