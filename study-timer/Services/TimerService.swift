//
//  TimerService.swift
//  study-timer
//
//  Focus Study Timer – Core timer engine that manages Pomodoro cycles.
//  Runs via a background-safe approach using target end dates.
//

import Foundation
import Combine

/// Represents the current phase of the Pomodoro timer.
enum TimerPhase: Equatable {
    case idle
    case study
    case shortBreak
    case longBreak
}

/// Observable timer engine. Uses wall-clock target dates so the
/// countdown stays accurate even when the app is backgrounded.
final class TimerService: ObservableObject {
    // MARK: - Published state

    @Published var phase: TimerPhase = .idle
    @Published var remainingSeconds: Int = 0
    @Published var totalSeconds: Int = 0
    @Published var isRunning: Bool = false
    @Published var completedStudySessions: Int = 0

    // MARK: - Internal state

    private var timer: AnyCancellable?
    private var targetDate: Date?
    private var settings: TimerSettings
    private var pausedRemaining: TimeInterval = 0

    // Callbacks
    var onSessionComplete: ((SessionType, SessionOutcome, Bool, Int) -> Void)?

    // MARK: - Init

    init(settings: TimerSettings = .load()) {
        self.settings = settings
    }

    // MARK: - Public API

    /// Update settings (e.g. from SettingsView).
    func updateSettings(_ newSettings: TimerSettings) {
        self.settings = newSettings
    }

    /// Start a new study session with an optional custom duration.
    /// Pass `nil` to use the duration from Settings.
    func startStudy(customDuration: TimeInterval? = nil) {
        let duration = customDuration ?? settings.studyDuration
        startPhase(.study, duration: duration)
    }

    /// Start a short break.
    func startShortBreak() {
        startPhase(.shortBreak, duration: settings.shortBreakDuration)
    }

    /// Start a long break.
    func startLongBreak() {
        startPhase(.longBreak, duration: settings.longBreakDuration)
    }

    /// Pause the current timer.
    func pause() {
        guard isRunning, let target = targetDate else { return }
        pausedRemaining = max(target.timeIntervalSinceNow, 0)
        stopTicking()
        isRunning = false
    }

    /// Resume from a paused state.
    func resume() {
        guard !isRunning, pausedRemaining > 0 else { return }
        targetDate = Date().addingTimeInterval(pausedRemaining)
        startTicking()
        isRunning = true
    }

    /// Reset the timer back to idle.
    func reset() {
        stopTicking()
        phase = .idle
        isRunning = false
        remainingSeconds = 0
        totalSeconds = 0
        targetDate = nil
        pausedRemaining = 0
    }

    /// Skip the current phase and move to the next one.
    func skip() {
        advanceCurrentPhase(didComplete: false)
    }

    /// Mark the current study session as successfully finished before the timer ends.
    func finishStudyEarly(awardCycleCredit: Bool) {
        guard phase == .study else { return }
        let actualSeconds = max(totalSeconds - remainingSeconds, 0)

        stopTicking()
        isRunning = false
        remainingSeconds = 0
        targetDate = nil
        pausedRemaining = 0

        if awardCycleCredit {
            completedStudySessions += 1
        }

        onSessionComplete?(.study, .finishedEarly, awardCycleCredit, actualSeconds)

        let shouldTakeLongBreak = awardCycleCredit && completedStudySessions % settings.sessionsBeforeLongBreak == 0
        if shouldTakeLongBreak {
            if settings.autoStartNextSession {
                startLongBreak()
            } else {
                phase = .idle
            }
        } else {
            if settings.autoStartNextSession {
                startShortBreak()
            } else {
                phase = .idle
            }
        }
    }

    /// Convenience: start or resume depending on state.
    func startOrResume() {
        if phase == .idle {
            startStudy()
        } else if !isRunning {
            resume()
        }
    }

    /// Reset completed study cycle count, used when applying a new focus profile.
    func resetCycleCount() {
        completedStudySessions = 0
    }

    // MARK: - Phase management

    private func startPhase(_ newPhase: TimerPhase, duration: TimeInterval) {
        stopTicking()
        phase = newPhase
        totalSeconds = Int(duration)
        remainingSeconds = Int(duration)
        targetDate = Date().addingTimeInterval(duration)
        pausedRemaining = 0
        isRunning = true
        startTicking()
    }

    private func completeCurrentPhase() {
        advanceCurrentPhase(didComplete: true)
    }

