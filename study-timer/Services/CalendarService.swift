//
//  CalendarService.swift
//  study-timer
//
//  Focus Study Timer – EventKit wrapper that fetches calendar events for
//  the dual-column Plan vs Reality timeline.
//

import EventKit
import SwiftUI
import Combine

/// A calendar event normalised for display in the timeline.
struct CalendarEvent: Identifiable {
    let id: String          // EKEvent.eventIdentifier
    let title: String
    let startDate: Date
    let endDate: Date
    let calendarColor: Color
    let calendarTitle: String

    var durationMinutes: Int { Int(endDate.timeIntervalSince(startDate) / 60) }
}

struct CalendarStudyMatch {
    let identifier: String
    let title: String
    let duration: TimeInterval
    let endDate: Date
}

@MainActor
final class CalendarService: ObservableObject {

    static let shared = CalendarService()

    @Published var authStatus: EKAuthorizationStatus = .notDetermined
    @Published var events: [CalendarEvent] = []

    let eventStore = EKEventStore()

    private init() {
        authStatus = EKEventStore.authorizationStatus(for: .event)
    }

    // MARK: - Permission

    func requestAccess() async {
        do {
            if #available(iOS 17, *) {
                _ = try await eventStore.requestFullAccessToEvents()
            } else {
                _ = try await eventStore.requestAccess(to: .event)
            }
            authStatus = EKEventStore.authorizationStatus(for: .event)
        } catch {
            authStatus = EKEventStore.authorizationStatus(for: .event)
        }
    }

    // MARK: - Fetch

    /// Fetch all events for a given day across all calendars.
    func fetchEvents(for date: Date) {
        let authorized: Bool
        if #available(iOS 17, *) {
            authorized = authStatus == .fullAccess
        } else {
            authorized = authStatus == .authorized
        }
        guard authorized else {
            events = []
            return
        }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }

        let predicate = eventStore.predicateForEvents(withStart: start, end: end, calendars: nil)
        let ekEvents = eventStore.events(matching: predicate)

        events = ekEvents
            .filter { !$0.isAllDay }
            .map { ek in
                CalendarEvent(
                    id: ek.eventIdentifier ?? UUID().uuidString,
                    title: ek.title ?? "Untitled",
                    startDate: ek.startDate,
                    endDate: ek.endDate,
                    calendarColor: Color(cgColor: ek.calendar.cgColor),
                    calendarTitle: ek.calendar.title
                )
            }
            .sorted { $0.startDate < $1.startDate }
    }

    // MARK: - Calendar-driven study duration

    /// Returns the duration and title of the best matching calendar event:
    /// one that is currently active or starts within `lookahead` seconds.
    /// - If the event already started, returns the remaining time (endDate - now).
    /// - If it hasn't started yet, returns the full event duration.
    /// Returns nil when calendar access isn't granted or no event is found.
    func bestStudyEvent(lookahead: TimeInterval = 300) -> (duration: TimeInterval, title: String)? {
        guard let match = bestStudyEventDetails(lookahead: lookahead) else { return nil }
        return (match.duration, match.title)
    }

    func bestStudyEventDetails(lookahead: TimeInterval = 300) -> CalendarStudyMatch? {
        let authorized: Bool
        if #available(iOS 17, *) {
            authorized = authStatus == .fullAccess
        } else {
            authorized = authStatus == .authorized
        }
        guard authorized else { return nil }

        let now = Date()
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: now)
        guard let dayEnd = cal.date(byAdding: .day, value: 1, to: dayStart) else { return nil }

        let predicate = eventStore.predicateForEvents(withStart: dayStart, end: dayEnd, calendars: nil)
        let match = eventStore.events(matching: predicate)
            .filter { !$0.isAllDay }
            .first { event in
                let active  = event.startDate <= now && event.endDate > now
                let soon    = event.startDate > now && event.startDate.timeIntervalSince(now) <= lookahead
                return active || soon
            }

        guard let event = match else { return nil }
        let duration = event.startDate <= now
            ? event.endDate.timeIntervalSince(now)
            : event.endDate.timeIntervalSince(event.startDate)
        guard duration > 0 else { return nil }
        return CalendarStudyMatch(
            identifier: event.eventIdentifier ?? "\(event.startDate.timeIntervalSince1970)-\(event.endDate.timeIntervalSince1970)",
            title: event.title ?? "Study",
            duration: duration,
            endDate: event.endDate
        )
    }
}
