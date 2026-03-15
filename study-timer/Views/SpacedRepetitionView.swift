//
//  SpacedRepetitionView.swift
//  study-timer
//
//  Focus Study Timer – Shows which subjects need review based
//  on the forgetting curve.
//

import SwiftUI
import SwiftData

struct SpacedRepetitionView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var nudges: [SpacedRepetitionService.SubjectNudge] = []

    var body: some View {
        List {
            if nudges.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(.green)
                        Text("All caught up!")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("You've studied all your subjects recently. Great job!")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }
            } else {
                Section {
                    Text("Based on your study history, these subjects are due for review. The spacing effect shows that reviewing after a delay strengthens long-term memory.")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }

                Section("Needs Review") {
                    ForEach(nudges) { nudge in
                        nudgeRow(nudge)
                    }
                }
            }
        }
        .navigationTitle("Review Nudges")
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear {
            nudges = SpacedRepetitionService.analyze(modelContext: modelContext)
        }
    }

    private func nudgeRow(_ nudge: SpacedRepetitionService.SubjectNudge) -> some View {
        HStack(spacing: 14) {
            Image(systemName: nudge.urgency.icon)
                .font(.system(size: 22))
                .foregroundStyle(urgencyColor(nudge.urgency))

            VStack(alignment: .leading, spacing: 3) {
                Text(nudge.subject)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))

                Text("\(nudge.daysSinceLastStudy) days since last session")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            Text(nudge.urgency.label)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .foregroundStyle(urgencyColor(nudge.urgency))
                .background(urgencyColor(nudge.urgency).opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }

    private func urgencyColor(_ urgency: SpacedRepetitionService.SubjectNudge.Urgency) -> Color {
        switch urgency {
        case .low:    return .green
        case .medium: return .orange
        case .high:   return .red
        }
    }
}

#Preview {
    NavigationStack {
        SpacedRepetitionView()
    }
}
