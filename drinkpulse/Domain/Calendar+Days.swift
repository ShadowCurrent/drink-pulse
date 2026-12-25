import Foundation

extension Calendar {
    nonisolated func days(in range: ClosedRange<Date>) -> [Date] {
        var result: [Date] = []
        var current = startOfDay(for: range.lowerBound)
        let end = startOfDay(for: range.upperBound)
        while current <= end {
            result.append(current)
            guard let next = date(byAdding: .day, value: 1, to: current) else { break }
            // Where DST skips midnight, adding a day can land on 01:00, which is not a start of day.
            current = startOfDay(for: next)
        }
        return result
    }

    nonisolated func with(zone: TimeZone) -> Calendar {
        var calendar = self
        calendar.timeZone = zone
        return calendar
    }

    /// The start of day in this calendar with the year, month and day that `instant` has in `zone`.
    nonisolated func day(of instant: Date, in zone: TimeZone) -> Date {
        // The same offset at that instant means the same day.
        if zone.secondsFromGMT(for: instant) == timeZone.secondsFromGMT(for: instant) { return startOfDay(for: instant) }
        var parts = with(zone: zone).dateComponents([.era, .year, .month, .day], from: instant)
        // Noon exists on every day; where DST skips midnight, 00:00 does not.
        parts.hour = 12
        return date(from: parts).map(startOfDay(for:)) ?? startOfDay(for: instant)
    }

    /// Widens a fetch by instant on both sides, so that it finds every drink of a day: the day of a
    /// drink in its own zone is at most 26 hours away from the same day here (UTC-12 to UTC+14).
    nonisolated static let zoneMargin: TimeInterval = 2 * 86_400

    /// The end of what a screen shows: `now`, or the latest of `drinkDays` when it is after today.
    /// `drinkDays` count as days of this calendar, whatever their time. A drink from a zone further
    /// east is at most two days ahead; a later day is a wrong date and must not stretch averages.
    nonisolated func lastDay(now: Date, drinkDays: some Sequence<Date>) -> Date {
        let today = startOfDay(for: now)
        guard let limit = date(byAdding: .day, value: 2, to: today).map(startOfDay(for:)) else { return now }
        return drinkDays.map(startOfDay(for:)).filter { $0 > today && $0 <= limit }.max() ?? now
    }
}
