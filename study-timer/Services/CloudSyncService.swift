//
//  CloudSyncService.swift
//  study-timer
//
//  Focus Study Timer – iCloud key-value sync for settings.
//  StudySession data syncs automatically via SwiftData + CloudKit
//  when the CloudKit container is configured in Xcode.
//

import Foundation

/// Syncs user settings to iCloud via NSUbiquitousKeyValueStore.
/// Falls back gracefully when iCloud is unavailable.
final class CloudSyncService {
    static let shared = CloudSyncService()
    private let store = NSUbiquitousKeyValueStore.default
    private let settingsKey = "com.focusstudytimer.cloudSettings"

    private init() {
        // Observe external changes from other devices
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(storeDidChange),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store
        )
        store.synchronize()
    }

    /// Push current settings to iCloud.
    func pushSettings(_ settings: TimerSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            store.set(data, forKey: settingsKey)
            store.synchronize()
        }
    }

    /// Pull settings from iCloud, returns nil if none stored.
    func pullSettings() -> TimerSettings? {
        guard let data = store.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(TimerSettings.self, from: data) else {
            return nil
        }
        return settings
    }

    /// Called when another device updates the store.
    @objc private func storeDidChange(_ notification: Notification) {
        guard let settings = pullSettings() else { return }
        // Save locally so next .load() picks it up
        settings.save()
        // Post notification so the app can react
        NotificationCenter.default.post(name: .settingsDidSyncFromCloud, object: settings)
    }
}

extension Notification.Name {
    static let settingsDidSyncFromCloud = Notification.Name("settingsDidSyncFromCloud")
}
