//
//  HapticsService.swift
//  study-timer
//
//  Focus Study Timer – Haptic feedback and system sounds.
//

import UIKit
import AVFoundation

/// Centralized haptic feedback and sound playback.
final class HapticsService {
    static let shared = HapticsService()
    private init() {}

    private var audioPlayer: AVAudioPlayer?

    // MARK: - Haptics

    func lightTap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func mediumTap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func heavyTap() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    func selectionChanged() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // MARK: - Sounds

    /// Play system completion sound (tri-tone).
    func playCompletionSound() {
        AudioServicesPlaySystemSound(1007) // tri-tone
    }

    /// Play a short tick sound for countdown.
    func playTickSound() {
        AudioServicesPlaySystemSound(1057) // subtle tick
    }

    /// Play a gentle alert for break transitions.
    func playBreakSound() {
        AudioServicesPlaySystemSound(1013) // mail sent tone
    }

    // MARK: - Session Events

    /// Called when a study session completes.
    func sessionCompleted() {
        success()
        playCompletionSound()
    }

    /// Called when a break ends.
    func breakEnded() {
        warning()
        playBreakSound()
    }

    /// Called when user taps a button.
    func buttonTap() {
        lightTap()
    }

    /// Called during the last 5 seconds of a countdown.
    func countdownTick() {
        selectionChanged()
        playTickSound()
    }
}
