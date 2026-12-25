import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct LoggedDrinkTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func event(abv: Double = 0.05, quantity: Int = 1, name: String? = nil,
                       date: Date = Fixture.date(2026, 12, 5, 23, 59)) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: abv, quantity: quantity, category: .beer,
                         icon: "🍺", customName: name, timeZoneIdentifier: "Europe/Warsaw")
    }

    @Test func event_withThreePortions_keepsTheCountAndTheVolumeOfOnePortion() throws {
        let drink = try #require(LoggedDrink(event(quantity: 3), calendar: Fixture.calendar))
        #expect(drink.count == 3)
        #expect(drink.volumeMl == 500)
        #expect(drink.totalMl == 1500)
        #expect(abs(drink.pureMl - 75) < 1e-9)
    }

    @Test(arguments: [0.0, -0.05])
    func event_withoutAlcohol_givesNoSnapshot(abv: Double) {
        #expect(LoggedDrink(event(abv: abv), calendar: Fixture.calendar) == nil)
    }

    @Test func event_withoutPortions_givesNoSnapshot() {
        #expect(LoggedDrink(event(quantity: 0), calendar: Fixture.calendar) == nil)
    }

    @Test func event_usesTheLocalCalendarDay() throws {
        let late = try #require(LoggedDrink(event(), calendar: Fixture.calendar))
        let midnight = try #require(
            LoggedDrink(event(date: Fixture.date(2026, 12, 6, 0, 0)), calendar: Fixture.calendar))
        #expect(late.day == Fixture.day(2026, 12, 5))
        #expect(midnight.day == Fixture.day(2026, 12, 6))
    }

    /// 1 January 00:30 in Istanbul is still 31 December in Warsaw.
    @Test(arguments: [0.05, 0])
    func event_usesTheDayOfItsOwnZone(abv: Double) throws {
        let event = ConsumptionEvent(consumptionDate: TestZone.date("Europe/Istanbul", 2027, 1, 1, 0, 30), volumeMl: 500,
                                     abv: abv, category: .beer, icon: "🍺", timeZoneIdentifier: "Europe/Istanbul")
        let drink = try #require(LoggedDrink(event, calendar: Fixture.calendar)
            ?? LoggedDrink.alcoholFree(event, calendar: Fixture.calendar))
        #expect(drink.day == Fixture.day(2027, 1, 1))
    }

    @Test func event_nameIsTrimmed_andBlankMeansUnnamed() {
        #expect(LoggedDrink(event(name: " Tyskie "), calendar: Fixture.calendar)?.name == "Tyskie")
        #expect(LoggedDrink(event(name: "  "), calendar: Fixture.calendar)?.name == nil)
    }

    // MARK: - Without alcohol (plan 0054)

    @Test(arguments: [0.0, -0.05])
    func alcoholFree_withoutAlcohol_givesASnapshot(abv: Double) throws {
        let drink = try #require(
            LoggedDrink.alcoholFree(event(abv: abv, quantity: 2, name: " Lager Zero "), calendar: Fixture.calendar))
        #expect(drink.name == "Lager Zero")
        #expect(drink.count == 2)
        #expect(drink.day == Fixture.day(2026, 12, 5))
        #expect(drink.pureMl == 0)
    }

    @Test(arguments: [0.001, 0.005, 0.05])
    func alcoholFree_withAnyAlcohol_givesNothing(abv: Double) {
        #expect(LoggedDrink.alcoholFree(event(abv: abv), calendar: Fixture.calendar) == nil)
        #expect(LoggedDrink(event(abv: abv), calendar: Fixture.calendar) != nil)
    }

    @Test func alcoholFree_withoutPortions_givesNothing() {
        #expect(LoggedDrink.alcoholFree(event(abv: 0, quantity: 0), calendar: Fixture.calendar) == nil)
    }
}