    private func advanceCurrentPhase(didComplete: Bool) {
        let finishedPhase = phase
        stopTicking()
        isRunning = false
        remainingSeconds = 0
        targetDate = nil
        pausedRemaining = 0

        switch finishedPhase {
        case .study:
            if didComplete {
                completedStudySessions += 1
                onSessionComplete?(.study, .timerCompleted, true, totalSeconds)
            }

            let shouldTakeLongBreak = didComplete && completedStudySessions % settings.sessionsBeforeLongBreak == 0
            if shouldTakeLongBreak {
                if settings.autoStartNextSession {
                    startLongBreak()
                } else {
                    phase = .idle
                }
            } else {
                if settings.autoStartNextSession {
                    startShortBreak()
                } else {
                    phase = .idle
                }
            }
        case .shortBreak:
            if didComplete {
                onSessionComplete?(.shortBreak, .timerCompleted, false, totalSeconds)
            }
            if settings.autoStartNextSession {
                startStudy()
            } else {
                phase = .idle
            }
        case .longBreak:
            if didComplete {
                onSessionComplete?(.longBreak, .timerCompleted, false, totalSeconds)
            }
            if settings.autoStartNextSession {
                startStudy()
            } else {
                phase = .idle
            }
        case .idle:
            break
        }
    }

    // MARK: - Tick loop

    private func startTicking() {
        timer = Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    private func stopTicking() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        guard let target = targetDate else { return }
        let remaining = max(target.timeIntervalSinceNow, 0)
        remainingSeconds = Int(ceil(remaining))

        if remaining <= 0 {
            remainingSeconds = 0
            completeCurrentPhase()
        }
    }

    // MARK: - Helpers

    /// Returns the label for the current phase.
    var phaseLabel: String {
        switch phase {
        case .idle:       return "Ready"
        case .study:      return "Study"
        case .shortBreak: return "Short Break"
        case .longBreak:  return "Long Break"
        }
    }

    /// Formatted mm:ss string.
    var formattedTime: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    /// Progress from 0 to 1.
    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - Double(remainingSeconds) / Double(totalSeconds)
    }

    // MARK: - Persistent State (survive force-quit)

    private static let persistKey = "com.focusstudytimer.timerState"

    /// Save current timer state to UserDefaults.
    func persistState(sessionStartDate: Date? = nil, taskLabelName: String? = nil) {
        guard phase != .idle else {
            clearPersistedState()
            return
        }
        var dict: [String: Any] = [
            "phase": phase.rawString,
            "totalSeconds": totalSeconds,
            "completedStudySessions": completedStudySessions,
            "isRunning": isRunning
        ]
        if let target = targetDate, isRunning {
            dict["targetDate"] = target.timeIntervalSince1970
        }
        if !isRunning {
            dict["pausedRemaining"] = pausedRemaining
        }
        if let start = sessionStartDate {
            dict["sessionStartDate"] = start.timeIntervalSince1970
        }
        if let label = taskLabelName {
            dict["taskLabelName"] = label
        }
        UserDefaults.standard.set(dict, forKey: Self.persistKey)
    }

    /// Restore timer state from UserDefaults. Returns session metadata if restored.
    func restoreState() -> (sessionStartDate: Date?, taskLabelName: String?)? {
        guard let dict = UserDefaults.standard.dictionary(forKey: Self.persistKey),
              let phaseStr = dict["phase"] as? String,
              let restoredPhase = TimerPhase.fromRawString(phaseStr),
              restoredPhase != .idle else {
            return nil
        }

        let total = dict["totalSeconds"] as? Int ?? 0
        let completed = dict["completedStudySessions"] as? Int ?? 0
        let wasRunning = dict["isRunning"] as? Bool ?? false

        completedStudySessions = completed
        totalSeconds = total
        phase = restoredPhase

        if wasRunning, let targetEpoch = dict["targetDate"] as? TimeInterval {
            let target = Date(timeIntervalSince1970: targetEpoch)
            let remaining = max(target.timeIntervalSinceNow, 0)
            if remaining > 0 {
                // Timer still has time left
                targetDate = target
                remainingSeconds = Int(ceil(remaining))
                isRunning = true
                startTicking()
            } else {
                // Timer expired while app was closed
                remainingSeconds = 0
                isRunning = false
                clearPersistedState()
                completeCurrentPhase()
            }
        } else {
            // Was paused
            let paused = dict["pausedRemaining"] as? TimeInterval ?? TimeInterval(total)
            pausedRemaining = paused
            remainingSeconds = Int(ceil(paused))
            isRunning = false
        }

        let startDate: Date? = (dict["sessionStartDate"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) }
        let label = dict["taskLabelName"] as? String

        return (startDate, label)
    }

    /// Clear persisted state.
    func clearPersistedState() {
        UserDefaults.standard.removeObject(forKey: Self.persistKey)
    }
}

// MARK: - TimerPhase persistence helpers

extension TimerPhase {
    var rawString: String {
        switch self {
        case .idle: return "idle"
        case .study: return "study"
        case .shortBreak: return "shortBreak"
        case .longBreak: return "longBreak"
        }
    }

    static func fromRawString(_ str: String) -> TimerPhase? {
        switch str {
        case "idle": return .idle
        case "study": return .study
        case "shortBreak": return .shortBreak
        case "longBreak": return .longBreak
        default: return nil
        }
    }
}
