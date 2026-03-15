//
//  EnhancedStatsView.swift
//  study-timer
//
//  Focus Study Timer – Monthly stats, subject breakdown, averages.
//

import SwiftUI
import SwiftData
import Charts

struct SubjectSlice: Identifiable {
    let id = UUID()
    let name: String
    let minutes: Int
    let color: Color
}

struct EnhancedStatsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var monthlyData: [DailyStudyStats] = []
    @State private var subjectBreakdown: [SubjectSlice] = []
    @State private var totalSessions: Int = 0
    @State private var totalHours: Double = 0
    @State private var avgSessionMinutes: Int = 0
    @State private var selectedMonth: Date = Date()

    private let subjectColors: [Color] = [
        .blue, .purple, .pink, .orange, .teal, .mint, .indigo, .cyan, .yellow, .green
    ]

    private struct HeatCell {
        let date: Date?
        let minutes: Int
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 28) {
                lifetimeHero
                monthNavigator
                monthlyHeatMap
                monthlyAreaChart
                subjectSection
                insightsRow
            }
            .padding(.bottom, 24)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationTitle("Detailed Stats")
        .onAppear { loadData() }
        .onChange(of: selectedMonth) { loadData() }
    }

    // MARK: - Monthly heat map calendar

    private var monthlyHeatMap: some View {
        let maxMin = monthlyData.map { $0.totalStudySeconds / 60 }.max() ?? 1
        let weeks = buildCalendarWeeks()
        let dayHeaders = ["M", "T", "W", "T", "F", "S", "S"]

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Month at a Glance")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 3) {
                    Text("Less")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))
                    ForEach([0.08, 0.26, 0.44, 0.62, 0.80] as [Double], id: \.self) { alpha in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.purple.opacity(alpha))
                            .frame(width: 12, height: 12)
                    }
                    Text("More")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(.horizontal)

            HStack(spacing: 4) {
                ForEach(dayHeaders.indices, id: \.self) { i in
                    Text(dayHeaders[i])
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.35))
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)

            VStack(spacing: 4) {
                ForEach(weeks.indices, id: \.self) { wi in
                    HStack(spacing: 4) {
                        ForEach(weeks[wi].indices, id: \.self) { di in
                            calendarCell(weeks[wi][di], maxMin: maxMin)
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.05))
        )
        .padding(.horizontal)
    }

    private func buildCalendarWeeks() -> [[HeatCell]] {
        let calendar = Calendar.current
        let comps = calendar.dateComponents([.year, .month], from: selectedMonth)
        guard let monthStart = calendar.date(from: comps),
              let daysRange = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }

        var minutesByDay: [Date: Int] = [:]
        for day in monthlyData {
            minutesByDay[calendar.startOfDay(for: day.date)] = day.totalStudySeconds / 60
        }

        // weekday 1=Sun…7=Sat → Mon-start offset = (weekday + 5) % 7
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingEmpties = (firstWeekday + 5) % 7

        var cells: [HeatCell] = (0..<leadingEmpties).map { _ in HeatCell(date: nil, minutes: 0) }
        for dayNum in daysRange {
            guard let date = calendar.date(byAdding: .day, value: dayNum - 1, to: monthStart) else { continue }
            let normalized = calendar.startOfDay(for: date)
            cells.append(HeatCell(date: date, minutes: minutesByDay[normalized] ?? 0))
        }
        while cells.count % 7 != 0 {
            cells.append(HeatCell(date: nil, minutes: 0))
        }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    private func calendarCell(_ cell: HeatCell, maxMin: Int) -> some View {
        let intensity: CGFloat = (cell.date != nil && maxMin > 0)
            ? CGFloat(cell.minutes) / CGFloat(maxMin)
            : 0.0
        let isToday = cell.date.map { Calendar.current.isDateInToday($0) } ?? false

        return ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(cell.date == nil
                      ? Color.clear
                      : Color.purple.opacity(0.08 + intensity * 0.72))

            if isToday {
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5)
            }

            if let date = cell.date {
                Text(date.formatted(.dateTime.day()))
                    .font(.system(size: 10, weight: isToday ? .black : .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(intensity > 0 ? 1.0 : 0.3))
            }
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Lifetime hero numbers

    private var lifetimeHero: some View {
        HStack(spacing: 0) {
            heroMetric(
                value: "\(totalSessions)",
                label: "Sessions",
                gradient: [.blue, .cyan]
            )

            divider

            heroMetric(
                value: String(format: "%.1f", totalHours),
                label: "Hours",
                gradient: [.purple, .pink]
            )

            divider

            heroMetric(
                value: "\(avgSessionMinutes)m",
                label: "Avg Length",
                gradient: [.orange, .yellow]
            )
        }
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.2), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                )
        )
        .padding(.horizontal)
    }

    private func heroMetric(value: String, label: String, gradient: [Color]) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.1))
            .frame(width: 0.5, height: 40)
    }

    // MARK: - Month navigator

    private var monthNavigator: some View {
        HStack {
            Button {
                selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            VStack(spacing: 2) {
                Text(selectedMonth, format: .dateTime.month(.wide))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(selectedMonth, format: .dateTime.year())
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            Button {
                let next = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
                if next <= Date() { selectedMonth = next }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .disabled(Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month))
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Monthly area chart

    private var monthlyAreaChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Daily Study Time")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                let monthTotal = monthlyData.reduce(0) { $0 + $1.totalStudySeconds } / 60
                Text("\(monthTotal)m this month")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.horizontal)

            if monthlyData.allSatisfy({ $0.totalStudySeconds == 0 }) {
                emptyChart
            } else {
                Chart(monthlyData) { day in
                    AreaMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Min", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.5), Color.purple.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Min", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(Color.purple)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 5)) { _ in
                        AxisValueLabel(format: .dateTime.day())
                            .font(.system(size: 9, design: .rounded))
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3, dash: [4]))
                            .foregroundStyle(Color.white.opacity(0.12))
                        AxisValueLabel()
                            .font(.system(size: 9, design: .rounded))
                    }
                }
                .frame(height: 200)
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.05))
        )
        .padding(.horizontal)
    }

    // MARK: - Subject breakdown (horizontal bars + donut)

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Subject Breakdown")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal)

            if subjectBreakdown.isEmpty {
                emptyChart
            } else {
                // Donut
                Chart(subjectBreakdown) { slice in
                    SectorMark(
                        angle: .value("Min", slice.minutes),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .foregroundStyle(slice.color.gradient)
                    .cornerRadius(5)
                }
                .frame(height: 180)
                .padding(.horizontal)

                // Subject bars
                VStack(spacing: 10) {
                    let maxMin = subjectBreakdown.map(\.minutes).max() ?? 1
                    ForEach(subjectBreakdown) { slice in
                        subjectBar(slice: slice, maxMinutes: maxMin)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.05))
        )
        .padding(.horizontal)
    }

    private func subjectBar(slice: SubjectSlice, maxMinutes: Int) -> some View {
        let fraction = CGFloat(slice.minutes) / CGFloat(max(maxMinutes, 1))

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(slice.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(slice.minutes)m")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 8)

                    Capsule()
                        .fill(slice.color.gradient)
                        .frame(width: geo.size.width * fraction, height: 8)
                }
            }
            .frame(height: 8)
        }
    }

    // MARK: - Insights row

    private var insightsRow: some View {
        HStack(spacing: 12) {
            insightCard(
                icon: "brain.head.profile",
                title: "Best Day",
                value: bestDayLabel,
                gradient: [.teal, .mint]
            )
            insightCard(
                icon: "clock.badge.checkmark",
                title: "Longest Session",
                value: longestSessionLabel,
                gradient: [.indigo, .purple]
            )
        }
        .padding(.horizontal)
    }

    private func insightCard(icon: String, title: String, value: String, gradient: [Color]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(
                    LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                )

            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(0.05))
        )
    }

    private var bestDayLabel: String {
        guard let best = monthlyData.max(by: { $0.totalStudySeconds < $1.totalStudySeconds }),
              best.totalStudySeconds > 0 else { return "—" }
        let min = best.totalStudySeconds / 60
        return "\(best.date.formatted(.dateTime.month(.abbreviated).day())) · \(min)m"
    }

    private var longestSessionLabel: String {
        let calendar = Calendar.current
        let comps = calendar.dateComponents([.year, .month], from: selectedMonth)
        guard let monthStart = calendar.date(from: comps),
              let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else { return "—" }

        let predicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= monthStart &&
            $0.startDate < monthEnd
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []
        guard let longest = sessions.max(by: { $0.completedSeconds < $1.completedSeconds }),
              longest.completedSeconds > 0 else { return "—" }
        return "\(longest.completedSeconds / 60)m"
    }

    // MARK: - Empty chart placeholder

    private var emptyChart: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 26))
                .foregroundStyle(
                    LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            Text("No data this month")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 130)
    }

    // MARK: - Data Loading

    private func loadData() {
        let calendar = Calendar.current
        let comps = calendar.dateComponents([.year, .month], from: selectedMonth)
        guard let monthStart = calendar.date(from: comps),
              let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else { return }

        let predicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= monthStart &&
            $0.startDate < monthEnd
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate, sortBy: [SortDescriptor(\.startDate)])
        let sessions = (try? modelContext.fetch(descriptor)) ?? []

        // Daily data
        var dailyMap: [Date: (seconds: Int, count: Int)] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.startDate)
            let existing = dailyMap[day] ?? (0, 0)
            dailyMap[day] = (existing.seconds + session.completedSeconds, existing.count + 1)
        }

        let daysInMonth = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        var monthly: [DailyStudyStats] = []
        for dayOffset in 0..<daysInMonth {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: monthStart) else { continue }
            let data = dailyMap[calendar.startOfDay(for: day)] ?? (0, 0)
            monthly.append(DailyStudyStats(date: day, totalStudySeconds: data.seconds, completedSessions: data.count))
        }
        monthlyData = monthly

        // Subject breakdown with colors
        var subjectMap: [String: Int] = [:]
        for session in sessions {
            let name = session.taskLabelName ?? "Unlabeled"
            subjectMap[name, default: 0] += session.completedSeconds / 60
        }
        subjectBreakdown = subjectMap
            .sorted { $0.value > $1.value }
            .enumerated()
            .map { SubjectSlice(name: $0.element.key, minutes: $0.element.value, color: subjectColors[$0.offset % subjectColors.count]) }

        // Lifetime totals
        let allPredicate = #Predicate<StudySession> { $0.type == "study" }
        let allDescriptor = FetchDescriptor<StudySession>(predicate: allPredicate)
        let allSessions = (try? modelContext.fetch(allDescriptor)) ?? []

        totalSessions = allSessions.filter(\.wasCompleted).count
        let totalSeconds = allSessions.reduce(0) { $0 + $1.completedSeconds }
        totalHours = Double(totalSeconds) / 3600
        let completedSessions = allSessions.filter { $0.wasCompleted && $0.completedSeconds > 0 }
        avgSessionMinutes = completedSessions.isEmpty ? 0 : (completedSessions.reduce(0) { $0 + $1.completedSeconds } / completedSessions.count) / 60
    }
}

#Preview {
    NavigationStack {
        EnhancedStatsView()
    }
}
