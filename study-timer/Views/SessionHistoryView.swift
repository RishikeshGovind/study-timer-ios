//
//  SessionHistoryView.swift
//  study-timer
//
//  Focus Study Timer – Browsable list of all past study sessions.
//

import SwiftUI
import SwiftData

struct SessionHistoryView: View {
    @Query(sort: \StudySession.startDate, order: .reverse) private var sessions: [StudySession]
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var theme: ThemeManager

    @State private var filterType: SessionTypeFilter = .all

    enum SessionTypeFilter: String, CaseIterable {
        case all = "All"
        case study = "Study"
        case shortBreak = "Short Break"
        case longBreak = "Long Break"
    }

    private var filteredSessions: [StudySession] {
        switch filterType {
        case .all: return sessions
        case .study: return sessions.filter { $0.type == "study" }
        case .shortBreak: return sessions.filter { $0.type == "shortBreak" }
        case .longBreak: return sessions.filter { $0.type == "longBreak" }
        }
    }

    private var groupedSessions: [(String, [StudySession])] {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        let grouped = Dictionary(grouping: filteredSessions) { formatter.string(from: $0.startDate) }
        return grouped.sorted { lhs, rhs in
            (lhs.value.first?.startDate ?? .distantPast) > (rhs.value.first?.startDate ?? .distantPast)
        }
    }

    private var thisMonthSessions: [StudySession] {
        let calendar = Calendar.current
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: AppClock.now)) else {
            return []
        }
        return sessions.filter { $0.startDate >= monthStart }
    }

    private var thisMonthCompletedCount: Int {
        thisMonthSessions.filter(\.wasCompleted).count
    }

    private var thisMonthHours: Double {
        Double(thisMonthSessions.reduce(0) { $0 + $1.completedSeconds }) / 3600.0
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                summaryHeader
                    .padding(.top, 12)

                Picker("Filter", selection: $filterType) {
                    ForEach(SessionTypeFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if sessions.isEmpty {
                    emptyState
                        .glassCard(level: .raised)
                        .padding(.horizontal)
                } else {
                    ForEach(groupedSessions, id: \.0) { dateString, daySessions in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(dateString)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textSecondary)
                                .padding(.horizontal, 4)

                            VStack(spacing: 0) {
                                ForEach(daySessions, id: \.id) { session in
                                    NavigationLink {
                                        SessionDetailView(session: session)
                                            .environmentObject(theme)
                                    } label: {
                                        SessionRow(session: session, accentColor: theme.accentTheme.color)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            deleteSession(session)
                                        } label: {
                                            Label("Delete Session", systemImage: "trash")
                                        }
                                    }

                                    if session.id != daySessions.last?.id {
                                        Divider()
                                            .overlay(theme.borderSoft)
                                            .padding(.leading, 50)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .glassCard(level: .raised)
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.bottom, 24)
        }
        .navigationTitle("Session History")
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
        .accessibilityLabel("Session History")
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Study log")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2.0)
                .foregroundStyle(.white.opacity(0.58))

            Text("Review your recent sessions and spot patterns in what gets finished.")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            HStack(spacing: 12) {
                summaryPill(title: "\(thisMonthCompletedCount)/\(thisMonthSessions.count) this month", icon: "calendar")
                summaryPill(title: String(format: "%.1fh logged", thisMonthHours), icon: "clock.fill")
            }
        }
        .padding(22)
        .glassCard()
        .padding(.horizontal)
    }

    private func summaryPill(title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .foregroundStyle(.white.opacity(0.78))
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.5))
            Text("No Sessions Yet")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Completed study sessions will appear here.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.62))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func deleteSession(_ session: StudySession) {
        modelContext.delete(session)
        try? modelContext.save()
    }
}

struct SessionRow: View {
    let session: StudySession
    let accentColor: Color

    private var typeIcon: String {
        switch session.sessionType {
        case .study: return "book.fill"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "moon.fill"
        }
    }

    private var typeColor: Color {
        switch session.sessionType {
        case .study: return accentColor
        case .shortBreak: return .green
        case .longBreak: return .orange
        }
    }

