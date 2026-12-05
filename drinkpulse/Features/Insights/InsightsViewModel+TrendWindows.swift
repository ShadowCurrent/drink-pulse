import Foundation

/// The two day lists the hero trend compares (audit M7, D-03). Both always have the same
/// length while the period is running; empty for All Time.
struct InsightsTrendWindows {
    /// Normalised days of the current side.
    let current: [Date]
    /// Normalised days of the previous side.
    let previous: [Date]
}

extension InsightsViewModel {
    /// Running period (offset 0): the period start through today (n elapsed days) against the
    /// first n days of the previous period, clamped to its length by the prefix (Mar 31 vs Feb
    /// compares all 28 days of Feb). Counted by elapsed days, never by calendar date, so a leap
    /// Feb 29 is just one of the first n days. A completed past period compares full against full.
    /// All Time has no trend, so both sides are empty.
    var trendWindows: InsightsTrendWindows {
        guard !isAllTime else { return InsightsTrendWindows(current: [], previous: []) }
        let today = cal.startOfDay(for: now)
        let current = activeDays.filter { $0 <= today }
        let previousRange = period.dateRange(offset: activeOffset - 1, now: now, calendar: cal)
        let previousDays = cal.days(in: previousRange)
        let previous = isCurrentPeriod ? Array(previousDays.prefix(current.count)) : previousDays
        return InsightsTrendWindows(current: current, previous: previous)
    }

    /// Grams of the compared previous window: not necessarily the whole previous period.
    var prevPeriodTotalGrams: Double {
        trendWindows.previous.reduce(0) { $0 + gramsForNormalizedDay($1) }
    }

    /// (current side - previous side) / previous side over the compared windows; 0 when the
    /// previous side is not above 0 (`trend` tells that empty case apart).
    var trendFraction: Double {
        let windows = trendWindows
        let previous = windows.previous.reduce(0) { $0 + gramsForNormalizedDay($1) }
        guard previous > 0 else { return 0 }
        let current = windows.current.reduce(0) { $0 + gramsForNormalizedDay($1) }
        return (current - previous) / previous
    }
}
