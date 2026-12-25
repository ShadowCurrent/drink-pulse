import Foundation

/// The two day lists the hero trend compares (audit M7). Empty for All Time.
struct InsightsTrendWindows {
    /// Normalised days of the current side.
    let current: [Date]
    /// Normalised days of the previous side.
    let previous: [Date]
}

extension InsightsViewModel {
    /// The current side is the period start through today, or through a drink dated after today (the
    /// running period "so far"; a completed period is whole). The previous side is always the whole previous period
    /// (owner decision 2026-12-06, which replaced the same-elapsed-days window of D-03).
    /// All Time has no trend, so both sides are empty.
    var trendWindows: InsightsTrendWindows {
        guard !isAllTime else { return InsightsTrendWindows(current: [], previous: []) }
        let end = cal.startOfDay(for: lastDay)
        let current = activeDays.filter { $0 <= end }
        let previousRange = period.dateRange(offset: activeOffset - 1, now: now, calendar: cal)
        return InsightsTrendWindows(current: current, previous: cal.days(in: previousRange))
    }

    /// Grams of the whole previous period.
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
