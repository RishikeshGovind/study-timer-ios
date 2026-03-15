//
//  StudyTimerWidget.swift
//  study-timer
//
//  Focus Study Timer – Small widget showing current timer countdown.
//

import WidgetKit
import SwiftUI

// MARK: - Timeline Provider

struct StudyTimerProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyTimerEntry {
        StudyTimerEntry(date: Date(), remainingSeconds: 1500, totalSeconds: 1500, sessionLabel: "Study", isRunning: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyTimerEntry) -> Void) {
        let entry = StudyTimerEntry(date: Date(), remainingSeconds: 1500, totalSeconds: 1500, sessionLabel: "Study", isRunning: false)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyTimerEntry>) -> Void) {
        // Read shared state from App Group UserDefaults for real data
        let defaults = UserDefaults(suiteName: "group.com.focusstudytimer") ?? .standard
        let remaining = defaults.integer(forKey: "widget_remainingSeconds")
        let total = defaults.integer(forKey: "widget_totalSeconds")
        let label = defaults.string(forKey: "widget_sessionLabel") ?? "Ready"
        let running = defaults.bool(forKey: "widget_isRunning")

        let entry = StudyTimerEntry(
            date: Date(),
            remainingSeconds: remaining,
            totalSeconds: total,
            sessionLabel: label,
            isRunning: running
        )

        // Refresh every 60 seconds
        let nextUpdate = Calendar.current.date(byAdding: .second, value: 60, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

// MARK: - Entry

struct StudyTimerEntry: TimelineEntry {
    let date: Date
    let remainingSeconds: Int
    let totalSeconds: Int
    let sessionLabel: String
    let isRunning: Bool

    var formattedTime: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - Double(remainingSeconds) / Double(totalSeconds)
    }
}

// MARK: - Small Widget View

struct StudyTimerWidgetEntryView: View {
    let entry: StudyTimerEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: entry.progress)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text(entry.formattedTime)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
            }
            .frame(width: 80, height: 80)

            Text(entry.sessionLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumView: some View {
        HStack(spacing: 16) {
            // Timer ring
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: entry.progress)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text(entry.formattedTime)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
            }
            .frame(width: 80, height: 80)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.sessionLabel)
                    .font(.headline)
                Text(entry.isRunning ? "In Progress" : "Paused")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Widget Configuration

struct StudyTimerWidget: Widget {
    let kind: String = "StudyTimerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StudyTimerProvider()) { entry in
            StudyTimerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Study Timer")
        .description("See your current Pomodoro timer at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    StudyTimerWidget()
} timeline: {
    StudyTimerEntry(date: .now, remainingSeconds: 1200, totalSeconds: 1500, sessionLabel: "Study", isRunning: true)
}
