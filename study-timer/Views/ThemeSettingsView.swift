//
//  ThemeSettingsView.swift
//  study-timer
//
//  Focus Study Timer – Appearance settings (color scheme + accent).
//

import SwiftUI

struct ThemeSettingsView: View {
    @EnvironmentObject var theme: ThemeManager

    var body: some View {
        Form {
            // MARK: - Accent Color
            Section("Accent Color") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(AccentTheme.allCases) { accent in
                        Button {
                            HapticsService.shared.selectionChanged()
                            theme.accentTheme = accent
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(accent.color)
                                    .frame(width: 44, height: 44)
                                if theme.accentTheme == accent {
                                    Circle()
                                        .strokeBorder(.white, lineWidth: 3)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 8)
            }

            // MARK: - Preview
            Section("Preview") {
                HStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(theme.accentTheme.color)
                        .frame(width: 60, height: 60)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(theme.accentTheme.displayName)
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                        Text("Current accent color")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Theme")
        .scrollContentBackground(.hidden)
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        ThemeSettingsView()
            .environmentObject(ThemeManager())
    }
}
