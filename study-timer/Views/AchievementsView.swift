//
//  AchievementsView.swift
//  study-timer
//
//  Focus Study Timer – Badge gallery showing unlocked and locked achievements.
//

import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @StateObject private var manager = AchievementManager.shared

    private var p: ThemeManager.StatsPalette { theme.statsPalette }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Summary
                HStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("\(manager.unlockedCount)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [p.amber, p.coral], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                        Text("Unlocked")
                            .font(.caption)
                            .foregroundStyle(p.textMuted)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        Text("\(manager.totalCount)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(p.textSecondary)
                        Text("Total")
                            .font(.caption)
                            .foregroundStyle(p.textMuted)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        let pct = manager.totalCount > 0
                            ? Int(Double(manager.unlockedCount) / Double(manager.totalCount) * 100)
                            : 0
                        Text("\(pct)%")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [p.cyan, p.mint], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                        Text("Complete")
                            .font(.caption)
                            .foregroundStyle(p.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding()
                .glassCard(level: .raised)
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
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func achievementSection(title: String, achievements: [Achievement]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)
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
        let palette = badgePalette(for: achievement.category)

        return VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(
                        unlocked
                            ? LinearGradient(colors: [palette.primary.opacity(0.22), palette.secondary.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Color.white.opacity(0.07), Color.white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 56, height: 56)
                    .overlay(
                        Circle()
                            .strokeBorder(unlocked ? palette.primary.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                    )

                Image(systemName: achievement.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(unlocked ? palette.primary : Color.white.opacity(0.25))
            }

            Text(achievement.title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(unlocked ? p.textPrimary : p.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(achievement.description)
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(unlocked ? p.textMuted : Color.white.opacity(0.35))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(unlocked ? palette.card : Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(unlocked ? palette.primary.opacity(0.20) : Color.white.opacity(0.06), lineWidth: 1)
                )
        )
        .opacity(unlocked ? 1 : 0.62)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(achievement.title), \(unlocked ? "unlocked" : "locked")")
    }

    private func badgePalette(for category: AchievementCategory) -> (primary: Color, secondary: Color, card: Color) {
        switch category {
        case .sessions:
            return (
                primary: Color(red: 0.34, green: 0.82, blue: 1.0),
                secondary: Color(red: 0.53, green: 0.54, blue: 0.98),
                card: Color(red: 0.16, green: 0.28, blue: 0.42).opacity(0.34)
            )
        case .time:
            return (
                primary: Color(red: 1.0, green: 0.73, blue: 0.27),
                secondary: Color(red: 1.0, green: 0.52, blue: 0.31),
                card: Color(red: 0.36, green: 0.24, blue: 0.10).opacity(0.34)
            )
        case .streak:
            return (
                primary: Color(red: 1.0, green: 0.49, blue: 0.38),
                secondary: Color(red: 1.0, green: 0.68, blue: 0.29),
                card: Color(red: 0.38, green: 0.16, blue: 0.14).opacity(0.34)
            )
        case .milestone:
            return (
                primary: Color(red: 0.67, green: 0.49, blue: 0.98),
                secondary: Color(red: 0.40, green: 0.84, blue: 0.90),
                card: Color(red: 0.21, green: 0.16, blue: 0.35).opacity(0.34)
            )
        }
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
            .environmentObject(ThemeManager())
    }
}
