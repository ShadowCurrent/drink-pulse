import Foundation
import Testing
@testable import drinkpulse

struct DrinkTypesByMonthTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func byMonth(_ mode: DrinkTypesByMonth.Mode, _ drinks: [LoggedDrink], from start: Date,
                         to end: Date = Fixture.day(2026, 12, 18)) -> DrinkTypesByMonth? {
        DrinkTypesByMonth(drinks: drinks, window: start...end, today: Fixture.day(2026, 12, 18), mode: mode,
                          calendar: Fixture.calendar)
    }

    private func month(_ date: Date) -> Int { Fixture.calendar.component(.month, from: date) }

    @Test func year_hasTwelveSlots_withPortionsPerType() throws {
        let result = try #require(byMonth(.year, Fixture.november + Fixture.december, from: Fixture.day(2026, 11, 7)))
        try #require(result.months.count == 12)
        #expect(result.months.map { month($0.start) } == Array(1...12))
        #expect(!result.isAverage)
        #expect(result.months[10].count(of: .beerCider) == 8)
        #expect(result.months[10].count(of: .wine) == 4)
        #expect(result.months[11].count(of: .beerCider) == 4)
        #expect(result.months[11].count(of: .spirits) == 1)
        #expect(result.months[0].count(of: .beerCider) == 0)
    }

    @Test func year_marksMonthsAfterTodayAsFuture() throws {
        let result = try #require(DrinkTypesByMonth(
            drinks: [], window: Fixture.day(2026, 1, 1)...Fixture.day(2026, 3, 10), today: Fixture.day(2026, 3, 10),
            mode: .year, calendar: Fixture.calendar))
        #expect(result.months.map(\.isFuture) == Array(repeating: false, count: 3) + Array(repeating: true, count: 9))
    }

    @Test func oneMonthOfData_isHidden() {
        #expect(byMonth(.year, Fixture.december, from: Fixture.day(2026, 12, 1)) == nil)
        #expect(byMonth(.allTime, Fixture.december, from: Fixture.day(2026, 12, 1)) == nil)
    }

    @Test func allTime_shortHistory_showsConcreteMonths() throws {
        // 15 December 2025 to 18 December 2026: no full December yet, so 13 concrete months.
        let drinks = [Fixture.lager(Fixture.date(2025, 12, 15), 2)] + Fixture.december
        let result = try #require(byMonth(.allTime, drinks, from: Fixture.day(2025, 12, 15)))
        #expect(!result.isAverage)
        #expect(result.months.count == 13)
        #expect(result.months.first?.count(of: .beerCider) == 2)
        #expect(result.months.last?.count(of: .beerCider) == 4)
    }

    @Test func allTime_everyMonthCoveredByAFullMonth_showsTheAverageMonth() throws {
        // Full months: June 2025 to November 2026. July: 20 and 26 beers, so 23 on average.
        let drinks = [Fixture.lager(Fixture.date(2025, 7, 10), 20), Fixture.lager(Fixture.date(2026, 7, 10), 26),
                      Fixture.redWine(Fixture.date(2026, 1, 5), 3)] + Fixture.december
        let result = try #require(byMonth(.allTime, drinks, from: Fixture.day(2025, 6, 1)))
        try #require(result.months.count == 12)
        #expect(result.isAverage)
        #expect(result.months.map { month($0.start) } == Array(1...12))
        #expect(result.months[6].count(of: .beerCider) == 23)
        #expect(result.months[0].count(of: .wine) == 3, "one January only")
        #expect(result.months[11].count(of: .beerCider) == 0, "the running December does not count")
    }

    @Test func allTime_partialFirstMonth_doesNotCountInTheAverage() throws {
        // First log 10 July 2025: that July is partial, only July 2026 counts.
        let drinks = [Fixture.lager(Fixture.date(2025, 7, 10), 20), Fixture.lager(Fixture.date(2026, 7, 10), 26)]
        let result = try #require(byMonth(.allTime, drinks, from: Fixture.day(2025, 7, 10)))
        try #require(result.months.count == 12)
        #expect(result.isAverage)
        #expect(result.months[6].count(of: .beerCider) == 26)
    }

    @Test func year_leapDay_belongsToFebruary() throws {
        let result = try #require(DrinkTypesByMonth(
            drinks: [Fixture.lager(Fixture.date(2028, 2, 29, 23, 59))],
            window: Fixture.day(2028, 1, 1)...Fixture.day(2028, 12, 31), today: Fixture.day(2029, 5, 1), mode: .year,
            calendar: Fixture.calendar))
        try #require(result.months.count == 12)
        #expect(result.months[1].count(of: .beerCider) == 1)
        #expect(result.months.allSatisfy { !$0.isFuture })
    }

    @Test func allTime_onTheFirstOfAMonth_includesTheNewMonth() throws {
        let today = Fixture.day(2026, 12, 1)
        let result = try #require(DrinkTypesByMonth(
            drinks: Fixture.november + [Fixture.lager(Fixture.date(2026, 12, 1))],
            window: Fixture.day(2026, 11, 7)...today, today: today, mode: .allTime, calendar: Fixture.calendar))
        #expect(result.months.map { month($0.start) } == [11, 12])
        #expect(result.months.last?.count(of: .beerCider) == 1)
    }
}
