import SwiftUI

/// A single maintenance task. Used on the overview, the appliance detail
/// screen and the all-tasks list, so it can optionally show which appliance
/// the task belongs to.
struct MaintenanceTaskRow: View {
    let task: MaintenanceTask
    var showsAppliance: Bool = false
    var onComplete: (() -> Void)?

    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14

    var body: some View {
        HStack(spacing: 12) {
            if let onComplete {
                Button(action: onComplete) {
                    Image(systemName: "checkmark.circle")
                        .font(.title2)
                        .foregroundStyle(.tint)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mark \(task.title) complete")
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.body)
                    .foregroundStyle(.primary)

                if showsAppliance, let appliance = task.appliance {
                    Text(appliance.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 6) {
                    StatusBadge(status: status)
                    Text(task.intervalDescription)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(task.nextDueDate, format: .dateTime.day().month(.abbreviated))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                if let cost = task.estimatedCost, cost > 0 {
                    Text(cost.asCurrency)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var status: MaintenanceStatus {
        task.status(dueSoonWindow: dueSoonWindow)
    }
}
