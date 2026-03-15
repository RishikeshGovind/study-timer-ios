//
//  StudyPlannerView.swift
//  study-timer
//
//  Focus Study Timer – Queue up specific tasks before studying.
//

import SwiftUI
import SwiftData

struct StudyPlannerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<StudyTask> { !$0.isCompleted }, sort: \StudyTask.sortOrder)
    private var pendingTasks: [StudyTask]

    @Query(filter: #Predicate<StudyTask> { $0.isCompleted }, sort: \StudyTask.sortOrder)
    private var completedTasks: [StudyTask]

    @State private var newTaskTitle: String = ""
    @State private var newTaskMinutes: Int = 25

    var body: some View {
        List {
            // Add new task
            Section {
                HStack(spacing: 10) {
                    TextField("What to study next...", text: $newTaskTitle)
                        .font(.system(size: 15, design: .rounded))

                    Stepper("\(newTaskMinutes)m", value: $newTaskMinutes, in: 5...120, step: 5)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .frame(width: 120)

                    Button {
                        addTask()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(.blue)
                    }
                    .disabled(newTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            // Pending queue
            if !pendingTasks.isEmpty {
                Section("Up Next") {
                    ForEach(pendingTasks) { task in
                        taskRow(task: task, isPending: true)
                    }
                    .onDelete(perform: deletePending)
                    .onMove(perform: movePending)
                }
            }

            // Completed today
            if !completedTasks.isEmpty {
                Section("Completed") {
                    ForEach(completedTasks) { task in
                        taskRow(task: task, isPending: false)
                    }
                    .onDelete(perform: deleteCompleted)
                }
            }

            // Total estimate
            if !pendingTasks.isEmpty {
                Section {
                    let totalMin = pendingTasks.reduce(0) { $0 + $1.estimatedMinutes }
                    let sessions = max(1, totalMin / 25)
                    HStack {
                        Image(systemName: "clock")
                            .foregroundStyle(.white.opacity(0.5))
                        Text("~\(totalMin) min (\(sessions) sessions) remaining")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
        }
        .navigationTitle("Study Planner")
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            EditButton()
        }
    }

    private func taskRow(task: StudyTask, isPending: Bool) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation {
                    task.isCompleted.toggle()
                    try? modelContext.save()
                }
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(task.isCompleted ? .green : Color.white.opacity(0.25))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(task.isCompleted ? .white.opacity(0.4) : .white)

                HStack(spacing: 6) {
                    Text("\(task.estimatedMinutes)m planned")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))

                    if task.actualMinutes > 0 {
                        Text("· \(task.actualMinutes)m actual")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(.blue)
                    }
                }
            }

            Spacer()

            if isPending {
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(.white.opacity(0.2))
                    .font(.system(size: 14))
            }
        }
        .padding(.vertical, 2)
    }

    private func addTask() {
        let title = newTaskTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let order = (pendingTasks.last?.sortOrder ?? 0) + 1
        let task = StudyTask(title: title, estimatedMinutes: newTaskMinutes, sortOrder: order)
        modelContext.insert(task)
        try? modelContext.save()
        newTaskTitle = ""
        newTaskMinutes = 25
    }

    private func deletePending(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(pendingTasks[index])
        }
        try? modelContext.save()
    }

    private func deleteCompleted(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(completedTasks[index])
        }
        try? modelContext.save()
    }

    private func movePending(from source: IndexSet, to destination: Int) {
        var items = Array(pendingTasks)
        items.move(fromOffsets: source, toOffset: destination)
        for (i, item) in items.enumerated() {
            item.sortOrder = i
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        StudyPlannerView()
    }
}
