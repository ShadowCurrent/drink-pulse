import Foundation

extension ChartPoint {
    /// Whether this point lies after `now` at `unit` granularity (owner decision B1,
    /// quick-261206-k7q). The bin that contains `now` (today, or the current month) counts as
    /// elapsed. The area chart hides future slots from VoiceOver and drops them from the Audio
    /// Graph, so a day that has not happened yet is not read as an alcohol-free "0.0" day.
    /// Pure: the caller injects `now` and `calendar`.
    func isFuture(relativeTo now: Date, unit: Calendar.Component, calendar: Calendar) -> Bool {
        calendar.compare(date, to: now, toGranularity: unit) == .orderedDescending
    }

    /// `points` without the future ones (B1), in their original order and with their slots.
    static func spokenPoints(
        _ points: [ChartPoint], now: Date, unit: Calendar.Component, calendar: Calendar
    ) -> [ChartPoint] {
        points.filter { !$0.isFuture(relativeTo: now, unit: unit, calendar: calendar) }
    }
}
