import Foundation
import Testing
@testable import drinkpulse

/// A drink named like its own category is the same drink as an unnamed one of that category.
@MainActor
struct YourDrinksCategoryNameTests {
    private typealias Fixture = YourDrinksFixture

    private func event(_ name: String, _ category: DrinkCategory, abv: Double = 0.05, count: Int = 1) -> ConsumptionEvent {
        Fixture.event((name: name, category: category, volumeMl: 500, abv: abv), Fixture.now, count)
    }

    /// 5 beers in three spellings, 2 wines named "Beer", 1 unnamed wine; all 5 %.
    private var mixed: InsightsViewModel {
        Fixture.viewModel([event("", .beer, count: 3), event("Beer", .beer), event(" beer ", .beer),
                           event("Beer", .wine, count: 2), event("", .wine)])
    }

    @Test func nameOfTheOwnCategory_countsAsUnnamed() {
        let top = mixed.yourDrinks.top
        #expect(top.map { mixed.drinkName($0) } == ["Beer", "Beer", "Wine"])
        #expect(top.map(\.category) == [.beer, .wine, .wine])
        #expect(top.map(\.count) == [5, 2, 1])
    }

    @Test(arguments: DrinkCategory.allCases)
    func everyCategory_mergesItsOwnName(category: DrinkCategory) {
        let name = DrinkTypePreset.preset(for: category).name
        let top = Fixture.viewModel([event(name.uppercased(), category), event("", category)]).yourDrinks.top
        #expect(top.map(\.count) == [2])
    }

    @Test func anotherStrength_staysApart() {
        let top = Fixture.viewModel([event("Beer", .beer, count: 2), event("", .beer, abv: 0.06)]).yourDrinks.top
        #expect(top.map(\.count) == [2, 1])
    }

    @Test func alcoholFreeDrinks_followTheSameRule() {
        let zeros = [event("", .beer, abv: 0, count: 2), event("Beer", .beer, abv: 0), event("Beer", .wine, abv: 0)]
        let drinks = Fixture.viewModel(zeros).yourDrinks.alcoholFreeDrinks
        #expect(drinks?.count == 4)
        #expect(drinks?.top.count == 3)
        #expect(drinks?.top.category == .beer)
    }

    /// VoiceOver does not read the icon, the only visible difference between the two.
    @Test func spokenName_hasTheCategory_whenAnotherCategoryUsesTheName() {
        let vm = mixed
        let rows = vm.yourDrinks.top
        #expect(rows.map { vm.spokenName($0, among: rows) } == ["Beer", "Beer, Wine", "Wine"])
        let ciders = Fixture.viewModel([event("Somersby", .cider, count: 2), event("Somersby", .beer)])
        let top = ciders.yourDrinks.top
        #expect(top.map { ciders.spokenName($0, among: top) } == ["Somersby, Cider", "Somersby, Beer"])
    }

    @Test func spokenName_isOnlyTheName_whenTheCategoryIsTheSame() {
        let vm = Fixture.viewModel([event("Lager", .beer, count: 2), event("Lager", .beer, abv: 0.06)])
        let rows = vm.yourDrinks.top
        #expect(rows.map { vm.spokenName($0, among: rows) } == ["Lager", "Lager"])
    }
}
