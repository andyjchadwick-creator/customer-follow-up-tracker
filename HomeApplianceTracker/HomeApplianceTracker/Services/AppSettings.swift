import Foundation

/// Keys shared between `@AppStorage` bindings in Settings and the plain
/// `UserDefaults` reads used by the notification scheduler.
enum SettingsKey {
    static let notificationsEnabled = "settings.notificationsEnabled"
    static let reminderHour = "settings.reminderHour"
    static let dueSoonWindowDays = "settings.dueSoonWindowDays"
    static let currencyCode = "settings.currencyCode"
}

enum AppSettings {
    static var notificationsEnabled: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.notificationsEnabled) as? Bool ?? false
    }

    static var reminderHour: Int {
        let stored = UserDefaults.standard.object(forKey: SettingsKey.reminderHour) as? Int
        return min(23, max(0, stored ?? 9))
    }

    static var dueSoonWindowDays: Int {
        let stored = UserDefaults.standard.object(forKey: SettingsKey.dueSoonWindowDays) as? Int
        return min(90, max(1, stored ?? 14))
    }

    static var currencyCode: String {
        let stored = UserDefaults.standard.string(forKey: SettingsKey.currencyCode)
        if let stored, !stored.isEmpty { return stored }
        return Locale.current.currency?.identifier ?? "USD"
    }
}

extension Double {
    /// Formats a cost using the currency chosen in Settings.
    var asCurrency: String {
        formatted(.currency(code: AppSettings.currencyCode).precision(.fractionLength(0...2)))
    }
}
