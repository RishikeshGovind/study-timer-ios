//
//  FocusScoreView.swift
//  study-timer
//
//  Focus Study Timer – Visualizes the student's 0-100 Focus Score
//  with a ring gauge and component breakdown.
//

import SwiftUI
import SwiftData

struct FocusScoreView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var theme: ThemeManager
    @State private var score = FocusScoreResult(total: 0, completion: 0, consistency: 0, focusQuality: 0, goalRate: 0)
    @State private var ringProgress: Double = 0

    private var p: ThemeManager.StatsPalette { theme.statsPalette }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                scoreRing
                gradeLabel
                breakdownCards
                tips
            }
            .padding(.vertical)
        }
        .navigationTitle("Focus Score")
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear {
            computeScore()
            withAnimation(.spring(response: 0.75, dampingFraction: 0.86)) {
                ringProgress = Double(score.total) / 100.0
            }
        }
    }

    // MARK: - Score Ring

    private var scoreRing: some View {
        ZStack {
            // Glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [gradeColor.opacity(0.35), p.magenta.opacity(0.16), .clear],
                        center: .center,
                        startRadius: 30,
                        endRadius: 140
                    )
                )
                .frame(width: 240, height: 240)
                .blur(radius: 20)

            // Track
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 14)
                .frame(width: 180, height: 180)

            // Progress
            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(
                    AngularGradient(
                        colors: [p.amber, p.coral, p.magenta, p.cyan, p.amber],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(-90))

            // Number
            VStack(spacing: 4) {
                Text("\(score.total)")
                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Text("out of 100")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }
        }
    }

    // MARK: - Grade label

    private var gradeLabel: some View {
        Text(score.grade)
            .font(.system(size: 20, weight: .black, design: .rounded))
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .foregroundStyle(.white)
            .background(
                LinearGradient(colors: [gradeColor.opacity(0.82), p.magenta.opacity(0.75)], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(Capsule())
    }

    // MARK: - Breakdown

    private var breakdownCards: some View {
        VStack(spacing: 12) {
            Text("Breakdown")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)

            VStack(spacing: 10) {
                componentRow(title: "Completion", points: score.completion, max: 25, icon: "checkmark.circle.fill", color: p.mint)
                componentRow(title: "Consistency", points: score.consistency, max: 25, icon: "flame.fill", color: p.amber)
                componentRow(title: "Focus", points: score.focusQuality, max: 25, icon: "brain.head.profile", color: p.magenta)
                componentRow(title: "Goals Met", points: score.goalRate, max: 25, icon: "target", color: p.cyan)
            }
            .padding(14)
            .glassCard()
        }
        .padding(.horizontal)
    }

    private func componentRow(title: String, points: Int, max: Int, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Spacer()
                Text("\(points)/\(max)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 6)
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * CGFloat(points) / CGFloat(max), height: 6)
                }
            }
            .frame(height: 6)
        }
    }

    // MARK: - Tips

    private var tips: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How to improve")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)

            if score.completion < 20 {
                tipRow(icon: "checkmark.circle", text: "Try to complete sessions instead of resetting early.")
            }
            if score.consistency < 20 {
                tipRow(icon: "calendar", text: "Study every day to build your streak — even 15 minutes counts.")
            }
            if score.focusQuality < 20 {
                tipRow(icon: "brain", text: "Remove distractions before starting. Rate your focus after each session.")
            }
            if score.goalRate < 20 {
                tipRow(icon: "target", text: "Set a clear intention before each session and check if you achieved it.")
            }
            if score.total >= 80 {
                tipRow(icon: "star.fill", text: "You're doing great! Keep this consistency going.")
            }
        }
        .padding()
        .glassCard(level: .raised)
        .padding(.horizontal)
    }

    private func tipRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(p.textMuted)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(p.textSecondary)
        }
    }

    // MARK: - Helpers

    private var gradeColor: Color {
        switch score.gradeColor {
        case "green":  return .green
        case "orange": return .orange
        default:       return .red
        }
    }

    private func computeScore() {
        // Last 7 days of sessions
        let calendar = Calendar.current
        guard let weekAgo = calendar.date(byAdding: .day, value: -7, to: AppClock.now) else { return }
        let predicate = #Predicate<StudySession> {
            $0.type == "study" && $0.startDate >= weekAgo
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []

        let streak = StudySessionAnalytics.activeStreak(
            from: sessions,
            referenceDate: AppClock.now,
            calendar: calendar
        )

        score = FocusScoreService.computeScore(sessions: sessions, streak: streak)
    }
}

#Preview {
    NavigationStack {
        FocusScoreView()
            .environmentObject(ThemeManager())
    }
}
