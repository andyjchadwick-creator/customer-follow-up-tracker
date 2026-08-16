import SwiftUI
import SwiftData

struct ApplianceListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appliance.name) private var appliances: [Appliance]

    @State private var searchText = ""
    @State private var grouping: Grouping = .location
    @State private var isAddingAppliance = false

    enum Grouping: String, CaseIterable, Identifiable {
        case location = "Room"
        case category = "Type"
        case flat = "All"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Group {
                if appliances.isEmpty {
                    emptyLibraryState
                } else if filteredAppliances.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    list
                }
            }
            .navigationTitle("Appliances")
            .searchable(text: $searchText, prompt: "Name, brand, model or serial")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Picker("Group by", selection: $grouping) {
                        ForEach(Grouping.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.menu)
                }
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
        }
    }

    private var list: some View {
        List {
            ForEach(groups, id: \.title) { group in
                Section(group.title) {
                    ForEach(group.appliances) { appliance in
                        NavigationLink {
                            ApplianceDetailView(appliance: appliance)
                        } label: {
                            ApplianceRow(appliance: appliance)
                        }
                    }
                    .onDelete { offsets in
                        delete(offsets, in: group.appliances)
                    }
                }
            }
        }
    }

    private var emptyLibraryState: some View {
        ContentUnavailableView {
            Label("No appliances yet", systemImage: "square.grid.2x2")
        } description: {
            Text("Every appliance you add can carry its own maintenance schedule, warranty and service history.")
        } actions: {
            Button("Add Appliance") { isAddingAppliance = true }
                .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Grouping

    private struct ApplianceGroup {
        let title: String
        let appliances: [Appliance]
    }

    private var filteredAppliances: [Appliance] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return appliances }
        return appliances.filter { $0.searchHaystack.contains(query) }
    }

    private var groups: [ApplianceGroup] {
        let items = filteredAppliances
        switch grouping {
        case .flat:
            return [ApplianceGroup(title: "\(items.count) appliance\(items.count == 1 ? "" : "s")", appliances: items)]
        case .location:
            let buckets = Dictionary(grouping: items, by: \.locationOrUnassigned)
            return buckets
                .sorted { sortGroupTitles($0.key, $1.key) }
                .map { ApplianceGroup(title: $0.key, appliances: $0.value) }
        case .category:
            let buckets = Dictionary(grouping: items, by: \.category)
            return buckets
                .sorted { $0.key.displayName < $1.key.displayName }
                .map { ApplianceGroup(title: $0.key.displayName, appliances: $0.value) }
        }
    }

    /// Alphabetical, but keep the catch-all bucket at the bottom.
    private func sortGroupTitles(_ lhs: String, _ rhs: String) -> Bool {
        if lhs == "Unassigned" { return false }
        if rhs == "Unassigned" { return true }
        return lhs.localizedStandardCompare(rhs) == .orderedAscending
    }

    private func delete(_ offsets: IndexSet, in group: [Appliance]) {
        for index in offsets {
            modelContext.delete(group[index])
        }
    }
}

#Preview {
    ApplianceListView()
        .modelContainer(PreviewContainer.shared)
}
