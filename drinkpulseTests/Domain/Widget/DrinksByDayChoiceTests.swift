import Foundation
import Testing
@testable import drinkpulse

struct DrinksByDayChoiceTests {
    private typealias Period = DrinksByDayChoice.Period
    private typealias Days = DrinksByDayChoice.Days
    private typealias Fixture = DrinkStatisticsFixture

    private static let warsaw = TestZone.calendar("Europe/Warsaw")

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        TestZone.date("Europe/Warsaw", year, month, day, 0)
    }

    // MARK: - Days

    /// 14 December 2026 is a Monday.
    @Test(arguments: [1, 2, 7]) func days_areFridayToSunday_andMondayToThursday(firstWeekday: Int) {
        let calendar = TestZone.calendar("Europe/Warsaw", firstWeekday: firstWeekday)
        let week = (14...20).map { Self.day(2026, 12, $0) }
        #expect(week.map { Days.weekends.contains($0, in: calendar) } == [false, false, false, false, true, true, true])
        #expect(week.map { Days.mondayToThursday.contains($0, in: calendar) } == [true, true, true, true, false, false, false])
        #expect(week.allSatisfy { Days.everyDay.contains($0, in: calendar) })
    }

    /// `WeekendShare` keeps its days to itself. Its share is 1 for a drink on one of them and 0 for another.
    @Test func weekends_areTheDaysOfWeekendShare() throws {
        let calendar = Fixture.calendar
        let window = Fixture.day(2026, 12, 7)...Fixture.day(2026, 12, 20)
        for day in calendar.days(in: window) {
            let share = try #require(WeekendShare(drinks: [Fixture.lager(day)], window: window, calendar: calendar))
            #expect(Days.weekends.contains(day, in: calendar) == (share.share == 1))
            #expect(Days.mondayToThursday.contains(day, in: calendar) == (share.share == 0))
        }
    }

    // MARK: - Periods

    private func window(_ period: Period, now: Date, drinkDays: [Date] = []) -> ClosedRange<Date>? {
        period.window(now: now, drinkDays: drinkDays, calendar: Self.warsaw)
    }

    @Test func periods_startOnTheirFirstDay_andEndToday() {
        let now = TestZone.date("Europe/Warsaw", 2026, 12, 18, 20)
        let today = Self.day(2026, 12, 18)
        #expect(window(.thisMonth, now: now) == Self.day(2026, 12, 1)...today)
        #expect(window(.last30Days, now: now) == Self.day(2026, 11, 19)...today)
        #expect(window(.last90Days, now: now) == Self.day(2026, 9, 20)...today)
        #expect(window(.thisYear, now: now) == Self.day(2026, 1, 1)...today)
    }

    @Test(arguments: [(DrinksByDayChoice.Period.last30Days, 30), (.last90Days, 90)])
    func rollingPeriods_haveTheirNumberOfDays_whenTheClocksChange(period: DrinksByDayChoice.Period, count: Int) throws {
        // The clocks change on 28 March and 31 October 2027.
        for now in [TestZone.date("Europe/Warsaw", 2027, 4, 10, 0), TestZone.date("Europe/Warsaw", 2027, 11, 10, 23)] {
            #expect(Self.warsaw.days(in: try #require(window(period, now: now))).count == count)
        }
    }

    @Test func aPeriod_onItsFirstDay_isThisDay() {
        let now = TestZone.date("Europe/Warsaw", 2027, 1, 1, 0)
        let today = Self.day(2027, 1, 1)
        #expect(window(.thisMonth, now: now) == today...today)
        #expect(window(.thisYear, now: now) == today...today)
    }

    // MARK: - The end, as in Your Drinks

    @Test func theEnd_isTheLastDayWithADrink_atMostTwoDaysAhead() {
        let now = TestZone.date("Europe/Warsaw", 2026, 12, 18, 20)
        let days = [Self.day(2026, 12, 19), Self.day(2026, 12, 21), Self.day(2030, 1, 1)]
        for period in Period.allCases {
            #expect(window(period, now: now, drinkDays: days)?.upperBound == Self.day(2026, 12, 19))
        }
    }

    /// A drink of tomorrow belongs to the next month and the next year.
    @Test func theMonthAndTheYear_endOnTheirLastDay() {
        let now = TestZone.date("Europe/Warsaw", 2026, 12, 31, 20)
        let tomorrow = Self.day(2027, 1, 1)
        #expect(window(.thisMonth, now: now, drinkDays: [tomorrow])?.upperBound == Self.day(2026, 12, 31))
        #expect(window(.thisYear, now: now, drinkDays: [tomorrow])?.upperBound == Self.day(2026, 12, 31))
        #expect(window(.last30Days, now: now, drinkDays: [tomorrow])?.upperBound == tomorrow)
    }

    @Test func firstDay_isTheStartOfTheWindow() {
        let now = TestZone.date("Europe/Warsaw", 2026, 12, 18, 20)
        for period in Period.allCases {
            #expect(period.firstDay(now: now, calendar: Self.warsaw) == window(period, now: now)?.lowerBound)
        }
    }
}
