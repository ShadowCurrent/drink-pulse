import Foundation
import Testing
@testable import drinkpulse

/// Time zones, daylight saving and the drinks that `relevant` leaves out.
extension WidgetSummaryBuilderTests {

    // MARK: - Time zones and daylight saving

    /// New York, Tuesday 22 December 18:00; the drink is from Wednesday 02:00 in Istanbul.
    @Test func summary_drinkDatedTomorrow_countsAsInTheApp() {
        let zone = "America/New_York"
        let now = TestZone.date(zone, 2026, 12, 22, 18)
        let events = [drink(at: TestZone.date("Europe/Istanbul", 2026, 12, 23, 2), grams: 20, zone: "Europe/Istanbul")]
        let profile = profile()
        let summary = WidgetSummaryBuilder.summary(events: events, profile: profile, now: now,
                                                   calendar: TestZone.calendar(zone))
        #expect(summary.days[0].today.text == "0.0 g")
        #expect(summary.days[0].sevenDays.text == "20.0 g")
        #expect(summary.days[0].week.allSatisfy { !$0.hasAlcohol })
        #expect(summary.days[1].today.text == "20.0 g")
        #expect(summary.days[1].week[2].hasAlcohol)
        expectTodayScreen(summary, events: events, profile: profile, now: now, calendar: TestZone.calendar(zone))
    }

    /// Warsaw skips 02:00 on 28 March 2027. Santiago skips midnight on 6 September 2026: that day
    /// starts at 01:00, here also as the first day of the summary.
    @Test(arguments: [("Europe/Warsaw", 2027, 3, 20), ("America/Santiago", 2026, 8, 30), ("America/Santiago", 2026, 9, 6)])
    func summary_acrossSpringDST_hasNoGapAndNoDouble(zone: String, year: Int, month: Int, day: Int) {
        let calendar = TestZone.calendar(zone)
        let now = TestZone.date(zone, year, month, day, 12)
        let events = [drink(at: now, grams: 20, zone: zone),
                      drink(at: TestZone.date(zone, year, month - 1, 25, 20), grams: 30, zone: zone)]
        let profile = profile()
        let summary = WidgetSummaryBuilder.summary(events: events, profile: profile, now: now, calendar: calendar)
        for (day, next) in zip(summary.days, summary.days.dropFirst()) {
            #expect(day.end == next.start)
            #expect(day.end == calendar.startOfDay(for: day.end))
        }
        let hours = summary.days.map { $0.end.timeIntervalSince($0.start) / 3600 }
        #expect(hours.count { $0 == 23 } == 1)
        #expect(hours.count { $0 == 24 } == 29)
        expectTodayScreen(summary, events: events, profile: profile, now: now, calendar: calendar)
    }

    // MARK: - The scope of the daily sums

    /// One scope for the 30 days, as in the builder; only `now` changes in it.
    @Test(arguments: History.allCases)
    func reusingDailySums_givesTheSameValuesAsOutside(history: History) throws {
        let (vm, plain) = (DashboardViewModel(), DashboardViewModel())
        let (events, profile) = (try drinks(of: history), profile())
        for model in [vm, plain] { (model.events, model.profile, model.calendar) = (events, profile, calendar) }
        vm.reusingDailySums {
            for start in calendar.days(in: now...now.addingTimeInterval(29 * 86_400)) {
                for moment in [max(start, now), start + 86_399] {
                    (vm.now, plain.now) = (moment, moment)
                    #expect(vm.weekBarData.map(\.grams) == plain.weekBarData.map(\.grams))
                    #expect(vm.weekChartMax == plain.weekChartMax)
                    #expect(vm.currentStreakDays == plain.currentStreakDays)
                    #expect(vm.soberDaysThisMonthDates == plain.soberDaysThisMonthDates)
                    #expect(vm.todayGrams == plain.todayGrams)
                    #expect(vm.sevenDayGrams == plain.sevenDayGrams)
                }
            }
        }
    }

    // MARK: - relevant

