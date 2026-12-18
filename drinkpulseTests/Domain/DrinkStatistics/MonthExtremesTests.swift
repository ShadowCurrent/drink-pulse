import Foundation
import Testing
@testable import drinkpulse

struct MonthExtremesTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func extremes(_ grams: [(Int, Int, Int, Double)], from: Date,
                          today: Date = Fixture.day(2026, 12, 18), to: Date? = nil) -> MonthExtremes? {
        let byDay = Dictionary(grams.map { (Fixture.day($0.0, $0.1, $0.2), $0.3) }, uniquingKeysWith: +)
        return MonthExtremes(gramsByDay: byDay, window: from...(to ?? today), today: today, calendar: Fixture.calendar)
    }

    @Test func onlyFinishedWholeMonthsCompete() throws {
        let result = try #require(extremes(
            [(2026, 9, 10, 900), (2026, 11, 7, 157.8), (2026, 11, 14, 61.542), (2026, 12, 1, 950)],
            from: Fixture.day(2026, 9, 10)))
        #expect(result.months.map(\.start) == [Fixture.day(2026, 10, 1), Fixture.day(2026, 11, 1)])
        #expect(result.lightest.start == Fixture.day(2026, 10, 1))
        #expect(result.lightest.grams == 0)
        #expect(result.heaviest.start == Fixture.day(2026, 11, 1))
        #expect(abs(result.heaviest.grams - 219.342) < 1e-9)
    }

    @Test func tie_goesToTheNewerMonth() throws {
        // 0.1 + 0.2 and 0.3 are the same amount.
        let result = try #require(extremes(
            [(2026, 8, 1, 0.3), (2026, 9, 1, 0.1), (2026, 9, 2, 0.2), (2026, 10, 1, 5), (2026, 11, 1, 5)],
            from: Fixture.day(2026, 8, 1)))
        #expect(result.lightest.start == Fixture.day(2026, 9, 1))
        #expect(result.heaviest.start == Fixture.day(2026, 11, 1))
    }

    @Test func allMonthsEqual_isHidden() {
        #expect(extremes([(2026, 10, 1, 0.3), (2026, 11, 1, 0.1), (2026, 11, 2, 0.2)],
                         from: Fixture.day(2026, 10, 1)) == nil)
    }

    @Test func oneFinishedMonth_isHidden() {
        #expect(extremes([(2026, 11, 1, 5), (2026, 12, 1, 9)], from: Fixture.day(2026, 11, 1)) == nil)
    }

    @Test func noFinishedMonth_isHidden() {
        #expect(extremes([(2026, 12, 1, 9)], from: Fixture.day(2026, 12, 1)) == nil)
    }

    @Test func pastYear_comparesAllTwelveMonths() throws {
        let result = try #require(extremes([(2025, 3, 31, 40), (2025, 12, 31, 50)], from: Fixture.day(2025, 1, 1),
                                           to: Fixture.day(2025, 12, 31)))
        #expect(result.months.count == 12)
        #expect(result.heaviest.start == Fixture.day(2025, 12, 1))
        #expect(result.lightest.start == Fixture.day(2025, 11, 1))
    }
}
