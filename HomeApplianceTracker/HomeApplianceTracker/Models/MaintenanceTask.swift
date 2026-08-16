import Foundation
import SwiftData

@Model
final class MaintenanceTask {
    /// Stable identifier used to key local notifications. Kept separate from
    /// `persistentModelID`, which is not stable across store migrations.
    var uuid: UUID = UUID()
    var title: String = ""
    var details: String = ""
    /// Interval is `intervalCount` × `intervalUnit`, e.g. 3 × months.
    var intervalCount: Int = 1
    var intervalUnit: RecurrenceUnit = RecurrenceUnit.months
    var nextDueDate: Date = Date()
    var lastCompletedDate: Date?
    var isPaused: Bool = false
    /// How many days before `nextDueDate` the reminder should fire.
    var reminderDaysBefore: Int = 3
    /// Optional budgeting hint shown on the task row.
    var estimatedCost: Double?
    /// Free-text part number so you can reorder the right filter.
    var partNumber: String = ""
    var createdAt: Date = Date()

    var appliance: Appliance?

    init(
        title: String = "",
        details: String = "",
        intervalCount: Int = 1,
        intervalUnit: RecurrenceUnit = .months,
        nextDueDate: Date = Date(),
        reminderDaysBefore: Int = 3,
        estimatedCost: Double? = nil,
        partNumber: String = ""
    ) {
        self.uuid = UUID()
        self.title = title
        self.details = details
        self.intervalCount = max(1, intervalCount)
        self.intervalUnit = intervalUnit
        self.nextDueDate = Calendar.current.startOfDay(for: nextDueDate)
        self.reminderDaysBefore = max(0, reminderDaysBefore)
        self.estimatedCost = estimatedCost
        self.partNumber = partNumber
        self.createdAt = Date()
    }
}

// MARK: - Derived values

extension MaintenanceTask {
    var intervalDescription: String {
        let count = max(1, intervalCount)
        return count == 1
            ? "Every \(intervalUnit.name(for: 1))"
            : "Every \(count) \(intervalUnit.name(for: count))"
    }

    func daysUntilDue(asOf date: Date = Date()) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: date)
        let due = calendar.startOfDay(for: nextDueDate)
        return calendar.dateComponents([.day], from: today, to: due).day ?? 0
    }

    func status(asOf date: Date = Date(), dueSoonWindow: Int = 14) -> MaintenanceStatus {
        guard !isPaused else { return .paused }
        let days = daysUntilDue(asOf: date)
        if days < 0 { return .overdue(byDays: -days) }
        if days == 0 { return .dueToday }
        if days <= max(1, dueSoonWindow) { return .dueSoon(inDays: days) }
        return .scheduled(inDays: days)
    }

    /// The date a reminder should fire for the current due date.
    var reminderDate: Date {
        Calendar.current.date(
            byAdding: .day,
            value: -max(0, reminderDaysBefore),
            to: nextDueDate
        ) ?? nextDueDate
    }

    /// Marks the task done and rolls the schedule forward.
    ///
    /// Returns the `ServiceRecord` that captures the completion so the caller
    /// can insert it into the same `ModelContext` as the task.
    @discardableResult
    func complete(on date: Date = Date(), cost: Double = 0, notes: String = "") -> ServiceRecord {
        let completionDate = Calendar.current.startOfDay(for: date)
        lastCompletedDate = completionDate
        nextDueDate = DueDateCalculator.nextDueDate(
            after: completionDate,
            count: intervalCount,
            unit: intervalUnit
        )

        let record = ServiceRecord(
            date: completionDate,
            kind: .routine,
            summary: title.isEmpty ? "Maintenance completed" : title,
            details: notes,
            cost: cost,
            taskTitle: title
        )
        // Setting one side is enough — SwiftData maintains the inverse.
        record.appliance = appliance
        return record
    }

    /// Pushes the due date out without recording that any work happened.
    func snooze(byDays days: Int) {
        nextDueDate = Calendar.current.date(
            byAdding: .day,
            value: max(1, days),
            to: Calendar.current.startOfDay(for: max(nextDueDate, Date()))
        ) ?? nextDueDate
    }
}

// MARK: - Status

enum MaintenanceStatus: Equatable {
    case overdue(byDays: Int)
    case dueToday
    case dueSoon(inDays: Int)
    case scheduled(inDays: Int)
    case paused

    var label: String {
        switch self {
        case .overdue(let days):
            days == 1 ? "1 day overdue" : "\(days) days overdue"
        case .dueToday:
            "Due today"
        case .dueSoon(let days):
            days == 1 ? "Due tomorrow" : "Due in \(days) days"
        case .scheduled(let days):
            days == 1 ? "Due tomorrow" : "Due in \(days) days"
        case .paused:
            "Paused"
        }
    }

    /// Sort weight so the most urgent work floats to the top of a list.
    var priority: Int {
        switch self {
        case .overdue: 0
        case .dueToday: 1
        case .dueSoon: 2
        case .scheduled: 3
        case .paused: 4
        }
    }

    var needsAttention: Bool {
        switch self {
        case .overdue, .dueToday: true
        default: false
        }
    }
}
