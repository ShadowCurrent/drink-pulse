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
}
