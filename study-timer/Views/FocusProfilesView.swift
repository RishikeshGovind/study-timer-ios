//
//  FocusProfilesView.swift
//  study-timer
//
//  Focus Study Timer – Manage saved focus profile presets.
//

import SwiftUI
import SwiftData

struct FocusProfilesView: View {
    @Query(sort: \FocusProfile.createdAt) private var profiles: [FocusProfile]
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var timerVM: TimerViewModel

    @State private var showingAddSheet = false
    @State private var editingProfile: FocusProfile?

    var body: some View {
        List {
            // Built-in presets
            Section("Quick Presets") {
                PresetRow(name: "Classic Pomodoro", study: 25, shortBreak: 5, longBreak: 15, sessions: 4) {
                    applySettings(study: 25, short: 5, long: 15, sessions: 4)
                }
                PresetRow(name: "Deep Work", study: 50, shortBreak: 10, longBreak: 30, sessions: 3) {
                    applySettings(study: 50, short: 10, long: 30, sessions: 3)
                }
                PresetRow(name: "Quick Sprint", study: 15, shortBreak: 3, longBreak: 10, sessions: 4) {
                    applySettings(study: 15, short: 3, long: 10, sessions: 4)
                }
                PresetRow(name: "Long Study", study: 90, shortBreak: 15, longBreak: 30, sessions: 2) {
                    applySettings(study: 90, short: 15, long: 30, sessions: 2)
                }
            }

            // Custom profiles
            Section("Custom Profiles") {
                if profiles.isEmpty {
                    Text("No custom profiles yet.")
                        .foregroundStyle(.white.opacity(0.5))
                        .font(.subheadline)
                } else {
                    ForEach(profiles) { profile in
                        Button {
                            applyProfile(profile)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(profile.name)
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("\(profile.studyMinutes)m study · \(profile.shortBreakMinutes)m break · \(profile.sessionsBeforeLongBreak) cycles")
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.blue)
                            }
                        }
                        .contextMenu {
                            Button {
                                editingProfile = profile
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                modelContext.delete(profile)
                                try? modelContext.save()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .onDelete(perform: deleteProfiles)
                }
            }
        }
        .navigationTitle("Focus Profiles")
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            ProfileEditorSheet(profile: nil) { name, study, short, long, sessions in
                let profile = FocusProfile(
                    name: name,
                    studyMinutes: study,
                    shortBreakMinutes: short,
                    longBreakMinutes: long,
                    sessionsBeforeLongBreak: sessions
                )
                modelContext.insert(profile)
                try? modelContext.save()
            }
        }
        .sheet(item: $editingProfile) { profile in
            ProfileEditorSheet(profile: profile) { name, study, short, long, sessions in
                profile.name = name
                profile.studyMinutes = study
                profile.shortBreakMinutes = short
                profile.longBreakMinutes = long
                profile.sessionsBeforeLongBreak = sessions
                try? modelContext.save()
            }
        }
    }

    private func applyProfile(_ profile: FocusProfile) {
        applySettings(
            study: profile.studyMinutes,
            short: profile.shortBreakMinutes,
            long: profile.longBreakMinutes,
            sessions: profile.sessionsBeforeLongBreak
        )
    }

    private func applySettings(study: Int, short: Int, long: Int, sessions: Int) {
        let wasPaused = !timerVM.isRunning && timerVM.phase != .idle

        var updated = timerVM.settings
        updated.studyMinutes = study
        updated.shortBreakMinutes = short
        updated.longBreakMinutes = long
        updated.sessionsBeforeLongBreak = sessions
        timerVM.settings = updated
        timerVM.saveSettings()
        timerVM.resetCycleCount()

        // If paused, close out the partial session first, then restart with the profile.
        if wasPaused {
            timerVM.reset()
        }

        // Start immediately and return user to Timer tab when idle/paused.
        if timerVM.phase == .idle && !timerVM.isRunning {
            NotificationCenter.default.post(name: .quickActionStartTimer, object: nil)
        }
    }

    private func deleteProfiles(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(profiles[index])
        }
        try? modelContext.save()
    }
}

// MARK: - Preset Row

struct PresetRow: View {
    let name: String
    let study: Int
    let shortBreak: Int
    let longBreak: Int
    let sessions: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("\(study)m study · \(shortBreak)m break · \(sessions) cycles")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                Image(systemName: "play.circle")
                    .font(.title3)
                    .foregroundStyle(.blue)
            }
        }
        .accessibilityLabel("\(name): \(study) minute study, \(shortBreak) minute break, \(sessions) cycles")
        .accessibilityHint("Double tap to apply this profile")
    }
}

// MARK: - Profile Editor Sheet

struct ProfileEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let profile: FocusProfile?
    let onSave: (String, Int, Int, Int, Int) -> Void

    @State private var name: String = ""
    @State private var studyMinutes: Int = 25
    @State private var shortBreakMinutes: Int = 5
    @State private var longBreakMinutes: Int = 15
    @State private var sessionsBeforeLongBreak: Int = 4

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile Name") {
                    TextField("e.g. My Deep Work", text: $name)
                }

                Section("Durations") {
                    Stepper("Study: \(studyMinutes) min", value: $studyMinutes, in: 1...120)
                    Stepper("Short Break: \(shortBreakMinutes) min", value: $shortBreakMinutes, in: 1...60)
                    Stepper("Long Break: \(longBreakMinutes) min", value: $longBreakMinutes, in: 1...60)
                }

                Section("Cycle") {
                    Stepper("Sessions before long break: \(sessionsBeforeLongBreak)", value: $sessionsBeforeLongBreak, in: 1...10)
                }
            }
            .scrollContentBackground(.hidden)
            .background(
                LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            )
            .navigationTitle(profile == nil ? "New Profile" : "Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        onSave(name, studyMinutes, shortBreakMinutes, longBreakMinutes, sessionsBeforeLongBreak)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let p = profile {
                    name = p.name
                    studyMinutes = p.studyMinutes
                    shortBreakMinutes = p.shortBreakMinutes
                    longBreakMinutes = p.longBreakMinutes
                    sessionsBeforeLongBreak = p.sessionsBeforeLongBreak
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        FocusProfilesView()
            .environmentObject(TimerViewModel())
    }
}
