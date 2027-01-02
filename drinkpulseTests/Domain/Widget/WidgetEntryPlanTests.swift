import Foundation
import Testing
@testable import drinkpulse

struct WidgetEntryPlanTests {
    private static let zone = "Europe/Warsaw"
    private let calendar = TestZone.calendar(zone)
    private let now = TestZone.date(zone, 2026, 12, 16, 15)
    private var summary: WidgetSummary { .sample(now: now, calendar: calendar) }

    private func plan(_ result: WidgetSummaryFile.ReadResult, at date: Date? = nil) -> WidgetEntryPlan {
        WidgetEntryPlan(result, now: date ?? now)
    }

    @Test func plan_summary_hasOneEntryPerDay_thenOutdated() {
        let plan = plan(.summary(summary))
        #expect(plan.entries.count == 31)
        #expect(plan.entries.dropLast().map(\.content) == summary.days.map(WidgetContent.day))
        #expect(plan.entries.last == .init(date: summary.days[29].end, content: .outdated))
        #expect(plan.retryAfter == nil)
    }

    @Test func plan_summary_firstEntryIsNow_othersAtMidnight() {
        let dates = plan(.summary(summary)).entries.map(\.date)
        #expect(dates.first == now)
        #expect(dates.dropFirst().first == TestZone.date(Self.zone, 2026, 12, 17, 0))
        #expect(Array(dates.dropFirst().dropLast()) == summary.days.dropFirst().map(\.start))
    }

    /// The app was last opened ten days ago.
    @Test func plan_oldSummary_startsWithTheCurrentDay() {
        let later = TestZone.date(Self.zone, 2026, 12, 26, 9)
        let plan = plan(.summary(summary), at: later)
        #expect(plan.entries.count == 21)
        #expect(plan.entries.first == .init(date: later, content: .day(summary.days[10])))
    }

    @Test func plan_finishedSummary_isOutdatedOnly() {
        let end = summary.days[29].end
        #expect(plan(.summary(summary), at: end).entries == [.init(date: end, content: .outdated)])
    }

    @Test func plan_missing_isOutdated_withoutRetry() {
        let plan = plan(.missing)
        #expect(plan.entries == [.init(date: now, content: .outdated)])
        #expect(plan.retryAfter == nil)
    }

    @Test func plan_unreadable_isOutdated_andRetriesIn15Minutes() {
        let plan = plan(.unreadable)
        #expect(plan.entries == [.init(date: now, content: .outdated)])
        #expect(plan.retryAfter == now.addingTimeInterval(15 * 60))
    }

    // MARK: - Lock Screen

    private func lockScreenPlan(_ result: WidgetSummaryFile.ReadResult) -> WidgetEntryPlan {
        WidgetEntryPlan(result, now: now, isOnLockScreen: true)
    }

    private func summary(showsLockScreenAmounts: Bool?) -> WidgetSummary {
        var summary = summary
        summary.showsLockScreenAmounts = showsLockScreenAmounts
        return summary
    }

    @Test(arguments: [false, nil]) func lockScreen_withoutTheSetting_hasNoAmounts(setting: Bool?) {
        let plan = lockScreenPlan(.summary(summary(showsLockScreenAmounts: setting)))
        #expect(plan.entries == [.init(date: now, content: .addDrink)])
        #expect(plan.retryAfter == nil)
    }

    @Test func lockScreen_withTheSetting_isLikeTheHomeScreen() {
        let result = WidgetSummaryFile.ReadResult.summary(summary(showsLockScreenAmounts: true))
        #expect(lockScreenPlan(result) == plan(result))
    }

    @Test func homeScreen_withoutTheSetting_keepsItsAmounts() {
        let plan = plan(.summary(summary(showsLockScreenAmounts: false)))
        #expect(plan.entries.first?.content == summary.days.first.map(WidgetContent.day))
    }

    @Test func lockScreen_unreadable_hasNoAmounts_andRetries() {
        let plan = lockScreenPlan(.unreadable)
        #expect(plan.entries == [.init(date: now, content: .addDrink)])
        #expect(plan.retryAfter == now.addingTimeInterval(15 * 60))
    }

