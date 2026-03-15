//
//  WatchConnectivityService.swift
//  study-timer
//
//  Focus Study Timer – iPhone ↔ Apple Watch communication via WatchConnectivity.
//

import Foundation
import Combine
import WatchConnectivity

/// Bridges timer state between the iPhone app and Apple Watch companion.
final class WatchConnectivityService: NSObject, ObservableObject {
    static let shared = WatchConnectivityService()

    @Published var isWatchReachable = false

    private override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    /// Send current timer state to the watch.
    func sendTimerState(isRunning: Bool,
                        remainingSeconds: Int,
                        totalSeconds: Int,
                        phaseLabel: String) {
        guard WCSession.default.isReachable else { return }

        let message: [String: Any] = [
            "isRunning": isRunning,
            "remainingSeconds": remainingSeconds,
            "totalSeconds": totalSeconds,
            "phaseLabel": phaseLabel
        ]

        WCSession.default.sendMessage(message, replyHandler: nil) { error in
            print("Watch message failed: \(error.localizedDescription)")
        }
    }

    /// Send a command from watch to phone.
    func sendCommand(_ command: String) {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage(["command": command], replyHandler: nil)
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityService: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.isWatchReachable = session.isReachable
        }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.isWatchReachable = session.isReachable
        }
    }

    // iPhone-side: handle commands from the watch
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if let command = message["command"] as? String {
            NotificationCenter.default.post(
                name: .watchCommandReceived,
                object: nil,
                userInfo: ["command": command]
            )
        }
    }

    // Required on iOS but unused on watchOS
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
}

extension Notification.Name {
    static let watchCommandReceived = Notification.Name("watchCommandReceived")
}
