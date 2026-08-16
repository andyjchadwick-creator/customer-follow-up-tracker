import SwiftUI
import SwiftData

/// One entry in an appliance's service history: a completed maintenance task,
/// a repair, an inspection, or a part replacement.
@Model
final class ServiceRecord {
    var date: Date = Date()
    var kind: ServiceKind = ServiceKind.routine
    var summary: String = ""
    var details: String = ""
    var cost: Double = 0
    /// Who did the work — a company name, or blank for DIY.
    var provider: String = ""
    /// Snapshot of the originating task's title. Stored as text rather than a
    /// relationship so history survives deleting the recurring task.
    var taskTitle: String = ""
    var createdAt: Date = Date()

    var appliance: Appliance?

    init(
        date: Date = Date(),
        kind: ServiceKind = .routine,
        summary: String = "",
        details: String = "",
        cost: Double = 0,
        provider: String = "",
        taskTitle: String = ""
    ) {
        self.date = date
        self.kind = kind
        self.summary = summary
        self.details = details
        self.cost = cost
        self.provider = provider
        self.taskTitle = taskTitle
        self.createdAt = Date()
    }
}

extension ServiceRecord {
    var displaySummary: String {
        summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? kind.displayName
            : summary
    }

    var providerLabel: String {
        let trimmed = provider.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "DIY" : trimmed
    }
}

enum ServiceKind: String, Codable, CaseIterable, Identifiable {
    case routine
    case repair
    case inspection
    case installation
    case replacement
    case cleaning

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .routine: "Routine maintenance"
        case .repair: "Repair"
        case .inspection: "Inspection"
        case .installation: "Installation"
        case .replacement: "Part replacement"
        case .cleaning: "Deep clean"
        }
    }

    var symbolName: String {
        switch self {
        case .routine: "checkmark.circle.fill"
        case .repair: "wrench.and.screwdriver.fill"
        case .inspection: "magnifyingglass"
        case .installation: "shippingbox.fill"
        case .replacement: "arrow.triangle.2.circlepath"
        case .cleaning: "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .routine: .green
        case .repair: .orange
        case .inspection: .blue
        case .installation: .purple
        case .replacement: .indigo
        case .cleaning: .teal
        }
    }
}
