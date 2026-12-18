import Foundation
import Testing
@testable import drinkpulse

struct DrinkRankingTests {
    private typealias Fixture = DrinkStatisticsFixture

    @Test func top_countsPortions_andBreaksTiesByTheLatestLog() {
        let top = DrinkRanking.top(5, of: Fixture.december)
        #expect(top.map(\.name) == ["Red Wine", "Lager", "Gin & Tonic", "Whiskey"])
        #expect(top.map(\.count) == [5, 4, 1, 1])
    }

    @Test func top_respectsTheLimit() {
        #expect(DrinkRanking.top(3, of: Fixture.december).count == 3)
    }

    @Test func top_noDrinks_isEmpty() {
        #expect(DrinkRanking.top(5, of: []).isEmpty)
    }

    @Test func top_sameNameInAnotherCase_isOneDrink_withTheNewestSpelling() {
        let drinks = [
            Fixture.drink(Fixture.date(2026, 12, 1), name: "tyskie", abv: 0.1 + 0.2),
            Fixture.drink(Fixture.date(2026, 12, 3), name: "Tyskie", abv: 0.3),
        ]
        let top = DrinkRanking.top(5, of: drinks)
        #expect(top.map(\.name) == ["Tyskie"])
        #expect(top.map(\.count) == [2])
    }

    @Test func top_differentVolumeOrStrength_areDifferentDrinks() {
        let date = Fixture.date(2026, 12, 1)
        let drinks = [
            Fixture.drink(date, name: "Tyskie"),
            Fixture.drink(date, name: "Tyskie", volumeMl: 330),
            Fixture.drink(date, name: "Tyskie", abv: 0.051),
        ]
        #expect(DrinkRanking.top(5, of: drinks).count == 3)
    }

    @Test func top_unnamedDrinks_areGroupedByCategory() {
        let date = Fixture.date(2026, 12, 1)
        let drinks = [
            Fixture.drink(date, count: 2), Fixture.drink(date),
            Fixture.drink(date, category: .cider),
            Fixture.drink(date, name: "beer"),
        ]
        let top = DrinkRanking.top(5, of: drinks)
        #expect(top.count == 3)
        #expect(top.first?.count == 3)
        #expect(top.first?.name == nil)
    }

    @Test func top_fullTie_isOrderedByNameThenVolumeThenStrength_inAnyInputOrder() {
        let date = Fixture.date(2026, 12, 1)
        let drinks = [
            Fixture.drink(date, name: "B"),
            Fixture.drink(date, name: "A", volumeMl: 500, abv: 0.06),
            Fixture.drink(date, name: "A", volumeMl: 500, abv: 0.05),
            Fixture.drink(date, name: "A", volumeMl: 330, abv: 0.07),
        ]
        let expected = [0.07, 0.05, 0.06, 0.05]
        #expect(DrinkRanking.top(5, of: drinks).map(\.abv) == expected)
        #expect(DrinkRanking.top(5, of: drinks.reversed()).map(\.abv) == expected)
    }
}
