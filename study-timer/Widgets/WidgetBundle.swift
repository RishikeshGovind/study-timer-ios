//
//  WidgetBundle.swift
//  study-timer
//
//  Focus Study Timer – Registers all widgets.
//

import WidgetKit
import SwiftUI

// Note: In a real project this file lives in the Widget extension target.
// Register it via @main in your widget extension target.

//@main
struct StudyTimerWidgetBundle: WidgetBundle {
    var body: some Widget {
        StudyTimerWidget()
        StudyStatsWidget()
    }
}
