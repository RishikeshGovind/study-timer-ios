//
//  SettingsView.swift
//  study-timer
//
//  Focus Study Timer – Customizable timer durations, preferences, and premium.
//

import SwiftUI
import EventKit
import UIKit

struct SettingsView: View {
    @EnvironmentObject var timerVM: TimerViewModel
    @EnvironmentObject var statsVM: StatsViewModel
    @EnvironmentObject var theme: ThemeManager
    @ObservedObject private var premium = PremiumAccess.shared
    @StateObject private var calendarService = CalendarService.shared
    @State private var iCloudSyncEnabled: Bool = UserDefaults.standard.bool(forKey: "iCloudSyncEnabled")
    @State private var dailyReminderEnabled: Bool = DailyReminderService.shared.isEnabled
    @State private var reminderTime: Date = {
        var comps = DateComponents()
        comps.hour = DailyReminderService.shared.reminderHour
        comps.minute = DailyReminderService.shared.reminderMinute
        return Calendar.current.date(from: comps) ?? Date()
    }()

    var body: some View {
        List {
            Section {
                settingsHero
                    .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
            }

            Section {
                Stepper("Study: \(timerVM.settings.studyMinutes) min", value: $timerVM.settings.studyMinutes, in: 1...120)
                Stepper("Short Break: \(timerVM.settings.shortBreakMinutes) min", value: $timerVM.settings.shortBreakMinutes, in: 1...60)
                Stepper("Long Break: \(timerVM.settings.longBreakMinutes) min", value: $timerVM.settings.longBreakMinutes, in: 1...60)
                Stepper("Sessions before long break: \(timerVM.settings.sessionsBeforeLongBreak)", value: $timerVM.settings.sessionsBeforeLongBreak, in: 1...10)
                Toggle("Auto-start next session", isOn: $timerVM.settings.autoStartNextSession)
                Stepper("Daily goal: \(timerVM.settings.dailyGoalMinutes) min", value: $timerVM.settings.dailyGoalMinutes, in: 10...480, step: 10)
            } header: {
                sectionHeader("Timer")
            }
            
            Section {
                NavigationLink {
                    ClockStylePickerView()
                        .environmentObject(timerVM)
                } label: {
                    HStack {
                        settingsIcon(timerVM.clockStyle.icon)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Clock Style")
                            Text(timerVM.clockStyle.rawValue)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                    }
                }
            } header: {
                sectionHeader("Display")
            }

            Section {
                NavigationLink {
                    FocusProfilesView()
                        .environmentObject(timerVM)
                } label: {
                    settingsLinkRow(title: "Focus Profiles", subtitle: "Switch between different study setups", systemImage: "square.stack.3d.up")
                }

                NavigationLink {
                    ThemeSettingsView()
                        .environmentObject(theme)
                } label: {
                    HStack(spacing: 14) {
                        settingsIcon("paintbrush.fill")
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Appearance")
                            Text("Adjust theme and accent")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                        Circle()
                            .fill(theme.accentTheme.color)
                            .frame(width: 18, height: 18)
                    }
                }

                NavigationLink {
                    AmbientSoundPickerView()
                } label: {
                    settingsLinkRow(title: "Background Sounds", subtitle: "Choose an ambient soundscape", systemImage: "waveform")
                }
            } header: {
                sectionHeader("Study Setup")
            }

            Section {
                NavigationLink {
                    FocusScoreView()
                } label: {
                    settingsLinkRow(title: "Focus Score", subtitle: "See how consistently you stay on task", systemImage: "gauge.with.needle.fill")
                }

                NavigationLink {
                    SpacedRepetitionView()
                } label: {
                    settingsLinkRow(title: "Review Nudges", subtitle: "Surface topics that may need revisiting", systemImage: "brain.head.profile")
                }

                NavigationLink {
                    DistractionJournalView()
                } label: {
                    settingsLinkRow(title: "Distraction Journal", subtitle: "Track what interrupts your sessions", systemImage: "exclamationmark.bubble.fill")
                }

                NavigationLink {
                    StudyPlannerView()
                } label: {
                    settingsLinkRow(title: "Study Planner", subtitle: "Map your next sessions before you begin", systemImage: "list.bullet.clipboard.fill")
                }

                NavigationLink {
                    DayTimelineView()
                        .environmentObject(theme)
                        .environmentObject(timerVM)
                } label: {
                    settingsLinkRow(title: "Plan vs Reality", subtitle: "Compare calendar events with actual study sessions", systemImage: "calendar.badge.clock")
                }

                HStack(spacing: 14) {
                    settingsIcon("calendar")
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Calendar Access")
                        Text(calendarAccessSubtitle)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Spacer()
                    if showsCalendarRequestButton {
                        Button(calendarActionTitle) {
                            handleCalendarAccessAction()
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.accentTheme.color)
                        .buttonStyle(.plain)
                    } else {
                        Text(calendarStatusText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(calendarStatusColor)
                    }
                }
            } header: {
                sectionHeader("Planning & Insights")
            }

            Section {
                if AppCapabilities.supportsICloudSync {
                    Toggle(isOn: $iCloudSyncEnabled) {
                        Label("iCloud Sync", systemImage: "icloud.fill")
                    }
                    .onChange(of: iCloudSyncEnabled) {
                        UserDefaults.standard.set(iCloudSyncEnabled, forKey: "iCloudSyncEnabled")
                        if iCloudSyncEnabled {
                            CloudSyncService.shared.pushSettings(timerVM.settings)
                        }
                    }

                    if iCloudSyncEnabled {
                        Text("Your timer preferences sync across devices using iCloud.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                NavigationLink {
                    SessionHistoryView()
                } label: {
                    settingsLinkRow(title: "Session History", subtitle: "Review completed and skipped sessions", systemImage: "clock.arrow.circlepath")
                }

                NavigationLink {
                    ExportShareView()
                        .environmentObject(statsVM)
                        .environmentObject(theme)
                } label: {
                    settingsLinkRow(title: "Export & Share", subtitle: "Generate reports and snapshots", systemImage: "square.and.arrow.up")
                }
            } header: {
                sectionHeader("Data & Sync")
            }

            Section {
                Button("Request Notification Permission") {
                    NotificationService.shared.requestPermission()
                }

                Toggle(isOn: $dailyReminderEnabled) {
                    Label("Daily Study Reminder", systemImage: "bell.badge.fill")
                }
                .onChange(of: dailyReminderEnabled) {
                    DailyReminderService.shared.isEnabled = dailyReminderEnabled
                    if dailyReminderEnabled {
                        DailyReminderService.shared.scheduleReminder()
                    } else {
                        DailyReminderService.shared.cancel()
                    }
                }

                if dailyReminderEnabled {
                    DatePicker("Reminder Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        .onChange(of: reminderTime) {
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
                            DailyReminderService.shared.reminderHour = comps.hour ?? 9
                            DailyReminderService.shared.reminderMinute = comps.minute ?? 0
                            DailyReminderService.shared.scheduleReminder()
                        }
                }
            } header: {
                sectionHeader("Notifications")
            }

            Section {
                NavigationLink {
                    AchievementsView()
                } label: {
                    HStack {
                        settingsLinkRow(title: "Achievements", subtitle: "Celebrate streaks and milestones", systemImage: "trophy.fill")
                        Spacer()
                        Text("\(AchievementManager.shared.unlockedCount)/\(AchievementManager.shared.totalCount)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            } header: {
                sectionHeader("Achievements")
            }

            Section {
                NavigationLink {
                    PremiumStoreView()
                } label: {
                    HStack(spacing: 14) {
                        settingsIcon(premium.isPremium ? "checkmark.seal.fill" : "star.circle.fill")
                        VStack(alignment: .leading, spacing: 3) {
                            Text(premium.isPremium ? "Premium" : "Go Premium")
                            Text(premium.isPremium ? "Sponsored interruptions are turned off" : "Remove post-session ads with a one-time upgrade")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                        if premium.isPremium {
                            Text("ACTIVE")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.green)
                        }
                    }
                }
            } header: {
                sectionHeader("Premium")
            }

            Section {
                settingsMetaRow(label: "Version", value: "1.0.0")
                settingsMetaRow(label: "Developer", value: "Focus Study Timer")
            } header: {
                sectionHeader("About")
            }
        }
        .navigationTitle("Settings")
        .scrollContentBackground(.hidden)
        .background(AppBackground(theme: theme))
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onChange(of: timerVM.settings) {
            timerVM.saveSettings()
            if AppCapabilities.supportsICloudSync && iCloudSyncEnabled {
                CloudSyncService.shared.pushSettings(timerVM.settings)
            }
        }
    }

    private var settingsHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Study setup")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2.1)
                .foregroundStyle(.white.opacity(0.58))

            Text("Make the timer match the way you actually work.")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            HStack(spacing: 12) {
                settingsPill(title: "\(timerVM.settings.studyMinutes)m focus", icon: "timer")
                settingsPill(title: "\(timerVM.settings.shortBreakMinutes)m break", icon: "cup.and.saucer.fill")
                settingsPill(title: theme.accentTheme.displayName, icon: "paintpalette.fill")
            }
        }
        .padding(22)
        .glassCard()
        .padding(.horizontal)
    }

    private func settingsPill(title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .foregroundStyle(.white.opacity(0.78))
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.7))
            .textCase(.uppercase)
    }

    private func settingsLinkRow(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 14) {
            settingsIcon(systemImage)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private func settingsIcon(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(theme.accentTheme.color)
            .frame(width: 34, height: 34)
            .background(theme.accentTheme.color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func settingsMetaRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private var isCalendarAuthorized: Bool {
        if #available(iOS 17, *) {
            return calendarService.authStatus == .fullAccess
        }
        return calendarService.authStatus == .authorized
    }

    private var showsCalendarRequestButton: Bool {
        switch calendarService.authStatus {
        case .notDetermined, .denied, .restricted:
            return true
        case .authorized, .fullAccess, .writeOnly:
            return false
        @unknown default:
            return true
        }
    }

    private var calendarActionTitle: String {
        switch calendarService.authStatus {
        case .notDetermined:
            return "Allow"
        case .denied, .restricted:
            return "Open Settings"
        default:
            return "Manage"
        }
    }

    private var calendarStatusText: String {
        isCalendarAuthorized ? "Connected" : "Unavailable"
    }

    private var calendarStatusColor: Color {
        isCalendarAuthorized ? .green : .orange
    }

    private var calendarAccessSubtitle: String {
        switch calendarService.authStatus {
        case .notDetermined:
            return "Allow access to use calendar-powered planning and focus sessions"
        case .denied:
            return "Calendar access is off. Enable it in the system Settings app"
        case .restricted:
            return "Calendar access is restricted on this device"
        case .authorized, .fullAccess:
            return "Events can shape your timer and show up in the timeline view"
        case .writeOnly:
            return "Calendar write-only access is on; full access is needed to read events"
        @unknown default:
            return "Calendar access status is unavailable"
        }
    }

    private func handleCalendarAccessAction() {
        switch calendarService.authStatus {
        case .notDetermined:
            Task { await calendarService.requestAccess() }
        case .denied, .restricted, .writeOnly:
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        case .authorized, .fullAccess:
            break
        @unknown default:
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(TimerViewModel())
            .environmentObject(StatsViewModel())
            .environmentObject(ThemeManager())
    }
}
