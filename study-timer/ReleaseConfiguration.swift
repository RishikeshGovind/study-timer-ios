//
//  ReleaseConfiguration.swift
//  study-timer
//
//  Shipping feature flags for capabilities that are fully wired in Xcode.
//

import Foundation

enum AppCapabilities {
    /// Widget, Live Activity, watch, and iCloud targets/capabilities are still
    /// scaffolded in code but not fully configured in the current Xcode project.
    static let supportsLiveActivities = false
    static let supportsICloudSync = false
    static let supportsWidgets = false
    static let supportsWatchCompanion = false
}
