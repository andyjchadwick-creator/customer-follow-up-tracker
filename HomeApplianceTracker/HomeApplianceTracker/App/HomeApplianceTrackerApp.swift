import SwiftUI
import SwiftData

@main
struct HomeApplianceTrackerApp: App {
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([Appliance.self, MaintenanceTask.self, ServiceRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            modelContainer = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            // A store that cannot be opened is unrecoverable at launch; failing
            // loudly here beats shipping a silently empty library.
            fatalError("Could not create the appliance store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
