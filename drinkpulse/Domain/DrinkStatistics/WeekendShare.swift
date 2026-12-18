import Foundation

/// Share of the alcohol that falls on Friday to Sunday (plan 0053, rule 8).
nonisolated struct WeekendShare: Equatable, Sendable {
    let share: Double
    /// Share of Friday-to-Sunday days in the window: the share if every day were the same.
    let reference: Double

    init?(drinks: [LoggedDrink], window: ClosedRange<Date>, calendar: Calendar) {
        // Gregorian weekday numbers, the same for every first day of the week.
        func isWeekend(_ day: Date) -> Bool { [1, 6, 7].contains(calendar.component(.weekday, from: day)) }

        let total = drinks.reduce(0) { $0 + $1.pureMl }
        let days = calendar.days(in: window)
        let weekendDays = days.count(where: isWeekend)
        guard total > 0, weekendDays > 0, weekendDays < days.count else { return nil }
        share = drinks.reduce(0) { $0 + (isWeekend($1.day) ? $1.pureMl : 0) } / total
        reference = Double(weekendDays) / Double(days.count)
    }
}
