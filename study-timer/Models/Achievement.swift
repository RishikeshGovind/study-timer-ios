//
//  Achievement.swift
//  study-timer
//
//  Focus Study Timer – Achievement / badge definitions and tracking.
//

import Foundation
import Combine

/// A single achievement definition.
struct Achievement: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let requirement: Int         // threshold value
    let category: AchievementCategory
}

enum AchievementCategory: String, CaseIterable {
    case sessions = "Sessions"
    case time = "Study Time"
    case streak = "Streaks"
    case milestone = "Milestones"
}

/// Manages achievement state and unlocking.
final class AchievementManager: ObservableObject {
    static let shared = AchievementManager()

    @Published var unlockedIDs: Set<String>

    private static let key = "com.focusstudytimer.achievements"

    private init() {
        let saved = UserDefaults.standard.stringArray(forKey: Self.key) ?? []
        self.unlockedIDs = Set(saved)
    }

    /// All available achievements.
    static let all: [Achievement] = [
        // Sessions
        Achievement(id: "first_session", title: "First Step", description: "Complete your first study session", icon: "1.circle.fill", requirement: 1, category: .sessions),
        Achievement(id: "10_sessions", title: "Getting Started", description: "Complete 10 study sessions", icon: "10.circle.fill", requirement: 10, category: .sessions),
        Achievement(id: "50_sessions", title: "Consistent", description: "Complete 50 study sessions", icon: "star.fill", requirement: 50, category: .sessions),
        Achievement(id: "100_sessions", title: "Century", description: "Complete 100 study sessions", icon: "star.circle.fill", requirement: 100, category: .sessions),
        Achievement(id: "500_sessions", title: "Dedicated", description: "Complete 500 study sessions", icon: "trophy.fill", requirement: 500, category: .sessions),

        // Study time
        Achievement(id: "1_hour", title: "First Hour", description: "Study for a total of 1 hour", icon: "clock.fill", requirement: 1, category: .time),
        Achievement(id: "10_hours", title: "Double Digits", description: "Study for a total of 10 hours", icon: "clock.badge.checkmark.fill", requirement: 10, category: .time),
        Achievement(id: "50_hours", title: "Half Century", description: "Study for a total of 50 hours", icon: "hourglass", requirement: 50, category: .time),
        Achievement(id: "100_hours", title: "Centurion", description: "Study for a total of 100 hours", icon: "medal.fill", requirement: 100, category: .time),

        // Streaks
        Achievement(id: "3_day_streak", title: "Three-peat", description: "Maintain a 3-day study streak", icon: "flame.fill", requirement: 3, category: .streak),
        Achievement(id: "7_day_streak", title: "Week Warrior", description: "Maintain a 7-day study streak", icon: "flame.circle.fill", requirement: 7, category: .streak),
        Achievement(id: "14_day_streak", title: "Fortnight Focus", description: "Maintain a 14-day streak", icon: "bolt.fill", requirement: 14, category: .streak),
        Achievement(id: "30_day_streak", title: "Monthly Master", description: "Maintain a 30-day streak", icon: "crown.fill", requirement: 30, category: .streak),

        // Milestones
        Achievement(id: "night_owl", title: "Night Owl", description: "Study after 10 PM", icon: "moon.stars.fill", requirement: 22, category: .milestone),
        Achievement(id: "early_bird", title: "Early Bird", description: "Study before 7 AM", icon: "sunrise.fill", requirement: 7, category: .milestone),
    ]

    /// Check and unlock achievements based on current stats.
    func evaluateAchievements(totalSessions: Int, totalHours: Int, currentStreak: Int, sessionHour: Int) {
        var newUnlocks: [String] = []

        for achievement in Self.all {
            guard !unlockedIDs.contains(achievement.id) else { continue }

            var unlocked = false
            switch achievement.category {
            case .sessions:
                unlocked = totalSessions >= achievement.requirement
            case .time:
                unlocked = totalHours >= achievement.requirement
            case .streak:
                unlocked = currentStreak >= achievement.requirement
            case .milestone:
                if achievement.id == "night_owl" {
                    unlocked = sessionHour >= 22
                } else if achievement.id == "early_bird" {
                    unlocked = sessionHour < 7
                }
            }

            if unlocked {
                newUnlocks.append(achievement.id)
            }
        }

        if !newUnlocks.isEmpty {
            unlockedIDs.formUnion(newUnlocks)
            save()
        }
    }

    var unlockedCount: Int { unlockedIDs.count }
    var totalCount: Int { Self.all.count }

    func isUnlocked(_ id: String) -> Bool {
        unlockedIDs.contains(id)
    }

    private func save() {
        UserDefaults.standard.set(Array(unlockedIDs), forKey: Self.key)
    }
}
