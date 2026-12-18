import Foundation
import Testing
@testable import drinkpulse

struct WeekendShareTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func share(_ drinks: [LoggedDrink], _ from: Int, _ to: Int,
                       _ calendar: Calendar = Fixture.calendar) -> WeekendShare? {
        WeekendShare(drinks: drinks, window: Fixture.day(2026, 12, from)...Fixture.day(2026, 12, to),
                     calendar: calendar)
    }

    @Test(arguments: [1, 2]) func share_isFridayToSunday_whateverTheWeekStart(firstWeekday: Int) throws {
        let calendar = Fixture.makeCalendar("Europe/Warsaw", firstWeekday: firstWeekday)
        let result = try #require(share(Fixture.december, 1, 18, calendar))
        #expect(abs(result.share - 158.5 / 233.5) < 1e-9)
        #expect(abs(result.reference - 7.0 / 18) < 1e-9)
    }

    @Test func share_wholeWeek_hasAReferenceOfThreeSevenths() throws {
        let result = try #require(share([Fixture.lager(Fixture.date(2026, 12, 7))], 7, 13))
        #expect(result.share == 0)
        #expect(abs(result.reference - 3.0 / 7) < 1e-9)
    }

    @Test func share_windowWithOnlyOneKindOfDay_isHidden() {
        #expect(share([Fixture.lager(Fixture.date(2026, 12, 14))], 14, 17) == nil, "Monday to Thursday")
        #expect(share([Fixture.lager(Fixture.date(2026, 12, 11))], 11, 13) == nil, "Friday to Sunday")
    }

    @Test func share_withoutAlcohol_isHidden() {
        #expect(share([], 1, 18) == nil)
    }
}
