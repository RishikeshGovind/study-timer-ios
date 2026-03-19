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
    struct StatsPalette {
        let bgTop = Color(red: 0.03, green: 0.08, blue: 0.22)
        let bgMid = Color(red: 0.03, green: 0.06, blue: 0.18)
        let bgBottom = Color(red: 0.02, green: 0.04, blue: 0.12)

        let card = Color.white.opacity(0.07)
        let cardRaised = Color.white.opacity(0.10)
        let cardHero = Color.white.opacity(0.13)
        let strokeSoft = Color.white.opacity(0.12)
        let strokeStrong = Color.white.opacity(0.20)

        let cyan = Color(red: 0.31, green: 0.78, blue: 1.00)
        let magenta = Color(red: 0.84, green: 0.39, blue: 0.96)
        let amber = Color(red: 1.00, green: 0.72, blue: 0.31)
        let mint = Color(red: 0.39, green: 0.90, blue: 0.75)
        let coral = Color(red: 1.00, green: 0.46, blue: 0.56)

        let textPrimary = Color.white
        let textSecondary = Color.white.opacity(0.72)
        let textMuted = Color.white.opacity(0.52)
    }

    var statsPalette: StatsPalette {
        StatsPalette()
    }

    var statsBackgroundGradient: LinearGradient {
        let palette = statsPalette
        return LinearGradient(
            colors: [palette.bgTop, palette.bgMid, palette.bgBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var surfaceBase: Color {
        Color.white.opacity(0.05)
    }

    var surfaceElevated: Color {
        Color.white.opacity(0.08)
    }

    var surfaceHero: Color {
        Color.white.opacity(0.11)
    }

    var borderSoft: Color {
        Color.white.opacity(0.10)
    }

    var borderStrong: Color {
        Color.white.opacity(0.18)
    }

    var textSecondary: Color {
        Color.white.opacity(0.65)
    }

    var textMuted: Color {
        Color.white.opacity(0.5)
    }

    var chartGrid: Color {
        Color.white.opacity(0.14)
    }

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
            theme.statsBackgroundGradient
                .ignoresSafeArea()

            Circle()
                .fill(theme.statsPalette.cyan.opacity(0.24))
                .frame(width: 360, height: 360)
                .blur(radius: 70)
                .offset(x: -110, y: -250)

            Circle()
                .fill(theme.statsPalette.magenta.opacity(0.16))
                .frame(width: 300, height: 300)
                .blur(radius: 75)
                .offset(x: 130, y: 280)

            Circle()
                .fill(theme.statsPalette.amber.opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 80)
                .offset(x: 160, y: -260)
        }
        .allowsHitTesting(false)
    }
}

struct GlassCardModifier: ViewModifier {
    let level: GlassCardLevel

    private var fillOpacity: Double {
        switch level {
        case .base: return 0.07
        case .raised: return 0.09
        case .hero: return 0.12
        }
    }

    private var borderOpacity: Double {
        switch level {
        case .base: return 0.10
        case .raised: return 0.14
        case .hero: return 0.20
        }
    }

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(fillOpacity))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.white.opacity(borderOpacity), lineWidth: 1)
                    )
            )
    }
}

enum GlassCardLevel {
    case base
    case raised
    case hero
}

extension View {
    func glassCard(level: GlassCardLevel = .base) -> some View {
        modifier(GlassCardModifier(level: level))
    }
}