    /// Histories in which a drink from more than 45 days ago decides a value. UTC+14 and UTC-11 are
    /// the zones in which a later drink can have the earlier day.
    enum History: CaseIterable {
        case longHistory, onlyZeroPercent, onlyOneOldDrink, zeroPercentAfterTheLastAlcohol
        case lastAlcoholAtTheBoundary, lastAlcoholJustBeforeTheBoundary
        case boundaryDrinkWithTheNextDay, boundaryDrinkWithTheDayBefore
        case firstDayFromTheSecondDrink, lastAlcoholDayFromTheEarlierDrink
        case oldDrinksAndOneDatedTomorrow
    }

    private func drinks(of history: History) throws -> [ConsumptionEvent] {
        let boundary = TestZone.date(Self.zone, 2026, 11, 1, 0)
        let (east, west) = ("Pacific/Kiritimati", "Pacific/Pago_Pago")
        // 12:00 UTC on 10 October is 11 October in the east; 20 hours later it is still 10 October in the west.
        let noon = TestZone.date("UTC", 2026, 10, 10, 12)
        return switch history {
        case .longHistory:
            try [(400, 0.0), (399, 20), (200, 40), (90, 20), (60, 0), (30, 0), (2, 20), (1, 12), (0, 20)]
                .map { try drink(daysAgo: $0.0, grams: $0.1) }
        case .onlyZeroPercent: try [400, 80, 3].map { try drink(daysAgo: $0, grams: 0) }
        case .onlyOneOldDrink: [try drink(daysAgo: 300, grams: 20)]
        case .zeroPercentAfterTheLastAlcohol:
            try [(120, 20.0), (90, 20), (70, 0), (50, 0), (10, 0)].map { try drink(daysAgo: $0.0, grams: $0.1) }
        case .lastAlcoholAtTheBoundary: [try drink(daysAgo: 90, grams: 20), drink(at: boundary, grams: 20)]
        case .lastAlcoholJustBeforeTheBoundary: [try drink(daysAgo: 90, grams: 20), drink(at: boundary - 1, grams: 20)]
        case .boundaryDrinkWithTheNextDay: [try drink(daysAgo: 90, grams: 20), drink(at: boundary - 1, grams: 20, zone: east)]
        case .boundaryDrinkWithTheDayBefore: [try drink(daysAgo: 90, grams: 20), drink(at: boundary, grams: 20, zone: west)]
        case .firstDayFromTheSecondDrink:
            [drink(at: noon, grams: 0, zone: east), drink(at: noon + 20 * 3600, grams: 0, zone: west)]
        case .lastAlcoholDayFromTheEarlierDrink:
            [try drink(daysAgo: 200, grams: 20), drink(at: noon, grams: 20, zone: east),
             drink(at: noon + 20 * 3600, grams: 20, zone: west)]
        case .oldDrinksAndOneDatedTomorrow:
            try [(200, 0.0), (100, 20), (-1, 20)].map { try drink(daysAgo: $0.0, grams: $0.1) }
        }
    }

    @Test(arguments: History.allCases)
    func relevant_givesTheSameSummaryAsAllDrinks(history: History) throws {
        let events = try drinks(of: history)
        let profile = profile()
        // The app's query is newest first; the result must not depend on it.
        for order in [events, events.reversed()] {
            expectTodayScreen(summary(order, profile), events: order, profile: profile, now: now, calendar: calendar)
        }
    }

    @Test func relevant_keepsTheOrderAndTheDrinksThatDecide() throws {
        let events = try [(400, 0.0), (399, 20), (200, 40), (91, 0), (90, 20), (60, 0), (45, 0), (2, 20)]
            .map { try drink(daysAgo: $0.0, grams: $0.1) }
        let kept = WidgetSummaryBuilder.relevant(events, now: now, calendar: calendar)
        #expect(kept.map(\.uuid) == [0, 1, 3, 4, 6, 7].map { events[$0].uuid })
    }

    @Test func relevant_withoutDrinks_isEmpty() {
        #expect(WidgetSummaryBuilder.relevant([], now: now, calendar: calendar).isEmpty)
    }

    @Test func relevant_dropsOldDrinks() {
        let events = (0..<5000).map { drink(at: now - Double($0) * 5 * 365 * 86_400 / 5000, grams: 20) }
        let kept = WidgetSummaryBuilder.relevant(events, now: now, calendar: calendar)
        #expect(kept.count > 100)
        #expect(kept.count < 400)
    }
}