    private var typeLabel: String {
        switch session.sessionType {
        case .study: return "Study"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }

    private var rowBackground: Color {
        switch session.sessionType {
        case .study: return accentColor.opacity(0.10)
        case .shortBreak: return Color.green.opacity(0.10)
        case .longBreak: return Color.orange.opacity(0.10)
        }
    }

    private var outcomeColor: Color {
        switch session.outcome {
        case .timerCompleted:
            return .green
        case .finishedEarly:
            return .mint
        case .skipped, .reset, .interrupted:
            return .orange
        }
    }

    private var durationText: String {
        let minutes = session.completedSeconds / 60
        let seconds = session.completedSeconds % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }

    private var timeText: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: session.startDate)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: typeIcon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(typeColor)
                .frame(width: 38, height: 38)
                .background(typeColor.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(typeLabel)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))

                    if let label = session.taskLabelName {
                        Text(label)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(typeColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .foregroundStyle(.white)

                Text("\(timeText)  •  \(durationText)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))

                Text(session.outcomeLabel)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(outcomeColor)

                // Inline indicators: focus stars + goal result
                if session.type == "study" {
                    HStack(spacing: 8) {
                        if let rating = session.focusRating {
                            HStack(spacing: 2) {
                                ForEach(1...5, id: \.self) { i in
                                    Image(systemName: i <= rating ? "star.fill" : "star")
                                        .font(.system(size: 8))
                                        .foregroundStyle(i <= rating ? .yellow : Color.white.opacity(0.2))
                                }
                            }
                        }
                        if let goalMet = session.reflectionGoalMet {
                            let (icon, color): (String, Color) = goalMet == 2
                                ? ("checkmark.circle.fill", .green)
                                : goalMet == 1
                                    ? ("minus.circle.fill", .orange)
                                    : ("xmark.circle.fill", .red)
                            Image(systemName: icon)
                                .font(.system(size: 10))
                                .foregroundStyle(color)
                        }
                        if session.intention != nil {
                            Image(systemName: "text.bubble.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.3))
                        }
                    }
                }
            }

            Spacer()

            Image(systemName: session.wasCompleted ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(session.wasCompleted ? outcomeColor : .red.opacity(0.8))
                .font(.system(size: 18))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(rowBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(typeLabel) session, \(durationText), \(session.outcomeLabel)")
    }
}

#Preview {
    NavigationStack {
        SessionHistoryView()
            .environmentObject(ThemeManager())
    }
}

// MARK: - Session Detail View

struct SessionDetailView: View {
    let session: StudySession
    @EnvironmentObject private var theme: ThemeManager

    private var typeLabel: String {
        switch session.sessionType {
        case .study: return "Study Session"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }

    private var typeColor: Color {
        switch session.sessionType {
        case .study: return theme.accentTheme.color
        case .shortBreak: return .green
        case .longBreak: return .orange
        }
    }

    private var typeIcon: String {
        switch session.sessionType {
        case .study: return "book.fill"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "moon.fill"
        }
    }

    private var durationText: String {
        let m = session.completedSeconds / 60
        let s = session.completedSeconds % 60
        return m > 0 ? "\(m)m \(s)s" : "\(s)s"
    }

    private var outcomeColor: Color {
        switch session.outcome {
        case .timerCompleted:
            return .green
        case .finishedEarly:
            return .mint
        case .skipped, .reset, .interrupted:
            return .orange
        }
    }

    private var distractionTags: [String] {
        guard let d = session.distractions, !d.isEmpty else { return [] }
        return d.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // Header card
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        Image(systemName: typeIcon)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(typeColor)
                            .frame(width: 52, height: 52)
                            .background(typeColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                        VStack(alignment: .leading, spacing: 6) {
                            Text(typeLabel)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            if let label = session.taskLabelName {
                                Text(label)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(typeColor.opacity(0.15))
                                    .foregroundStyle(typeColor)
                                    .clipShape(Capsule())
                            }
                        }
                        Spacer()
                        Image(systemName: session.wasCompleted ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(session.wasCompleted ? outcomeColor : .red.opacity(0.8))
                    }

                    Divider().overlay(Color.white.opacity(0.1))

                    HStack {
                        Label(session.startDate.formatted(.dateTime.month(.abbreviated).day().hour().minute()), systemImage: "clock")
                        Spacer()
                        Label(durationText, systemImage: "timer")
                    }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))

                    HStack {
                        Label(session.outcomeLabel, systemImage: session.wasCompleted ? "flag.checkered.circle.fill" : "xmark.octagon.fill")
                            .foregroundStyle(outcomeColor)
                        Spacer()
                        if session.sessionType == .study {
                            Text(session.earnedCycleCredit ? "Cycle credit earned" : "No cycle credit")
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                }
                .padding(20)
                .glassCard()

                // Intention
                if let intention = session.intention, !intention.isEmpty {
                    sectionCard(icon: "text.bubble.fill", title: "Intention", iconColor: .blue) {
                        Text("\u{201C}\(intention)\u{201D}")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .italic()
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Reflection
                if session.focusRating != nil || session.reflectionGoalMet != nil || (session.reflectionNote != nil) {
                    sectionCard(icon: "star.bubble.fill", title: "Reflection", iconColor: .yellow) {
                        VStack(alignment: .leading, spacing: 16) {
                            if let goalMet = session.reflectionGoalMet {
                                HStack {
                                    Text("Goal achieved")
                                        .font(.system(size: 14, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.6))
                                    Spacer()
                                    let (label, icon, color): (String, String, Color) = goalMet == 2
                                        ? ("Yes", "checkmark.circle.fill", .green)
                                        : goalMet == 1
                                            ? ("Partially", "minus.circle.fill", .orange)
                                            : ("No", "xmark.circle.fill", .red)
                                    Label(label, systemImage: icon)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(color)
                                }
                            }

                            if let rating = session.focusRating {
                                HStack {
                                    Text("Focus rating")
                                        .font(.system(size: 14, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.6))
                                    Spacer()
                                    HStack(spacing: 4) {
                                        ForEach(1...5, id: \.self) { i in
                                            Image(systemName: i <= rating ? "star.fill" : "star")
                                                .font(.system(size: 15))
                                                .foregroundStyle(i <= rating ? .yellow : Color.white.opacity(0.2))
                                        }
                                    }
                                }
                            }

                            if let note = session.reflectionNote, !note.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Notes")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.4))
                                    Text(note)
                                        .font(.system(size: 14, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.85))
                                }
                            }
                        }
                    }
                }

                // Distractions
                if !distractionTags.isEmpty {
                    sectionCard(icon: "bolt.fill", title: "Distractions", iconColor: .orange) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(distractionTags, id: \.self) { tag in
                                let icon = DistractionTag(rawValue: tag)?.icon ?? "questionmark"
                                Label(tag, systemImage: icon)
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.orange.opacity(0.12))
                                    .foregroundStyle(.orange)
                                    .clipShape(Capsule())
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppBackground(theme: theme))
        .navigationTitle("Session Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func sectionCard<Content: View>(
        icon: String, title: String, iconColor: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(iconColor)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard()
    }
}
