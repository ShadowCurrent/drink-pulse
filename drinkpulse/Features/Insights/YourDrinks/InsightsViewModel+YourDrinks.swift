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
        let lastDay: Date
        let density: Double
    }

    struct Snapshots {
        let drinks: [LoggedDrink]
        /// The 0 % drinks.
        let alcoholFree: [LoggedDrink]
    }

    var snapshots: (key: SnapshotKey, value: Snapshots)?
    var report: (key: ReportKey, value: YourDrinksReport)?
}

extension InsightsViewModel {
    /// Computed once per event list, profile, period, offset, today and last day.
    var yourDrinks: YourDrinksReport {
        let calendar = cal
        let today = calendar.startOfDay(for: now)
        let lastDay = calendar.startOfDay(for: lastDay)
        let key = YourDrinksCache.ReportKey(
            snapshots: .init(revision: dataRevision, calendar: calendar), period: period, offset: activeOffset,
            today: today, lastDay: lastDay, density: modeDensity)
        if let cached = yourDrinksCache.report, cached.key == key { return cached.value }
        let previous = isAllTime ? nil : period.dateRange(offset: activeOffset - 1, now: now, calendar: calendar)
        let snapshots = snapshots(for: key.snapshots)
        let report = YourDrinksReport(
            drinks: snapshots.drinks, alcoholFree: snapshots.alcoholFree, period: period,
            window: yourDrinksWindow(lastDay: lastDay, calendar: calendar), previous: previous, today: today,
            rule: alcoholFreeDayRule, density: key.density, calendar: calendar)
        yourDrinksCache.report = (key, report)
        return report
    }

    /// The days of the period from the first log of any kind to the last day; `nil` when there are none.
    private func yourDrinksWindow(lastDay: Date, calendar: Calendar) -> ClosedRange<Date>? {
        guard let oldest = oldestEventDate else { return nil }
        let range = activeDateRange
        let start = max(calendar.startOfDay(for: range.lowerBound), oldest)
        let end = min(calendar.startOfDay(for: range.upperBound), lastDay)
        return start <= end ? start...end : nil
    }

    private func snapshots(for key: YourDrinksCache.SnapshotKey) -> YourDrinksCache.Snapshots {
        if let cached = yourDrinksCache.snapshots, cached.key == key { return cached.value }
        let snapshots = YourDrinksCache.Snapshots(
            drinks: events.compactMap { LoggedDrink($0, calendar: key.calendar) }.map(Self.droppingCategoryName),
            alcoholFree: events.compactMap { LoggedDrink.alcoholFree($0, calendar: key.calendar) }
                .map(Self.droppingCategoryName))
        yourDrinksCache.snapshots = (key, snapshots)
        return snapshots
    }

    private static func droppingCategoryName(_ drink: LoggedDrink) -> LoggedDrink {
        drink.droppingName(equalTo: DrinkTypePreset.preset(for: drink.category).name)
    }
}
