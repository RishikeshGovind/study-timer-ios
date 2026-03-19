//
//  TimerViewModel.swift
//  study-timer
//
//  Focus Study Timer – ViewModel that bridges TimerService to SwiftUI views.
//

import Foundation
import Combine
import SwiftData

/// Drives the TimerView and FocusModeView.
@MainActor
final class TimerViewModel: ObservableObject {
    // MARK: - Published properties

    @Published var formattedTime: String = "25:00"
    @Published var progress: Double = 0
    @Published var isRunning: Bool = false
    @Published var phaseLabel: String = "Ready"
    @Published var phase: TimerPhase = .idle
    @Published var completedSessions: Int = 0
    @Published var isFocusMode: Bool = false
    @Published var settings: TimerSettings = .load()
    @Published var clockStyle: ClockStyle = .ring
    @Published var currentTaskLabel: String? = nil
    @Published var showConfetti: Bool = false

    // Intention & Reflection
    @Published var sessionIntention: String = ""
    @Published var showIntentionSheet: Bool = false
    @Published var showReflectionSheet: Bool = false
    @Published var showStudyEndOptions: Bool = false

    // Distraction tracking
    @Published var showDistractionPicker: Bool = false
    private(set) var sessionDistractions: [String] = []

    // Latest completed session reference (for reflection save-back)
    private var lastCompletedSession: StudySession?
    private var pendingInterstitialAfterReflection = false
    // Set when the user explicitly resets mid-event so the next start ignores
    // the still-active calendar event and uses manual settings instead.
    private var skipCalendarOnNextStart = false
    private var preferManualDurationOnNextStart = false
    private var suppressedCalendarEventIdentifier: String?
    private var suppressedCalendarEventEndDate: Date?

    // MARK: - Dependencies

    let timerService: TimerService
    private var statsService: StatsService?
    private(set) var modelContext: ModelContext?
    private var cancellables = Set<AnyCancellable>()
    private var sessionStartDate: Date?
    private var lastObservedPhase: TimerPhase = .idle

    // MARK: - Init

    init(timerService: TimerService = TimerService()) {
        self.timerService = timerService
        // Pre-fill the display with the saved study duration so the idle screen
        // never shows "00:00" before the first session starts.
        let s = TimerSettings.load()
        let mins = Int(s.studyDuration) / 60
        let secs = Int(s.studyDuration) % 60
        _formattedTime = Published(initialValue: String(format: "%02d:%02d", mins, secs))
        _clockStyle = Published(initialValue: s.clockStyle)
        bindTimerService()
        setupSessionCallbacks()
        observeCloudSettings()
        observeSiriCommands()
        observeWatchCommands()
    }

