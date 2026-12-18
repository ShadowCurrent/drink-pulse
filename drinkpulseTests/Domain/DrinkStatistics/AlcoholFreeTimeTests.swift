import Foundation
import Testing
@testable import drinkpulse

struct AlcoholFreeTimeTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func time(first: Date, grams: [Date: Double], from: Date, to: Date,
                      now: Date = Fixture.now) -> AlcoholFreeTime? {
        AlcoholFreeTime(rule: AlcoholFreeDayRule(firstEventDate: first, now: now, calendar: Fixture.calendar),
                        days: Fixture.calendar.days(in: from...to), grams: { grams[$0] ?? 0 })
    }

    private var december: [Date: Double] {
        Dictionary(Fixture.december.map { ($0.day, $0.pureMl) }, uniquingKeysWith: +)
    }

    @Test func workedExample_is12Of18Days() throws {
        let result = try #require(time(first: Fixture.date(2026, 11, 7), grams: december,
                                       from: Fixture.day(2026, 12, 1), to: Fixture.day(2026, 12, 31)))
        #expect(result.free == 12)
        #expect(result.counted == 18)
    }

    @Test func todayWithoutAlcohol_isNotCountedYet() throws {
        var grams = december
        grams[Fixture.day(2026, 12, 18)] = nil
        let result = try #require(time(first: Fixture.date(2026, 11, 7), grams: grams,
                                       from: Fixture.day(2026, 12, 1), to: Fixture.day(2026, 12, 31)))
        #expect(result.free == 12)
        #expect(result.counted == 17)
    }

    @Test(arguments: [(15, 0), (16, 1), (45, 1), (46, 2), (243, 8)])
    func months_areRoundedFromTheAverageMonth(free: Int, months: Int) throws {
        let first = Fixture.day(2025, 1, 1)
        let last = try #require(Fixture.calendar.date(byAdding: .day, value: free, to: first))
        let result = try #require(time(first: first, grams: [first: 10], from: first, to: last))
        #expect(result.free == free)
        #expect(result.months == months)
    }

    @Test func noCountedDay_isHidden() {
        #expect(time(first: Fixture.date(2026, 12, 18), grams: [:], from: Fixture.day(2026, 12, 18),
                     to: Fixture.day(2026, 12, 18)) == nil)
    }
}
