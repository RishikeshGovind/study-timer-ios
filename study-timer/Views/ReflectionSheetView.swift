//
//  ReflectionSheetView.swift
//  study-timer
//
//  Focus Study Timer – Post-session reflection.
//  "Did you achieve your goal?" + focus rating.
//

import SwiftUI

struct ReflectionSheetView: View {
    let intention: String?
    let onSubmit: (Int, Int, String?) -> Void  // (goalMet, focusRating, note)
    @Environment(\.dismiss) private var dismiss

    @State private var goalMet: Int = 1      // 0=no, 1=partially, 2=yes
    @State private var focusRating: Int = 3  // 1-5
    @State private var note: String = ""

    private let goalOptions = [
        (value: 0, label: "No", icon: "xmark.circle.fill", color: Color.red),
        (value: 1, label: "Partially", icon: "minus.circle.fill", color: Color.orange),
        (value: 2, label: "Yes!", icon: "checkmark.circle.fill", color: Color.green),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    // Celebration
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
                        )
                        .padding(.top, 12)

                    Text("Session Complete!")
                        .font(.system(size: 22, weight: .bold, design: .rounded))

                    // Intention recall
                    if let intention, !intention.isEmpty {
                        VStack(spacing: 8) {
                            Text("Your intention was:")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                            Text("\u{201C}\(intention)\u{201D}")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .italic()
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }

                    // Goal achievement
                    VStack(spacing: 12) {
                        Text("Did you achieve it?")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))

                        HStack(spacing: 12) {
                            ForEach(goalOptions, id: \.value) { option in
                                goalButton(option: option)
                            }
                        }
                    }

                    // Focus rating
                    VStack(spacing: 12) {
                        Text("How focused were you?")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))

                        HStack(spacing: 8) {
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    focusRating = star
                                } label: {
                                    Image(systemName: star <= focusRating ? "star.fill" : "star")
                                        .font(.system(size: 28))
                                        .foregroundStyle(star <= focusRating ? .yellow : Color.white.opacity(0.2))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Text(focusLabel)
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    // Optional note
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Any notes? (optional)")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))

                        TextField("What went well or could improve...", text: $note, axis: .vertical)
                            .lineLimit(2...3)
                            .font(.system(size: 14, design: .rounded))
                            .padding(12)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal)

                    // Submit
                    Button {
                        onSubmit(goalMet, focusRating, note.isEmpty ? nil : note)
                        dismiss()
                    } label: {
                        Text("Save Reflection")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(
                                LinearGradient(colors: [.green, .teal], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)

                    Button {
                        onSubmit(goalMet, focusRating, nil)
                        dismiss()
                    } label: {
                        Text("Skip")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.bottom, 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled()
    }

    private func goalButton(option: (value: Int, label: String, icon: String, color: Color)) -> some View {
        let selected = goalMet == option.value
        return Button {
            goalMet = option.value
        } label: {
            VStack(spacing: 6) {
                Image(systemName: option.icon)
                    .font(.system(size: 26))
                    .foregroundStyle(selected ? option.color : Color.white.opacity(0.3))
                Text(option.label)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? .white : .white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(selected ? option.color.opacity(0.1) : Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(selected ? option.color : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var focusLabel: String {
        switch focusRating {
        case 1: return "Very distracted"
        case 2: return "Somewhat distracted"
        case 3: return "Average focus"
        case 4: return "Good focus"
        case 5: return "Deep focus — in the zone"
        default: return ""
        }
    }
}
