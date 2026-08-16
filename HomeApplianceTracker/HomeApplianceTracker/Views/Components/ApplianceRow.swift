import SwiftUI

struct ApplianceRow: View {
    let appliance: Appliance

    @AppStorage(SettingsKey.dueSoonWindowDays) private var dueSoonWindow = 14

    var body: some View {
        HStack(spacing: 12) {
            ApplianceIcon(appliance: appliance)

            VStack(alignment: .leading, spacing: 3) {
                Text(appliance.displayName)
                    .font(.body.weight(.medium))

                if !appliance.subtitle.isEmpty {
                    Text(appliance.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if let next = appliance.nextTask {
                    StatusBadge(status: next.status(dueSoonWindow: dueSoonWindow))
                } else {
                    Text("No maintenance scheduled")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer(minLength: 4)

            if case .expiringSoon = appliance.warrantyStatus() {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .accessibilityLabel("Warranty expiring soon")
            }
        }
        .padding(.vertical, 2)
    }
}
