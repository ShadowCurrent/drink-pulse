import Foundation

/// What the Home Screen widget shows on each of the next days. The app calculates and formats it, the
/// widget only draws it. Foundation only, because this file is also compiled into the extension.
nonisolated struct WidgetSummary: Codable, Equatable, Sendable {
    /// The `kind` of the widget. A widget on the Home Screen belongs to it, so it must not change.
    static let widgetKind = "TodayWidget"
    static let currentVersion = 1
    static let dayCount = 30

    var version: Int
    /// Ascending, one per calendar day, without gaps.
    var days: [Day]
    /// The choice of the user in Settings. Nil, as in a file from before the setting, hides the amounts.
    var showsLockScreenAmounts: Bool?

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

nonisolated extension WidgetSummary.Day {
    /// Days of this week over the daily limit; nil without a limit.
    var daysOverLimit: Int? {
        guard limitHeight != nil else { return nil }
        return week.compactMap(\.fraction).count { RiskLevel.isOverLimit(pct: $0) }
    }

    /// What VoiceOver reads for the bars of the week. Without a limit there is nothing to compare them with.
    var spokenWeek: AttributedString {
        daysOverLimit.map(Self.spokenDaysOverLimit) ?? Self.spokenDaysWithAlcohol(week.count(where: \.hasAlcohol))
    }

    /// `AttributedString`, because only it applies the inflection.
    static func spokenDaysOverLimit(_ count: Int) -> AttributedString {
        AttributedString(localized: "widget.week.accessibilityValue",
                         defaultValue: "^[\(count) day](inflect: true) over the daily limit")
    }

    static func spokenDaysWithAlcohol(_ count: Int) -> AttributedString {
        AttributedString(localized: "widget.week.accessibilityValue.noLimit",
                         defaultValue: "^[\(count) day](inflect: true) with alcohol")
    }
}

nonisolated enum WidgetContent: Equatable, Sendable {
    case day(WidgetSummary.Day)
    /// There is no day to show: the user has to open the app.
    case outdated
    /// Only on the Lock Screen: a button without any amount.
    case addDrink
    /// Shape without any value. It also stands for content that the system hides, as after a restart
    /// until the first unlock.
    case placeholder
}

/// What the widget shows from `now` on, and when. The provider only translates it for WidgetKit.
nonisolated struct WidgetEntryPlan: Equatable, Sendable {
    nonisolated struct Entry: Equatable, Sendable {
        var date: Date
        var content: WidgetContent
    }

    private static let retryInterval: TimeInterval = 15 * 60

    /// Ascending, never empty.
    var entries: [Entry]
    /// Nil: wait for the app, which reloads the widget after every change.
    var retryAfter: Date?

    /// Hidden amounts are not in the entries at all, so that nothing else has to hide them.
    init(_ result: WidgetSummaryFile.ReadResult, now: Date, isOnLockScreen: Bool = false) {
        switch result {
        case .summary(let summary) where isOnLockScreen && summary.showsLockScreenAmounts != true:
            entries = [Entry(date: now, content: .addDrink)]
        case .summary(let summary):
            let days = summary.days(from: now)
            entries = days.map { Entry(date: max($0.start, now), content: .day($0)) }
                + [Entry(date: days.last?.end ?? now, content: .outdated)]
        case .missing:
            entries = [Entry(date: now, content: .outdated)]
        case .unreadable:
            // Often a locked iPhone. The Lock Screen then does not ask to open the app; the choice is unknown.
            entries = [Entry(date: now, content: isOnLockScreen ? .addDrink : .outdated)]
            retryAfter = now + Self.retryInterval
        }
    }
}
