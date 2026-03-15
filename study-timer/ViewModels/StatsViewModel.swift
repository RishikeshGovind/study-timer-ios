//
//  StatsViewModel.swift
//  study-timer
//
//  Focus Study Timer – ViewModel for the statistics dashboard.
//

import Foundation
import Combine
import SwiftData

/// Provides aggregated study stats to StatsDashboardView.
@MainActor
final class StatsViewModel: ObservableObject {
    @Published var stats = StudyStats()

    private var statsService: StatsService?

    func configure(modelContext: ModelContext) {
        self.statsService = StatsService(modelContext: modelContext)
        refresh()
    }

    /// Reload stats from the database.
    func refresh() {
        guard let service = statsService else { return }
        stats = service.buildStats()
    }
}
