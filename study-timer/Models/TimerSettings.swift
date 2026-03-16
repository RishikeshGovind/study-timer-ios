//
//  TimerSettings.swift
//  study-timer
//
//  Focus Study Timer – Pomodoro timer settings model.
//

import Foundation

/// Available clock display styles.
enum ClockStyle: String, Codable, CaseIterable, Identifiable {
    case ring = "Ring"
    case minimal = "Minimal"
    case analog = "Analog"
    case flip = "Flip"
    case arc = "Arc"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .ring: return "circle.circle"
        case .minimal: return "textformat.123"
        case .analog: return "clock.fill"
        case .flip: return "rectangle.split.2x1"
        case .arc: return "gauge.with.dots.needle.bottom.50percent"
        }
    }
    
    var description: String {
        switch self {
        case .ring: return "Circular progress ring"
        case .minimal: return "Clean, large digits"
        case .analog: return "Classic clock face"
        case .flip: return "Retro flip display"
        case .arc: return "Modern arc gauge"
        }
    }
}

/// User-configurable durations and Pomodoro cycle rules.
struct TimerSettings: Codable, Equatable, Sendable {
    /// Selected clock display style.
    var clockStyle: ClockStyle = .ring
    /// Study session length in minutes (default 25).
    var studyMinutes: Int = 25
    /// Short break length in minutes (default 5).
    var shortBreakMinutes: Int = 5
    /// Long break length in minutes (default 15).
    var longBreakMinutes: Int = 15
    /// Number of study sessions before a long break (default 4).
    var sessionsBeforeLongBreak: Int = 4
    /// Whether the timer should auto-start the next session.
    var autoStartNextSession: Bool = false
    /// Daily study goal in minutes shown on the stats dashboard (default 120).
    var dailyGoalMinutes: Int = 120

    // MARK: - Computed helpers

    var studyDuration: TimeInterval { TimeInterval(studyMinutes * 60) }
    var shortBreakDuration: TimeInterval { TimeInterval(shortBreakMinutes * 60) }
    var longBreakDuration: TimeInterval { TimeInterval(longBreakMinutes * 60) }

    // MARK: - Persistence via UserDefaults

    private static let key = "com.focusstudytimer.settings"

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    static func load() -> TimerSettings {
        guard let data = UserDefaults.standard.data(forKey: key),
              let settings = try? JSONDecoder().decode(TimerSettings.self, from: data) else {
            return TimerSettings()
        }
        return settings
    }
}
