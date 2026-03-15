//
//  AppTheme.swift
//  study-timer
//
//  Shared visual language for backgrounds, cards, and reusable styling.
//

import SwiftUI

extension AccentTheme {
    var secondaryColor: Color {
        switch self {
        case .blue: return Color(red: 0.40, green: 0.80, blue: 0.98)
        case .indigo: return Color(red: 0.55, green: 0.62, blue: 0.98)
        case .purple: return Color(red: 0.86, green: 0.56, blue: 0.99)
        case .teal: return Color(red: 0.40, green: 0.95, blue: 0.83)
        case .green: return Color(red: 0.72, green: 0.94, blue: 0.42)
        case .orange: return Color(red: 1.00, green: 0.79, blue: 0.35)
        case .red: return Color(red: 1.00, green: 0.54, blue: 0.54)
        case .pink: return Color(red: 0.99, green: 0.63, blue: 0.78)
        }
    }

    var deepBackground: Color {
        switch self {
        case .blue: return Color(red: 0.05, green: 0.11, blue: 0.22)
        case .indigo: return Color(red: 0.07, green: 0.08, blue: 0.24)
        case .purple: return Color(red: 0.11, green: 0.07, blue: 0.22)
        case .teal: return Color(red: 0.04, green: 0.13, blue: 0.16)
        case .green: return Color(red: 0.06, green: 0.14, blue: 0.11)
        case .orange: return Color(red: 0.16, green: 0.10, blue: 0.05)
        case .red: return Color(red: 0.19, green: 0.07, blue: 0.09)
        case .pink: return Color(red: 0.17, green: 0.08, blue: 0.14)
        }
    }
}

extension ThemeManager {
    var appBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [
                accentTheme.deepBackground,
                accentTheme.deepBackground.opacity(0.92),
                Color.black.opacity(0.96)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var accentBlendGradient: LinearGradient {
        LinearGradient(
            colors: [accentTheme.color, accentTheme.secondaryColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct AppBackground: View {
    let theme: ThemeManager

    var body: some View {
        ZStack {
            theme.appBackgroundGradient
                .ignoresSafeArea()

            Circle()
                .fill(theme.accentTheme.color.opacity(0.24))
                .frame(width: 360, height: 360)
                .blur(radius: 70)
                .offset(x: -110, y: -250)

            Circle()
                .fill(theme.accentTheme.secondaryColor.opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 75)
                .offset(x: 130, y: 280)
        }
        .allowsHitTesting(false)
    }
}

struct GlassCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                    )
            )
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassCardModifier())
    }
}
