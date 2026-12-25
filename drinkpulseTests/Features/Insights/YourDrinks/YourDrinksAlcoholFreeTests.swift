import Foundation
import Testing
@testable import drinkpulse

/// The 0 % drinks of a period in the Your Drinks report and its texts (plan 0054).
@MainActor
struct YourDrinksAlcoholFreeTests {
    private typealias Fixture = YourDrinksFixture

    private let lagerZero: Fixture.Serving = ("Lager Zero", .beer, 500, 0)
    private let whiskeyZero: Fixture.Serving = ("Whiskey Zero", .whiskey, 40, 0)

    /// 3 on the 3rd, 1 on the 8th, and 5 on the 21st, a wrong date more than two days after the 18th.
    private var zeros: [ConsumptionEvent] {
        [Fixture.event(lagerZero, Fixture.date(2026, 12, 3), 2), Fixture.event(whiskeyZero, Fixture.date(2026, 12, 3, 20)),
         Fixture.event(lagerZero, Fixture.date(2026, 12, 8)), Fixture.event(lagerZero, Fixture.date(2026, 12, 21), 5)]
    }

    // MARK: - Report

    @Test func mixedPeriod_countsThemApart() {
        let report = Fixture.viewModel(Fixture.december + zeros).yourDrinks
        #expect(report.alcoholFreeDrinks?.count == 4)
        #expect(report.alcoholFreeDrinks?.days == 2)
        #expect(report.alcoholFreeDrinks?.top.name == "Lager Zero")
        #expect(report.drinkCount == 11)
        #expect(report.showsCard)
    }

    @Test(arguments: InsightsPeriod.allCases)
    func everyOtherFigure_isTheSameWithAndWithoutThem(period: InsightsPeriod) {
        var with = Fixture.viewModel(Fixture.november + Fixture.december + zeros, period).yourDrinks
        with.alcoholFreeDrinks = nil
        #expect(with == Fixture.viewModel(Fixture.november + Fixture.december, period).yourDrinks)
    }

    @Test func onlyZeroPercent_stillShowsTheCard() {
        let report = Fixture.viewModel(zeros).yourDrinks
        #expect(!report.hasDrinks)
        #expect(report.showsCard)
        #expect(report.top.isEmpty)
    }

    @Test func nothingLogged_hidesTheCard() {
        #expect(!Fixture.viewModel([]).yourDrinks.showsCard)
        #expect(!Fixture.viewModel(Fixture.november).yourDrinks.showsCard)
    }

    @Test func lowAlcohol_isAnOrdinaryDrink() {
        let light: Fixture.Serving = ("Light", .beer, 500, 0.001)
        let report = Fixture.viewModel([Fixture.event(light, Fixture.date(2026, 12, 4))]).yourDrinks
        #expect(report.alcoholFreeDrinks == nil)
        #expect(report.drinkCount == 1)
    }

    @Test func addingOrEditingOne_changesTheCachedReport() {
        let vm = Fixture.viewModel(Fixture.december)
        #expect(vm.yourDrinks.alcoholFreeDrinks == nil)
        let events = Fixture.december + zeros
        vm.events = events
        #expect(vm.yourDrinks.alcoholFreeDrinks?.count == 4)
        events[events.count - 2].quantity = 6
        vm.events = events
        #expect(vm.yourDrinks.alcoholFreeDrinks?.count == 9)
        events[events.count - 2].abv = 0.05
        vm.events = events
        #expect(vm.yourDrinks.alcoholFreeDrinks?.count == 3)
        #expect(vm.yourDrinks.drinkCount == 17)
    }

    // MARK: - Texts

    private func texts(_ events: [ConsumptionEvent]) throws -> (sentence: String, figure: YourDrinksFigure) {
        let vm = Fixture.viewModel(events)
        let drinks = try #require(vm.yourDrinks.alcoholFreeDrinks)
        return (vm.alcoholFreeDrinksTotals(drinks), vm.alcoholFreeDrinksFigure(drinks))
    }

    @Test func oneDrink_isSingular() throws {
        let texts = try texts([Fixture.event(lagerZero, Fixture.date(2026, 12, 3))])
        #expect(texts.sentence == "1 alcohol-free drink on 1 day")
        #expect(texts.figure == .init(value: "1", unit: "drink", caption: "On 1 day. Most logged: Lager Zero."))
    }

    @Test func severalDrinks_arePlural() throws {
        let texts = try texts([Fixture.event(lagerZero, Fixture.date(2026, 12, 3), 2),
                               Fixture.event(whiskeyZero, Fixture.date(2026, 12, 8))])
        #expect(texts.sentence == "3 alcohol-free drinks on 2 days")
        #expect(texts.figure == .init(value: "3", unit: "drinks", caption: "On 2 days. Most logged: Lager Zero."))
    }

    @Test func heading_namesThemOnlyWhenThereIsNothingElse() {
        let mixed = Fixture.viewModel(Fixture.december + zeros)
        let only = Fixture.viewModel(zeros)
        let none = Fixture.viewModel([])
        #expect(mixed.yourDrinksHeading(mixed.yourDrinks) == "11 drinks on 6 days")
        #expect(only.yourDrinksHeading(only.yourDrinks) == "4 alcohol-free drinks on 2 days")
        #expect(none.yourDrinksHeading(none.yourDrinks) == "0 drinks on 0 days")
    }
}
