//
//  ContentView.swift
//  study-timer
//
//  Created by Rishi Govind on 13/03/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var timerVM: TimerViewModel
    @EnvironmentObject var statsVM: StatsViewModel
    @EnvironmentObject var theme: ThemeManager

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TimerView()
                    .environmentObject(timerVM)
                    .environmentObject(theme)
            }
            .tag(0)
            .tabItem {
                Label("Timer", systemImage: "timer")
            }

            NavigationStack {
                StatsDashboardView()
                    .environmentObject(statsVM)
                    .environmentObject(theme)
                    .environmentObject(timerVM)
            }
            .tag(1)
            .tabItem {
                Label("Stats", systemImage: "chart.bar.fill")
            }

            NavigationStack {
                SessionHistoryView()
                    .environmentObject(theme)
            }
            .tag(2)
            .tabItem {
                Label("History", systemImage: "clock.arrow.circlepath")
            }

            NavigationStack {
                DayTimelineView()
                    .environmentObject(timerVM)
                    .environmentObject(theme)
            }
            .tag(4)
            .tabItem {
                Label("Timeline", systemImage: "calendar.day.timeline.left")
            }

            NavigationStack {
                SettingsView()
                    .environmentObject(timerVM)
                    .environmentObject(statsVM)
                    .environmentObject(theme)
            }
            .tag(3)
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .tint(theme.accentTheme.color)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarBackground(Color.black.opacity(0.35), for: .tabBar)
        .onOpenURL { url in
            timerVM.handleDeepLink(url)
        }
        .onReceive(NotificationCenter.default.publisher(for: .quickActionStartTimer)) { _ in
            selectedTab = 0
            timerVM.startStudy()
        }
        .onReceive(NotificationCenter.default.publisher(for: .quickActionDeepWork)) { _ in
            selectedTab = 0
            timerVM.settings.studyMinutes = 50
            timerVM.saveSettings()
            timerVM.startStudy()
        }
        .onReceive(NotificationCenter.default.publisher(for: .quickActionOpenStats)) { _ in
            selectedTab = 1
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(TimerViewModel())
        .environmentObject(StatsViewModel())
        .environmentObject(ThemeManager())
}
