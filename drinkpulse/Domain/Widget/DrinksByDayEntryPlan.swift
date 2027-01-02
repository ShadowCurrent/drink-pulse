import Foundation

/// What the Drinks by Day widget shows.
nonisolated enum DrinksByDayContent: Equatable, Sendable {
    /// Also a real 0. It comes only from a read that succeeded.
    case result(DrinksByDayResult)
    case openApp
    /// Shape without any value. It also stands for content that the system hides, as after a restart
    /// until the first unlock.
    case placeholder
}

/// What the widget shows after a read, and when it reads again. The provider only translates it for WidgetKit.
nonisolated struct DrinksByDayEntryPlan: Equatable, Sendable {
    /// A widget on the Home Screen belongs to it, so it must not change.
    static let widgetKind = "DrinksByDayWidget"
    /// Made-up numbers for the widget gallery.
    static let sample = DrinksByDayResult(drinks: 18, days: 12)

    private static let retryInterval: TimeInterval = 15 * 60

    let content: DrinksByDayContent
    /// At midnight the days that count change, also without a new drink.
    let reloadDate: Date

    init(_ outcome: DrinksByDayReader.Outcome, now: Date, calendar: Calendar) {
        let retry = now + Self.retryInterval
        // Not 24 hours later: a day can have 23 or 25, and it can begin after 0:00. 36 hours after the start of a
        // day is always in the next one.
        let midnight = calendar.startOfDay(for: calendar.startOfDay(for: now) + 36 * 3600)
        switch outcome {
        case .result(let result):
            content = .result(result)
            reloadDate = midnight
        case .openApp:
            content = .openApp
            reloadDate = min(retry, midnight)
        }
    }
}
