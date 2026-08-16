import SwiftUI

/// The kind of appliance being tracked. Drives the icon, tint and the
/// maintenance suggestions offered when a new appliance is created.
enum ApplianceCategory: String, Codable, CaseIterable, Identifiable {
    case refrigerator
    case freezer
    case dishwasher
    case oven
    case cooktop
    case microwave
    case washer
    case dryer
    case hvac
    case waterHeater
    case waterSoftener
    case garbageDisposal
    case vacuum
    case lawnMower
    case generator
    case sumpPump
    case airPurifier
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .refrigerator: "Refrigerator"
        case .freezer: "Freezer"
        case .dishwasher: "Dishwasher"
        case .oven: "Oven / Range"
        case .cooktop: "Cooktop"
        case .microwave: "Microwave"
        case .washer: "Washing Machine"
        case .dryer: "Clothes Dryer"
        case .hvac: "HVAC / Furnace"
        case .waterHeater: "Water Heater"
        case .waterSoftener: "Water Softener"
        case .garbageDisposal: "Garbage Disposal"
        case .vacuum: "Vacuum"
        case .lawnMower: "Lawn Mower"
        case .generator: "Generator"
        case .sumpPump: "Sump Pump"
        case .airPurifier: "Air Purifier"
        case .other: "Other"
        }
    }

    var symbolName: String {
        switch self {
        case .refrigerator: "refrigerator.fill"
        case .freezer: "snowflake"
        case .dishwasher: "dishwasher.fill"
        case .oven: "oven.fill"
        case .cooktop: "cooktop.fill"
        case .microwave: "microwave.fill"
        case .washer: "washer.fill"
        case .dryer: "dryer.fill"
        case .hvac: "fanblades.fill"
        case .waterHeater: "flame.fill"
        case .waterSoftener: "drop.fill"
        case .garbageDisposal: "sink.fill"
        case .vacuum: "wind"
        case .lawnMower: "leaf.fill"
        case .generator: "bolt.fill"
        case .sumpPump: "water.waves"
        case .airPurifier: "aqi.medium"
        case .other: "shippingbox.fill"
        }
    }

    var tint: Color {
        switch self {
        case .refrigerator, .freezer, .airPurifier: .cyan
        case .dishwasher, .waterHeater, .waterSoftener, .sumpPump: .blue
        case .oven, .cooktop, .microwave: .orange
        case .washer, .dryer: .indigo
        case .hvac, .vacuum: .teal
        case .garbageDisposal, .generator: .brown
        case .lawnMower: .green
        case .other: .gray
        }
    }

    /// Typical service life, used to flag appliances that are getting old.
    var typicalLifespanYears: Int {
        switch self {
        case .refrigerator, .freezer: 14
        case .dishwasher: 10
        case .oven, .cooktop: 15
        case .microwave: 9
        case .washer, .dryer: 12
        case .hvac: 18
        case .waterHeater: 11
        case .waterSoftener: 15
        case .garbageDisposal: 10
        case .vacuum: 8
        case .lawnMower: 10
        case .generator: 20
        case .sumpPump: 8
        case .airPurifier: 7
        case .other: 12
        }
    }
}
