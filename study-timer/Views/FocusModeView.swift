//
//  FocusModeView.swift
//  study-timer
//
//  Focus Study Timer – Full-screen minimal dark timer for distraction-free studying.
//

import SwiftUI

struct FocusModeView: View {
    @EnvironmentObject var viewModel: TimerViewModel
    @Environment(\.dismiss) private var dismiss

    private var accentColor: Color {
        switch viewModel.phase {
        case .idle:       return .blue
        case .study:      return .indigo
        case .shortBreak: return .green
        case .longBreak:  return .orange
        }
    }

    var body: some View {
        ZStack {
            // Deep gradient background
            LinearGradient(
                colors: [Color.black, Color(red: 0.04, green: 0.04, blue: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Ambient colour orb
            Circle()
                .fill(
                    RadialGradient(
                        colors: [accentColor.opacity(0.18), .clear],
                        center: .center, startRadius: 30, endRadius: 280
                    )
                )
                .frame(width: 500, height: 500)
                .blur(radius: 60)
                .offset(y: -60)

            VStack(spacing: 0) {
                Spacer()

                // Phase pill
                Text(viewModel.phaseLabel.uppercased())
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(2)
                    .foregroundColor(accentColor.opacity(0.8))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(accentColor.opacity(0.15))
                    .clipShape(Capsule())
                    .padding(.bottom, 32)

                // Large countdown
                Text(viewModel.formattedTime)
                    .font(.system(size: 86, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .contentTransition(.numericText())
                    .shadow(color: accentColor.opacity(0.4), radius: 30)
                    .shadow(color: accentColor.opacity(0.15), radius: 60)
                    .accessibilityLabel("Timer \(viewModel.formattedTime)")
                    .accessibilityValue("\(Int(viewModel.progress * 100)) percent complete")

                // Minimal progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.08))
                            .frame(height: 4)

                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [accentColor.opacity(0.6), accentColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * viewModel.progress, height: 4)
                            .shadow(color: accentColor.opacity(0.6), radius: 8)
                            .animation(.linear(duration: 0.5), value: viewModel.progress)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal, 48)
                .padding(.top, 36)

                Spacer()

                // Controls
                HStack(spacing: 48) {
                    // Pause / Resume
                    Button(action: {
                        if viewModel.isRunning {
                            viewModel.pause()
                        } else {
                            viewModel.startOrResume()
                        }
                    }) {
                        Image(systemName: viewModel.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 76, height: 76)
                            .background(accentColor.opacity(0.25))
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .strokeBorder(accentColor.opacity(0.4), lineWidth: 1.5)
                            )
                    }
                    .accessibilityLabel(viewModel.isRunning ? "Pause" : "Resume")

                    // Exit focus mode
                    Button(action: {
                        viewModel.isFocusMode = false
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white.opacity(0.6))
                            .frame(width: 56, height: 56)
                            .background(Color.white.opacity(0.06))
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                            )
                    }
                }
                .padding(.bottom, 64)
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

#Preview {
    FocusModeView()
        .environmentObject(TimerViewModel())
}
