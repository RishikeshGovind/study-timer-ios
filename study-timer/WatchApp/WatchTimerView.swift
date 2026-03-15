//
//  WatchTimerView.swift
//  study-timer-watch
//
//  Focus Study Timer – Apple Watch timer UI.
//

import SwiftUI

struct WatchTimerView: View {
    @EnvironmentObject var viewModel: WatchTimerViewModel

    var body: some View {
        VStack(spacing: 12) {
            // Phase label
            Text(viewModel.phaseLabel.uppercased())
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(1)
                .foregroundStyle(.secondary)

            // Timer ring
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 6)

                Circle()
                    .trim(from: 0, to: viewModel.progress)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text(viewModel.formattedTime)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 120, height: 120)

            // Controls
            HStack(spacing: 20) {
                Button(action: { viewModel.sendReset() }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.title3)
                }
                .buttonStyle(.plain)

                Button(action: {
                    if viewModel.isRunning {
                        viewModel.sendPause()
                    } else {
                        if viewModel.remainingSeconds > 0 {
                            viewModel.sendResume()
                        } else {
                            viewModel.sendStart()
                        }
                    }
                }) {
                    Image(systemName: viewModel.isRunning ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.blue)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }
}

#Preview {
    WatchTimerView()
        .environmentObject(WatchTimerViewModel())
}
