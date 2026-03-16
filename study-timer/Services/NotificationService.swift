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
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(seconds, 1),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "session-end-\(UUID().uuidString)",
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
        switch type {
        case .study:
            scheduleSessionEndNotification(
                afterSeconds: 1,
                title: "Study Session Complete! 🎉",
                body: "Great work! Time for a break."
            )
        case .shortBreak:
            scheduleSessionEndNotification(
                afterSeconds: 1,
                title: "Break Over ⏰",
                body: "Ready to get back to studying?"
            )
        case .longBreak:
            scheduleSessionEndNotification(
                afterSeconds: 1,
                title: "Long Break Over ⏰",
                body: "Feeling refreshed? Let's start another cycle!"
            )
        }
    }

    /// Remove all pending study-timer notifications.
    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
