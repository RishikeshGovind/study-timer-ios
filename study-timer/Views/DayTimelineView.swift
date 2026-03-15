//
//  DayTimelineView.swift
//  study-timer
//
//  Focus Study Timer – Dual-column Plan vs Reality 24-hour timeline.
//  Left column: calendar events (the plan).
//  Right column: tracked Pomodoro sessions (the reality).
//

import SwiftUI
import SwiftData
import EventKit
import EventKitUI

// MARK: - Constants

private let hourHeight: CGFloat = 64      // pixels per hour
private let timeAxisWidth: CGFloat = 44   // left gutter for time labels
private let totalHeight: CGFloat = hourHeight * 24

// MARK: - Main View

struct DayTimelineView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var timerVM: TimerViewModel
    @StateObject private var calendarService = CalendarService.shared
    @Environment(\.modelContext) private var modelContext

    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var sessions: [StudySession] = []
    @State private var varianceEvent: VariancePair? = nil
    @State private var showNewEventEditor = false
    @State private var editingEvent: EKEvent? = nil

    private var isCalendarAuthorized: Bool {
        if #available(iOS 17, *) {
            return calendarService.authStatus == .fullAccess
        }
        return calendarService.authStatus == .authorized
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                datePicker
                    .padding(.horizontal)
                    .padding(.top, 8)

                if !isCalendarAuthorized {
                    permissionBanner
                } else {
                    columnHeader
                    timelineScroll
                }
            }
            .background(AppBackground(theme: theme))
            .navigationTitle("Plan vs Reality")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if isCalendarAuthorized {
                        Button {
                            let ek = EKEvent(eventStore: CalendarService.shared.eventStore)
                            ek.startDate = selectedDate.addingTimeInterval(9 * 3600) // default 9am
                            ek.endDate = ek.startDate.addingTimeInterval(3600)       // 1 hour
                            editingEvent = ek
                            showNewEventEditor = true
                        } label: {
                            Image(systemName: "plus")
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
            .sheet(isPresented: $showNewEventEditor) {
                if let ek = editingEvent {
                    EventEditorSheet(event: ek, eventStore: CalendarService.shared.eventStore) {
                        calendarService.fetchEvents(for: selectedDate)
                    }
                }
            }
            .onAppear {
                Task { await requestAndLoad() }
            }
            .onChange(of: selectedDate) {
                loadSessions()
                calendarService.fetchEvents(for: selectedDate)
            }
            .sheet(item: $varianceEvent) { pair in
                VarianceReportSheet(pair: pair)
            }
        }
    }

    // MARK: - Date picker

    private var datePicker: some View {
        HStack {
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            VStack(spacing: 2) {
                Text(selectedDate, format: .dateTime.weekday(.wide))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(selectedDate, format: .dateTime.month(.abbreviated).day().year())
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            Button {
                let next = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
                if next <= Calendar.current.startOfDay(for: Date()) {
                    selectedDate = next
                }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(.white.opacity(
                        Calendar.current.isDate(selectedDate, inSameDayAs: Date()) ? 0.2 : 0.5
                    ))
            }
            .disabled(Calendar.current.isDate(selectedDate, inSameDayAs: Date()))
        }
        .padding(.vertical, 10)
    }

    // MARK: - Column header

    private var columnHeader: some View {
        HStack(spacing: 0) {
            Spacer().frame(width: timeAxisWidth)
            Divider().frame(width: 1).background(Color.white.opacity(0.1))

            Text("PLAN")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.45))
                .frame(maxWidth: .infinity)

            Divider().frame(width: 1).background(Color.white.opacity(0.1))

            Text("REALITY")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.45))
                .frame(maxWidth: .infinity)
        }
        .frame(height: 32)
        .background(Color.white.opacity(0.04))
    }

    // MARK: - Scrollable timeline

    private var timelineScroll: some View {
        GeometryReader { geo in
            let columnWidth = (geo.size.width - timeAxisWidth) / 2

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {

                        // Hour grid lines + labels
                        VStack(spacing: 0) {
                            ForEach(0..<24, id: \.self) { hour in
                                HStack(spacing: 0) {
                                    Text(hourLabel(hour))
                                        .font(.system(size: 10, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.3))
                                        .frame(width: timeAxisWidth, alignment: .trailing)
                                        .padding(.trailing, 6)

                                    Rectangle()
                                        .fill(Color.white.opacity(0.06))
                                        .frame(height: 0.5)
                                }
                                .frame(height: hourHeight)
                                .id("hour-\(hour)")
                            }
                        }

                        // Plan column (left) — calendar events
                        HStack(spacing: 0) {
                            Spacer().frame(width: timeAxisWidth)
                            planColumn(width: columnWidth)
                            Spacer()
                        }

                        // Reality column (right) — study sessions
                        HStack(spacing: 0) {
                            Spacer().frame(width: timeAxisWidth + columnWidth)
                            realityColumn(width: columnWidth)
                        }

                        // Current time indicator
                        if Calendar.current.isDate(selectedDate, inSameDayAs: Date()) {
                            currentTimeLine(totalWidth: geo.size.width)
                        }
                    }
                    .frame(width: geo.size.width, height: totalHeight)
                }
                .onAppear {
                    let hour = max(Calendar.current.component(.hour, from: Date()) - 2, 0)
                    proxy.scrollTo("hour-\(hour)", anchor: .top)
                }
            }
        }
    }

    // MARK: - Plan column

    private func planColumn(width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            // Column divider
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 0.5)
                .frame(maxHeight: .infinity)

            ForEach(calendarService.events) { event in
                let yOffset = yPosition(for: event.startDate)
                let blockHeight = max(blockHeight(for: event.startDate, end: event.endDate), 28)

                planBlock(event: event, width: width - 8, height: blockHeight)
                    .offset(x: 4, y: yOffset)
            }
        }
        .frame(width: width, height: totalHeight)
        .clipped()
    }

    private func planBlock(event: CalendarEvent, width: CGFloat, height: CGFloat) -> some View {
        let matchingSessions = sessions.filter { session in
            // Consider a session matched if it overlaps with the event window
            let sStart = session.startDate
            let sEnd = session.endDate
            return sStart < event.endDate && sEnd > event.startDate
        }

        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(event.calendarColor, lineWidth: 1.5)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(event.calendarColor.opacity(0.12)))

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if height > 36 {
                    Text("\(event.durationMinutes)m planned")
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)

            // Quick-start play button
            if height > 40 {
                Button {
                    timerVM.currentTaskLabel = event.title
                    timerVM.sessionIntention = event.title
                    timerVM.showIntentionSheet = true
                } label: {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(event.calendarColor)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(4)
            }

            // Variance indicator dot
            if !matchingSessions.isEmpty {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(5)
            }
        }
        .frame(width: width, height: height)
        .onTapGesture {
            if let session = matchingSessions.first {
                varianceEvent = VariancePair(event: event, session: session)
            }
        }
    }

    // MARK: - Reality column

    private func realityColumn(width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 0.5)
                .frame(maxHeight: .infinity)

            ForEach(sessions, id: \.id) { session in
                guard session.type == "study" else { return AnyView(EmptyView()) }
                let yOffset = yPosition(for: session.startDate)
                let blockHeight = max(blockHeight(for: session.startDate, end: session.endDate), 24)

                return AnyView(
                    realityBlock(session: session, width: width - 8, height: blockHeight)
                        .offset(x: 4, y: yOffset)
                )
            }
        }
        .frame(width: width, height: totalHeight)
        .clipped()
    }

    private func realityBlock(session: StudySession, width: CGFloat, height: CGFloat) -> some View {
        let matchingEvent = calendarService.events.first { event in
            session.startDate < event.endDate && session.endDate > event.startDate
        }

        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            (session.wasCompleted ? Color.green : Color.orange).opacity(0.7),
                            (session.wasCompleted ? Color.teal : Color.red).opacity(0.4)
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(session.taskLabelName ?? "Study")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if height > 36 {
                    Text("\(session.completedSeconds / 60)m actual")
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)
        }
        .frame(width: width, height: height)
        .onTapGesture {
            if let event = matchingEvent {
                varianceEvent = VariancePair(event: event, session: session)
            }
        }
    }

    // MARK: - Current time line

    private func currentTimeLine(totalWidth: CGFloat) -> some View {
        let now = Date()
        let y = yPosition(for: now)
        return ZStack(alignment: .leading) {
            Rectangle()
                .fill(Color.red.opacity(0.8))
                .frame(width: totalWidth - timeAxisWidth, height: 1.5)
                .offset(x: timeAxisWidth, y: y)

            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
                .offset(x: timeAxisWidth - 4, y: y - 3)
        }
    }

    // MARK: - Helpers

    private func yPosition(for date: Date) -> CGFloat {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let secondsIntoDay = date.timeIntervalSince(dayStart)
        return CGFloat(secondsIntoDay / 3600) * hourHeight
    }

    private func blockHeight(for start: Date, end: Date) -> CGFloat {
        let duration = end.timeIntervalSince(start)
        return CGFloat(duration / 3600) * hourHeight
    }

    private func hourLabel(_ hour: Int) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "ha"
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = 0
        if let date = Calendar.current.date(from: comps) {
            return fmt.string(from: date).lowercased()
        }
        return "\(hour):00"
    }

    // MARK: - Data loading

    private func requestAndLoad() async {
        if calendarService.authStatus == .notDetermined {
            await calendarService.requestAccess()
        }
        calendarService.fetchEvents(for: selectedDate)
        loadSessions()
    }

    private func loadSessions() {
        let cal = Calendar.current
        let start = cal.startOfDay(for: selectedDate)
        guard let end = cal.date(byAdding: .day, value: 1, to: start) else { return }

        let predicate = #Predicate<StudySession> {
            $0.startDate >= start && $0.startDate < end
        }
        let descriptor = FetchDescriptor<StudySession>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.startDate)]
        )
        sessions = (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: - Permission banner

    private var permissionBanner: some View {
        VStack(spacing: 20) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundStyle(
                    LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom)
                )

            Text("Connect Your Calendar")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("Focus Study Timer reads your calendar events to populate the Plan column. Your study sessions always fill the Reality column automatically.")
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                Task { await calendarService.requestAccess() }
            } label: {
                Label("Allow Calendar Access", systemImage: "calendar.badge.plus")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal)

            if calendarService.authStatus == .denied {
                Text("Calendar access was denied. Enable it in Settings → Privacy → Calendars.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.red.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top, 40)
    }
}

