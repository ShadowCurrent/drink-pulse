import Foundation

/// The last computed report with the input it was made from, and the snapshots of the last events.
struct YourDrinksCache {
    struct SnapshotKey: Equatable {
        let revision: Int
        let calendar: Calendar
    }

    struct ReportKey: Equatable {
        let snapshots: SnapshotKey
        let period: InsightsPeriod
        let offset: Int
        let today: Date
        let density: Double
    }

    var snapshots: (key: SnapshotKey, drinks: [LoggedDrink])?
    var report: (key: ReportKey, value: YourDrinksReport)?
}

extension InsightsViewModel {
    /// Computed once per event list, profile, period, offset and day.
    var yourDrinks: YourDrinksReport {
        let calendar = cal
        let today = calendar.startOfDay(for: now)
        let key = YourDrinksCache.ReportKey(
            snapshots: .init(revision: dataRevision, calendar: calendar), period: period, offset: activeOffset,
            today: today, density: modeDensity)
        if let cached = yourDrinksCache.report, cached.key == key { return cached.value }
        let previous = isAllTime ? nil : period.dateRange(offset: activeOffset - 1, now: now, calendar: calendar)
        let report = YourDrinksReport(
            drinks: snapshots(for: key.snapshots), period: period,
            window: yourDrinksWindow(today: today, calendar: calendar), previous: previous, today: today,
            rule: alcoholFreeDayRule, density: key.density, calendar: calendar)
        yourDrinksCache.report = (key, report)
        return report
    }

    /// The days of the period from the first log of any kind to today; `nil` when there are none.
    private func yourDrinksWindow(today: Date, calendar: Calendar) -> ClosedRange<Date>? {
        guard let oldest = oldestEventDate else { return nil }
        let range = activeDateRange
        let start = max(calendar.startOfDay(for: range.lowerBound), calendar.startOfDay(for: oldest))
        let end = min(calendar.startOfDay(for: range.upperBound), today)
        return start <= end ? start...end : nil
    }

    private func snapshots(for key: YourDrinksCache.SnapshotKey) -> [LoggedDrink] {
        if let cached = yourDrinksCache.snapshots, cached.key == key { return cached.drinks }
        let drinks = events.compactMap { LoggedDrink($0, calendar: key.calendar) }
        yourDrinksCache.snapshots = (key, drinks)
        return drinks
    }
}
