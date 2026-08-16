import SwiftUI

struct StatusBadge: View {
    let status: MaintenanceStatus

    var body: some View {
        Text(status.label)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.15), in: Capsule())
            .foregroundStyle(tint)
    }

    private var tint: Color {
        switch status {
        case .overdue: .red
        case .dueToday: .orange
        case .dueSoon: .yellow
        case .scheduled: .secondary
        case .paused: .gray
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 8) {
        StatusBadge(status: .overdue(byDays: 12))
        StatusBadge(status: .dueToday)
        StatusBadge(status: .dueSoon(inDays: 4))
        StatusBadge(status: .scheduled(inDays: 90))
        StatusBadge(status: .paused)
    }
    .padding()
}