    @Test func lockScreen_missing_asksToOpenTheApp() {
        #expect(lockScreenPlan(.missing).entries == [.init(date: now, content: .outdated)])
    }

    @Test func sample_hasThirtyDays_andLimits() {
        #expect(summary.version == WidgetSummary.currentVersion)
        #expect(summary.days.count == WidgetSummary.dayCount)
        #expect(zip(summary.days, summary.days.dropFirst()).allSatisfy { $0.end == $1.start })
        #expect(summary.days.allSatisfy { day in
            day.week.count == 7 && day.limitHeight != nil && [day.today, day.sevenDays].allSatisfy {
                $0.limitText != nil && $0.fraction != nil
            }
        })
    }

    /// 16 December 2026 is a Wednesday: 33 g on Monday, nothing on Tuesday, 20 g today.
    @Test func sample_firstDay_isConsistent() throws {
        let day = try #require(summary.days.first)
        #expect(day.today.fraction == 20.0 / 24)
        #expect(day.sevenDays.fraction == 65.0 / 120)
        #expect(day.week.map(\.label) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(day.week.map(\.hasAlcohol) == [true, false, true, false, false, false, false])
        #expect(day.week.map(\.isFuture) == [false, false, false, true, true, true, true])
        #expect(day.week[0].height == 1)
        #expect(day.streakDays == 0)
    }

    @Test func sample_withoutLimits_hasNoFraction() throws {
        let day = try #require(WidgetSummary.sample(dailyLimit: nil, weeklyLimit: nil, now: now, calendar: calendar).days.first)
        #expect(day.today.limitText == nil && day.today.fraction == nil && day.limitHeight == nil)
        #expect(day.week.allSatisfy { $0.fraction == nil })
    }

    /// The last drink was five days ago, so four finished days without alcohol.
    @Test func sample_withoutAlcoholToday_hasAStreak() {
        let days = WidgetSummary.sample(grams: [0, 0, 0, 0, 0, 16, 20], now: now, calendar: calendar).days
        #expect(days[0].streakDays == 4)
        #expect(days[1].streakDays == 5)
    }

    /// 24.01 g of 24 g is within the tolerance of `RiskLevel`, as on Today.
    @Test func daysOverLimit_countsTheWeek_withTheToleranceOfRiskLevel() {
        let days = WidgetSummary.sample(grams: [24.01, 0, 33], now: now, calendar: calendar).days
        #expect(days[0].daysOverLimit == 1)
        #expect(WidgetSummary.sample(grams: [0], now: now, calendar: calendar).days[0].daysOverLimit == 0)
    }

    @Test func daysOverLimit_withoutALimit_isNil() {
        #expect(WidgetSummary.sample(dailyLimit: nil, now: now, calendar: calendar).days[0].daysOverLimit == nil)
    }

    @Test(arguments: [(0, "0 days over the daily limit"), (1, "1 day over the daily limit"), (3, "3 days over the daily limit")])
    func weekAccessibilityValue_isInflected(count: Int, expected: String) {
        #expect(String(WidgetSummary.Day.spokenDaysOverLimit(count).characters) == expected)
    }

    @Test(arguments: [(0, "0 days with alcohol"), (1, "1 day with alcohol"), (3, "3 days with alcohol")])
    func weekAccessibilityValue_withoutALimit_isInflected(count: Int, expected: String) {
        #expect(String(WidgetSummary.Day.spokenDaysWithAlcohol(count).characters) == expected)
    }

    /// Two days with alcohol, one of them over 24 g.
    @Test func spokenWeek_comparesWithTheLimit_onlyWhenThereIsOne() {
        func spoken(dailyLimit: Double?) -> String {
            let days = WidgetSummary.sample(grams: [20, 0, 33], dailyLimit: dailyLimit, now: now, calendar: calendar).days
            return String(days[0].spokenWeek.characters)
        }
        #expect(spoken(dailyLimit: 24) == "1 day over the daily limit")
        #expect(spoken(dailyLimit: nil) == "2 days with alcohol")
    }
}
