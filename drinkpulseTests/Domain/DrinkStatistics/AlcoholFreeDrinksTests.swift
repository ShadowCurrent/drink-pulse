import Foundation
import Testing
@testable import drinkpulse

/// The worked example of plan 0054: December up to today, the 18th.
struct AlcoholFreeDrinksTests {
    private typealias Fixture = DrinkStatisticsFixture

    private let window = Fixture.day(2026, 12, 1)...Fixture.day(2026, 12, 18)

    private func zero(_ name: String, _ date: Date, _ count: Int = 1) -> LoggedDrink {
        Fixture.drink(date, name: name, abv: 0, count: count)
    }

    @Test func workedExample_ignoresTheFuture() throws {
        let drinks = try #require(AlcoholFreeDrinks(drinks: [
            zero("Lager Zero", Fixture.date(2026, 12, 3), 2), zero("Whiskey Zero", Fixture.date(2026, 12, 3, 20)),
            zero("Lager Zero", Fixture.date(2026, 12, 8)), zero("Lager Zero", Fixture.date(2026, 12, 20), 5),
        ], window: window))
        #expect(drinks.count == 4)
        #expect(drinks.days == 2)
        #expect(drinks.top.name == "Lager Zero")
        #expect(drinks.top.count == 3)
    }

    @Test func noDrinks_givesNothing() {
        #expect(AlcoholFreeDrinks(drinks: [], window: window) == nil)
    }

    @Test func onlyDrinksOutsideTheWindow_givesNothing() {
        let outside = [zero("Lager Zero", Fixture.date(2026, 11, 30, 23)), zero("Lager Zero", Fixture.date(2026, 12, 19, 0))]
        #expect(AlcoholFreeDrinks(drinks: outside, window: window) == nil)
    }

    @Test func oneDrink_isOneOnOneDay() throws {
        let drinks = try #require(AlcoholFreeDrinks(drinks: [zero("Kombucha", Fixture.date(2026, 12, 5))], window: window))
        #expect(drinks.count == 1)
        #expect(drinks.days == 1)
    }

    @Test func threePortionsInOneLog_countAsThree() throws {
        let drinks = try #require(
            AlcoholFreeDrinks(drinks: [zero("Lager Zero", Fixture.date(2026, 12, 5), 3)], window: window))
        #expect(drinks.count == 3)
        #expect(drinks.days == 1)
    }

    @Test func firstAndLastDayOfTheWindow_count() throws {
        let drinks = try #require(AlcoholFreeDrinks(drinks: [
            zero("Lager Zero", Fixture.date(2026, 12, 1, 0)), zero("Lager Zero", Fixture.date(2026, 12, 18, 23, 59)),
        ], window: window))
        #expect(drinks.count == 2)
        #expect(drinks.days == 2)
    }
}
