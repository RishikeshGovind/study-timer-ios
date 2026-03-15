//
//  ExportService.swift
//  study-timer
//
//  Focus Study Timer – Export stats as CSV or shareable image card.
//

import SwiftUI

/// Generates exportable content from study statistics.
@MainActor
struct ExportService {

    // MARK: - CSV Export

    /// Generate a CSV string from weekly study data.
    static func generateCSV(from stats: StudyStats) -> String {
        var csv = "Date,Study Minutes,Sessions Completed\n"
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        for day in stats.weeklyData {
            let dateStr = formatter.string(from: day.date)
            let minutes = day.totalStudySeconds / 60
            csv += "\(dateStr),\(minutes),\(day.completedSessions)\n"
        }
        return csv
    }

    /// Write CSV to a temporary file and return its URL.
    static func csvFileURL(from stats: StudyStats) -> URL? {
        let csv = generateCSV(from: stats)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("study_stats.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            print("Failed to write CSV: \(error)")
            return nil
        }
    }

    // MARK: - Share Card Image

    /// Render a stats summary card as a UIImage.
    @MainActor
    static func renderShareCard(stats: StudyStats, accent: Color = .blue) -> UIImage {
        let view = ShareCardView(stats: stats, accent: accent)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage ?? UIImage()
    }
}

// MARK: - Share Card View (rendered off-screen)

struct ShareCardView: View {
    let stats: StudyStats
    let accent: Color

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "book.fill")
                    .font(.title2)
                Text("Focus Study Timer")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
            }
            .foregroundStyle(accent)

            Divider()
                .overlay(Color.white.opacity(0.15))

            HStack(spacing: 32) {
                statColumn(icon: "clock.fill", value: stats.todayStudyTimeFormatted, label: "Study Time")
                statColumn(icon: "checkmark.circle.fill", value: "\(stats.todayCompletedSessions)", label: "Sessions")
                statColumn(icon: "flame.fill", value: "\(stats.currentStreak)d", label: "Streak")
            }

            Text("Keep going! 💪")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(24)
        .frame(width: 340)
        .background(Color(red: 0.11, green: 0.12, blue: 0.18))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
    }

    private func statColumn(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(accent)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
        }
    }
}
