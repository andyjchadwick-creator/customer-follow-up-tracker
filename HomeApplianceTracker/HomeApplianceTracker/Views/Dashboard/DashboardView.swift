import SwiftUI
import SwiftData

struct DashboardView: View {
    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14

    @Query(sort: \Appliance.name) private var appliances: [Appliance]
    @Query(sort: \MaintenanceTask.nextDueDate) private var tasks: [MaintenanceTask]

    @State private var completing: MaintenanceTask?
    @State private var isAddingAppliance = false

    var body: some View {
        NavigationStack {
            Group {
                if appliances.isEmpty {
                    emptyState
                } else {
                    List {
                        summarySection
                        if !needsAttention.isEmpty { attentionSection }
                        if !comingUp.isEmpty { comingUpSection }
                        if !warrantyAlerts.isEmpty { warrantySection }
                        if !agingAppliances.isEmpty { agingSection }
                        if needsAttention.isEmpty && comingUp.isEmpty { allClearSection }
                    }
                }
            }
            .navigationTitle("Overview")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isAddingAppliance = true
                    } label: {
                        Label("Add Appliance", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAddingAppliance) {
                ApplianceEditView(mode: .create)
            }
            .sheet(item: $completing) { task in
                CompleteTaskSheet(task: task)
            }
        }
    }

    // MARK: - Sections

    private var summarySection: some View {
        Section {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                StatCard(
                    title: "Needs attention",
                    value: "\(needsAttention.count)",
                    symbolName: "exclamationmark.triangle.fill",
                    tint: needsAttention.isEmpty ? .green : .red,
                    caption: needsAttention.isEmpty ? "Nothing overdue" : "Overdue or due today"
                )
                StatCard(
                    title: "Next \(dueSoonWindow) days",
                    value: "\(comingUp.count)",
                    symbolName: "calendar",
                    tint: .blue,
                    caption: nextDueCaption
                )
                StatCard(
                    title: "Appliances",
                    value: "\(appliances.count)",
                    symbolName: "square.grid.2x2.fill",
                    tint: .indigo,
                    caption: "\(roomCount) room\(roomCount == 1 ? "" : "s")"
                )
                StatCard(
                    title: "Spent this year",
                    value: spentThisYear.asCurrency,
                    symbolName: "dollarsign.circle.fill",
                    tint: .teal,
                    caption: "\(recordsThisYear) service record\(recordsThisYear == 1 ? "" : "s")"
                )
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            .listRowBackground(Color.clear)
        }
    }

    private var attentionSection: some View {
        Section {
            ForEach(needsAttention) { task in
                taskLink(for: task)
            }
        } header: {
            Text("Needs attention")
        } footer: {
            Text("Swipe a task right to mark it done.")
        }
    }

    private var comingUpSection: some View {
        Section("Coming up") {
            ForEach(comingUp) { task in
                taskLink(for: task)
            }
        }
    }

    /// A row that navigates to its appliance, with completion on a swipe.
    /// The tick button is omitted here because a button inside a
    /// `NavigationLink` label never receives its own taps in a `List`.
    private func taskLink(for task: MaintenanceTask) -> some View {
        NavigationLink {
            if let appliance = task.appliance {
                ApplianceDetailView(appliance: appliance)
            }
        } label: {
            MaintenanceTaskRow(task: task, showsAppliance: true)
        }
        .swipeActions(edge: .leading) {
            Button {
                completing = task
            } label: {
                Label("Done", systemImage: "checkmark")
            }
            .tint(.green)
        }
        .swipeActions(edge: .trailing) {
            Button {
                task.snooze(byDays: 7)
            } label: {
                Label("Snooze", systemImage: "clock.arrow.circlepath")
            }
            .tint(.orange)
        }
    }

    private var warrantySection: some View {
        Section("Warranties expiring") {
            ForEach(warrantyAlerts) { appliance in
                NavigationLink {
                    ApplianceDetailView(appliance: appliance)
                } label: {
                    HStack(spacing: 12) {
                        ApplianceIcon(appliance: appliance, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appliance.displayName)
                            Text(appliance.warrantyStatus().label)
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
        }
    }

    private var agingSection: some View {
        Section {
            ForEach(agingAppliances) { appliance in
                NavigationLink {
                    ApplianceDetailView(appliance: appliance)
                } label: {
                    HStack(spacing: 12) {
                        ApplianceIcon(appliance: appliance, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appliance.displayName)
                            Text(ageCaption(for: appliance))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            Text("Past typical service life")
        } footer: {
            Text("Based on typical lifespans by category — worth budgeting for a replacement.")
        }
    }

    private var allClearSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Everything is up to date")
                        .font(.body.weight(.medium))
                    Text("No maintenance due in the next \(dueSoonWindow) days.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No appliances yet", systemImage: "house")
        } description: {
            Text("Add your fridge, furnace or washer and the app will keep track of when each one needs servicing.")
        } actions: {
            Button("Add Appliance") { isAddingAppliance = true }
                .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Derived data

    private var activeTasks: [MaintenanceTask] {
        tasks.filter { !$0.isPaused && $0.appliance != nil }
    }

    private var needsAttention: [MaintenanceTask] {
        activeTasks.filter { $0.status(dueSoonWindow: dueSoonWindow).needsAttention }
    }

    private var comingUp: [MaintenanceTask] {
        activeTasks.filter {
            if case .dueSoon = $0.status(dueSoonWindow: dueSoonWindow) { return true }
            return false
        }
    }

    private var warrantyAlerts: [Appliance] {
        appliances.filter {
            if case .expiringSoon = $0.warrantyStatus() { return true }
            return false
        }
    }

    private var agingAppliances: [Appliance] {
        appliances.filter { $0.isPastTypicalLifespan() }
    }

    private var roomCount: Int {
        Set(appliances.map(\.locationOrUnassigned)).count
    }

    private var recordsThisYear: Int {
        serviceRecordsThisYear.count
    }

    private var spentThisYear: Double {
        serviceRecordsThisYear.reduce(0) { $0 + $1.cost }
    }

    private var serviceRecordsThisYear: [ServiceRecord] {
        let year = Calendar.current.component(.year, from: Date())
        return appliances
            .flatMap(\.serviceRecords)
            .filter { Calendar.current.component(.year, from: $0.date) == year }
    }

    private var nextDueCaption: String? {
        guard let next = activeTasks.min(by: { $0.nextDueDate < $1.nextDueDate }) else {
            return "Nothing scheduled"
        }
        return "Next: \(next.title)"
    }

    private func ageCaption(for appliance: Appliance) -> String {
        guard let age = appliance.age() else { return "Age unknown" }
        return "\(age) years old · typical life \(appliance.category.typicalLifespanYears) years"
    }
}

#Preview {
    DashboardView()
        .modelContainer(PreviewContainer.shared)
}
