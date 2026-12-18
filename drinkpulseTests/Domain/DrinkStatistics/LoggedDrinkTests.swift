import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct LoggedDrinkTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func event(abv: Double = 0.05, quantity: Int = 1, name: String? = nil,
                       date: Date = Fixture.date(2026, 12, 5, 23, 59)) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: abv, quantity: quantity, category: .beer,
                         icon: "🍺", customName: name)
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

    @Test func event_nameIsTrimmed_andBlankMeansUnnamed() {
        #expect(LoggedDrink(event(name: " Tyskie "), calendar: Fixture.calendar)?.name == "Tyskie")
        #expect(LoggedDrink(event(name: "  "), calendar: Fixture.calendar)?.name == nil)
    }
}
