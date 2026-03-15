//
//  AchievementsView.swift
//  study-timer
//
//  Focus Study Timer – Badge gallery showing unlocked and locked achievements.
//

import SwiftUI

struct AchievementsView: View {
    @StateObject private var manager = AchievementManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Summary
                HStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("\(manager.unlockedCount)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Unlocked")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        Text("\(manager.totalCount)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                        Text("Total")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        let pct = manager.totalCount > 0
                            ? Int(Double(manager.unlockedCount) / Double(manager.totalCount) * 100)
                            : 0
                        Text("\(pct)%")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.blue)
                        Text("Complete")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding()
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)

                // Grouped by category
                ForEach(AchievementCategory.allCases, id: \.self) { category in
                    let achievements = AchievementManager.all.filter { $0.category == category }
                    achievementSection(title: category.rawValue, achievements: achievements)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Achievements")
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func achievementSection(title: String, achievements: [Achievement]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                spacing: 16
            ) {
                ForEach(achievements) { achievement in
                    achievementBadge(achievement)
                }
            }
            .padding(.horizontal)
        }
    }

    private func achievementBadge(_ achievement: Achievement) -> some View {
        let unlocked = manager.isUnlocked(achievement.id)
        return VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(unlocked ? Color.accentColor.opacity(0.15) : Color.white.opacity(0.06))
                    .frame(width: 56, height: 56)

                Image(systemName: achievement.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(unlocked ? Color.accentColor : Color.white.opacity(0.25))
            }

            Text(achievement.title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(achievement.description)
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .opacity(unlocked ? 1 : 0.5)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(achievement.title), \(unlocked ? "unlocked" : "locked")")
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
    }
}
