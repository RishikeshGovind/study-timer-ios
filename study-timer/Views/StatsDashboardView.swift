//
//  StatsDashboardView.swift
//  study-timer
//
//  Focus Study Timer – Visually rich study statistics dashboard.
//

import SwiftUI
import SwiftData
import Charts

struct StatsDashboardView: View {
    @EnvironmentObject var statsViewModel: StatsViewModel
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var timerVM: TimerViewModel
    @Environment(\.modelContext) private var modelContext

    @State private var weeklySubjectSlices: [SubjectSlice] = []
    @State private var showGoalEditor = false

    private var p: ThemeManager.StatsPalette { theme.statsPalette }

    private var dailyGoalMinutes: Int { timerVM.settings.dailyGoalMinutes }
    private let subjectColors: [Color] = [
        Color(red: 0.27, green: 0.60, blue: 0.98),
        Color(red: 0.62, green: 0.37, blue: 0.93),
        Color(red: 0.35, green: 0.84, blue: 0.78),
        Color(red: 0.95, green: 0.60, blue: 0.30),
        Color(red: 0.40, green: 0.73, blue: 0.98),
        Color(red: 0.95, green: 0.42, blue: 0.58),
        Color(red: 0.56, green: 0.90, blue: 0.46),
        Color(red: 0.85, green: 0.52, blue: 0.95),
        Color(red: 0.95, green: 0.74, blue: 0.32),
        Color(red: 0.33, green: 0.90, blue: 0.85)
    ]

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 20) {
                heroSection
                snapshotGrid
                streakBanner
                weeklyWaveChart
                sessionsHeatStrip
                weeklySubjectDonut
                detailedStatsLink
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationTitle("Statistics")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    ExportShareView()
                        .environmentObject(statsViewModel)
                        .environmentObject(theme)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .onAppear { statsViewModel.refresh(); loadSubjectData() }
    }

    private var heroSection: some View {
        let todayMin = statsViewModel.stats.todayStudySeconds / 60
        let pct = min(Double(todayMin) / Double(dailyGoalMinutes), 1.0)

        return VStack(alignment: .leading, spacing: 18) {
            Text("Today")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2.0)
                .foregroundStyle(p.textMuted)

            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 12)
                        .frame(width: 142, height: 142)

                    Circle()
                        .trim(from: 0, to: pct)
                        .stroke(
                            AngularGradient(
                                colors: [p.cyan, p.magenta, p.amber, p.cyan],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .frame(width: 142, height: 142)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 4) {
                        Text(statsViewModel.stats.todayStudyTimeFormatted)
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundStyle(p.textPrimary)
                        Text("\(Int(pct * 100))%")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(p.cyan)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("\(statsViewModel.stats.todayCompletedSessions) sessions finished")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(p.textPrimary)

                    Text(todayMin >= dailyGoalMinutes ? "Daily goal reached. Keep the rest of the day light." : "\(dailyGoalMinutes - todayMin) minutes left to hit your daily goal.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(p.textSecondary)

                    Button {
                        showGoalEditor = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("Goal \(dailyGoalMinutes) min")
                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(colors: [p.cyan.opacity(0.26), p.magenta.opacity(0.26)], startPoint: .leading, endPoint: .trailing)
                        )
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showGoalEditor) {
                        GoalEditorSheet(goalMinutes: $timerVM.settings.dailyGoalMinutes) {
                            timerVM.saveSettings()
                        }
                        .presentationDetents([.height(200)])
                    }
                }

                Spacer(minLength: 0)
            }
        }
        .padding(22)
        .glassCard()
    }

    private var snapshotGrid: some View {
        let stats = statsViewModel.stats
        let weekSeconds = stats.weeklyData.reduce(0) { $0 + $1.totalStudySeconds }
        let weekSessions = stats.weeklyData.reduce(0) { $0 + $1.completedSessions }
        let averageMinutes = weekSessions > 0 ? Int((weekSeconds / weekSessions) / 60) : 0
        let totalSessions = weekSessions + stats.todayCompletedSessions
        let tints = [p.cyan, p.magenta, p.amber, p.mint]

        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            snapshotCard(title: "This Week", value: formatDuration(weekSeconds), subtitle: "Total focus time", icon: "calendar", tint: tints[0])
            snapshotCard(title: "Current Streak", value: "\(stats.currentStreak) days", subtitle: "Consecutive study days", icon: "flame.fill", tint: tints[1])
            snapshotCard(title: "Avg Session", value: averageMinutes > 0 ? "\(averageMinutes)m" : "--", subtitle: "Typical study block", icon: "chart.line.uptrend.xyaxis", tint: tints[2])
            snapshotCard(title: "Completed", value: "\(totalSessions)", subtitle: "Sessions this week", icon: "checkmark.circle.fill", tint: tints[3])
        }
    }

    private func snapshotCard(title: String, value: String, subtitle: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(p.textSecondary)

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(tint)

            Text(subtitle)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(p.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard()
    }

    private var streakBanner: some View {
        let streak = statsViewModel.stats.currentStreak

        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: [p.amber, p.coral], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 52, height: 52)

                Image(systemName: "flame.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(streak > 0 ? "\(streak)-day streak" : "No active streak yet")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Text(streak > 0 ? "A little consistency is stacking up." : "One completed session today gets this moving.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(p.textSecondary)
            }

            Spacer()
        }
        .padding(18)
        .glassCard()
    }

    private var weeklyWaveChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("This Week")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Spacer()
                let weekTotal = statsViewModel.stats.weeklyData.reduce(0) { $0 + $1.totalStudySeconds } / 60
                Text("\(weekTotal)m total")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }

            if statsViewModel.stats.weeklyData.isEmpty {
                emptyStateView
            } else {
                Chart(statsViewModel.stats.weeklyData) { day in
                    BarMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60),
                        width: .fixed(18)
                    )
                    .foregroundStyle(
                        LinearGradient(colors: [p.cyan, p.magenta], startPoint: .top, endPoint: .bottom)
                    )
                    .cornerRadius(4)

                    LineMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(p.cyan.opacity(0.75))
                    .lineStyle(StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(p.cyan)
                    .symbolSize(day.totalStudySeconds > 0 ? 18 : 0)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                            .foregroundStyle(p.textMuted)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                            .foregroundStyle(Color.white.opacity(0.14))
                        AxisValueLabel()
                            .foregroundStyle(p.textMuted)
                    }
                }
                .frame(height: 180)
                .chartPlotStyle { plot in
                    plot.background(Color.clear)
                }
            }
        }
        .padding(20)
        .glassCard()
    }

    private var sessionsHeatStrip: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Sessions This Week")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)

            if statsViewModel.stats.weeklyData.isEmpty {
                emptyStateView
            } else {
                HStack(spacing: 8) {
                    ForEach(statsViewModel.stats.weeklyData) { day in
                        heatCell(day: day)
                    }
                }
            }
        }
        .padding(20)
        .glassCard()
    }

    private func heatCell(day: DailyStudyStats) -> some View {
        let sessions = day.completedSessions
        let intensity = min(Double(sessions) / 6.0, 1.0)

        return VStack(spacing: 6) {
            Text(day.date.formatted(.dateTime.weekday(.narrow)))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(p.textMuted)

            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [p.magenta.opacity(0.24 + (0.40 * intensity)), p.cyan.opacity(0.26 + (0.46 * intensity))],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 62)
                .overlay(
                    Text(sessions > 0 ? "\(sessions)" : "·")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(sessions > 0 ? 1.0 : 0.3))
                )
        }
        .frame(maxWidth: .infinity)
    }

    private var weeklySubjectDonut: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Subject Distribution")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(p.textPrimary)
                    Text("This week")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(p.textMuted)
                }
                Spacer()
            }

            if weeklySubjectSlices.isEmpty {
                emptyStateView
            } else {
                HStack(alignment: .center, spacing: 20) {
                    Chart(weeklySubjectSlices) { slice in
                        SectorMark(
                            angle: .value("Min", slice.minutes),
                            innerRadius: .ratio(0.58),
                            angularInset: 2
                        )
                        .foregroundStyle(slice.color.gradient)
                        .cornerRadius(4)
                    }
                    .frame(width: 130, height: 130)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(weeklySubjectSlices.prefix(5)) { slice in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(slice.color)
                                    .frame(width: 8, height: 8)
                                Text(slice.name)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(p.textSecondary)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(slice.minutes)m")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(p.textMuted)
                            }
                        }
                    }
                }
            }
        }
        .padding(20)
        .glassCard()
    }

    private func loadSubjectData() {
        let calendar = Calendar.current
        let weekStart = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: AppClock.now)) ?? AppClock.now
        let now = AppClock.now

        let predicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= weekStart &&
            $0.startDate <= now
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []

        var map: [String: Int] = [:]
        for session in sessions {
            let name = session.taskLabelName ?? "Unlabeled"
            map[name, default: 0] += session.completedSeconds / 60
        }

        weeklySubjectSlices = map
            .sorted { $0.value > $1.value }
            .enumerated()
            .map { SubjectSlice(name: $0.element.key, minutes: $0.element.value, color: subjectColors[$0.offset % subjectColors.count]) }
    }

    private var detailedStatsLink: some View {
        NavigationLink {
            EnhancedStatsView()
                .environmentObject(statsViewModel)
                .environmentObject(theme)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Open detailed analytics")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(p.textPrimary)
                    Text("Dive into deeper trends, exports, and long-term behavior.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(p.textSecondary)
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(p.cyan)
            }
            .padding(20)
            .glassCard()
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 32))
                .foregroundStyle(.white.opacity(0.45))
            Text("No study data yet")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(p.textPrimary)
            Text("Complete a session and your weekly activity will show up here.")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(p.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }

    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

// MARK: - Goal editor sheet

private struct GoalEditorSheet: View {
    @Binding var goalMinutes: Int
    let onDone: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Daily Study Goal")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .padding(.top, 20)

            HStack(spacing: 24) {
                Button {
                    if goalMinutes > 10 { goalMinutes -= 10 }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }

                Text("\(goalMinutes) min")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .frame(minWidth: 110, alignment: .center)

                Button {
                    if goalMinutes < 480 { goalMinutes += 10 }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }
            }

            Button("Done") {
                onDone()
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
    }
}
