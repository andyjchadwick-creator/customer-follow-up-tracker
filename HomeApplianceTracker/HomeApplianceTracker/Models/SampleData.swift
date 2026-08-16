import Foundation
import SwiftData

/// Demo content, loadable from Settings and used by SwiftUI previews.
enum SampleData {
    @MainActor
    static func insert(into context: ModelContext) {
        for appliance in makeAppliances() {
            context.insert(appliance)
        }
    }

    static func makeAppliances() -> [Appliance] {
        [makeFurnace(), makeDishwasher(), makeWasher(), makeWaterHeater()]
    }

    // MARK: - Individual fixtures

    private static func makeFurnace() -> Appliance {
        let appliance = Appliance(
            name: "Furnace",
            category: .hvac,
            brand: "Carrier",
            modelNumber: "59SC5A080E17",
            serialNumber: "4218A09412",
            location: "Basement",
            purchaseDate: date(yearsAgo: 6),
            purchasePrice: 4_250,
            warrantyMonths: 120,
            notes: "Filter size 16x25x4. Installer: Northline Heating, (555) 019-4417."
        )

        let filter = MaintenanceTask(
            title: "Replace air filter",
            details: "MERV 11, 16x25x4. Check monthly during heavy use.",
            intervalCount: 3,
            intervalUnit: .months,
            nextDueDate: day(offset: -8),
            estimatedCost: 32,
            partNumber: "FILCCCAR0016"
        )
        filter.lastCompletedDate = day(offset: -100)

        let tuneUp = MaintenanceTask(
            title: "Annual professional tune-up",
            details: "Book before October so the heat is reliable through winter.",
            intervalCount: 12,
            intervalUnit: .months,
            nextDueDate: day(offset: 41),
            reminderDaysBefore: 14,
            estimatedCost: 189
        )

        appliance.tasks = [filter, tuneUp]
        appliance.serviceRecords = [
            ServiceRecord(
                date: day(offset: -100),
                kind: .routine,
                summary: "Replace air filter",
                cost: 32,
                taskTitle: "Replace air filter"
            ),
            ServiceRecord(
                date: day(offset: -320),
                kind: .inspection,
                summary: "Annual service and safety inspection",
                details: "Inducer motor bearings noted as noisy — monitor.",
                cost: 189,
                provider: "Northline Heating"
            ),
        ]
        return appliance
    }

    private static func makeDishwasher() -> Appliance {
        let appliance = Appliance(
            name: "Dishwasher",
            category: .dishwasher,
            brand: "Bosch",
            modelNumber: "SHPM88Z75N",
            serialNumber: "FD9812 004321",
            location: "Kitchen",
            purchaseDate: date(yearsAgo: 2),
            purchasePrice: 1_099,
            warrantyMonths: 24
        )

        let filterClean = MaintenanceTask(
            title: "Clean filter",
            details: "Twist out the bottom filter and scrub the mesh under hot water.",
            intervalCount: 1,
            intervalUnit: .months,
            nextDueDate: day(offset: 2)
        )
        filterClean.lastCompletedDate = day(offset: -28)

        let cleaner = MaintenanceTask(
            title: "Run cleaning cycle",
            details: "Hot cycle with dishwasher cleaner or white vinegar.",
            intervalCount: 3,
            intervalUnit: .months,
            nextDueDate: day(offset: 19),
            estimatedCost: 8
        )

        appliance.tasks = [filterClean, cleaner]
        appliance.serviceRecords = [
            ServiceRecord(
                date: day(offset: -28),
                kind: .routine,
                summary: "Clean filter",
                cost: 0,
                taskTitle: "Clean filter"
            )
        ]
        return appliance
    }

    private static func makeWasher() -> Appliance {
        let appliance = Appliance(
            name: "Washing Machine",
            category: .washer,
            brand: "LG",
            modelNumber: "WM4000HWA",
            location: "Laundry",
            purchaseDate: date(yearsAgo: 4),
            purchasePrice: 949,
            warrantyMonths: 12,
            notes: "Front loader — leave the door ajar between washes."
        )

        appliance.tasks = [
            MaintenanceTask(
                title: "Run tub clean cycle",
                intervalCount: 1,
                intervalUnit: .months,
                nextDueDate: day(offset: -2)
            ),
            MaintenanceTask(
                title: "Inspect fill hoses",
                details: "Replace rubber hoses at five years regardless of condition.",
                intervalCount: 12,
                intervalUnit: .months,
                nextDueDate: day(offset: 120),
                reminderDaysBefore: 7
            ),
        ]
        appliance.serviceRecords = [
            ServiceRecord(
                date: day(offset: -210),
                kind: .repair,
                summary: "Replaced drain pump",
                details: "Pump seized after a coin got past the filter.",
                cost: 214,
                provider: "Halstead Appliance Repair"
            )
        ]
        return appliance
    }

    private static func makeWaterHeater() -> Appliance {
        let appliance = Appliance(
            name: "Water Heater",
            category: .waterHeater,
            brand: "Rheem",
            modelNumber: "XE50T10H45U0",
            location: "Garage",
            purchaseDate: date(yearsAgo: 9),
            purchasePrice: 1_380,
            warrantyMonths: 120,
            notes: "50 gallon. Tank is approaching end of life — start pricing replacements."
        )

        appliance.tasks = [
            MaintenanceTask(
                title: "Flush tank sediment",
                details: "Drain from the bottom valve until the water runs clear.",
                intervalCount: 12,
                intervalUnit: .months,
                nextDueDate: day(offset: -45),
                reminderDaysBefore: 7
            ),
            MaintenanceTask(
                title: "Inspect anode rod",
                intervalCount: 3,
                intervalUnit: .years,
                nextDueDate: day(offset: 300),
                reminderDaysBefore: 14
            ),
        ]
        return appliance
    }

    // MARK: - Date helpers

    private static func day(offset: Int) -> Date {
        Calendar.current.date(
            byAdding: .day,
            value: offset,
            to: Calendar.current.startOfDay(for: Date())
        ) ?? Date()
    }

    private static func date(yearsAgo: Int) -> Date {
        Calendar.current.date(byAdding: .year, value: -yearsAgo, to: Date()) ?? Date()
    }
}
