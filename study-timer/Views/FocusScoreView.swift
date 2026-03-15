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
    @State private var score = FocusScoreResult(total: 0, completion: 0, consistency: 0, focusQuality: 0, goalRate: 0)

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
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { computeScore() }
    }

    // MARK: - Score Ring

    private var scoreRing: some View {
        ZStack {
            // Glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [gradeColor.opacity(0.3), .clear],
                        center: .center,
                        startRadius: 30,
                        endRadius: 140
                    )
                )
                .frame(width: 240, height: 240)
                .blur(radius: 20)

            // Track
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 16)
                .frame(width: 180, height: 180)

            // Progress
            Circle()
                .trim(from: 0, to: Double(score.total) / 100.0)
                .stroke(
                    AngularGradient(
                        colors: [gradeColor.opacity(0.5), gradeColor],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(-90))

            // Number
            VStack(spacing: 4) {
                Text("\(score.total)")
                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("out of 100")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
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
            .background(gradeColor)
            .clipShape(Capsule())
    }

    // MARK: - Breakdown

    private var breakdownCards: some View {
        VStack(spacing: 12) {
            Text("Breakdown")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            HStack(spacing: 12) {
                componentCard(title: "Completion", points: score.completion, max: 25, icon: "checkmark.circle.fill", color: .green)
                componentCard(title: "Consistency", points: score.consistency, max: 25, icon: "flame.fill", color: .orange)
            }
            HStack(spacing: 12) {
                componentCard(title: "Focus", points: score.focusQuality, max: 25, icon: "brain.head.profile", color: .purple)
                componentCard(title: "Goals Met", points: score.goalRate, max: 25, icon: "target", color: .blue)
            }
        }
        .padding(.horizontal)
    }

    private func componentCard(title: String, points: Int, max: Int, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
                Text("\(points)/\(max)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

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
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }

    // MARK: - Tips

    private var tips: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How to improve")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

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
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(0.05))
        )
        .padding(.horizontal)
    }

    private func tipRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.white.opacity(0.5))
                .frame(width: 20)
            Text(text)
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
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
        guard let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) else { return }
        let predicate = #Predicate<StudySession> {
            $0.type == "study" && $0.startDate >= weekAgo
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []

        // Calculate streak
        var streak = 0
        var checkDate = Date()
        while true {
            let dayStart = calendar.startOfDay(for: checkDate)
            guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { break }
            let dayPred = #Predicate<StudySession> {
                $0.type == "study" && $0.startDate >= dayStart && $0.startDate < dayEnd
            }
            let dayDesc = FetchDescriptor<StudySession>(predicate: dayPred)
            let daySessions = (try? modelContext.fetch(dayDesc)) ?? []
            if daySessions.contains(where: \.wasCompleted) {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                break
            }
        }

        score = FocusScoreService.computeScore(sessions: sessions, streak: streak)
    }
}

#Preview {
    NavigationStack {
        FocusScoreView()
    }
}
