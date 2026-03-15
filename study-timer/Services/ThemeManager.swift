//
//  ThemeManager.swift
//  study-timer
//
//  Focus Study Timer – App-wide theme (color scheme + accent color).
//

import SwiftUI
import Combine

/// Available accent colors the user can pick.
enum AccentTheme: String, CaseIterable, Codable, Identifiable {
    case blue, indigo, purple, teal, green, orange, red, pink

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue:   return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .teal:   return .teal
        case .green:  return .green
        case .orange: return .orange
        case .red:    return .red
        case .pink:   return .pink
        }
    }

    var displayName: String { rawValue.capitalized }
}

/// Controls the app's appearance preferences.
@MainActor
final class ThemeManager: ObservableObject {
    // 0 = system, 1 = light, 2 = dark
    @Published var appearanceMode: Int {
        didSet { save() }
    }
    @Published var accentTheme: AccentTheme {
        didSet { save() }
    }

    var colorScheme: ColorScheme? {
        return .dark
    }

    private static let modeKey = "com.focusstudytimer.appearanceMode"
    private static let accentKey = "com.focusstudytimer.accentTheme"

    init() {
        let mode = UserDefaults.standard.integer(forKey: Self.modeKey)
        let accentRaw = UserDefaults.standard.string(forKey: Self.accentKey) ?? AccentTheme.blue.rawValue
        self.appearanceMode = mode
        self.accentTheme = AccentTheme(rawValue: accentRaw) ?? .blue
    }

    private func save() {
        UserDefaults.standard.set(appearanceMode, forKey: Self.modeKey)
        UserDefaults.standard.set(accentTheme.rawValue, forKey: Self.accentKey)
    }
}
