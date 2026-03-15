//
//  AmbientSoundPickerView.swift
//  study-timer
//
//  Focus Study Timer – Ambient sound selection and volume control.
//

import SwiftUI

struct AmbientSoundPickerView: View {
    @StateObject private var soundService = AmbientSoundService.shared
    @State private var volume: Float = AmbientSoundService.shared.volume

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        Form {
            Section("Sound") {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(AmbientSound.allCases) { sound in
                        Button {
                            HapticsService.shared.selectionChanged()
                            soundService.selectSound(sound)
                            if sound != .none && !soundService.isPlaying {
                                soundService.play()
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: sound.icon)
                                    .font(.system(size: 22))
                                    .frame(width: 48, height: 48)
                                    .background(
                                        soundService.currentSound == sound
                                            ? Color.accentColor.opacity(0.2)
                                            : Color.white.opacity(0.06)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(
                                                soundService.currentSound == sound
                                                    ? Color.accentColor
                                                    : Color.clear,
                                                lineWidth: 2
                                            )
                                    )

                                Text(sound.displayName)
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 8)
            }

            Section("Volume") {
                HStack(spacing: 12) {
                    Image(systemName: "speaker.fill")
                        .foregroundStyle(.white.opacity(0.5))
                    Slider(value: $volume, in: 0...1, step: 0.05) { editing in
                        if !editing {
                            soundService.volume = volume
                        }
                    }
                    Image(systemName: "speaker.wave.3.fill")
                        .foregroundStyle(.white.opacity(0.5))
                }
            }

            Section("Preview") {
                HStack {
                    if soundService.isPlaying {
                        Button {
                            soundService.stop()
                        } label: {
                            Label("Stop Preview", systemImage: "stop.circle.fill")
                        }
                    } else {
                        Button {
                            soundService.play()
                        } label: {
                            Label("Play Preview", systemImage: "play.circle.fill")
                        }
                        .disabled(soundService.currentSound == .none)
                    }
                }
            }

            Section {
                Text("Ambient sounds play automatically during study sessions and stop during breaks.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .navigationTitle("Ambient Sounds")
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        AmbientSoundPickerView()
    }
}
