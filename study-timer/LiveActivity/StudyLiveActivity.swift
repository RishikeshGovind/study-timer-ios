//
//  StudyLiveActivity.swift
//  study-timer
//
//  Focus Study Timer – Lock Screen & Dynamic Island Live Activity UI.
//

import ActivityKit
import SwiftUI
import WidgetKit

/// The Live Activity widget that appears on the Lock Screen and Dynamic Island.
struct StudyLiveActivity: Widget {
    let kind: String = "StudyLiveActivity"

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyTimerAttributes.self) { context in
            // MARK: - Lock Screen Banner
            lockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // MARK: - Expanded Dynamic Island
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.sessionLabel, systemImage: "book.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.isRunning ? "Running" : "Paused")
                        .font(.caption)
                        .foregroundStyle(context.state.isRunning ? .green : .orange)
                }

                DynamicIslandExpandedRegion(.center) {
                    Text(formattedTime(context.state.remainingSeconds))
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .contentTransition(.numericText())
                }

                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(value: progress(for: context.state))
                        .tint(.blue)
                        .padding(.horizontal)
                }
            } compactLeading: {
                // Compact leading (left pill)
                Image(systemName: "book.fill")
                    .foregroundStyle(.blue)
            } compactTrailing: {
                // Compact trailing (right pill)
                Text(formattedTime(context.state.remainingSeconds))
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.semibold)
            } minimal: {
                // Minimal (single capsule when multiple activities)
                Image(systemName: "timer")
                    .foregroundStyle(.blue)
            }
        }
    }

    // MARK: - Lock Screen View

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<StudyTimerAttributes>) -> some View {
        HStack(spacing: 16) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: progress(for: context.state))
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Image(systemName: "book.fill")
                    .font(.title3)
                    .foregroundStyle(.blue)
            }
            .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 2) {
                Text(context.state.sessionLabel)
                    .font(.headline)
                Text(context.state.isRunning ? "In progress" : "Paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(formattedTime(context.state.remainingSeconds))
                .font(.system(size: 28, weight: .bold, design: .monospaced))
                .contentTransition(.numericText())
        }
        .padding()
        .activityBackgroundTint(.black.opacity(0.75))
        .activitySystemActionForegroundColor(.white)
    }

    // MARK: - Helpers

    private func formattedTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func progress(for state: StudyTimerAttributes.ContentState) -> Double {
        guard state.totalSeconds > 0 else { return 0 }
        return 1.0 - Double(state.remainingSeconds) / Double(state.totalSeconds)
    }
}

#Preview("Live Activity", as: .content, using: StudyTimerAttributes(sessionType: "study", startedAt: .now)) {
    StudyLiveActivity()
} contentStates: {
    StudyTimerAttributes.ContentState(remainingSeconds: 1200, totalSeconds: 1500, sessionLabel: "Study", isRunning: true)
    StudyTimerAttributes.ContentState(remainingSeconds: 300, totalSeconds: 1500, sessionLabel: "Study", isRunning: true)
}
