//
//  QuickActionsHandler.swift
//  study-timer
//
//  Focus Study Timer – Home Screen Quick Actions (3D Touch / long-press shortcuts).
//

import UIKit

enum QuickActionType: String {
    case startTimer = "com.focustimer.start"
    case startDeepWork = "com.focustimer.deepwork"
    case openStats = "com.focustimer.stats"
}

@MainActor
final class QuickActionsHandler {
    static let shared = QuickActionsHandler()
    private init() {}

    /// Register shortcut items on the app icon.
    func registerShortcuts() {
        UIApplication.shared.shortcutItems = [
            UIApplicationShortcutItem(
                type: QuickActionType.startTimer.rawValue,
                localizedTitle: "Start 25m Session",
                localizedSubtitle: nil,
                icon: UIApplicationShortcutIcon(systemImageName: "play.fill"),
                userInfo: nil
            ),
            UIApplicationShortcutItem(
                type: QuickActionType.startDeepWork.rawValue,
                localizedTitle: "Start Deep Work",
                localizedSubtitle: "50 min focus",
                icon: UIApplicationShortcutIcon(systemImageName: "brain.head.profile"),
                userInfo: nil
            ),
            UIApplicationShortcutItem(
                type: QuickActionType.openStats.rawValue,
                localizedTitle: "View Stats",
                localizedSubtitle: nil,
                icon: UIApplicationShortcutIcon(systemImageName: "chart.bar.fill"),
                userInfo: nil
            ),
        ]
    }

    /// Handle a shortcut item. Returns true if handled.
    func handle(_ shortcutItem: UIApplicationShortcutItem) -> Bool {
        guard let action = QuickActionType(rawValue: shortcutItem.type) else { return false }

        switch action {
        case .startTimer:
            NotificationCenter.default.post(name: .quickActionStartTimer, object: nil)
        case .startDeepWork:
            NotificationCenter.default.post(name: .quickActionDeepWork, object: nil)
        case .openStats:
            NotificationCenter.default.post(name: .quickActionOpenStats, object: nil)
        }
        return true
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let quickActionStartTimer = Notification.Name("quickActionStartTimer")
    static let quickActionDeepWork = Notification.Name("quickActionDeepWork")
    static let quickActionOpenStats = Notification.Name("quickActionOpenStats")
}
