import Foundation

struct WeekBarEntry: Identifiable {
    var id: Date { day }
    let day: Date
    let label: String
    let grams: Double
    let isToday: Bool
    let isFuture: Bool
}

@Observable @MainActor final class DashboardViewModel {
    var events: [ConsumptionEvent] = []
    /// Nil also for a profile that was deleted in the meantime: the view sets the new value after
    /// the render that follows the delete.
    var profile: UserProfile? {
        get { storedProfile.ifNotRemoved }
        set { storedProfile = newValue }
    }
    private var storedProfile: UserProfile?
    var now: Date = .now
    var calendar: Calendar = .current

    // MARK: - Guideline limits

    /// Everything that compares with a limit is nil without a profile (15 D-16): absent, not zero,
    /// so no view can compare an amount with a limit nobody chose.
    private var limits: GuidelineLimits? {
        profile.map { $0.guidelineChoice.effectiveLimits(weeklyGoalGrams: $0.weeklyGoalGrams, for: $0.biologicalSex) }
    }

    var dailyLimitGrams: Double? { limits?.dailyGrams }
    var weeklyLimitGrams: Double? { limits?.weeklyGrams }
    var thirtyDayLimitGrams: Double? { weeklyLimitGrams.map { $0 * 30 / 7 } }
    var effectiveDailyLimitGrams: Double? { limits?.effectiveDailyGrams }
    var limitRuleCaption: String? { dailyLimitGrams.map(LimitRuleCaption.text(dailyLimitGrams:)) }

    var modeDensity: Double { display.density }

    func fraction(consumedGrams: Double, limitGrams: Double) -> Double {
        guard limitGrams > 0 else { return 0 }
        return consumedGrams / limitGrams
    }

    func riskLevel(consumedGrams: Double, limitGrams: Double) -> RiskLevel {
        RiskLevel.from(pct: fraction(consumedGrams: consumedGrams, limitGrams: limitGrams))
    }

    var todayPct: Double? {
        effectiveDailyLimitGrams.map { fraction(consumedGrams: todayGrams, limitGrams: $0) }
    }

    var todayRiskLevel: RiskLevel? { todayPct.map(RiskLevel.from(pct:)) }

    // MARK: - Today

    var todayGrams: Double {
        let today = calendar.startOfDay(for: now)
        return grams(onDays: today...today)
    }

    /// The drinks whose own day (plan 0055) is in `days`. The instant is checked first, because it
    /// rejects the many old drinks without deriving their day.
    private func drinks(onDays days: ClosedRange<Date>) -> [ConsumptionEvent] {
        let earliest = days.lowerBound - Calendar.zoneMargin
        return events.filter { $0.consumptionDate >= earliest && days.contains($0.day(in: calendar)) }
    }

    private func grams(onDays days: ClosedRange<Date>) -> Double {
        drinks(onDays: days).reduce(0) { $0 + $1.alcoholGrams(density: modeDensity) }
    }

    /// Exactly `count` days that end at the last day: today, or the day of a drink dated tomorrow, which
    /// counts at once, unlike in Today.
    private func rollingGrams(days count: Int) -> Double {
        let end = lastDay
        // Where DST skips midnight, the last day starts at 01:00, and so would the first day.
        guard let start = calendar.date(byAdding: .day, value: 1 - count, to: end).map(calendar.startOfDay(for:)) else { return 0 }
        return grams(onDays: start...end)
    }

    /// The start of the last day. Only recent drinks can move it, so the days of old ones are not derived.
    private var lastDay: Date {
        let earliest = calendar.startOfDay(for: now) - Calendar.zoneMargin
        let recentDays = events.filter { $0.consumptionDate >= earliest }.map { $0.day(in: calendar) }
        return calendar.startOfDay(for: calendar.lastDay(now: now, drinkDays: recentDays))
    }

    func physicalGrams(_ modeMass: Double) -> Double {
        modeMass * AlcoholUnit.physicalDensityGramsPerMl / modeDensity
    }

    var todayCaloriesKcal: Int { Int(saturating: physicalGrams(todayGrams) * AlcoholUnit.kcalPerGram) }

    /// Logs, not portions. A 0 % drink is not counted, as in Your Drinks (plan 0054, D0054-1).
    var todayDrinkCount: Int {
        let today = calendar.startOfDay(for: now)
        return drinks(onDays: today...today).count { LowAlcoholChoice(abv: $0.abv) != .zero }
    }

    // MARK: - 30 days

    var thirtyDayGrams: Double { rollingGrams(days: 30) }

    // MARK: - Weekly

    var sevenDayGrams: Double { rollingGrams(days: 7) }

    private var weekInterval: DateInterval? {
        calendar.dateInterval(of: .weekOfYear, for: calendar.startOfDay(for: now))
    }

    /// Counts a drink dated tomorrow (plan 0055) at once when that day is in this week, unlike `weekBarData`,
    /// whose bar stays empty until the day starts.
    var weeklyGrams: Double {
        guard let interval = weekInterval else { return 0 }
        // The end is the first day of the next week.
        return grams(onDays: interval.start...interval.end.addingTimeInterval(-1))
    }

