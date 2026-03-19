//
//  NotificationService.swift
//  study-timer
//
//  Focus Study Timer – Local notification scheduling via UNUserNotificationCenter.
//

import Foundation
import UserNotifications

/// Handles requesting permission and scheduling local notifications
/// for session start / end reminders.
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    private let sessionEndIdentifier = "timer-session-end"
    private let sessionCompletionIdentifier = "timer-session-complete"

    // MARK: - Permission

    /// Request notification authorization only when not yet decided by the user.
    func requestPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            ) { granted, error in
                if let error = error {
                    print("Notification permission error: \(error.localizedDescription)")
                }
                print("Notification permission granted: \(granted)")
            }
        }
    }

    // MARK: - Scheduling

    /// Schedule a notification after `seconds` with the given title/body.
    func scheduleSessionEndNotification(afterSeconds seconds: TimeInterval,
                                         title: String,
                                         body: String) {
        cancelPendingNotifications(withIdentifiers: [sessionEndIdentifier])

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(seconds, 1),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: sessionEndIdentifier,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error.localizedDescription)")
            }
        }
    }

    /// Convenience: schedule the appropriate notification for a completed phase.
    func notifySessionComplete(type: SessionType) {
        cancelPendingNotifications(withIdentifiers: [sessionCompletionIdentifier])

        let content = UNMutableNotificationContent()
        switch type {
        case .study:
            content.title = "Study Session Complete! 🎉"
            content.body = "Great work! Time for a break."
        case .shortBreak:
            content.title = "Break Over ⏰"
            content.body = "Ready to get back to studying?"
        case .longBreak:
            content.title = "Long Break Over ⏰"
            content.body = "Feeling refreshed? Let's start another cycle!"
        }

        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: sessionCompletionIdentifier,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule completion notification: \(error.localizedDescription)")
            }
        }
    }

    func cancelSessionNotifications() {
        cancelPendingNotifications(withIdentifiers: [sessionEndIdentifier, sessionCompletionIdentifier])
    }

    /// Remove all pending study-timer notifications.
    func cancelAll() {
        cancelSessionNotifications()
    }

    private func cancelPendingNotifications(withIdentifiers identifiers: [String]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }
}
