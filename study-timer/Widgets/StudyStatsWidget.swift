//
//  StudyStatsWidget.swift
//  study-timer
//
//  Focus Study Timer – Medium widget showing today's study statistics.
//

import WidgetKit
import SwiftUI

// MARK: - Timeline Provider

struct StudyStatsProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyStatsEntry {
        StudyStatsEntry(date: Date(), studyMinutes: 45, sessionsCompleted: 2, streak: 3)
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyStatsEntry) -> Void) {
        let entry = StudyStatsEntry(date: Date(), studyMinutes: 45, sessionsCompleted: 2, streak: 3)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyStatsEntry>) -> Void) {
        // Read shared state from App Group UserDefaults
        let defaults = UserDefaults(suiteName: "group.com.focusstudytimer") ?? .standard
        let minutes = defaults.integer(forKey: "widget_todayStudyMinutes")
        let sessions = defaults.integer(forKey: "widget_todaySessions")
        let streak = defaults.integer(forKey: "widget_streak")

        let entry = StudyStatsEntry(
            date: Date(),
            studyMinutes: minutes,
            sessionsCompleted: sessions,
            streak: streak
        )

        // Refresh every 15 minutes
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

// MARK: - Entry

struct StudyStatsEntry: TimelineEntry {
    let date: Date
    let studyMinutes: Int
    let sessionsCompleted: Int
    let streak: Int

    var studyTimeFormatted: String {
        let h = studyMinutes / 60
        let m = studyMinutes % 60
        if h > 0 {
            return "\(h)h \(m)m"
        }
        return "\(m)m"
    }
}

// MARK: - Widget View

struct StudyStatsWidgetEntryView: View {
    let entry: StudyStatsEntry

    var body: some View {
        HStack(spacing: 16) {
            statItem(icon: "clock.fill", value: entry.studyTimeFormatted, label: "Study Time", color: .blue)
            statItem(icon: "checkmark.circle.fill", value: "\(entry.sessionsCompleted)", label: "Sessions", color: .green)
            statItem(icon: "flame.fill", value: "\(entry.streak)d", label: "Streak", color: .orange)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private func statItem(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.headline)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Widget Configuration

struct StudyStatsWidget: Widget {
    let kind: String = "StudyStatsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StudyStatsProvider()) { entry in
            StudyStatsWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Study Stats")
        .description("View today's study statistics at a glance.")
        .supportedFamilies([.systemMedium])
    }
}

#Preview(as: .systemMedium) {
    StudyStatsWidget()
} timeline: {
    StudyStatsEntry(date: .now, studyMinutes: 95, sessionsCompleted: 4, streak: 7)
}
