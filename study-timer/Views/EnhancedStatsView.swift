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
    @EnvironmentObject private var theme: ThemeManager
    @State private var monthlyData: [DailyStudyStats] = []
    @State private var subjectBreakdown: [SubjectSlice] = []
    @State private var totalSessions: Int = 0
    @State private var totalHours: Double = 0
    @State private var avgSessionMinutes: Int = 0
    @State private var selectedMonth: Date = AppClock.now
    @State private var weeklyData: [DailyStudyStats] = []
    @State private var currentStreak: Int = 0
    @State private var subjectMinutesByDay: [Date: [String: Int]] = [:]

    private var p: ThemeManager.StatsPalette { theme.statsPalette }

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

    private struct HeatCell {
        let date: Date?
        let minutes: Int
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 28) {
                lifetimeHero
                activeStreakCard
                monthNavigator
                monthlyHeatMap
                weeklyTrendCard
                dailyStudyBarsCard
                subjectDistributionCard
                insightsRow
            }
            .padding(.bottom, 24)
        }
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationTitle("Detailed Stats")
        .onAppear { loadData() }
        .onChange(of: selectedMonth) { loadData() }
    }

    // MARK: - Plan-style cards

    private var activeStreakCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [p.coral, p.amber], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 50, height: 50)
                Image(systemName: "flame.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(currentStreak > 0 ? "Active Streak!" : "Start Your Streak")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Text(currentStreak > 0 ? "Keep the momentum going" : "Complete one study session to begin")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(p.textSecondary)
            }

            Spacer()
        }
        .padding(18)
        .glassCard(level: .raised)
        .padding(.horizontal)
    }

    private var weeklyTrendCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This Week")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Spacer()
                Text(formatDuration(weeklyData.reduce(0) { $0 + $1.totalStudySeconds }))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }

            if weeklyData.allSatisfy({ $0.totalStudySeconds == 0 }) {
                emptyChart
            } else {
                Chart(weeklyData) { day in
                    AreaMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [p.cyan.opacity(0.28), p.cyan.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(p.cyan)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Minutes", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(p.cyan)
                    .symbolSize(day.totalStudySeconds > 0 ? 24 : 0)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                            .foregroundStyle(p.textMuted)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4, dash: [4]))
                            .foregroundStyle(theme.chartGrid)
                    }
                }
                .frame(height: 175)
            }
        }
        .padding(18)
        .glassCard(level: .raised)
        .padding(.horizontal)
    }
    
    private func buildSubjectBars(
        for day: DailyStudyStats,
        subjectBreakdown: [SubjectSlice],
        subjectDayMap: [Date: [String: Int]],
        maxMinutes: Int
    ) -> [(color: AnyGradient, barHeight: CGFloat, offset: CGFloat)] {
        
        var bars: [(AnyGradient, CGFloat, CGFloat)] = []
        var yOffset: CGFloat = 0

        for slice in subjectBreakdown {
            let minutes = subjectDayMap[day.date]?[slice.name] ?? 0
            let barHeight = CGFloat(minutes) / CGFloat(maxMinutes) * 78

            if minutes > 0 {
                bars.append((slice.color.gradient, barHeight, yOffset))
                yOffset += barHeight
            }
        }

        return bars
    }

    private var dailyStudyBarsCard: some View {
        let maxMinutes = max(weeklyData.map { $0.totalStudySeconds / 60 }.max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 14) {
            Text("Daily Study Time")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(weeklyData) { day in
                    let subjectBars = buildSubjectBars(
                        for: day,
                        subjectBreakdown: subjectBreakdown,
                        subjectDayMap: subjectMinutesByDay,
                        maxMinutes: maxMinutes
                    )
                    VStack(spacing: 8) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 26, height: 82)
                            ForEach(Array(subjectBars.enumerated()), id: \.offset) { _, bar in
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(bar.color)
                                    .frame(width: 20, height: bar.barHeight)
                                    .offset(y: -bar.offset)
                            }
                        }
                        Text(day.date.formatted(.dateTime.weekday(.narrow)))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(p.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            if !subjectBreakdown.isEmpty {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)],
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(subjectBreakdown) { slice in
                        HStack(spacing: 6) {
                            Circle().fill(slice.color).frame(width: 8, height: 8)
                            Text(slice.name)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(p.textSecondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(18)
        .glassCard(level: .raised)
        .padding(.horizontal)
    }

    private var subjectDistributionCard: some View {
        let slices = Array(subjectBreakdown.prefix(4))
        let total = max(slices.reduce(0) { $0 + $1.minutes }, 1)

        return VStack(alignment: .leading, spacing: 14) {
            Text("Subject Distribution")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)

            if slices.isEmpty {
                emptyChart
            } else {
                VStack(spacing: 10) {
                    ForEach(slices) { slice in
                        let ratio = CGFloat(slice.minutes) / CGFloat(total)
                        HStack(spacing: 10) {
                            HStack(spacing: 7) {
                                Image(systemName: "book.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(slice.color)
                                Text(slice.name)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(p.textPrimary)
                            }
                            .frame(width: 96, alignment: .leading)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.10))
                                    Capsule()
                                        .fill(LinearGradient(colors: [slice.color.opacity(0.95), slice.color.opacity(0.58)], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: geo.size.width * ratio)
                                }
                            }
                            .frame(height: 10)

                            Text("\(Int(ratio * 100))%")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(p.textSecondary)
                                .frame(width: 34, alignment: .trailing)
                        }
                        .frame(height: 24)
                    }
                }
            }
        }
        .padding(18)
        .glassCard(level: .raised)
        .padding(.horizontal)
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
                    .foregroundStyle(p.textPrimary)
                Spacer()
                HStack(spacing: 3) {
                    Text("Less")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(p.textMuted)
                    ForEach(0..<5, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(heatColor(for: CGFloat(level + 1) / 5))
                            .frame(width: 12, height: 12)
                    }
                    Text("More")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(p.textMuted)
                }
            }
            .padding(.horizontal)

            HStack(spacing: 4) {
                ForEach(dayHeaders.indices, id: \.self) { i in
                    Text(dayHeaders[i])
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(p.textMuted)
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
        .glassCard(level: .raised)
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
                      : (intensity == 0
                            ? Color.white.opacity(0.07)
                            : Color.clear))

            if cell.date != nil && intensity > 0 {
                RoundedRectangle(cornerRadius: 5)
                    .fill(heatColor(for: intensity))
            }

            if isToday {
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(Color.white.opacity(0.72), lineWidth: 1.5)
            }

            if let date = cell.date {
                Text(date.formatted(.dateTime.day()))
                    .font(.system(size: 10, weight: isToday ? .black : .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(intensity > 0 ? 0.95 : 0.34))
            }
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
    }

    private func heatColor(for intensity: CGFloat) -> LinearGradient {
        switch intensity {
        case ..<0.20:
            return LinearGradient(
                colors: [Color(red: 0.13, green: 0.24, blue: 0.17), Color(red: 0.18, green: 0.34, blue: 0.23)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case ..<0.40:
            return LinearGradient(
                colors: [Color(red: 0.18, green: 0.38, blue: 0.22), Color(red: 0.24, green: 0.52, blue: 0.30)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case ..<0.60:
            return LinearGradient(
                colors: [Color(red: 0.22, green: 0.54, blue: 0.28), Color(red: 0.32, green: 0.70, blue: 0.38)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case ..<0.80:
            return LinearGradient(
                colors: [Color(red: 0.30, green: 0.66, blue: 0.30), Color(red: 0.44, green: 0.82, blue: 0.42)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        default:
            return LinearGradient(
                colors: [Color(red: 0.42, green: 0.78, blue: 0.34), Color(red: 0.62, green: 0.92, blue: 0.48)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Lifetime hero numbers

    private var lifetimeHero: some View {
        HStack(spacing: 10) {
            heroChip(value: "\(totalSessions)", label: "Sessions", gradient: [p.cyan, Color(red: 0.52, green: 0.88, blue: 1.0)])
            heroChip(value: String(format: "%.1f", totalHours), label: "Hours", gradient: [p.magenta, Color(red: 1.0, green: 0.56, blue: 0.90)])
            heroChip(value: "\(avgSessionMinutes)m", label: "Avg Length", gradient: [p.amber, Color(red: 1.0, green: 0.85, blue: 0.50)])
        }
        .padding(.vertical, 4)
        .padding(.horizontal)
    }

    private func heroChip(value: String, label: String, gradient: [Color]) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(p.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(p.cardHero)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(p.strokeStrong, lineWidth: 1)
                )
        )
    }

    // MARK: - Month navigator

    private var monthNavigator: some View {
        HStack {
            Button {
                selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(p.textMuted)
            }

            Spacer()

            VStack(spacing: 2) {
                Text(selectedMonth, format: .dateTime.month(.wide))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Text(selectedMonth, format: .dateTime.year())
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }

            Spacer()

            Button {
                let next = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
                if next <= AppClock.now { selectedMonth = next }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(p.textMuted)
            }
            .disabled(Calendar.current.isDate(selectedMonth, equalTo: AppClock.now, toGranularity: .month))
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Monthly area chart

    private var monthlyAreaChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Daily Study Time")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Spacer()
                let monthTotal = monthlyData.reduce(0) { $0 + $1.totalStudySeconds } / 60
                Text("\(monthTotal)m this month")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.textMuted)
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
                            colors: [p.magenta.opacity(0.45), p.cyan.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Min", day.totalStudySeconds / 60)
                    )
                    .foregroundStyle(p.cyan)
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
                            .foregroundStyle(theme.chartGrid)
                        AxisValueLabel()
                            .font(.system(size: 9, design: .rounded))
                    }
                }
                .frame(height: 200)
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 16)
        .glassCard(level: .raised)
        .padding(.horizontal)
    }

    // MARK: - Subject breakdown (horizontal bars + donut)

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Subject Breakdown")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(p.textPrimary)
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
        .glassCard(level: .raised)
        .padding(.horizontal)
    }

    private func subjectBar(slice: SubjectSlice, maxMinutes: Int) -> some View {
        let fraction = CGFloat(slice.minutes) / CGFloat(max(maxMinutes, 1))

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(slice.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.textPrimary)
                Spacer()
                Text("\(slice.minutes)m")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(p.textMuted)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.surfaceElevated)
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
                title: "Longest Today",
                value: longestSessionTodayLabel,
                gradient: [p.amber, p.coral]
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
                .foregroundStyle(p.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(p.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassCard()
    }

    private var bestDayLabel: String {
        guard let best = monthlyData.max(by: { $0.totalStudySeconds < $1.totalStudySeconds }),
              best.totalStudySeconds > 0 else { return "—" }
        let min = best.totalStudySeconds / 60
        return "\(best.date.formatted(.dateTime.month(.abbreviated).day())) · \(min)m"
    }

    private var longestSessionTodayLabel: String {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: AppClock.now)
        guard let todayEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) else { return "—" }

        let predicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= todayStart &&
            $0.startDate < todayEnd
        }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []
        guard let longest = sessions.max(by: { $0.completedSeconds < $1.completedSeconds }),
              longest.completedSeconds > 0 else { return "—" }

        let minutes = longest.completedSeconds / 60
        return "\(minutes)m"
    }

    // MARK: - Empty chart placeholder

    private var emptyChart: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 26))
                .foregroundStyle(
                    LinearGradient(colors: [p.magenta, p.cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            Text("No data this month")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(p.textMuted)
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

        // Lifetime totals
        let allPredicate = #Predicate<StudySession> { $0.type == "study" }
        let allDescriptor = FetchDescriptor<StudySession>(predicate: allPredicate)
        let allSessions = (try? modelContext.fetch(allDescriptor)) ?? []

        totalSessions = allSessions.filter(\.wasCompleted).count
        let totalSeconds = allSessions.reduce(0) { $0 + $1.completedSeconds }
        totalHours = Double(totalSeconds) / 3600
        let completedSessions = allSessions.filter { $0.wasCompleted && $0.completedSeconds > 0 }
        avgSessionMinutes = completedSessions.isEmpty ? 0 : (completedSessions.reduce(0) { $0 + $1.completedSeconds } / completedSessions.count) / 60

        loadWeeklyAndStreak(monthStart: monthStart, monthEnd: monthEnd)
    }

    private func loadWeeklyAndStreak(monthStart: Date, monthEnd: Date) {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: AppClock.now)

        let selectedMonthStart = calendar.startOfDay(for: monthStart)
        guard let selectedMonthLastDay = calendar.date(byAdding: .day, value: -1, to: monthEnd) else {
            weeklyData = []
            currentStreak = 0
            return
        }

        // If browsing a past month, anchor the 7-day window to that month's end.
        // For current month, anchor to today.
        let referenceDay = min(todayStart, calendar.startOfDay(for: selectedMonthLastDay))
        let rawWeekStart = calendar.date(byAdding: .day, value: -6, to: referenceDay) ?? referenceDay
        let weekStart = max(rawWeekStart, selectedMonthStart)
        let weekEndExclusive = (calendar.date(byAdding: .day, value: 1, to: referenceDay) ?? referenceDay)

        let weeklyPredicate = #Predicate<StudySession> {
            $0.type == "study" &&
            $0.startDate >= weekStart &&
            $0.startDate < weekEndExclusive
        }
        let weeklyDescriptor = FetchDescriptor<StudySession>(predicate: weeklyPredicate)
        let weekSessions = (try? modelContext.fetch(weeklyDescriptor)) ?? []

        var map: [Date: (seconds: Int, completed: Int)] = [:]
        var weeklySubjectMinutes: [String: Int] = [:]
        var weeklySubjectMinutesByDay: [Date: [String: Int]] = [:]
        for s in weekSessions {
            let day = calendar.startOfDay(for: s.startDate)
            let old = map[day] ?? (0, 0)
            map[day] = (old.seconds + s.completedSeconds, old.completed + (s.wasCompleted ? 1 : 0))

            let subject = s.taskLabelName ?? "Unlabeled"
            weeklySubjectMinutes[subject, default: 0] += s.completedSeconds / 60
            weeklySubjectMinutesByDay[day, default: [:]][subject, default: 0] += s.completedSeconds / 60
        }

        var built: [DailyStudyStats] = []
        let dayCount = max(calendar.dateComponents([.day], from: weekStart, to: referenceDay).day ?? 0, 0) + 1
        for offset in 0..<dayCount {
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else { continue }
            let normalized = calendar.startOfDay(for: day)
            let values = map[normalized] ?? (0, 0)
            built.append(DailyStudyStats(date: normalized, totalStudySeconds: values.seconds, completedSessions: values.completed))
        }
        weeklyData = built

        subjectBreakdown = weeklySubjectMinutes
            .sorted { $0.value > $1.value }
            .enumerated()
            .map { SubjectSlice(name: $0.element.key, minutes: $0.element.value, color: subjectColors[$0.offset % subjectColors.count]) }
        subjectMinutesByDay = weeklySubjectMinutesByDay

        let allPredicate = #Predicate<StudySession> { $0.type == "study" }
        let allDescriptor = FetchDescriptor<StudySession>(predicate: allPredicate)
        let allSessions = (try? modelContext.fetch(allDescriptor)) ?? []

        currentStreak = StudySessionAnalytics.activeStreak(
            from: allSessions,
            referenceDate: todayStart,
            calendar: calendar
        )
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

#Preview {
    NavigationStack {
        EnhancedStatsView()
            .environmentObject(ThemeManager())
    }
}
