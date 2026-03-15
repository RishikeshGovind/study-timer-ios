//
//  WatchTimerApp.swift
//  study-timer-watch
//
//  Focus Study Timer – Apple Watch companion app entry point.
//  Place this file in your Watch App target.
//

import SwiftUI

// @main  // Uncomment when creating the Watch App target
struct WatchTimerApp: App {
    @StateObject private var viewModel = WatchTimerViewModel()

    var body: some Scene {
        WindowGroup {
            WatchTimerView()
                .environmentObject(viewModel)
        }
    }
}
