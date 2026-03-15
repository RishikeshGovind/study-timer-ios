//
//  WatchTimerViewModel.swift
//  study-timer-watch
//
//  Focus Study Timer – Watch-side ViewModel that receives state from the phone.
//

import Foundation
import WatchConnectivity
import Combine

/// Receives timer state from the paired iPhone and exposes it for the Watch UI.
@MainActor
final class WatchTimerViewModel: NSObject, ObservableObject {
    @Published var isRunning = false
    @Published var remainingSeconds = 0
    @Published var totalSeconds = 0
    @Published var phaseLabel = "Ready"

    var formattedTime: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - Double(remainingSeconds) / Double(totalSeconds)
    }

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    // MARK: - Commands → Phone

    func sendStart()  { sendCommand("start") }
    func sendPause()  { sendCommand("pause") }
    func sendResume() { sendCommand("resume") }
    func sendReset()  { sendCommand("reset") }

    private func sendCommand(_ cmd: String) {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage(["command": cmd], replyHandler: nil)
    }
}

// MARK: - WCSessionDelegate

extension WatchTimerViewModel: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
    #endif

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            if let running = message["isRunning"] as? Bool {
                self.isRunning = running
            }
            if let remaining = message["remainingSeconds"] as? Int {
                self.remainingSeconds = remaining
            }
            if let total = message["totalSeconds"] as? Int {
                self.totalSeconds = total
            }
            if let label = message["phaseLabel"] as? String {
                self.phaseLabel = label
            }
        }
    }
}
