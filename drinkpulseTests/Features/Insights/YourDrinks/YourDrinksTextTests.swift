import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct YourDrinksTextTests {
    private typealias Fixture = YourDrinksFixture

    private var example: InsightsViewModel { Fixture.viewModel(Fixture.november + Fixture.december) }
    private var oneLager: InsightsViewModel { Fixture.viewModel([Fixture.event(Fixture.lager, Fixture.now)]) }

    private func lagers(_ days: ClosedRange<Int>) -> InsightsViewModel {
        Fixture.viewModel(days.map { Fixture.event(Fixture.lager, Fixture.date(2026, 12, $0)) })
    }

    // MARK: - What you drink

    @Test func totals_usePluralForms() {
        #expect(example.yourDrinksTotals(example.yourDrinks) == "11 drinks on 6 days")
        #expect(oneLager.yourDrinksTotals(oneLager.yourDrinks) == "1 drink on 1 day")
    }

    @Test func drink_hasNameAndStrength() throws {
        let wine = try #require(example.yourDrinks.top.first)
        #expect(example.drinkName(wine) == "Red Wine")
        #expect(example.drinkStrength(wine) == "13.0%")
    }

    @Test func unnamedDrink_usesTheNameOfItsType() {
        let drink = RankedDrink(name: nil, category: .whiskey, icon: "🥃", abv: 0.4, count: 1, lastLogged: .now)
        #expect(example.drinkName(drink) == DrinkTypePreset.preset(for: .whiskey).name)
    }

    /// Two rows with one name must not look the same on the card.
    @Test func cardName_hasTheStrength_onlyWhenTheNameRepeats() {
        let vm = Fixture.viewModel([
            Fixture.event((name: "Lager", category: .beer, volumeMl: 500, abv: 0.05), Fixture.now, 3),
            Fixture.event((name: "lager", category: .beer, volumeMl: 500, abv: 0.06), Fixture.now, 2),
            Fixture.event(Fixture.redWine, Fixture.now),
        ])
        let rows = vm.yourDrinks.top
        #expect(rows.map { vm.cardName($0, among: rows) } == ["Lager · 5.0%", "lager · 6.0%", "Red Wine"])
        #expect(vm.cardName(rows[0], among: [rows[0], rows[2]]) == "Lager")
    }

    @Test func percent_belowOneHalf_readsLessThanOne() {
        #expect(example.sharePercentText(.init(type: .spirits, count: 1, percent: 0)) == "<1%")
        #expect(example.sharePercentText(.init(type: .wine, count: 5, percent: 46)) == "46%")
    }

    // MARK: - How you drink

    @Test func typicalDay_inTheUsersUnit() throws {
        let events = Fixture.december
        let grams = Fixture.viewModel(events)
        let standard = Fixture.viewModel(events, unit: .standardDrinks)
        let units = Fixture.viewModel(events, unit: .standardDrinks, guideline: .uk)
        #expect(grams.typicalDayFigure(try #require(grams.yourDrinks.habits))
                == .init(value: "1.8", unit: "drinks", caption: "about 30.7 g, on days with alcohol"))
        #expect(standard.typicalDayFigure(try #require(standard.yourDrinks.habits)).caption
                == "about 3.1 std, on days with alcohol")
        #expect(units.typicalDayFigure(try #require(units.yourDrinks.habits)).caption
                == "about 3.9 units, on days with alcohol")
    }

    @Test func typicalDay_oneDrink_isSingular() throws {
        let figure = oneLager.typicalDayFigure(try #require(oneLager.yourDrinks.habits))
        #expect(figure.value == "1")
        #expect(figure.unit == "drink")
    }

    @Test func typicalBreak_saysHowManyBreaks() {
        #expect(example.typicalBreakFigure(.init(days: 5, count: 3))
                == .init(value: "5", unit: "days", caption: "between days with alcohol, 3 breaks"))
        #expect(example.typicalBreakFigure(.init(days: 1, count: 1))
                == .init(value: "1", unit: "day", caption: "between days with alcohol, 1 break"))
    }

    @Test func typicalBreak_alcoholEveryDay_isZeroDays() throws {
        let vm = lagers(1...18)
        #expect(vm.typicalBreakFigure(try #require(vm.yourDrinks.habits?.typicalBreak))
                == .init(value: "0", unit: "days", caption: "no breaks between days with alcohol"))
    }

    @Test func oneOrSeveral_countsTheDaysWithOneDrink() throws {
        #expect(example.oneOrSeveralCaption(try #require(example.yourDrinks.habits))
                == "One drink on 2 of 6 days with alcohol.")
    }

    @Test func weekend_sharesAddUpTo100() throws {
        let share = try #require(example.yourDrinks.weekend)
        #expect(example.weekendFigure(share) == .init(
            value: "68%", unit: "Fri – Sun",
            caption: "How your alcohol splits between weekend and week. "
                + "The line shows 39%, the weekend share if you drank the same amount every day."))
        #expect(example.weekdaysText(share) == "32% Mon – Thu")
    }

    @Test func countText_isANumberWithATimesSign() throws {
        #expect(example.countText(try #require(example.yourDrinks.top.first)) == "5×")
    }

    @Test func loggedText_countsInWords() throws {
        #expect(example.loggedText(try #require(example.yourDrinks.top.first)) == "logged 5 times")
        #expect(oneLager.loggedText(try #require(oneLager.yourDrinks.top.first)) == "logged once")
    }

    // MARK: - Types by Month

    @Test func byMonthName_hasItsYear_onlyForAConcreteMonthOfAllTime() {
        let month = DrinkTypesByMonth.Month(start: YourDrinksFixture.date(2026, 3, 1), counts: [:])
        #expect(YourDrinksFixture.viewModel([], .year).byMonthName(month, isAverage: false) == "March")
        #expect(YourDrinksFixture.viewModel([], .allTime).byMonthName(month, isAverage: false) == "March 2026")
        #expect(YourDrinksFixture.viewModel([], .allTime).byMonthName(month, isAverage: true) == "March")
    }

    @Test func byMonthSpoken_hasTheTotalAndEveryLoggedType() {
        let vm = YourDrinksFixture.viewModel([])
        func spoken(_ counts: [DrinkTypeGroup: Double]) -> String {
            vm.byMonthSpoken(.init(start: YourDrinksFixture.now, counts: counts))
        }
        #expect(spoken([.beerCider: 1]) == "1 drink: Beer 1")
        #expect(spoken([.wine: 2, .beerCider: 3]) == "5 drinks: Beer 3, Wine 2")
        #expect(spoken([.beerCider: 1, .spirits: 0.5]) == "1.5 drinks: Beer 1, Spirits 0.5")
        #expect(spoken([.mixed: 2.96]) == "3 drinks: Mixed 3")
    }
}
