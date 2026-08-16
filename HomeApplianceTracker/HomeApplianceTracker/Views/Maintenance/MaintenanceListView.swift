import SwiftUI
import SwiftData

/// Every maintenance task across every appliance, filtered by urgency.
struct MaintenanceListView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14

    @Query(sort: \MaintenanceTask.nextDueDate) private var tasks: [MaintenanceTask]
    @Query(sort: \Appliance.name) private var appliances: [Appliance]

    @State private var filter: Filter = .open
    @State private var completing: MaintenanceTask?
    @State private var editingTask: MaintenanceTask?
    @State private var searchText = ""

    enum Filter: String, CaseIterable, Identifiable {
        case open = "Open"
        case overdue = "Overdue"
        case all = "All"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Group {
                if tasks.isEmpty {
                    emptyState
                } else if visibleTasks.isEmpty {
                    filteredEmptyState
                } else {
                    list
                }
            }
            .navigationTitle("Maintenance")
            .searchable(text: $searchText, prompt: "Task or appliance")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Filter", selection: $filter) {
                        ForEach(Filter.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .sheet(item: $completing) { task in
                CompleteTaskSheet(task: task)
            }
            .sheet(item: $editingTask) { task in
                if let appliance = task.appliance {
                    MaintenanceTaskEditView(appliance: appliance, task: task)
                }
            }
        }
    }

    private var list: some View {
        List {
            ForEach(sections, id: \.title) { section in
                Section(section.title) {
                    ForEach(section.tasks) { task in
                        MaintenanceTaskRow(task: task, showsAppliance: true) {
                            completing = task
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { editingTask = task }
                        .swipeActions(edge: .leading) {
                            Button {
                                completing = task
                            } label: {
                                Label("Done", systemImage: "checkmark")
                            }
                            .tint(.green)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(task)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                task.snooze(byDays: 7)
                            } label: {
                                Label("Snooze", systemImage: "clock.arrow.circlepath")
                            }
                            .tint(.orange)
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing scheduled", systemImage: "wrench.and.screwdriver")
        } description: {
            Text(appliances.isEmpty
                 ? "Add an appliance first — the app will suggest a maintenance schedule for it."
                 : "Open an appliance and add a maintenance task to start tracking it.")
        }
    }

    private var filteredEmptyState: some View {
        ContentUnavailableView {
            Label(searchText.isEmpty ? "All caught up" : "No matches", systemImage: searchText.isEmpty ? "checkmark.seal" : "magnifyingglass")
        } description: {
            Text(searchText.isEmpty
                 ? "Nothing matches the \(filter.rawValue.lowercased()) filter right now."
                 : "No task or appliance matches “\(searchText)”.")
        }
    }

    // MARK: - Data

    private struct TaskSection {
        let title: String
        let tasks: [MaintenanceTask]
    }

    private var visibleTasks: [MaintenanceTask] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return tasks.filter { task in
            guard task.appliance != nil else { return false }

            let matchesFilter: Bool = switch filter {
            case .all: true
            case .open: !task.isPaused
            case .overdue: task.status(dueSoonWindow: dueSoonWindow).needsAttention
            }
            guard matchesFilter else { return false }

            guard !query.isEmpty else { return true }
            let haystack = [task.title, task.details, task.partNumber, task.appliance?.displayName ?? ""]
                .joined(separator: " ")
                .lowercased()
            return haystack.contains(query)
        }
    }

    private var sections: [TaskSection] {
        let grouped = Dictionary(grouping: visibleTasks) { bucket(for: $0) }
        return Bucket.allCases.compactMap { bucket in
            guard let items = grouped[bucket], !items.isEmpty else { return nil }
            return TaskSection(
                title: bucket.title,
                tasks: items.sorted { $0.nextDueDate < $1.nextDueDate }
            )
        }
    }

    private enum Bucket: CaseIterable {
        case overdue, today, thisWeek, thisMonth, later, paused

        var title: String {
            switch self {
            case .overdue: "Overdue"
            case .today: "Today"
            case .thisWeek: "Next 7 days"
            case .thisMonth: "Next 30 days"
            case .later: "Later"
            case .paused: "Paused"
            }
        }
    }

    private func bucket(for task: MaintenanceTask) -> Bucket {
        guard !task.isPaused else { return .paused }
        let days = task.daysUntilDue()
        return switch days {
        case ..<0: .overdue
        case 0: .today
        case 1...7: .thisWeek
        case 8...30: .thisMonth
        default: .later
        }
    }
}

#Preview {
    MaintenanceListView()
        .modelContainer(PreviewContainer.shared)
}
