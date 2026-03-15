//
//  TaskLabelPickerView.swift
//  study-timer
//
//  Focus Study Timer – Inline subject picker + management sheet.
//

import SwiftUI
import SwiftData

struct TaskLabelPickerView: View {
    @Binding var selectedName: String?
    @Query(sort: \TaskLabel.createdAt) private var labels: [TaskLabel]
    @Environment(\.modelContext) private var modelContext

    @State private var showAddSheet = false
    @State private var newLabelName = ""

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chipButton(name: nil, displayText: "No Label", isSelected: selectedName == nil)

                // Existing labels
                ForEach(labels) { label in
                    chipButton(name: label.name, displayText: label.name, isSelected: selectedName == label.name)
                        .contextMenu {
                            Button(role: .destructive) {
                                deleteLabel(label)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }

                // Add new
                Button(action: { showAddSheet = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollClipDisabled()
        .frame(height: 40)
        .alert("New Subject", isPresented: $showAddSheet) {
            TextField("e.g. Math", text: $newLabelName)
            Button("Add") { addLabel() }
            Button("Cancel", role: .cancel) { newLabelName = "" }
        } message: {
            Text("Enter a name for your study subject.")
        }
    }

    private func chipButton(name: String?, displayText: String, isSelected: Bool) -> some View {
        Button(action: {
            HapticsService.shared.selectionChanged()
            selectedName = name
        }) {
            Text(displayText)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? .white : .white.opacity(0.6))
                .background(isSelected ? Color.blue : Color.white.opacity(0.08))
                .clipShape(Capsule())
        }
    }

    private func addLabel() {
        let trimmed = newLabelName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let label = TaskLabel(name: trimmed)
        modelContext.insert(label)
        try? modelContext.save()
        selectedName = trimmed
        newLabelName = ""
    }

    private func deleteLabel(_ label: TaskLabel) {
        if selectedName == label.name { selectedName = nil }
        modelContext.delete(label)
        try? modelContext.save()
    }
}

#Preview {
    TaskLabelPickerView(selectedName: .constant(nil))
}
