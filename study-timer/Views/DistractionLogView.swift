//
//  DistractionLogView.swift
//  study-timer
//
//  Focus Study Timer – Shows the user their top distractions over time
//  and the pause-time distraction picker sheet.
//

import SwiftUI
import SwiftData

// MARK: - Distraction Tag Definitions

enum DistractionTag: String, CaseIterable, Identifiable {
    case phone = "Phone"
    case socialMedia = "Social Media"
    case messaging = "Messaging"
    case noise = "Noise"
    case hunger = "Hunger/Thirst"
    case daydreaming = "Daydreaming"
    case fatigue = "Fatigue"
    case other = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .phone:        return "iphone"
        case .socialMedia:  return "bubble.left.and.bubble.right.fill"
        case .messaging:    return "message.fill"
        case .noise:        return "speaker.wave.3.fill"
        case .hunger:       return "cup.and.saucer.fill"
        case .daydreaming:  return "cloud.fill"
        case .fatigue:      return "moon.zzz.fill"
        case .other:        return "ellipsis.circle.fill"
        }
    }
}

// MARK: - Pause Distraction Picker (shown when user pauses mid-session)

struct DistractionPickerSheet: View {
    let onSelect: (DistractionTag) -> Void
    let onSkip: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "pause.circle.fill")
                .font(.system(size: 36))
                .foregroundStyle(.orange)
                .padding(.top, 16)

            Text("What pulled you away?")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            Text("Tracking distractions helps you fix your study environment.")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(DistractionTag.allCases) { tag in
                    Button {
                        onSelect(tag)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: tag.icon)
                                .font(.system(size: 16))
                            Text(tag.rawValue)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            Button {
                onSkip()
                dismiss()
            } label: {
                Text("Skip")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.bottom, 16)
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Distraction Journal (summary view)

struct DistractionJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var summary: [(tag: String, count: Int)] = []
    @State private var totalPauses: Int = 0

    var body: some View {
        List {
            if summary.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "hand.thumbsup.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(.green)
                        Text("No distractions logged yet")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("When you pause during a session, you'll be asked what pulled you away. Your patterns will appear here.")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }
            } else {
                Section {
                    HStack {
                        Text("Total pauses logged")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                        Spacer()
                        Text("\(totalPauses)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                }

                Section("Top Distractions") {
                    let maxCount = summary.first?.count ?? 1
                    ForEach(summary, id: \.tag) { item in
                        HStack(spacing: 12) {
                            let tagEnum = DistractionTag(rawValue: item.tag)
                            Image(systemName: tagEnum?.icon ?? "questionmark.circle")
                                .font(.system(size: 18))
                                .foregroundStyle(.orange)
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(item.tag)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    Spacer()
                                    Text("\(item.count)×")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.5))
                                }

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(Color.white.opacity(0.08))
                                            .frame(height: 6)
                                        Capsule()
                                            .fill(Color.orange.gradient)
                                            .frame(width: geo.size.width * CGFloat(item.count) / CGFloat(maxCount), height: 6)
                                    }
                                }
                                .frame(height: 6)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    Text("💡 Your #1 distraction is **\(summary.first?.tag ?? "unknown")**. Consider removing it from your study environment before your next session.")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .navigationTitle("Distraction Journal")
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { loadData() }
    }

    private func loadData() {
        let predicate = #Predicate<StudySession> { $0.type == "study" }
        let descriptor = FetchDescriptor<StudySession>(predicate: predicate)
        let sessions = (try? modelContext.fetch(descriptor)) ?? []

        var counts: [String: Int] = [:]
        var total = 0
        for session in sessions {
            guard let distractionStr = session.distractions, !distractionStr.isEmpty else { continue }
            let tags = distractionStr.components(separatedBy: ",")
            for tag in tags {
                let trimmed = tag.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { continue }
                counts[trimmed, default: 0] += 1
                total += 1
            }
        }

        totalPauses = total
        summary = counts.sorted { $0.value > $1.value }.map { (tag: $0.key, count: $0.value) }
    }
}

#Preview {
    NavigationStack {
        DistractionJournalView()
    }
}