    /// Inject the SwiftData model context for persisting sessions.
    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.statsService = StatsService(modelContext: modelContext)
    }

    // MARK: - Binding

    private func bindTimerService() {
        // Bind stored @Published properties directly
        timerService.$isRunning
            .receive(on: RunLoop.main)
            .assign(to: &$isRunning)

        timerService.$phase
            .receive(on: RunLoop.main)
            .assign(to: &$phase)

        timerService.$completedStudySessions
            .receive(on: RunLoop.main)
            .assign(to: &$completedSessions)

        // Derive formatted time and progress from remainingSeconds / totalSeconds
        timerService.$remainingSeconds
            .receive(on: RunLoop.main)
            .sink { [weak self] remaining in
                guard let self else { return }
                // When idle with no time set, reset to the configured study duration
                // rather than showing "00:00".
                if self.timerService.phase == .idle && remaining == 0 {
                    let configured = self.settings.studyDuration
                    let m = Int(configured) / 60
                    let s = Int(configured) % 60
                    self.formattedTime = String(format: "%02d:%02d", m, s)
                    self.progress = 0
                    return
                }
                let m = remaining / 60
                let s = remaining % 60
                self.formattedTime = String(format: "%02d:%02d", m, s)

                let total = self.timerService.totalSeconds
                self.progress = total > 0 ? 1.0 - Double(remaining) / Double(total) : 0

                // Countdown tick haptic for last 5 seconds
                if remaining > 0 && remaining <= 5 && self.timerService.isRunning {
                    HapticsService.shared.countdownTick()
                }

                self.syncExternalTimerState()
            }
            .store(in: &cancellables)

        // Derive phase label from phase changes
        timerService.$phase
            .receive(on: RunLoop.main)
            .sink { [weak self] phase in
                guard let self else { return }
                let previousPhase = self.lastObservedPhase
                self.lastObservedPhase = phase

                switch phase {
                case .idle:
                    self.phaseLabel = "Ready"
                case .study:
                    self.phaseLabel = "Study"
                case .shortBreak:
                    self.phaseLabel = "Short Break"
                case .longBreak:
                    self.phaseLabel = "Long Break"
                }

                // Auto-started breaks/study phases are started inside TimerService,
                // so we establish a start timestamp here when entering any active phase.
                if phase != .idle && self.sessionStartDate == nil {
                    self.sessionStartDate = Date()
                }

                self.syncExternalTimerState()

                if phase != previousPhase {
                    self.handlePhaseTransition(to: phase)
                }
            }
            .store(in: &cancellables)
    }

    private func setupSessionCallbacks() {
        timerService.onSessionComplete = { [weak self] sessionType, outcome, earnedCycleCredit, actualSeconds in
            guard let self else { return }

            // Persist the session
            if let start = self.sessionStartDate {
                let duration = self.timerService.totalSeconds
                let label = self.currentTaskLabel
                let intention = self.sessionIntention.isEmpty ? nil : self.sessionIntention
                let distractionStr = self.sessionDistractions.isEmpty ? nil : self.sessionDistractions.joined(separator: ",")
                Task { @MainActor in
                    self.statsService?.recordSession(
                        type: sessionType,
                        startDate: start,
                        durationSeconds: duration,
                        completedSeconds: actualSeconds,
                        wasCompleted: true,
                        outcome: outcome,
                        earnedCycleCredit: earnedCycleCredit,
                        taskLabelName: label,
                        intention: intention,
                        distractions: distractionStr
                    )

                    // Keep reference to save reflection data later
                    if sessionType == .study {
                        self.lastCompletedSession = self.statsService?.lastInsertedSession
                    }
                }
            }
            self.sessionStartDate = nil
            self.sessionDistractions = []

            // Haptics & confetti
            switch sessionType {
            case .study:
                HapticsService.shared.sessionCompleted()
                Task { @MainActor in
                    self.showConfetti = true
                    // Show reflection sheet after study session
                    self.showReflectionSheet = true
                }
            case .shortBreak, .longBreak:
                HapticsService.shared.breakEnded()
            }

            // Stop ambient sound between sessions
            AmbientSoundService.shared.stop()

            // Evaluate achievements
            if sessionType == .study, let service = self.statsService {
                let stats = service.buildStats()
                let hour = Calendar.current.component(.hour, from: Date())
                AchievementManager.shared.evaluateAchievements(
                    totalSessions: stats.todayCompletedSessions,
                    totalHours: stats.todayStudySeconds / 3600,
                    currentStreak: stats.currentStreak,
                    sessionHour: hour
                )
            }

            // Queue the ad until the reflection flow is fully dismissed.
            if sessionType == .study {
                self.pendingInterstitialAfterReflection = true
            }

            // End Live Activity
            LiveActivityService.shared.endActivity()

            // Update Siri-accessible stats
            Task { @MainActor in
                self.updateSiriStats()
            }
        }
    }

    // MARK: - Actions

    func startStudy(preferManualDuration: Bool = false) {
        timerService.updateSettings(settings)
        pendingInterstitialAfterReflection = false
        showStudyEndOptions = false
        sessionStartDate = Date()
        NotificationService.shared.cancelSessionNotifications()
        let shouldPreferManualDuration = preferManualDuration || preferManualDurationOnNextStart
        let calendarEvent = matchedCalendarEventForStart()

        // If there is an active or upcoming calendar event, match its duration and use its title.
        // Skipped if the user just explicitly reset (they chose to abandon the calendar event).
        if !skipCalendarOnNextStart, !shouldPreferManualDuration, let calEvent = calendarEvent {
            timerService.startStudy(customDuration: calEvent.duration)
            if currentTaskLabel == nil || currentTaskLabel?.isEmpty == true {
                currentTaskLabel = calEvent.title
            }
        } else {
            timerService.startStudy()
        }
        skipCalendarOnNextStart = false
        preferManualDurationOnNextStart = false
        BackgroundAudioService.shared.start()
        // Start ambient sound if one is selected
        if AmbientSoundService.shared.currentSound != .none {
            AmbientSoundService.shared.play()
        }
    }

    func handleReflectionSheetDismissed() {
        guard pendingInterstitialAfterReflection else { return }
        pendingInterstitialAfterReflection = false
        InterstitialAdManager.shared.onCompletedStudySession()
    }

    func pause() {
        timerService.pause()
        NotificationService.shared.cancelSessionNotifications()
        LiveActivityService.shared.updateActivity(
            remainingSeconds: timerService.remainingSeconds,
            totalSeconds: timerService.totalSeconds,
            sessionLabel: timerService.phaseLabel,
            isRunning: false
        )
        syncExternalTimerState()
        // Show distraction picker during study phase
        if phase == .study {
            showDistractionPicker = true
        }
    }

    func resume() {
        timerService.resume()
        scheduleEndNotification()
        LiveActivityService.shared.updateActivity(
            remainingSeconds: timerService.remainingSeconds,
            totalSeconds: timerService.totalSeconds,
            sessionLabel: timerService.phaseLabel,
            isRunning: true
        )
        syncExternalTimerState()
    }

    func reset() {
        recordInterruptedSession(outcome: .reset)
        sessionStartDate = nil
        sessionDistractions = []
        showStudyEndOptions = false
        timerService.reset()
        skipCalendarOnNextStart = true
        timerService.clearPersistedState()
        LiveActivityService.shared.endActivity()
        NotificationService.shared.cancelSessionNotifications()
        BackgroundAudioService.shared.stop()
        AmbientSoundService.shared.stop()
    }

    func skip() {
        suppressCurrentCalendarOverride()
        recordInterruptedSession(outcome: .skipped)
        sessionStartDate = nil
        sessionDistractions = []
        showStudyEndOptions = false
        LiveActivityService.shared.endActivity()
        NotificationService.shared.cancelSessionNotifications()
        timerService.skip()
    }

    func finishEarly() {
        guard phase == .study else { return }
        showStudyEndOptions = false
        suppressCurrentCalendarOverride()

        let actualSeconds = max(timerService.totalSeconds - timerService.remainingSeconds, 0)
        let awardCycleCredit = shouldAwardCycleCredit(forActualSeconds: actualSeconds, plannedSeconds: timerService.totalSeconds)

        timerService.finishStudyEarly(awardCycleCredit: awardCycleCredit)
    }

    func startOrResume() {
        if phase == .idle {
            startStudy()
        } else {
            resume()
        }
    }

    func toggleFocusMode() {
        isFocusMode.toggle()
    }

    func noteManualDurationSelection() {
        preferManualDurationOnNextStart = true
    }

    func saveSettings() {
        settings.save()
        timerService.updateSettings(settings)

        // Reflect new durations immediately when idle so profile applies are visible.
        if phase == .idle && !isRunning {
            let m = settings.studyMinutes
            formattedTime = String(format: "%02d:00", m)
            progress = 0
            phaseLabel = "Ready"
        }
    }

    func applySyncedSettings(_ newSettings: TimerSettings, persistLocally: Bool = true) {
        settings = newSettings
        if persistLocally {
            newSettings.save()
        }
        timerService.updateSettings(newSettings)

        if phase == .idle && !isRunning {
            let minutes = newSettings.studyMinutes
            formattedTime = String(format: "%02d:00", minutes)
            progress = 0
            phaseLabel = "Ready"
        }
    }

    func resetCycleCount() {
        timerService.resetCycleCount()
    }

    // MARK: - Live Activity helpers

    private func startLiveActivity(type: SessionType) {
        LiveActivityService.shared.startActivity(
            sessionType: type,
            totalSeconds: timerService.totalSeconds,
            remainingSeconds: timerService.remainingSeconds
        )
    }

    private func scheduleEndNotification() {
        NotificationService.shared.cancelSessionNotifications()
        let seconds = TimeInterval(timerService.remainingSeconds)
        let label = timerService.phaseLabel
        NotificationService.shared.scheduleSessionEndNotification(
            afterSeconds: seconds,
            title: "\(label) Complete!",
            body: "Your \(label.lowercased()) session has ended."
        )
    }

    // MARK: - Siri Shortcut Observers

    private func observeSiriCommands() {
        NotificationCenter.default.addObserver(
            forName: .siriStartStudy, object: nil, queue: .main
        ) { [weak self] notification in
            let minutes = notification.userInfo?["minutes"] as? Int
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let minutes {
                    self.settings.studyMinutes = minutes
                    self.saveSettings()
                }
                self.startStudy()
            }
        }

        NotificationCenter.default.addObserver(
            forName: .siriPauseStudy, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pause()
            }
        }
    }

    private func observeCloudSettings() {
        NotificationCenter.default.publisher(for: .settingsDidSyncFromCloud)
            .compactMap { $0.object as? TimerSettings }
            .receive(on: RunLoop.main)
            .sink { [weak self] syncedSettings in
                self?.applySyncedSettings(syncedSettings, persistLocally: false)
            }
            .store(in: &cancellables)
    }

    private func handlePhaseTransition(to phase: TimerPhase) {
        guard phase != .idle else { return }
        guard timerService.isRunning else { return }

        switch phase {
        case .study:
            startLiveActivity(type: .study)
        case .shortBreak:
            startLiveActivity(type: .shortBreak)
        case .longBreak:
            startLiveActivity(type: .longBreak)
        case .idle:
            break
        }

        scheduleEndNotification()
    }

    // MARK: - Watch Command Observers

    private func observeWatchCommands() {
        NotificationCenter.default.addObserver(
            forName: .watchCommandReceived, object: nil, queue: .main
        ) { [weak self] notification in
            let command = notification.userInfo?["command"] as? String
            Task { @MainActor [weak self] in
                guard let self, let command else { return }
                switch command {
                case "start":  self.startStudy()
                case "pause":  self.pause()
                case "resume": self.resume()
                case "reset":  self.reset()
                default: break
                }
            }
        }
    }

    // MARK: - Persistent State Restore

    /// Attempt to restore timer state from a previous session (e.g. after force-quit).
    func restorePersistedState() {
        if let restored = timerService.restoreState() {
            sessionStartDate = restored.sessionStartDate
            currentTaskLabel = restored.taskLabelName
            if timerService.isRunning {
                BackgroundAudioService.shared.start()
            }
        }
    }

    // MARK: - Deep Linking

    func handleDeepLink(_ url: URL) {
        guard let host = url.host() else { return }
        switch host {
        case "start":
            if let minutes = Int(url.lastPathComponent), minutes > 0 {
                settings.studyMinutes = minutes
                saveSettings()
            }
            startStudy()
        case "pause":
            pause()
        case "resume":
            resume()
        case "reset":
            reset()
        case "focus":
            isFocusMode = true
        default:
            break
        }
    }

    // MARK: - Siri Stats Update

    private func updateSiriStats() {
        guard let service = statsService else { return }
        let stats = service.buildStats()
        let defaults = UserDefaults.standard
        defaults.set(stats.todayStudySeconds / 60, forKey: "siri_todayStudyMinutes")
        defaults.set(stats.todayCompletedSessions, forKey: "siri_todaySessions")
    }

    // MARK: - Reflection Save-back

    func saveReflection(goalMet: Int, focusRating: Int, note: String?) {
        lastCompletedSession?.reflectionGoalMet = goalMet
        lastCompletedSession?.focusRating = focusRating
        lastCompletedSession?.reflectionNote = note
        if let ctx = modelContext {
            try? ctx.save()
        }
        // Clear intention for next session
        sessionIntention = ""
        lastCompletedSession = nil
    }

    // MARK: - Distraction Logging

    func logDistraction(_ tag: DistractionTag) {
        sessionDistractions.append(tag.rawValue)
    }

    private func syncExternalTimerState() {
        WatchConnectivityService.shared.sendTimerState(
            isRunning: timerService.isRunning,
            remainingSeconds: timerService.remainingSeconds,
            totalSeconds: timerService.totalSeconds,
            phaseLabel: phaseLabel
        )

        timerService.persistState(
            sessionStartDate: sessionStartDate,
            taskLabelName: currentTaskLabel
        )
    }

    private func recordInterruptedSession(outcome: SessionOutcome) {
        guard let start = sessionStartDate, phase != .idle else { return }

        let elapsed = timerService.totalSeconds - timerService.remainingSeconds
        let completedSeconds = max(elapsed, 0)
        let intention = sessionIntention.isEmpty ? nil : sessionIntention
        let distractions = sessionDistractions.isEmpty ? nil : sessionDistractions.joined(separator: ",")
        let sessionType: SessionType = {
            switch phase {
            case .study:
                return .study
            case .shortBreak:
                return .shortBreak
            case .longBreak:
                return .longBreak
            case .idle:
                return .study
            }
        }()

        statsService?.recordSession(
            type: sessionType,
            startDate: start,
            durationSeconds: timerService.totalSeconds,
            completedSeconds: completedSeconds,
            wasCompleted: false,
            outcome: outcome,
            earnedCycleCredit: false,
            taskLabelName: currentTaskLabel,
            intention: intention,
            distractions: distractions
        )
    }

    private func shouldAwardCycleCredit(forActualSeconds actualSeconds: Int, plannedSeconds: Int) -> Bool {
        guard plannedSeconds > 0 else { return false }
        let completionRatio = Double(actualSeconds) / Double(plannedSeconds)
        return completionRatio >= 0.67
    }

    private func matchedCalendarEventForStart() -> CalendarStudyMatch? {
        clearExpiredCalendarSuppression()
        guard let match = CalendarService.shared.bestStudyEventDetails() else { return nil }
        if match.identifier == suppressedCalendarEventIdentifier {
            return nil
        }
        return match
    }

    private func suppressCurrentCalendarOverride() {
        guard let match = CalendarService.shared.bestStudyEventDetails(lookahead: 0) else { return }
        suppressedCalendarEventIdentifier = match.identifier
        suppressedCalendarEventEndDate = match.endDate
    }

    private func clearExpiredCalendarSuppression() {
        guard let endDate = suppressedCalendarEventEndDate else { return }
        if Date() >= endDate {
            suppressedCalendarEventIdentifier = nil
            suppressedCalendarEventEndDate = nil
        }
    }
}
