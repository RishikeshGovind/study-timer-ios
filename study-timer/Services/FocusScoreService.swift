//
//  FocusScoreService.swift
//  study-timer
//
//  Focus Study Timer – Computes a 0-100 Focus Score from multiple signals.
//

import Foundation
import SwiftData

@MainActor
final class FocusScoreService {

    /// Compute a 0-100 focus score from recent session data.
    ///
    /// Components (25 pts each):
    /// - Completion rate: % of sessions completed (not abandoned)
    /// - Consistency: streak days / 7, capped at 1.0
    /// - Self-rated focus: average focusRating / 5
    /// - Goal achievement: average reflectionGoalMet / 2
    static func computeScore(sessions: [StudySession], streak: Int) -> FocusScoreResult {
        guard !sessions.isEmpty else {
            return FocusScoreResult(total: 0, completion: 0, consistency: 0, focusQuality: 0, goalRate: 0)
        }

        // 1. Completion rate (25 pts)
        let studySessions = sessions.filter { $0.type == "study" }
        let completionRate: Double = studySessions.isEmpty ? 0 :
            Double(studySessions.filter(\.wasCompleted).count) / Double(studySessions.count)
        let completionScore = completionRate * 25

        // 2. Consistency (25 pts) — streak / 7 capped
        let consistencyScore = min(Double(streak) / 7.0, 1.0) * 25

        // 3. Self-rated focus quality (25 pts)
        let rated = studySessions.compactMap(\.focusRating)
        let focusAvg: Double = rated.isEmpty ? 0 : Double(rated.reduce(0, +)) / Double(rated.count)
        let focusScore = (focusAvg / 5.0) * 25

        // 4. Goal achievement (25 pts)
        let reflected = studySessions.compactMap(\.reflectionGoalMet)
        let goalAvg: Double = reflected.isEmpty ? 0 : Double(reflected.reduce(0, +)) / Double(reflected.count)
        let goalScore = (goalAvg / 2.0) * 25

        let total = Int(completionScore + consistencyScore + focusScore + goalScore)

        return FocusScoreResult(
            total: min(total, 100),
            completion: Int(completionScore),
            consistency: Int(consistencyScore),
            focusQuality: Int(focusScore),
            goalRate: Int(goalScore)
        )
    }
}

struct FocusScoreResult {
    let total: Int
    let completion: Int
    let consistency: Int
    let focusQuality: Int
    let goalRate: Int

    var grade: String {
        switch total {
        case 90...100: return "A+"
        case 80..<90:  return "A"
        case 70..<80:  return "B"
        case 60..<70:  return "C"
        case 50..<60:  return "D"
        default:       return "F"
        }
    }

    var gradeColor: String {
        switch total {
        case 80...100: return "green"
        case 60..<80:  return "orange"
        default:       return "red"
        }
    }
}