    var weeklyPct: Double? {
        weeklyLimitGrams.map { fraction(consumedGrams: sevenDayGrams, limitGrams: $0) }
    }

    var riskLevel: RiskLevel? { weeklyPct.map(RiskLevel.from(pct:)) }

    // MARK: - Week bar chart

    var weekBarData: [WeekBarEntry] {
        guard let interval = weekInterval else { return [] }
        let formatter = DateFormatter()
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEE")
        let today = calendar.startOfDay(for: now)
        let gramsByDay = gramsByDay

        return (0..<7).compactMap { offset -> WeekBarEntry? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: interval.start) else { return nil }
            let dayStart = calendar.startOfDay(for: day)

            let isFuture = dayStart > today
            let isToday = calendar.isDate(dayStart, inSameDayAs: today)
            // A drink dated tomorrow shows when its day starts (plan 0055, Q4).
            let grams = isFuture ? 0 : gramsByDay[dayStart] ?? 0

            return WeekBarEntry(day: dayStart, label: formatter.string(from: dayStart),
                                grams: grams, isToday: isToday, isFuture: isFuture)
        }
    }

    // MARK: - Streaks (shared AlcoholFreeDayRule, plan 0050)

    /// Alcohol-free days in a row ending yesterday, bounded by the first log; 0 once today has
    /// alcohol.
    var currentStreakDays: Int {
        let grams = gramsByDay
        return alcoholFreeDayRule.currentAlcoholFreeStreak { grams[$0] ?? 0 }
    }

    /// Line under a streak of 0; nil once there is a streak. Today can still become the first day of a
    /// streak until it has alcohol, so only then does the text point to tomorrow.
    var streakDetail: String? {
        guard currentStreakDays == 0 else { return nil }
        return todayGrams > 0
            ? String(localized: "dashboard.streak.zeroState")
            : String(localized: "dashboard.streak.zeroState.todayOpen")
    }

    /// Alcohol-free days of the current month so far: from the first log, finished days only.
    var soberDaysThisMonthDates: [Date] {
        guard let monthStart = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        let grams = gramsByDay
        return alcoholFreeDayRule.alcoholFreeDates(in: calendar.days(in: monthStart...now)) { grams[$0] ?? 0 }
    }

    private var alcoholFreeDayRule: AlcoholFreeDayRule {
        AlcoholFreeDayRule(firstEventDate: firstDay, now: now, calendar: calendar)
    }

    private var firstDay: Date? {
        if let reusedDailySums { return reusedDailySums.firstDay }
        return events.map { $0.day(in: calendar) }.min()
    }

    /// Display-unit grams per own day of the drinks, built once per access.
    private var gramsByDay: [Date: Double] {
        if let reusedDailySums { return reusedDailySums.gramsByDay }
        let density = modeDensity
        var map: [Date: Double] = [:]
        for event in events {
            map[event.day(in: calendar), default: 0] += event.alcoholGrams(density: density)
        }
        return map
    }

    var soberDaysThisMonth: Int { soberDaysThisMonthDates.count }

    /// Set only while `reusingDailySums` runs.
    @ObservationIgnored private var reusedDailySums: (gramsByDay: [Date: Double], firstDay: Date?)?

    /// Runs `work` with the daily sums and the first day built once. Only `now` may change in it: the sums
    /// do not follow a change of the drinks, the profile or the calendar. They end with `work`, because an
    /// edit changes a drink in place, which a lasting cache would not see.
    func reusingDailySums<Result>(_ work: () -> Result) -> Result {
        reusedDailySums = (gramsByDay, firstDay)
        defer { reusedDailySums = nil }
        return work()
    }

    // MARK: - Display helpers

    private var display: AlcoholDisplay { AlcoholDisplay(profile: profile) }

    var alcoholUnit: AlcoholUnit { display.unit }
    var guidelineChoice: GuidelineChoice? { profile?.guidelineChoice }

    var guidelineDisplayName: String? { guidelineChoice?.displayName }

    /// `date · guideline` (D0046-1); the date only without a profile.
    var subtitle: String {
        let date = now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).inZone(of: calendar))
        return [date, guidelineDisplayName].compactMap(\.self).joined(separator: " · ")
    }

    /// Top of the This Week scale: the highest day, and at least the limit when there is one. With
    /// neither it is 1, so that the chart keeps a valid scale.
    var weekChartMax: Double {
        let top = max(weekBarData.map(\.grams).max() ?? 0, effectiveDailyLimitGrams ?? 0)
        return top > 0 ? top : 1
    }

    var unitLabel: String { display.unitLabel }

    /// The hero's heading names the display unit, picked the way `AlcoholUnit.unitLabel(for:)`
    /// picks its abbreviation.
    var heroEyebrow: String {
        switch alcoholUnit {
        case .grams:
            return String(localized: "dashboard.hero.eyebrow")
        case .standardDrinks:
            return display.guideline == .uk
                ? String(localized: "dashboard.hero.eyebrow.units")
                : String(localized: "dashboard.hero.eyebrow.standardDrinks")
        }
    }

    func formattedAlcohol(_ grams: Double) -> String {
        "\(display.formattedValue(grams)) \(unitLabel)"
    }

    func formattedNumber(_ grams: Double) -> String {
        display.formattedValue(grams)
    }
}
