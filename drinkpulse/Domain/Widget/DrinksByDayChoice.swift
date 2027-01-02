import Foundation

/// What the Drinks by Day widget counts. The user picks the three values in the widget (plan 0059).
nonisolated struct DrinksByDayChoice: Equatable, Sendable {
    nonisolated enum Days: CaseIterable, Sendable {
        case everyDay, weekends, mondayToThursday

        /// Gregorian weekday numbers of Friday to Sunday. `WeekendShare` has the same set; a test compares them.
        private static let weekend: Set<Int> = [6, 7, 1]

        /// `day` is a day of `calendar`.
        func contains(_ day: Date, in calendar: Calendar) -> Bool {
            let isWeekend = Self.weekend.contains(calendar.component(.weekday, from: day))
            return switch self {
            case .everyDay: true
            case .weekends: isWeekend
            case .mondayToThursday: !isWeekend
            }
        }
    }

    nonisolated enum Period: CaseIterable, Sendable {
        case thisMonth, last30Days, last90Days, thisYear

        /// The start of the first day, nil when the calendar cannot tell it.
        func firstDay(now: Date, calendar: Calendar) -> Date? {
            switch self {
            case .thisMonth, .thisYear: calendarPeriod(now: now, calendar: calendar)?.start
            case .last30Days: Self.day(29, before: now, calendar: calendar)
            case .last90Days: Self.day(89, before: now, calendar: calendar)
            }
        }

        /// The days that count, each as a start of day. They end as in Your Drinks: on the last day with a
        /// drink when it is after today (`Calendar.lastDay`), but never after the month or the year.
        func window(now: Date, drinkDays: some Sequence<Date>, calendar: Calendar) -> ClosedRange<Date>? {
            guard let first = firstDay(now: now, calendar: calendar) else { return nil }
            var last = calendar.startOfDay(for: calendar.lastDay(now: now, drinkDays: drinkDays))
            if let end = calendarPeriod(now: now, calendar: calendar)?.end {
                last = min(last, calendar.startOfDay(for: end - 1))
            }
            return first...last
        }

        /// The whole month or year, nil for a period that is a number of days.
        private func calendarPeriod(now: Date, calendar: Calendar) -> DateInterval? {
            switch self {
            case .thisMonth: calendar.dateInterval(of: .month, for: now)
            case .thisYear: calendar.dateInterval(of: .year, for: now)
            case .last30Days, .last90Days: nil
            }
        }

        private static func day(_ count: Int, before now: Date, calendar: Calendar) -> Date? {
            calendar.date(byAdding: .day, value: -count, to: calendar.startOfDay(for: now)).map(calendar.startOfDay(for:))
        }
    }

    /// Of a widget that the user has not edited. The intent has the same values.
    static let standard = DrinksByDayChoice(type: nil, days: .everyDay, period: .last90Days)

    /// Nil counts every type.
    var type: DrinkTypeGroup?
    var days: Days
    var period: Period
}
