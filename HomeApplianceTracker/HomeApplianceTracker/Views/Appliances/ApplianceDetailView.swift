import SwiftUI
import SwiftData

struct ApplianceDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14

    @Bindable var appliance: Appliance

    /// One `@State` route rather than six stacked `.sheet` modifiers, which
    /// SwiftUI does not reliably present from a single view.
    @State private var route: SheetRoute?

    private enum SheetRoute: Identifiable {
        case editAppliance
        case addTask
        case editTask(MaintenanceTask)
        case addRecord
        case editRecord(ServiceRecord)
        case completeTask(MaintenanceTask)

        var id: String {
            switch self {
            case .editAppliance: "editAppliance"
            case .addTask: "addTask"
            case .addRecord: "addRecord"
            case .editTask(let task): "editTask-\(ObjectIdentifier(task).hashValue)"
            case .editRecord(let record): "editRecord-\(ObjectIdentifier(record).hashValue)"
            case .completeTask(let task): "completeTask-\(ObjectIdentifier(task).hashValue)"
            }
        }
    }

    var body: some View {
        List {
            headerSection
            if appliance.warrantyStatus().isTracked { warrantySection }
            tasksSection
            historySection
            detailsSection
            if !appliance.notes.isEmpty { notesSection }
        }
        .navigationTitle(appliance.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { route = .editAppliance }
            }
        }
        .sheet(item: $route) { destination in
            switch destination {
            case .editAppliance:
                ApplianceEditView(mode: .edit(appliance))
            case .addTask:
                MaintenanceTaskEditView(appliance: appliance, task: nil)
            case .editTask(let task):
                MaintenanceTaskEditView(appliance: appliance, task: task)
            case .addRecord:
                ServiceRecordEditView(appliance: appliance, record: nil)
            case .editRecord(let record):
                ServiceRecordEditView(appliance: appliance, record: record)
            case .completeTask(let task):
                CompleteTaskSheet(task: task)
            }
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        Section {
            HStack(spacing: 16) {
                ApplianceIcon(appliance: appliance, size: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text(appliance.displayName)
                        .font(.title3.weight(.semibold))
                    if !appliance.subtitle.isEmpty {
                        Text(appliance.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Label(appliance.locationOrUnassigned, systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var warrantySection: some View {
        Section {
            HStack(spacing: 10) {
                Image(systemName: warrantyStatus.symbolName)
                    .foregroundStyle(warrantyTint(for: warrantyStatus))
                Text(warrantyStatus.label)
                    .font(.subheadline)
            }
        }
    }

    private var tasksSection: some View {
        Section {
            if sortedTasks.isEmpty {
                Text("No maintenance scheduled yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(sortedTasks) { task in
                    MaintenanceTaskRow(task: task) { route = .completeTask(task) }
                        .contentShape(Rectangle())
                        .onTapGesture { route = .editTask(task) }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(task)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                task.isPaused.toggle()
                            } label: {
                                Label(
                                    task.isPaused ? "Resume" : "Pause",
                                    systemImage: task.isPaused ? "play" : "pause"
                                )
                            }
                            .tint(.orange)
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                route = .completeTask(task)
                            } label: {
                                Label("Done", systemImage: "checkmark")
                            }
                            .tint(.green)
                        }
                }
            }

            Button {
                route = .addTask
            } label: {
                Label("Add maintenance task", systemImage: "plus.circle")
            }
        } header: {
            Text("Maintenance")
        } footer: {
            if !sortedTasks.isEmpty {
                Text("Swipe a task right to mark it done, left to pause or delete it.")
            }
        }
    }

    private var historySection: some View {
        Section {
            if appliance.serviceRecords.isEmpty {
                Text("Nothing logged yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(appliance.sortedServiceRecords) { record in
                    ServiceRecordRow(record: record)
                        .contentShape(Rectangle())
                        .onTapGesture { route = .editRecord(record) }
                        .swipeActions {
                            Button(role: .destructive) {
                                modelContext.delete(record)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }

            Button {
                route = .addRecord
            } label: {
                Label("Log service or repair", systemImage: "plus.circle")
            }
        } header: {
            Text("Service history")
        } footer: {
            if !appliance.serviceRecords.isEmpty {
                Text("Total spent on service: \(appliance.totalServiceCost.asCurrency)")
            }
        }
    }

    private var detailsSection: some View {
        Section("Details") {
            LabeledContent("Type", value: appliance.category.displayName)
            if !appliance.brand.isEmpty {
                LabeledContent("Brand", value: appliance.brand)
            }
            if !appliance.modelNumber.isEmpty {
                LabeledContent("Model", value: appliance.modelNumber)
                    .textSelection(.enabled)
            }
            if !appliance.serialNumber.isEmpty {
                LabeledContent("Serial", value: appliance.serialNumber)
                    .textSelection(.enabled)
            }
            if let purchaseDate = appliance.purchaseDate {
                LabeledContent("Purchased") {
                    Text(purchaseDate, format: .dateTime.day().month(.abbreviated).year())
                }
            }
            if let price = appliance.purchasePrice, price > 0 {
                LabeledContent("Purchase price", value: price.asCurrency)
            }
            if let age = appliance.age() {
                LabeledContent("Age", value: "\(age) year\(age == 1 ? "" : "s")")
            }
            if appliance.totalCostOfOwnership > 0 {
                LabeledContent("Total cost of ownership", value: appliance.totalCostOfOwnership.asCurrency)
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            Text(appliance.notes)
                .font(.subheadline)
                .textSelection(.enabled)
        }
    }

    // MARK: - Helpers

    private var sortedTasks: [MaintenanceTask] {
        appliance.tasks.sorted { lhs, rhs in
            let lhsStatus = lhs.status(dueSoonWindow: dueSoonWindow)
            let rhsStatus = rhs.status(dueSoonWindow: dueSoonWindow)
            if lhsStatus.priority != rhsStatus.priority {
                return lhsStatus.priority < rhsStatus.priority
            }
            return lhs.nextDueDate < rhs.nextDueDate
        }
    }

    private var warrantyStatus: WarrantyStatus {
        appliance.warrantyStatus()
    }

    private func warrantyTint(for status: WarrantyStatus) -> Color {
        switch status {
        case .notTracked: .secondary
        case .active: .green
        case .expiringSoon: .orange
        case .expired: .red
        }
    }
}

/// One row of the service-history list.
struct ServiceRecordRow: View {
    let record: ServiceRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.kind.symbolName)
                .font(.subheadline)
                .foregroundStyle(record.kind.tint)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(record.displaySummary)
                    .font(.subheadline)
                HStack(spacing: 6) {
                    Text(record.date, format: .dateTime.day().month(.abbreviated).year())
                    Text("·")
                    Text(record.providerLabel)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            if record.cost > 0 {
                Text(record.cost.asCurrency)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        ApplianceDetailView(appliance: SampleData.makeAppliances()[0])
    }
    .modelContainer(PreviewContainer.shared)
}
