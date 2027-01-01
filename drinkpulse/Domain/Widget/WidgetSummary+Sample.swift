import Foundation

nonisolated extension WidgetSummary {
    /// Made-up numbers for the widget gallery, the previews and the tests. Foundation only, because this
    /// file is also compiled into the extension. `grams`: today first, then the days before it.
    static func sample(
        grams: [Double] = [20, 0, 33, 0, 12, 0, 0], dailyLimit: Double? = 24, weeklyLimit: Double? = 120,
        unit: String = String(localized: "unit.g"), now: Date = .now, calendar: Calendar = .current
    ) -> WidgetSummary {
        let today = calendar.startOfDay(for: now)
        let lastDrink = grams.firstIndex { $0 > 0 } ?? grams.count

        func start(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today).map(calendar.startOfDay(for:)) ?? today
        }
        /// Of the day that is `offset` days after today.
        func amount(_ offset: Int) -> Double { grams.indices.contains(-offset) ? grams[-offset] : 0 }
        func text(_ value: Double) -> String { String(format: "%.1f", value) + " " + unit }

        func day(_ offset: Int) -> Day {
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: start(offset))?.start ?? start(offset)
            let first = calendar.dateComponents([.day], from: today, to: weekStart).day ?? offset
            let week = first..<(first + 7)
            let top = max(week.map(amount).max() ?? 0, dailyLimit ?? 0, 1)
            let sevenDays = (offset - 6...offset).map(amount).reduce(0, +)
            return Day(
                start: start(offset), end: start(offset + 1),
                today: Amount(text: text(amount(offset)), limitText: dailyLimit.map(text),
                              fraction: dailyLimit.map { amount(offset) / $0 }),
                sevenDays: Amount(text: text(sevenDays), limitText: weeklyLimit.map(text),
                                  fraction: weeklyLimit.map { sevenDays / $0 }),
                week: week.map { index in
                    let weekday = calendar.component(.weekday, from: start(index))
                    return Bar(label: calendar.veryShortStandaloneWeekdaySymbols[weekday - 1],
                               height: amount(index) / top, fraction: dailyLimit.map { amount(index) / $0 },
                               hasAlcohol: amount(index) > 0, isFuture: index > offset)
                },
                limitHeight: dailyLimit.map { $0 / top },
                // Finished days only, as in the app: today does not count yet.
                streakDays: max(0, offset + lastDrink - 1),
                alcoholFreeDaysThisMonth: 12
            )
        }
        return WidgetSummary(version: currentVersion, days: (0..<dayCount).map(day))
    }
}
