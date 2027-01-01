import Foundation

/// Fills the widget's summary with the numbers of the Today screen: every value comes from
/// `DashboardViewModel`, so the widget and the app cannot differ.
@MainActor enum WidgetSummaryBuilder {
    /// A day needs at most the month, the week and the seven days before it, so 31 days back. The rest is reserve.
    private static let daysBack = 45

    static func summary(events: [ConsumptionEvent], profile: UserProfile?, now: Date, calendar: Calendar) -> WidgetSummary {
        let vm = DashboardViewModel()
        vm.events = relevant(events, now: now, calendar: calendar)
        vm.profile = profile
        vm.calendar = calendar

        let today = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: WidgetSummary.dayCount, to: today) ?? today
        let starts = calendar.days(in: today...end)
        let days = vm.reusingDailySums {
            zip(starts, starts.dropFirst()).map { start, next in
                vm.now = start == today ? now : start
                return day(from: start, to: next, vm)
            }
        }
        return WidgetSummary(version: WidgetSummary.currentVersion, days: days)
    }

    /// The drinks that can change a value of the 30 days, in their order. The view model walks all its
    /// drinks several times per day. Of the old ones, only two groups matter: the earliest (they set the
    /// first counted day) and the last with alcohol (they end the streak). `zoneMargin`, because a drink
    /// logged later in another zone can have the earlier day.
    static func relevant(_ events: [ConsumptionEvent], now: Date, calendar: Calendar) -> [ConsumptionEvent] {
        let today = calendar.startOfDay(for: now)
        let recent = calendar.date(byAdding: .day, value: -daysBack, to: today) ?? .distantPast
        let dates = events.map(\.consumptionDate)
        guard let earliest = dates.min() else { return [] }

        var lastAlcohol = Date.distantPast
        for (event, date) in zip(events, dates) where date < recent && date > lastAlcohol && event.pureAlcoholGrams > 0 {
            lastAlcohol = date
        }
        let firstDays = ...(earliest + Calendar.zoneMargin)
        let lastAlcoholDays = (lastAlcohol - Calendar.zoneMargin)...lastAlcohol
        return zip(events, dates)
            .filter { $1 >= recent || firstDays.contains($1) || lastAlcoholDays.contains($1) }
            .map(\.0)
    }

    private static func day(from start: Date, to end: Date, _ vm: DashboardViewModel) -> WidgetSummary.Day {
        let limit = vm.effectiveDailyLimitGrams
        let top = vm.weekChartMax
        let weekdays = vm.calendar.veryShortStandaloneWeekdaySymbols
        return WidgetSummary.Day(
            start: start,
            end: end,
            today: amount(vm.todayGrams, limit: limit, vm),
            sevenDays: amount(vm.sevenDayGrams, limit: vm.weeklyLimitGrams, vm),
            week: vm.weekBarData.map { bar in
                WidgetSummary.Bar(
                    label: weekdays[vm.calendar.component(.weekday, from: bar.day) - 1],
                    height: finite(bar.grams / top),
                    fraction: fraction(bar.grams, limit: limit, vm),
                    hasAlcohol: bar.grams > 0,
                    isFuture: bar.isFuture
                )
            },
            limitHeight: limit.map { finite($0 / top) },
            streakDays: vm.currentStreakDays,
            alcoholFreeDaysThisMonth: vm.soberDaysThisMonth
        )
    }

    private static func amount(_ grams: Double, limit: Double?, _ vm: DashboardViewModel) -> WidgetSummary.Amount {
        WidgetSummary.Amount(text: vm.formattedAlcohol(grams), limitText: limit.map(vm.formattedAlcohol),
                             fraction: fraction(grams, limit: limit, vm))
    }

    /// From the amount that was already read: `todayPct` and `weeklyPct` would sum the drinks again.
    private static func fraction(_ grams: Double, limit: Double?, _ vm: DashboardViewModel) -> Double? {
        limit.map { finite(vm.fraction(consumedGrams: grams, limitGrams: $0)) }
    }

    /// `JSONEncoder` throws for infinity and NaN, so one such number would block the whole summary. 0 is a
    /// deliberate choice: an amount that is not finite counts as 0 in `alcoholGrams(density:)`, too.
    private static func finite(_ value: Double) -> Double { value.isFinite ? value : 0 }
}
