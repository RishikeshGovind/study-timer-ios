//
//  AppRuntime.swift
//  study-timer
//
//  Runtime helpers for mock dates and screenshot scenarios.
//

import Foundation

enum AppRuntime {
    private static let arguments = ProcessInfo.processInfo.arguments
    private static let environment = ProcessInfo.processInfo.environment

    static let isScreenshotMode = arguments.contains("-appstore-screenshots")

    static var screenshotReferenceDate: Date? {
        if let envValue = environment["SCREENSHOT_REFERENCE_DATE"],
           let date = parseISO8601(envValue) {
            return date
        }

        if let index = arguments.firstIndex(of: "-screenshot-date"),
           arguments.indices.contains(index + 1) {
            return parseISO8601(arguments[index + 1])
        }

        return nil
    }

    static var screenshotInitialTabIndex: Int {
        guard let index = arguments.firstIndex(of: "-screenshot-tab"),
              arguments.indices.contains(index + 1) else {
            return 1
        }

        switch arguments[index + 1].lowercased() {
        case "timer":
            return 0
        case "stats":
            return 1
        case "history":
            return 2
        case "settings":
            return 3
        default:
            return 1
        }
    }

    private static func parseISO8601(_ value: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }
}

enum AppClock {
    static var now: Date {
        AppRuntime.screenshotReferenceDate ?? Date()
    }
}
