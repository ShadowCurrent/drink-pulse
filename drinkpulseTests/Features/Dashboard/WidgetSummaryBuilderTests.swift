import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Grams mode, DE male: 24 g a day and 120 g a week. "Today" is Wednesday 16 December 2026 in Warsaw
/// unless a test says otherwise.
@MainActor
struct WidgetSummaryBuilderTests {
    static let zone = "Europe/Warsaw"
    let container: ModelContainer
    let calendar = TestZone.calendar(zone)
    let now = TestZone.date(zone, 2026, 12, 16, 15)

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    func profile(_ guideline: GuidelineChoice = .de, unit: AlcoholUnit = .grams, goal: Double = 100) -> UserProfile {
        let profile = UserProfile(guidelineChoice: guideline, weeklyGoalGrams: goal, alcoholUnit: unit)
        container.mainContext.insert(profile)
        return profile
    }

    func drink(at date: Date, grams: Double, zone: String = zone) -> ConsumptionEvent {
        let event = ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: grams / (500 * 0.789),
                                     category: .beer, icon: "🍺", timeZoneIdentifier: zone)
        container.mainContext.insert(event)
        return event
    }

    /// A drink at 20:00 of the day that is `daysAgo` days before `now`; negative for a later day.
    func drink(daysAgo: Int, grams: Double) throws -> ConsumptionEvent {
        let day = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)))
        return drink(at: day.addingTimeInterval(20 * 3600), grams: grams)
    }

    func summary(_ events: [ConsumptionEvent], _ profile: UserProfile?) -> WidgetSummary {
        WidgetSummaryBuilder.summary(events: events, profile: profile, now: now, calendar: calendar)
    }

    /// Compares every day with a fresh view model that has ALL drinks, at the first and at the last
    /// second of the day (at `now` for the first day).
    func expectTodayScreen(_ summary: WidgetSummary, events: [ConsumptionEvent], profile: UserProfile?,
                           now: Date, calendar: Calendar, _ location: SourceLocation = #_sourceLocation) {
        #expect(summary.days.count == WidgetSummary.dayCount, sourceLocation: location)
        for (index, day) in summary.days.enumerated() {
            for moment in [index == 0 ? now : day.start, day.end - 1] {
                let vm = DashboardViewModel()
                vm.events = events
                vm.profile = profile
                vm.calendar = calendar
                vm.now = moment
                let hint: Comment = "day \(index)"
                #expect(day.start == calendar.startOfDay(for: moment), hint, sourceLocation: location)
                #expect(day.today == WidgetSummary.Amount(
                    text: vm.formattedAlcohol(vm.todayGrams),
                    limitText: vm.effectiveDailyLimitGrams.map(vm.formattedAlcohol), fraction: vm.todayPct
                ), hint, sourceLocation: location)
                #expect(day.sevenDays == WidgetSummary.Amount(
                    text: vm.formattedAlcohol(vm.sevenDayGrams),
                    limitText: vm.weeklyLimitGrams.map(vm.formattedAlcohol), fraction: vm.weeklyPct
                ), hint, sourceLocation: location)
                let limit = vm.effectiveDailyLimitGrams
                let bars = vm.weekBarData.map { bar in
                    WidgetSummary.Bar(label: String(bar.label.prefix(1)), height: bar.grams / vm.weekChartMax,
                                      fraction: limit.map { bar.grams / $0 }, hasAlcohol: bar.grams > 0,
                                      isFuture: bar.isFuture)
                }
                #expect(day.week == bars, hint, sourceLocation: location)
                #expect(day.limitHeight == limit.map { $0 / vm.weekChartMax }, hint, sourceLocation: location)
                #expect(day.streakDays == vm.currentStreakDays, hint, sourceLocation: location)
                #expect(day.alcoholFreeDaysThisMonth == vm.soberDaysThisMonth, hint, sourceLocation: location)
            }
        }
    }

    // MARK: - The days

    @Test func summary_hasThirtyConsecutiveDays() throws {
        let summary = summary([], nil)
        #expect(summary.version == WidgetSummary.currentVersion)
        #expect(summary.days.count == 30)
        #expect(summary.days.first?.start == TestZone.date(Self.zone, 2026, 12, 16, 0))
        #expect(summary.days.last?.end == TestZone.date(Self.zone, 2027, 1, 15, 0))
        for (day, next) in zip(summary.days, summary.days.dropFirst()) { #expect(day.end == next.start) }
        #expect(summary.days.allSatisfy { $0.week.count == 7 })
    }

    /// Drinks dated later (the clock was set back) keep the last days different from each other too.
    @Test func summary_everyDay_matchesTheTodayScreen() throws {
        let events = try [(-22, 31.0), (-12, 9), (-1, 12), (0, 7.5), (0, 20), (1, 33), (3, 5), (5, 48), (6, 11),
                          (10, 20), (20, 16), (40, 24), (100, 0)].map { try drink(daysAgo: $0.0, grams: $0.1) }
        let profile = profile()
        let summary = summary(events, profile)
        expectTodayScreen(summary, events: events, profile: profile, now: now, calendar: calendar)
        // The comparison is worth something only while the days differ.
        #expect(Set(summary.days.map(\.today.text)).count == 5)
        #expect(Set(summary.days.map(\.sevenDays.text)).count == 8)
        #expect(Set(summary.days.map(\.streakDays)).count > 8)
        #expect(Set(summary.days.map(\.alcoholFreeDaysThisMonth)).count > 10)
    }

    // MARK: - What changes from day to day

    @Test func summary_dayAfterADrink_startsAtZero() throws {
        let days = summary([try drink(daysAgo: 0, grams: 20)], profile()).days
        #expect(days[0].today.text == "20.0 g")
        #expect(days[0].today.limitText == "24.0 g")
        #expect(days[1].today.text == "0.0 g")
        #expect(days[1].today.fraction == 0)
        #expect(days[1].streakDays == 0)
        #expect(days[2].streakDays == 1)
    }

    @Test func summary_drinkLeavesTheSevenDays() throws {
        let days = summary([try drink(daysAgo: 0, grams: 20)], profile()).days
        #expect(days[6].sevenDays.text == "20.0 g")
        #expect(days[6].sevenDays.limitText == "120.0 g")
        #expect(days[7].sevenDays.text == "0.0 g")
    }

    /// 21 December is a Monday.
    @Test func summary_newWeek_hasEmptyBars() throws {
        let days = summary([try drink(daysAgo: 0, grams: 48)], profile()).days
        #expect(days[4].week.map(\.label) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(days[4].week.map(\.hasAlcohol) == [false, false, true, false, false, false, false])
        #expect(days[4].week[2].height == 1)
        #expect(days[4].limitHeight.map { abs($0 - 0.5) < 1e-9 } == true)
        #expect(days[5].week.allSatisfy { !$0.hasAlcohol && $0.height == 0 && $0.fraction == 0 })
        #expect(days[5].week.map(\.isFuture) == [false, true, true, true, true, true, true])
        #expect(days[5].limitHeight == 1)
    }

    /// Day 15 is 31 December and day 16 is 1 January.
    @Test func summary_newMonth_countsTheMonthAgain() throws {
        let days = summary([try drink(daysAgo: 0, grams: 20)], profile()).days
        #expect(days[15].alcoholFreeDaysThisMonth == 14)
        #expect(days[16].alcoholFreeDaysThisMonth == 0)
        #expect(days[17].alcoholFreeDaysThisMonth == 1)
        #expect(days[17].streakDays == 16)
    }

    // MARK: - Profile, units and limits

    @Test func summary_withoutProfile_hasNoLimits() throws {
        let events = [try drink(daysAgo: 0, grams: 20)]
        let summary = summary(events, nil)
        #expect(summary.days[0].today == .init(text: "20.0 g", limitText: nil, fraction: nil))
        #expect(summary.days[0].sevenDays == .init(text: "20.0 g", limitText: nil, fraction: nil))
        #expect(summary.days.allSatisfy { $0.limitHeight == nil && $0.week.allSatisfy { $0.fraction == nil } })
        #expect(summary.days[0].week[2].height == 1)
        expectTodayScreen(summary, events: events, profile: nil, now: now, calendar: calendar)
    }

    @Test(arguments: [(GuidelineChoice.who, "2.0 std", "2.0 std"), (.uk, "2.5 units", "2.0 units")])
    func summary_standardDrinksAndUKUnits_useTheAppText(guideline: GuidelineChoice, text: String, limit: String) throws {
        let events = [try drink(daysAgo: 0, grams: 20)]
        let profile = profile(guideline, unit: .standardDrinks)
        let summary = summary(events, profile)
        #expect(summary.days[0].today.text == text)
        #expect(summary.days[0].today.limitText == limit)
        expectTodayScreen(summary, events: events, profile: profile, now: now, calendar: calendar)
    }

    @Test func summary_overLimit_keepsTheExactFraction() throws {
        let fraction = try #require(summary([drink(daysAgo: 0, grams: 44)], profile()).days[0].today.fraction)
        #expect(abs(fraction - 44.0 / 24) < 1e-12)
    }

    @Test func summary_withoutDrinks_isZeroEverywhere() {
        let profile = profile()
        let summary = summary([], profile)
        #expect(summary.days.allSatisfy {
            $0.today == .init(text: "0.0 g", limitText: "24.0 g", fraction: 0)
                && $0.sevenDays == .init(text: "0.0 g", limitText: "120.0 g", fraction: 0)
                && $0.week.allSatisfy { !$0.hasAlcohol && $0.height == 0 }
                && $0.limitHeight == 1 && $0.streakDays == 0 && $0.alcoholFreeDaysThisMonth == 0
        })
    }

    // MARK: - Amounts that are not finite

    /// Two amounts that are finite alone and infinite together.
    @Test func summary_ofAnInfiniteSum_canBeEncoded() throws {
        let events = try [drink(daysAgo: 0, grams: 20), drink(daysAgo: 0, grams: 20)]
        for event in events { (event.volumeMl, event.abv) = (.greatestFiniteMagnitude, 1) }
        let summary = summary(events, profile())
        #expect(summary.days[0].today.fraction == 0)
        #expect(summary.days[0].week[2].height == 0)
        #expect(throws: Never.self) { try JSONEncoder().encode(summary) }
    }

    @Test(arguments: [Double.infinity, .nan])
    func summary_ofAGoalThatIsNotFinite_canBeEncoded(goal: Double) throws {
        let summary = summary([try drink(daysAgo: 0, grams: 20)], profile(.custom, goal: goal))
        #expect(summary.days[0].limitHeight == 0)
        #expect(throws: Never.self) { try JSONEncoder().encode(summary) }
    }
}
