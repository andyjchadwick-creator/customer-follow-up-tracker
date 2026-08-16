import Foundation

enum DueDateCalculator {
    /// Adds one interval to `date`, normalised to the start of the day.
    static func nextDueDate(
        after date: Date,
        count: Int,
        unit: RecurrenceUnit,
        calendar: Calendar = .current
    ) -> Date {
        let step = max(1, count)
        let base = calendar.startOfDay(for: date)
        let next = calendar.date(byAdding: unit.calendarComponent, value: step, to: base)
        return calendar.startOfDay(for: next ?? base.addingTimeInterval(Double(step * unit.approximateDays) * 86_400))
    }

    /// Rolls a schedule forward until it lands on or after `reference`.
    ///
    /// Used when an app has not been opened for a long time: a monthly task
    /// that is nine months stale should show as due once, not nine times.
    static func catchUp(
        dueDate: Date,
        count: Int,
        unit: RecurrenceUnit,
        reference: Date = Date(),
        calendar: Calendar = .current
    ) -> Date {
        let target = calendar.startOfDay(for: reference)
        var candidate = calendar.startOfDay(for: dueDate)
        // Bounded so a corrupt interval can never spin forever.
        var iterations = 0
        while candidate < target, iterations < 1_000 {
            candidate = nextDueDate(after: candidate, count: count, unit: unit, calendar: calendar)
            iterations += 1
        }
        return candidate
    }
}
