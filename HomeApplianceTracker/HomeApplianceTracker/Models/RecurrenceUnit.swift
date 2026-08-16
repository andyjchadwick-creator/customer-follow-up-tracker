import Foundation

/// The unit half of a maintenance interval such as "every 3 months".
enum RecurrenceUnit: String, Codable, CaseIterable, Identifiable {
    case days
    case weeks
    case months
    case years

    var id: String { rawValue }

    var calendarComponent: Calendar.Component {
        switch self {
        case .days: .day
        case .weeks: .weekOfYear
        case .months: .month
        case .years: .year
        }
    }

    /// Pluralised name for a picker, e.g. "month" / "months".
    func name(for count: Int) -> String {
        let singular = String(rawValue.dropLast())
        return count == 1 ? singular : rawValue
    }

    /// Rough length in days. Only used for sorting suggestions, never for
    /// computing an actual due date — that always goes through `Calendar`.
    var approximateDays: Int {
        switch self {
        case .days: 1
        case .weeks: 7
        case .months: 30
        case .years: 365
        }
    }
}
