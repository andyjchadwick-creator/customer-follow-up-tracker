import Foundation

/// A suggested maintenance job for a category of appliance. Offered as
/// tick-boxes when you add an appliance so a new entry arrives with a
/// sensible schedule already attached.
struct MaintenanceTemplate: Identifiable, Hashable {
    let title: String
    let details: String
    let intervalCount: Int
    let intervalUnit: RecurrenceUnit
    /// Pre-selected in the "suggested maintenance" list.
    let isRecommendedByDefault: Bool

    init(
        _ title: String,
        details: String = "",
        every intervalCount: Int,
        _ intervalUnit: RecurrenceUnit,
        recommended: Bool = true
    ) {
        self.title = title
        self.details = details
        self.intervalCount = intervalCount
        self.intervalUnit = intervalUnit
        self.isRecommendedByDefault = recommended
    }

    /// Derived from the content so the identity survives recomputing the
    /// library — selection state in the editor depends on it being stable.
    var id: String { "\(title)|\(intervalCount)|\(intervalUnit.rawValue)" }

    var intervalDescription: String {
        intervalCount == 1
            ? "Every \(intervalUnit.name(for: 1))"
            : "Every \(intervalCount) \(intervalUnit.name(for: intervalCount))"
    }

    /// Builds a live task starting one full interval from `startDate`.
    func makeTask(startingFrom startDate: Date = Date()) -> MaintenanceTask {
        MaintenanceTask(
            title: title,
            details: details,
            intervalCount: intervalCount,
            intervalUnit: intervalUnit,
            nextDueDate: DueDateCalculator.nextDueDate(
                after: startDate,
                count: intervalCount,
                unit: intervalUnit
            )
        )
    }
}

