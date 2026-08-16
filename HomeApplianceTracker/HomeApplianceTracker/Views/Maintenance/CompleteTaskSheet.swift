import SwiftUI
import SwiftData

/// Confirms a completion, captures what it cost, and rolls the schedule
/// forward. Every completion becomes a service-history entry.
struct CompleteTaskSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let task: MaintenanceTask

    @State private var completedOn = Date()
    @State private var cost: Double?
    @State private var notes = ""
    @State private var provider = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Task", value: task.title)
                    if let appliance = task.appliance {
                        LabeledContent("Appliance", value: appliance.displayName)
                    }
                    LabeledContent("Interval", value: task.intervalDescription)
                }

                Section("Completion") {
                    DatePicker("Completed on", selection: $completedOn, displayedComponents: .date)
                    TextField("Cost", value: $cost, format: .number)
                        .keyboardType(.decimalPad)
                    TextField("Who did the work", text: $provider)
                        .textInputAutocapitalization(.words)
                }

                Section("Notes") {
                    TextField("Anything worth remembering", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    LabeledContent("Next due") {
                        Text(nextDueDate, format: .dateTime.day().month(.wide).year())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Mark Complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: save)
                }
            }
        }
    }

    private var nextDueDate: Date {
        DueDateCalculator.nextDueDate(
            after: completedOn,
            count: task.intervalCount,
            unit: task.intervalUnit
        )
    }

    private func save() {
        let record = task.complete(on: completedOn, cost: cost ?? 0, notes: notes)
        record.provider = provider
        modelContext.insert(record)
        dismiss()
    }
}

#Preview {
    CompleteTaskSheet(
        task: MaintenanceTask(
            title: "Replace air filter",
            intervalCount: 3,
            intervalUnit: .months
        )
    )
    .modelContainer(PreviewContainer.shared)
}