// MARK: - Variance Report

struct VariancePair: Identifiable {
    let id = UUID()
    let event: CalendarEvent
    let session: StudySession
}

struct VarianceReportSheet: View {
    let pair: VariancePair
    @Environment(\.dismiss) private var dismiss

    private var plannedMinutes: Int { pair.event.durationMinutes }
    private var actualMinutes: Int { pair.session.completedSeconds / 60 }
    private var varianceMinutes: Int { actualMinutes - plannedMinutes }

    private var startDeltaMinutes: Int {
        Int(pair.session.startDate.timeIntervalSince(pair.event.startDate) / 60)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Title
                    VStack(spacing: 6) {
                        Text(pair.event.title)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(pair.event.startDate.formatted(.dateTime.month(.abbreviated).day().hour().minute()))
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.top, 8)

                    // Duration comparison
                    HStack(spacing: 0) {
                        varianceColumn(
                            title: "PLANNED",
                            value: "\(plannedMinutes)m",
                            subtitle: durationLabel(pair.event.startDate, pair.event.endDate),
                            color: pair.event.calendarColor
                        )

                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                            .frame(width: 1, height: 80)

                        varianceColumn(
                            title: "ACTUAL",
                            value: "\(actualMinutes)m",
                            subtitle: durationLabel(pair.session.startDate, pair.session.endDate),
                            color: pair.session.wasCompleted ? .green : .orange
                        )
                    }
                    .padding(.vertical, 20)
                    .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.06)))
                    .padding(.horizontal)

                    // Variance summary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Variance Summary")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        varianceRow(
                            icon: "timer",
                            label: "Duration",
                            detail: varianceMinutes == 0
                                ? "Exactly on time"
                                : varianceMinutes > 0
                                    ? "Took \(varianceMinutes)m longer than planned"
                                    : "Finished \(-varianceMinutes)m ahead of schedule",
                            color: varianceMinutes == 0 ? .green : varianceMinutes > 0 ? .orange : .teal
                        )

                        varianceRow(
                            icon: "clock.arrow.2.circlepath",
                            label: "Start time",
                            detail: startDeltaMinutes == 0
                                ? "Started on time"
                                : startDeltaMinutes > 0
                                    ? "Started \(startDeltaMinutes)m late"
                                    : "Started \(-startDeltaMinutes)m early",
                            color: startDeltaMinutes == 0 ? .green : startDeltaMinutes > 0 ? .orange : .teal
                        )

                        varianceRow(
                            icon: pair.session.wasCompleted ? "checkmark.circle.fill" : "xmark.circle.fill",
                            label: "Completion",
                            detail: pair.session.wasCompleted ? "Session was completed" : "Session was abandoned",
                            color: pair.session.wasCompleted ? .green : .red
                        )

                        if let rating = pair.session.focusRating {
                            varianceRow(
                                icon: "star.fill",
                                label: "Focus rating",
                                detail: "\(rating) / 5 stars",
                                color: rating >= 4 ? .yellow : rating >= 2 ? .orange : .red
                            )
                        }

                        if let note = pair.session.reflectionNote, !note.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("Reflection note", systemImage: "text.bubble")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(note)
                                    .font(.system(size: 14, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.05)))
                    .padding(.horizontal)

                }
                .padding(.bottom, 32)
            }
            .background(
                LinearGradient(
                    colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                    startPoint: .top, endPoint: .bottom
                ).ignoresSafeArea()
            )
            .navigationTitle("Variance Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func varianceColumn(title: String, value: String, subtitle: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.4))
            Text(value)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
            Text(subtitle)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func varianceRow(icon: String, label: String, detail: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                Text(detail)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
    }

    private func durationLabel(_ start: Date, _ end: Date) -> String {
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return "\(fmt.string(from: start)) – \(fmt.string(from: end))"
    }
}

#Preview {
    DayTimelineView()
        .environmentObject(ThemeManager())
        .environmentObject(TimerViewModel())
}

// MARK: - EventEditorSheet

/// Wraps EKEventEditViewController so users can create/edit a calendar event
/// using the native iOS calendar UI from within the app.
struct EventEditorSheet: UIViewControllerRepresentable {
    let event: EKEvent
    let eventStore: EKEventStore
    let onSave: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let vc = EKEventEditViewController()
        vc.eventStore = eventStore
        vc.event = event
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let parent: EventEditorSheet
        init(_ parent: EventEditorSheet) { self.parent = parent }

        func eventEditViewController(
            _ controller: EKEventEditViewController,
            didCompleteWith action: EKEventEditViewAction
        ) {
            if action == .saved { parent.onSave() }
            controller.dismiss(animated: true)
        }
    }
}
