import Foundation
import UserNotifications

/// Schedules a local notification per upcoming maintenance task.
///
/// Tasks are snapshotted into plain values before scheduling so no SwiftData
/// model is touched off the main actor.
@MainActor
final class NotificationManager {
    static let shared = NotificationManager()

    /// iOS keeps at most 64 pending local notifications per app; stay under it
    /// and let the nearest-due tasks win.
    private let maxPendingRequests = 60
    private let identifierPrefix = "maintenance."

    private init() {}

    struct Reminder {
        let identifier: String
        let applianceName: String
        let taskTitle: String
        let dueDate: Date
        let fireDate: Date
    }

    var authorizationStatus: UNAuthorizationStatus {
        get async {
            await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Rebuilds the whole pending-notification set from the current tasks.
    func reschedule(for tasks: [MaintenanceTask]) async {
        let center = UNUserNotificationCenter.current()
        let existing = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: existing)

        guard AppSettings.notificationsEnabled else { return }
        guard await authorizationStatus == .authorized else { return }

        for reminder in reminders(from: tasks) {
            let content = UNMutableNotificationContent()
            content.title = reminder.applianceName
            content.body = body(for: reminder)
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: reminder.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: reminder.identifier,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // MARK: - Helpers

    /// Turns live tasks into the reminders worth scheduling: unpaused, with a
    /// fire time still in the future, nearest first, capped to the iOS limit.
    private func reminders(from tasks: [MaintenanceTask], now: Date = Date()) -> [Reminder] {
        let hour = AppSettings.reminderHour
        let calendar = Calendar.current

        return tasks
            .filter { !$0.isPaused }
            .compactMap { task -> Reminder? in
                let fireDay = calendar.startOfDay(for: task.reminderDate)
                guard let fireDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: fireDay),
                      fireDate > now
                else { return nil }

                return Reminder(
                    identifier: identifierPrefix + task.uuid.uuidString,
                    applianceName: task.appliance?.displayName ?? "Home maintenance",
                    taskTitle: task.title,
                    dueDate: task.nextDueDate,
                    fireDate: fireDate
                )
            }
            .sorted { $0.fireDate < $1.fireDate }
            .prefix(maxPendingRequests)
            .map { $0 }
    }

    private func body(for reminder: Reminder) -> String {
        let days = Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: reminder.fireDate),
            to: Calendar.current.startOfDay(for: reminder.dueDate)
        ).day ?? 0

        return switch days {
        case ..<0: "\(reminder.taskTitle) is overdue."
        case 0: "\(reminder.taskTitle) is due today."
        case 1: "\(reminder.taskTitle) is due tomorrow."
        default: "\(reminder.taskTitle) is due in \(days) days."
        }
    }
}
