import Foundation
import Testing
@testable import drinkpulse

struct ConsumptionChangeTests {
    private typealias Fixture = DrinkStatisticsFixture

    private func change(_ current: [LoggedDrink], _ previous: [LoggedDrink]) -> ConsumptionChange? {
        ConsumptionChange(current: current, previous: previous, density: 0.789)
    }

    /// 1000 ml at `abv`, so 0.1 is 100 ml of pure alcohol.
    private func beer(_ abv: Double) -> [LoggedDrink] {
        [Fixture.drink(Fixture.date(2026, 12, 1), volumeMl: 1000, abv: abv)]
    }

    @Test func less_workedExample() throws {
        let result = try #require(change(Fixture.december, Fixture.november))
        #expect(result.kind == .less)
        #expect(abs(result.grams - -35.1105) < 1e-6)
        #expect(result.byType.map(\.type) == [.beerCider, .wine, .mixed, .spirits])
        for (actual, expected) in zip(result.byType.map(\.grams), [-78.9, 15.3855, 15.78, 12.624]) {
            #expect(abs(actual - expected) < 1e-6)
        }
        #expect(result.mainType == .beerCider)
    }

    @Test func types_addUpToTheTotal() throws {
        let result = try #require(change(Fixture.december, Fixture.november))
        #expect(abs(result.byType.reduce(0) { $0 + $1.grams } - result.grams) < 1e-9)
    }

    @Test func more_namesTheTypeThatGrewMost_notTheLargestDrop() throws {
        let result = try #require(change(Fixture.november, Fixture.december))
        #expect(result.kind == .more)
        #expect(result.mainType == .beerCider)
        let wineUp = try #require(change([Fixture.redWine(Fixture.date(2026, 12, 1), 9)], beer(0.1)))
        #expect(wineUp.kind == .more)
        #expect(wineUp.mainType == .wine)
    }

    @Test func types_leaveOutTheOnesOnNeitherSide() throws {
        #expect(try #require(change(beer(0.1), beer(0.05))).byType.map(\.type) == [.beerCider])
    }

    @Test(arguments: [0.101, 0.1, 0.099]) func withinOnePercent_isTheSame(abv: Double) throws {
        let result = try #require(change(beer(abv), beer(0.1)))
        #expect(result.kind == .same)
        #expect(result.mainType == nil)
    }

    @Test func aboveOnePercent_isAChange() {
        #expect(change(beer(0.1011), beer(0.1))?.kind == .more)
        #expect(change(beer(0.0989), beer(0.1))?.kind == .less)
    }

    @Test func noPreviousAlcohol_hasNothingToCompare() throws {
        let result = try #require(change(beer(0.1), []))
        #expect(result.kind == .noPrevious)
        #expect(result.mainType == nil)
    }

    @Test func noAlcoholNow_isLess() {
        #expect(change([], beer(0.1))?.kind == .less)
    }

    @Test func noAlcoholOnEitherSide_isHidden() {
        #expect(change([], []) == nil)
    }
}
