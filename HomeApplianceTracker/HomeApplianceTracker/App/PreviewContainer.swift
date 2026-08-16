import SwiftData

/// In-memory container preloaded with `SampleData`, shared by every `#Preview`.
enum PreviewContainer {
    @MainActor
    static let shared: ModelContainer = {
        let schema = Schema([Appliance.self, MaintenanceTask.self, ServiceRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: configuration)
        SampleData.insert(into: container.mainContext)
        return container
    }()
}
