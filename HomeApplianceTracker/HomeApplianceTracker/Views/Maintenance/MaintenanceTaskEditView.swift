import SwiftUI
import SwiftData

struct MaintenanceTaskEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let appliance: Appliance
    /// `nil` creates a new task on `appliance`.
    let task: MaintenanceTask?

    @State private var title = ""
    @State private var details = ""
    @State private var intervalCount = 3
    @State private var intervalUnit: RecurrenceUnit = .months
    @State private var nextDueDate = Date()
    @State private var reminderDaysBefore = 3
    @State private var estimatedCost: Double?
    @State private var partNumber = ""
    @State private var isPaused = false
    @State private var hasLoaded = false

    private var isCreating: Bool { task == nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("What needs doing", text: $title)
                        .textInputAutocapitalization(.sentences)
                    TextField("Instructions or details", text: $details, axis: .vertical)
                        .lineLimit(2...6)
                }

                Section("Schedule") {
                    Stepper(value: $intervalCount, in: 1...60) {
                        Text("Every \(intervalCount) \(intervalUnit.name(for: intervalCount))")
                    }
                    Picker("Unit", selection: $intervalUnit) {
                        ForEach(RecurrenceUnit.allCases) { unit in
                            Text(unit.name(for: 2).capitalized).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)

                    DatePicker("Next due", selection: $nextDueDate, displayedComponents: .date)
                    Toggle("Pause this task", isOn: $isPaused)
                }

                Section {
                    Stepper(value: $reminderDaysBefore, in: 0...30) {
                        Text(reminderDaysBefore == 0
                             ? "Remind me on the day"
                             : "Remind me \(reminderDaysBefore) day\(reminderDaysBefore == 1 ? "" : "s") before")
                    }
                } header: {
                    Text("Reminder")
                } footer: {
                    Text("Reminders only fire if notifications are switched on in Settings.")
                }

                Section("Supplies") {
                    TextField("Part or filter number", text: $partNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    TextField("Estimated cost", value: $estimatedCost, format: .number)
                        .keyboardType(.decimalPad)
                }

                if isCreating, !templates.isEmpty {
                    templatesSection
                }

                if let task, task.lastCompletedDate != nil {
                    Section("History") {
                        LabeledContent("Last completed") {
                            Text(task.lastCompletedDate ?? Date(), format: .dateTime.day().month(.abbreviated).year())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle(isCreating ? "New Task" : "Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear(perform: loadExistingValues)
        }
    }

    /// Quick-fill shortcuts drawn from the category's suggested schedule.
    private var templatesSection: some View {
        Section {
            ForEach(templates) { template in
                Button {
                    apply(template)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.title)
                                .foregroundStyle(.primary)
                            Text(template.intervalDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.left.circle")
                            .foregroundStyle(.tint)
                    }
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text("Common for \(appliance.category.displayName.lowercased())")
        } footer: {
            Text("Tap one to fill in the fields above.")
        }
    }

    private var templates: [MaintenanceTemplate] {
        MaintenanceTemplateLibrary.templates(for: appliance.category)
    }

    // MARK: - Actions

    private func apply(_ template: MaintenanceTemplate) {
        title = template.title
        details = template.details
        intervalCount = template.intervalCount
        intervalUnit = template.intervalUnit
        nextDueDate = DueDateCalculator.nextDueDate(
            after: Date(),
            count: template.intervalCount,
            unit: template.intervalUnit
        )
    }

    private func loadExistingValues() {
        guard !hasLoaded else { return }
        hasLoaded = true

        guard let task else {
            nextDueDate = DueDateCalculator.nextDueDate(after: Date(), count: intervalCount, unit: intervalUnit)
            return
        }
        title = task.title
        details = task.details
        intervalCount = task.intervalCount
        intervalUnit = task.intervalUnit
        nextDueDate = task.nextDueDate
        reminderDaysBefore = task.reminderDaysBefore
        estimatedCost = task.estimatedCost
        partNumber = task.partNumber
        isPaused = task.isPaused
    }

    private func save() {
        let target = task ?? MaintenanceTask()
        target.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        target.details = details
        target.intervalCount = max(1, intervalCount)
        target.intervalUnit = intervalUnit
        target.nextDueDate = Calendar.current.startOfDay(for: nextDueDate)
        target.reminderDaysBefore = reminderDaysBefore
        target.estimatedCost = estimatedCost
        target.partNumber = partNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        target.isPaused = isPaused

        if task == nil {
            target.appliance = appliance
            modelContext.insert(target)
        }
        dismiss()
    }
}

#Preview {
    MaintenanceTaskEditView(appliance: SampleData.makeAppliances()[1], task: nil)
        .modelContainer(PreviewContainer.shared)
}
