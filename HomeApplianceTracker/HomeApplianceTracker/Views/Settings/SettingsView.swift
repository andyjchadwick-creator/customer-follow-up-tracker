import SwiftUI
import SwiftData
import UIKit
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appliance.name) private var appliances: [Appliance]
    @Query private var tasks: [MaintenanceTask]

    @AppStorage(SettingsKey.notificationsEnabled) private var notificationsEnabled = false
    @AppStorage(SettingsKey.reminderHour) private var reminderHour = 9
    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14
    @AppStorage(SettingsKey.currencyCode) private var currencyCode = Locale.current.currency?.identifier ?? "USD"

    @State private var authorizationDenied = false
    @State private var exportFile: ExportFile?
    @State private var exportError: String?
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        NavigationStack {
            Form {
                remindersSection
                displaySection
                dataSection
                aboutSection
            }
            .navigationTitle("Settings")
            .sheet(item: $exportFile) { file in
                ShareSheet(url: file.url)
            }
            .alert("Notifications are turned off", isPresented: $authorizationDenied) {
                Button("Open Settings") { openSystemSettings() }
                Button("Not now", role: .cancel) {}
            } message: {
                Text("Allow notifications for Appliance Tracker in the iOS Settings app to receive maintenance reminders.")
            }
            .alert("Export failed", isPresented: exportErrorBinding) {
                Button("OK") { exportError = nil }
            } message: {
                Text(exportError ?? "")
            }
            .confirmationDialog(
                "Delete everything?",
                isPresented: $isConfirmingDeleteAll,
                titleVisibility: .visible
            ) {
                Button("Delete all data", role: .destructive, action: deleteAllData)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes every appliance, maintenance task and service record. It cannot be undone.")
            }
        }
    }

    // MARK: - Sections

    private var remindersSection: some View {
        Section {
            Toggle("Maintenance reminders", isOn: $notificationsEnabled)
                .onChange(of: notificationsEnabled) { _, isOn in
                    Task { await handleNotificationToggle(isOn) }
                }

            if notificationsEnabled {
                Picker("Remind me at", selection: $reminderHour) {
                    ForEach(0..<24, id: \.self) { hour in
                        Text(hourLabel(hour)).tag(hour)
                    }
                }
                .onChange(of: reminderHour) { _, _ in rescheduleNotifications() }
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text("Each task sets how many days ahead it warns you. iOS allows a limited number of scheduled reminders — the soonest ones win.")
        }
    }

    private var displaySection: some View {
        Section("Display") {
            Stepper(value: $dueSoonWindow, in: 1...90) {
                Text("“Due soon” means within \(dueSoonWindow) day\(dueSoonWindow == 1 ? "" : "s")")
            }
            Picker("Currency", selection: $currencyCode) {
                ForEach(currencyOptions, id: \.self) { code in
                    Text(code).tag(code)
                }
            }
        }
    }

    private var dataSection: some View {
        Section {
            LabeledContent("Appliances", value: "\(appliances.count)")
            LabeledContent("Maintenance tasks", value: "\(tasks.count)")
            LabeledContent("Service records", value: "\(serviceRecordCount)")

            Button {
                export(format: .json)
            } label: {
                Label("Export backup (JSON)", systemImage: "square.and.arrow.up")
            }
            .disabled(appliances.isEmpty)

            Button {
                export(format: .csv)
            } label: {
                Label("Export service history (CSV)", systemImage: "tablecells")
            }
            .disabled(appliances.isEmpty)

            if appliances.isEmpty {
                Button {
                    SampleData.insert(into: modelContext)
                } label: {
                    Label("Load sample data", systemImage: "sparkles")
                }
            }

            Button(role: .destructive) {
                isConfirmingDeleteAll = true
            } label: {
                Label("Delete all data", systemImage: "trash")
            }
            .disabled(appliances.isEmpty)
        } header: {
            Text("Data")
        } footer: {
            Text("Everything is stored on this device only. Nothing is uploaded anywhere.")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: appVersion)
            LabeledContent("Storage", value: "On device (SwiftData)")
        }
    }

    // MARK: - Notifications

    private func handleNotificationToggle(_ isOn: Bool) async {
        guard isOn else {
            NotificationManager.shared.cancelAll()
            return
        }

        switch await NotificationManager.shared.authorizationStatus {
        case .notDetermined:
            if await NotificationManager.shared.requestAuthorization() {
                await NotificationManager.shared.reschedule(for: tasks)
            } else {
                notificationsEnabled = false
                authorizationDenied = true
            }
        case .denied:
            notificationsEnabled = false
            authorizationDenied = true
        default:
            await NotificationManager.shared.reschedule(for: tasks)
        }
    }

    private func rescheduleNotifications() {
        let snapshot = tasks
        Task { await NotificationManager.shared.reschedule(for: snapshot) }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Export

    private enum ExportFormat {
        case json, csv
    }

    private struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    private func export(format: ExportFormat) {
        do {
            let fileName: String
            let contents: Data
            switch format {
            case .json:
                fileName = "appliance-tracker-backup.json"
                contents = try ExportService.jsonData(for: appliances)
            case .csv:
                fileName = "service-history.csv"
                contents = Data(ExportService.serviceHistoryCSV(for: appliances).utf8)
            }
            let url = try ExportService.writeTemporaryFile(named: fileName, contents: contents)
            exportFile = ExportFile(url: url)
        } catch {
            exportError = error.localizedDescription
        }
    }

    private var exportErrorBinding: Binding<Bool> {
        Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )
    }

    // MARK: - Destructive

    private func deleteAllData() {
        try? modelContext.delete(model: ServiceRecord.self)
        try? modelContext.delete(model: MaintenanceTask.self)
        try? modelContext.delete(model: Appliance.self)
        NotificationManager.shared.cancelAll()
    }

    // MARK: - Helpers

    private var serviceRecordCount: Int {
        appliances.reduce(0) { $0 + $1.serviceRecords.count }
    }

    private var currencyOptions: [String] {
        let common = ["USD", "EUR", "GBP", "CAD", "AUD", "NZD", "JPY", "CHF", "SEK", "INR"]
        guard let local = Locale.current.currency?.identifier, !common.contains(local) else {
            return common
        }
        return ([local] + common).sorted()
    }

    private func hourLabel(_ hour: Int) -> String {
        let date = Calendar.current.date(from: DateComponents(hour: hour, minute: 0)) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

/// `UIActivityViewController` wrapper for sharing an exported file.
private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview {
    SettingsView()
        .modelContainer(PreviewContainer.shared)
}
