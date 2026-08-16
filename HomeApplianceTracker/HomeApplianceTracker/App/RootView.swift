import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query private var tasks: [MaintenanceTask]

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Overview", systemImage: "house.fill") }

            ApplianceListView()
                .tabItem { Label("Appliances", systemImage: "square.grid.2x2.fill") }

            MaintenanceListView()
                .tabItem { Label("Maintenance", systemImage: "wrench.and.screwdriver.fill") }
                .badge(overdueCount)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .task { await NotificationManager.shared.reschedule(for: tasks) }
        .onChange(of: scenePhase) { _, newPhase in
            // Reminders are rebuilt on the way out so edits made in this
            // session are reflected while the app is in the background.
            guard newPhase == .background else { return }
            let snapshot = tasks
            Task { await NotificationManager.shared.reschedule(for: snapshot) }
        }
    }

    private var overdueCount: Int {
        tasks.filter { $0.status().needsAttention }.count
    }
}

#Preview {
    RootView()
        .modelContainer(PreviewContainer.shared)
}
