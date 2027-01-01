import Foundation

/// What the Home Screen widget shows on each of the next days. The app calculates and formats it, the
/// widget only draws it. Foundation only, because this file is also compiled into the extension.
nonisolated struct WidgetSummary: Codable, Equatable, Sendable {
    static let currentVersion = 1
    static let dayCount = 30

    var version: Int
    /// Ascending, one per calendar day, without gaps.
    var days: [Day]

    nonisolated struct Amount: Codable, Equatable, Sendable {
        var text: String
        /// Nil without a profile, like every limit here.
        var limitText: String?
        /// Of the limit, never rounded: the risk and the percent are derived from it.
        var fraction: Double?
    }

    nonisolated struct Bar: Codable, Equatable, Sendable {
        /// The very short weekday, "M".
        var label: String
        /// 0...1 of the chart's top.
        var height: Double
        /// Of the daily limit.
        var fraction: Double?
        var hasAlcohol: Bool
        var isFuture: Bool
    }

    nonisolated struct Day: Codable, Equatable, Sendable {
        var start: Date
        /// The start of the next day.
        var end: Date
        var today: Amount
        var sevenDays: Amount
        /// The seven days of the calendar week.
        var week: [Bar]
        /// 0...1 of the chart's top.
        var limitHeight: Double?
        var streakDays: Int
        var alcoholFreeDaysThisMonth: Int
    }

    /// The days to show from `now` on. Empty when the last day is over, and when the clock was set back
    /// to before the first one.
    func days(from now: Date) -> [Day] {
        guard let first = days.first, first.start <= now else { return [] }
        return days.filter { $0.end > now }
    }
}
