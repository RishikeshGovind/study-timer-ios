//
//  DailyReminderService.swift
//  study-timer
//
//  Focus Study Timer – Schedule daily study reminders.
//

import Foundation
import UserNotifications

/// Manages a daily repeating notification to remind the user to study.
final class DailyReminderService {
    static let shared = DailyReminderService()
    private init() {}

    private let reminderID = "daily-study-reminder"
    private let enabledKey = "dailyReminderEnabled"
    private let hourKey = "dailyReminderHour"
    private let minuteKey = "dailyReminderMinute"

    var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: enabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    var reminderHour: Int {
        get { UserDefaults.standard.object(forKey: hourKey) as? Int ?? 9 }
        set { UserDefaults.standard.set(newValue, forKey: hourKey) }
    }

    var reminderMinute: Int {
        get { UserDefaults.standard.object(forKey: minuteKey) as? Int ?? 0 }
        set { UserDefaults.standard.set(newValue, forKey: minuteKey) }
    }

    /// Schedule (or reschedule) the daily reminder at the stored hour/minute.
    func scheduleReminder() {
        cancel()
        guard isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Time to Focus!"
        content.body = "Start a study session and keep your streak going."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = reminderHour
        dateComponents.minute = reminderMinute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: reminderID, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule daily reminder: \(error)")
            }
        }
    }

    /// Cancel the daily reminder.
    func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminderID])
    }
}
