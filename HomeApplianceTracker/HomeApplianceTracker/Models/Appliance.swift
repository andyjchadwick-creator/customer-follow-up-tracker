import Foundation
import SwiftData

@Model
final class Appliance {
    var name: String = ""
    var category: ApplianceCategory = ApplianceCategory.other
    var brand: String = ""
    var modelNumber: String = ""
    var serialNumber: String = ""
    /// Room or area, e.g. "Kitchen", "Garage".
    var location: String = ""
    var purchaseDate: Date?
    var purchasePrice: Double?
    /// Length of the manufacturer warranty in months. Zero means "none tracked".
    var warrantyMonths: Int = 0
    var notes: String = ""
    var createdAt: Date = Date()

    @Attribute(.externalStorage) var photoData: Data?

    @Relationship(deleteRule: .cascade, inverse: \MaintenanceTask.appliance)
    var tasks: [MaintenanceTask] = []

    @Relationship(deleteRule: .cascade, inverse: \ServiceRecord.appliance)
    var serviceRecords: [ServiceRecord] = []

    init(
        name: String = "",
        category: ApplianceCategory = .other,
        brand: String = "",
        modelNumber: String = "",
        serialNumber: String = "",
        location: String = "",
        purchaseDate: Date? = nil,
        purchasePrice: Double? = nil,
        warrantyMonths: Int = 0,
        notes: String = ""
    ) {
        self.name = name
        self.category = category
        self.brand = brand
        self.modelNumber = modelNumber
        self.serialNumber = serialNumber
        self.location = location
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.warrantyMonths = warrantyMonths
        self.notes = notes
        self.createdAt = Date()
    }
}

// MARK: - Derived values

extension Appliance {
    var displayName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? category.displayName
            : name
    }

    /// "Bosch · SHPM88Z75N" — whichever parts are filled in.
    var subtitle: String {
        [brand, modelNumber]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var locationOrUnassigned: String {
        let trimmed = location.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unassigned" : trimmed
    }

    var warrantyExpiration: Date? {
        guard warrantyMonths > 0, let purchaseDate else { return nil }
        return Calendar.current.date(byAdding: .month, value: warrantyMonths, to: purchaseDate)
    }

    func warrantyStatus(asOf date: Date = Date()) -> WarrantyStatus {
        guard let expiration = warrantyExpiration else { return .notTracked }
        let today = Calendar.current.startOfDay(for: date)
        let end = Calendar.current.startOfDay(for: expiration)
        let days = Calendar.current.dateComponents([.day], from: today, to: end).day ?? 0
        if days < 0 { return .expired(on: expiration) }
        if days <= 60 { return .expiringSoon(on: expiration, daysRemaining: days) }
        return .active(until: expiration, daysRemaining: days)
    }

    /// Whole years since purchase, if a purchase date is known.
    func age(asOf date: Date = Date()) -> Int? {
        guard let purchaseDate else { return nil }
        return Calendar.current.dateComponents([.year], from: purchaseDate, to: date).year
    }

    /// True once the appliance passes the typical service life for its category.
    func isPastTypicalLifespan(asOf date: Date = Date()) -> Bool {
        guard let age = age(asOf: date) else { return false }
        return age >= category.typicalLifespanYears
    }

    var activeTasks: [MaintenanceTask] {
        tasks.filter { !$0.isPaused }
    }

    /// The soonest upcoming (or most overdue) task for this appliance.
    var nextTask: MaintenanceTask? {
        activeTasks.min { $0.nextDueDate < $1.nextDueDate }
    }

    var totalServiceCost: Double {
        serviceRecords.reduce(0) { $0 + $1.cost }
    }

    /// Purchase price plus every logged service cost.
    var totalCostOfOwnership: Double {
        (purchasePrice ?? 0) + totalServiceCost
    }

    var sortedServiceRecords: [ServiceRecord] {
        serviceRecords.sorted { $0.date > $1.date }
    }

    /// Free-text haystack used by the search field on the appliance list.
    var searchHaystack: String {
        [name, brand, modelNumber, serialNumber, location, notes, category.displayName]
            .joined(separator: " ")
            .lowercased()
    }
}

// MARK: - Warranty

enum WarrantyStatus {
    case notTracked
    case active(until: Date, daysRemaining: Int)
    case expiringSoon(on: Date, daysRemaining: Int)
    case expired(on: Date)

    var isTracked: Bool {
        if case .notTracked = self { return false }
        return true
    }

    var label: String {
        switch self {
        case .notTracked:
            "No warranty on file"
        case .active(let until, _):
            "Under warranty until \(until.formatted(date: .abbreviated, time: .omitted))"
        case .expiringSoon(let on, let days):
            days == 0
                ? "Warranty expires today"
                : "Warranty expires in \(days) day\(days == 1 ? "" : "s") — \(on.formatted(date: .abbreviated, time: .omitted))"
        case .expired(let on):
            "Warranty expired \(on.formatted(date: .abbreviated, time: .omitted))"
        }
    }

    var symbolName: String {
        switch self {
        case .notTracked: "questionmark.circle"
        case .active: "checkmark.seal.fill"
        case .expiringSoon: "exclamationmark.triangle.fill"
        case .expired: "xmark.seal.fill"
        }
    }
}
