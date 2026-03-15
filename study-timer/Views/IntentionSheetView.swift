//
//  IntentionSheetView.swift
//  study-timer
//
//  Focus Study Timer – Pre-session intention prompt.
//  "What do you want to accomplish this session?"
//

import SwiftUI

struct IntentionSheetView: View {
    @Binding var intention: String
    let onStart: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Icon
                Image(systemName: "target")
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .padding(.top, 20)

                VStack(spacing: 8) {
                    Text("Set Your Intention")
                        .font(.system(size: 22, weight: .bold, design: .rounded))

                    Text("What do you want to accomplish this session?")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                }

                TextField("e.g. Finish Chapter 5 problems", text: $intention, axis: .vertical)
                    .lineLimit(2...4)
                    .font(.system(size: 15, design: .rounded))
                    .padding(14)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .focused($isFocused)
                    .padding(.horizontal)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        onStart()
                        dismiss()
                    } label: {
                        Text("Start Studying")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(
                                LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    Button {
                        intention = ""
                        onStart()
                        dismiss()
                    } label: {
                        Text("Skip — just start")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { isFocused = true }
        }
        .presentationDetents([.medium])
    }
}
