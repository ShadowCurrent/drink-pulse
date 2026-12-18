import Foundation
import Testing
@testable import drinkpulse

struct DrinkTypeSplitTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func split(beer: Int = 0, wine: Int = 0, mixed: Int = 0, spirits: Int = 0) -> DrinkTypeSplit {
        let date = Fixture.date(2026, 12, 1)
        let counts: [(DrinkCategory, Int)] = [(.spirits, spirits), (.cocktail, mixed), (.wine, wine), (.beer, beer)]
        return DrinkTypeSplit(drinks: counts.filter { $0.1 > 0 }.map {
            Fixture.drink(date, category: $0.0, count: $0.1)
        })
    }

    @Test func parts_workedExample_addsUpTo100() {
        let parts = DrinkTypeSplit(drinks: Fixture.december).parts
        #expect(parts.map(\.type) == [.beerCider, .wine, .mixed, .spirits])
        #expect(parts.map(\.count) == [4, 5, 1, 1])
        #expect(parts.map(\.percent) == [36, 46, 9, 9])
    }

    @Test func parts_equalRemainders_favourTheChartOrder() {
        #expect(split(beer: 1, wine: 1, mixed: 1).parts.map(\.percent) == [34, 33, 33])
    }

    @Test func parts_leaveOutTypesWithoutDrinks() {
        let parts = split(wine: 2).parts
        #expect(parts.map(\.type) == [.wine])
        #expect(parts.map(\.percent) == [100])
    }

    @Test func parts_verySmallShare_isZeroPercentButStaysListed() {
        let parts = split(beer: 299, spirits: 1).parts
        #expect(parts.map(\.percent) == [100, 0])
    }

    @Test func parts_noDrinks_isEmpty() {
        #expect(split().parts.isEmpty)
    }
}
