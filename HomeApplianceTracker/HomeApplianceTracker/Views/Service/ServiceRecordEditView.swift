import SwiftUI
import SwiftData

struct ServiceRecordEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let appliance: Appliance
    /// `nil` logs a new entry against `appliance`.
    let record: ServiceRecord?

    @State private var date = Date()
    @State private var kind: ServiceKind = .repair
    @State private var summary = ""
    @State private var details = ""
    @State private var cost: Double?
    @State private var provider = ""
    @State private var hasLoaded = false

    private var isCreating: Bool { record == nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("What happened") {
                    Picker("Type", selection: $kind) {
                        ForEach(ServiceKind.allCases) { option in
                            Label(option.displayName, systemImage: option.symbolName)
                                .tag(option)
                        }
                    }
                    TextField("Summary", text: $summary)
                        .textInputAutocapitalization(.sentences)
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                }

                Section("Cost") {
                    TextField("Amount", value: $cost, format: .number)
                        .keyboardType(.decimalPad)
                    TextField("Who did the work", text: $provider)
                        .textInputAutocapitalization(.words)
                }

                Section("Notes") {
                    TextField("Parts used, findings, follow-up…", text: $details, axis: .vertical)
                        .lineLimit(3...8)
                }
            }
            .navigationTitle(isCreating ? "Log Service" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear(perform: loadExistingValues)
        }
    }

    private func loadExistingValues() {
        guard !hasLoaded, let record else {
            hasLoaded = true
            return
        }
        hasLoaded = true
        date = record.date
        kind = record.kind
        summary = record.summary
        details = record.details
        cost = record.cost > 0 ? record.cost : nil
        provider = record.provider
    }

    private func save() {
        let target = record ?? ServiceRecord()
        target.date = date
        target.kind = kind
        target.summary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        target.details = details
        target.cost = cost ?? 0
        target.provider = provider.trimmingCharacters(in: .whitespacesAndNewlines)

        if record == nil {
            target.appliance = appliance
            modelContext.insert(target)
        }
        dismiss()
    }
}

#Preview {
    ServiceRecordEditView(appliance: SampleData.makeAppliances()[0], record: nil)
        .modelContainer(PreviewContainer.shared)
}