enum MaintenanceTemplateLibrary {
    static func templates(for category: ApplianceCategory) -> [MaintenanceTemplate] {
        switch category {
        case .refrigerator:
            [
                MaintenanceTemplate("Replace water filter", details: "Swap the inline or in-door filter cartridge.", every: 6, .months),
                MaintenanceTemplate("Vacuum condenser coils", details: "Pull the unit out and clear dust from the coils at the back or underneath.", every: 6, .months),
                MaintenanceTemplate("Clean door gaskets", details: "Wipe seals with warm soapy water and check they still grip a sheet of paper.", every: 3, .months),
                MaintenanceTemplate("Empty and clean ice maker", every: 6, .months, recommended: false),
            ]
        case .freezer:
            [
                MaintenanceTemplate("Defrost and clean", details: "Clear frost build-up and wipe the interior.", every: 12, .months),
                MaintenanceTemplate("Vacuum condenser coils", every: 6, .months),
                MaintenanceTemplate("Check door seal", every: 6, .months, recommended: false),
            ]
        case .dishwasher:
            [
                MaintenanceTemplate("Clean filter", details: "Twist out the bottom filter, rinse and scrub the mesh.", every: 1, .months),
                MaintenanceTemplate("Run cleaning cycle", details: "Hot cycle with a dishwasher cleaner or a cup of white vinegar.", every: 3, .months),
                MaintenanceTemplate("Clear spray arm jets", every: 6, .months, recommended: false),
                MaintenanceTemplate("Check inlet hose for leaks", every: 12, .months, recommended: false),
            ]
        case .oven:
            [
                MaintenanceTemplate("Deep clean interior", details: "Self-clean cycle or manual scrub.", every: 3, .months),
                MaintenanceTemplate("Check door seal and hinges", every: 12, .months),
                MaintenanceTemplate("Calibrate temperature", details: "Compare a standalone oven thermometer against the set point.", every: 12, .months, recommended: false),
            ]
        case .cooktop:
            [
                MaintenanceTemplate("Deep clean burners or surface", every: 1, .months),
                MaintenanceTemplate("Check burner ignition", every: 6, .months, recommended: false),
            ]
        case .microwave:
            [
                MaintenanceTemplate("Clean interior and turntable", every: 1, .months),
                MaintenanceTemplate("Clean or replace grease filter", details: "Over-the-range models only.", every: 3, .months, recommended: false),
                MaintenanceTemplate("Replace charcoal filter", every: 12, .months, recommended: false),
            ]
        case .washer:
            [
                MaintenanceTemplate("Run tub clean cycle", details: "Empty hot cycle with washer cleaner to clear detergent film.", every: 1, .months),
                MaintenanceTemplate("Clean drain pump filter", every: 3, .months),
                MaintenanceTemplate("Inspect fill hoses", details: "Look for bulges or rust. Replace rubber hoses every 5 years.", every: 12, .months),
                MaintenanceTemplate("Wipe door gasket", details: "Front loaders — dry the rubber boot to stop mildew.", every: 1, .months, recommended: false),
            ]
        case .dryer:
            [
                MaintenanceTemplate("Clean lint trap housing", details: "Vacuum inside the lint screen slot, not just the screen.", every: 3, .months),
                MaintenanceTemplate("Clear dryer vent duct", details: "Fire-safety item — clear the full run out to the exterior hood.", every: 12, .months),
                MaintenanceTemplate("Check exterior vent flap", every: 6, .months, recommended: false),
            ]
        case .hvac:
            [
                MaintenanceTemplate("Replace air filter", details: "Note the filter size and MERV rating in the part number field.", every: 3, .months),
                MaintenanceTemplate("Professional service", details: "Annual tune-up before the heating season.", every: 12, .months),
                MaintenanceTemplate("Clear outdoor condenser unit", details: "Remove leaves and debris, keep two feet of clearance.", every: 6, .months),
                MaintenanceTemplate("Clean condensate drain line", every: 6, .months, recommended: false),
            ]
        case .waterHeater:
            [
                MaintenanceTemplate("Flush tank sediment", details: "Drain a few gallons from the bottom valve until it runs clear.", every: 12, .months),
                MaintenanceTemplate("Test temperature & pressure valve", every: 12, .months),
                MaintenanceTemplate("Inspect anode rod", details: "Replace when heavily corroded — this is what keeps the tank alive.", every: 3, .years),
            ]
        case .waterSoftener:
            [
                MaintenanceTemplate("Refill salt", every: 2, .months),
                MaintenanceTemplate("Clean brine tank", every: 12, .months),
                MaintenanceTemplate("Test water hardness", every: 6, .months, recommended: false),
            ]
        case .garbageDisposal:
            [
                MaintenanceTemplate("Clean and deodorise", details: "Grind ice cubes and citrus peel, then flush with cold water.", every: 1, .months),
                MaintenanceTemplate("Check for leaks under sink", every: 6, .months, recommended: false),
            ]
        case .vacuum:
            [
                MaintenanceTemplate("Wash or replace filter", every: 3, .months),
                MaintenanceTemplate("Clear brush roll", details: "Cut away wound hair and thread.", every: 1, .months),
                MaintenanceTemplate("Replace belt", every: 12, .months, recommended: false),
            ]
        case .lawnMower:
            [
                MaintenanceTemplate("Sharpen or replace blade", every: 12, .months),
                MaintenanceTemplate("Change oil", details: "Four-stroke petrol mowers.", every: 12, .months),
                MaintenanceTemplate("Replace spark plug and air filter", every: 12, .months, recommended: false),
                MaintenanceTemplate("Clean deck underside", every: 3, .months, recommended: false),
            ]
        case .generator:
            [
                MaintenanceTemplate("Test run under load", details: "Run for 20-30 minutes so it starts when you need it.", every: 1, .months),
                MaintenanceTemplate("Change oil and filter", every: 12, .months),
                MaintenanceTemplate("Replace spark plug", every: 2, .years, recommended: false),
                MaintenanceTemplate("Treat or rotate stored fuel", every: 6, .months, recommended: false),
            ]
        case .sumpPump:
            [
                MaintenanceTemplate("Test pump with bucket of water", details: "Confirm the float switch trips and the pit drains.", every: 3, .months),
                MaintenanceTemplate("Clean intake screen and pit", every: 12, .months),
                MaintenanceTemplate("Test battery backup", every: 6, .months, recommended: false),
            ]
        case .airPurifier:
            [
                MaintenanceTemplate("Replace HEPA filter", every: 12, .months),
                MaintenanceTemplate("Replace or wash pre-filter", every: 3, .months),
                MaintenanceTemplate("Replace carbon filter", every: 6, .months, recommended: false),
            ]
        case .other:
            [
                MaintenanceTemplate("General inspection", every: 6, .months),
                MaintenanceTemplate("Deep clean", every: 12, .months, recommended: false),
            ]
        }
    }
}
