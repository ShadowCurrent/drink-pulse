import Foundation
import Testing
@testable import drinkpulse

struct DrinkingHabitsTests {
    private typealias Fixture = DrinkStatisticsFixture

    /// One beer on each of these December 2026 days.
    private func december(_ days: [Int]) -> [LoggedDrink] {
        days.map { Fixture.lager(Fixture.date(2026, 12, $0)) }
    }

    private func habits(_ drinks: [LoggedDrink], _ calendar: Calendar = Fixture.calendar) throws -> DrinkingHabits {
        try #require(DrinkingHabits(drinks: drinks, calendar: calendar))
    }

    @Test func typicalDay_isTheMeanOfDaysWithAlcohol() throws {
        let habits = try habits(Fixture.december)
        #expect(habits.drinkCount == 11)
        #expect(habits.dayCount == 6)
        #expect(abs(habits.drinksPerDay - 11.0 / 6) < 1e-9)
        #expect(abs(habits.pureMlPerDay * 0.789 - 30.705_25) < 1e-6)
    }

    @Test func typicalBreak_isTheMedianOfRealBreaks() throws {
        #expect(try habits(Fixture.december).typicalBreak == .init(days: 5, count: 3))
    }

    @Test func typicalBreak_evenNumberOfBreaks_roundsHalfUp() throws {
        // Breaks of 1 and 2 days: 1.5 reads 2.
        #expect(try habits(december([1, 3, 6])).typicalBreak == .init(days: 2, count: 2))
    }

    @Test func typicalBreak_alcoholEveryDay_isZeroDaysWithNoBreaks() throws {
        #expect(try habits(december(Array(1...18))).typicalBreak == .init(days: 0, count: 0))
    }

    @Test func typicalBreak_28of30Days_countsOnlyTheRealBreaks() throws {
        let days = (1...30).filter { $0 != 10 && $0 != 20 }
        #expect(try habits(december(days)).typicalBreak == .init(days: 1, count: 2))
    }

    @Test func typicalBreak_oneDayWithAlcohol_isUnknown() throws {
        #expect(try habits(december([5])).typicalBreak == nil)
    }

    @Test func typicalBreak_countsCalendarDays_overTheClockChange() throws {
        // 25 October 2026 has 25 hours in Warsaw, 29 March has 23.
        let autumn = [Fixture.lager(Fixture.date(2026, 10, 24)), Fixture.lager(Fixture.date(2026, 10, 26))]
        let spring = [Fixture.lager(Fixture.date(2026, 3, 28)), Fixture.lager(Fixture.date(2026, 3, 30))]
        #expect(try habits(autumn).typicalBreak == .init(days: 1, count: 1))
        #expect(try habits(spring).typicalBreak == .init(days: 1, count: 1))
    }

    @Test func typicalBreak_whereTheClockChangeSkipsMidnight_staysExact() throws {
        // 6 September 2026 starts at 01:00 in Santiago.
        let santiago = Fixture.makeCalendar("America/Santiago")
        let drinks = [6, 8].map { Fixture.drink(Fixture.date(2026, 9, $0, in: santiago), in: santiago) }
        #expect(try habits(drinks, santiago).typicalBreak == .init(days: 1, count: 1))
    }

    @Test func buckets_countDaysByTheirDrinks() throws {
        #expect(try habits(Fixture.december).buckets == [2, 3, 1, 0])
    }

    @Test func buckets_fourOrMore_shareTheLastBucket() throws {
        let drinks = [Fixture.lager(Fixture.date(2026, 12, 1), 4), Fixture.lager(Fixture.date(2026, 12, 2), 9)]
        #expect(try habits(drinks).buckets == [0, 0, 0, 2])
    }

    @Test func noDrinks_haveNoHabits() {
        #expect(DrinkingHabits(drinks: [], calendar: Fixture.calendar) == nil)
    }
}
