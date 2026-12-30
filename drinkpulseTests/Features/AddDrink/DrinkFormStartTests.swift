import Foundation
import Testing
@testable import drinkpulse

/// The values step 2 starts with, before the draft adds what the user changed.
@MainActor
struct DrinkFormStartTests {

    private let now = Date(timeIntervalSinceReferenceDate: 800_020_800)

    private func start(
        _ preset: DrinkTypePreset, _ source: DrinkFormSource,
        unitSystem: UnitSystem = .metric, step: Int = 5
    ) -> DrinkFormValues {
        .start(preset: preset, source: source, unitSystem: unitSystem, abvStepPermille: step,
               profileCurrency: "EUR", now: now)
    }

    @Test(arguments: UnitSystem.allCases, [5, 1])
    func test_type_and_searchedName_takeTheTypesDefaults(unitSystem: UnitSystem, step: Int) {
        for preset in [DrinkTypePreset.beer, .wine] {
            for source in [DrinkFormSource.type, .searchedName("Żywiec")] {
                let values = start(preset, source, unitSystem: unitSystem, step: step)
                #expect(values.volumeMl == preset.defaultVolumeMl(for: unitSystem))
                #expect(values.abv == DrinkServingOptions.strength(
                    preset.defaultABV, for: preset, stepPermille: step))
            }
        }
    }

    @Test func test_type_hasNoName() {
        #expect(start(.beer, .type).customName.isEmpty)
    }

    @Test func test_searchedName_isTheName() {
        let values = start(.wine, .searchedName("Żywiec"))
        #expect(values.customName == "Żywiec")
        #expect(values.category == .wine)
        #expect(values.lastNormalABV == nil)
        #expect(values.count == 1)
        #expect(values.date == now)
        #expect(values.notes.isEmpty)
        #expect(values.priceText.isEmpty)
        #expect(values.currency == nil)
        #expect(values.profileCurrency == "EUR")
    }

    @Test(arguments: UnitSystem.allCases, [5, 1])
    func test_pastDrink_keepsItsExactValues(unitSystem: UnitSystem, step: Int) {
        let drink = DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: "House Red")
        let values = start(.wine, .pastDrink(drink), unitSystem: unitSystem, step: step)
        #expect(values.volumeMl == 345)
        #expect(values.abv == 0.0537)
        #expect(values.customName == "House Red")
    }

    @Test func test_pastDrinkWithoutAName_hasNoName() {
        let drink = DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: nil)
        #expect(start(.wine, .pastDrink(drink)).customName.isEmpty)
    }

    @Test(arguments: UnitSystem.allCases, [5, 1])
    func test_template_keepsItsExactValues(unitSystem: UnitSystem, step: Int) {
        let template = TemplateValues(
            DrinkTemplate(name: "House Red", category: .wine, defaultVolumeMl: 345, abv: 0.0537, icon: "🍷"))
        let values = start(.wine, .template(template), unitSystem: unitSystem, step: step)
        #expect(values.volumeMl == 345)
        #expect(values.abv == 0.0537)
        #expect(values.customName == "House Red")
    }

    @Test func test_templateWithoutAName_hasNoName() {
        let template = TemplateValues(
            DrinkTemplate(name: " ", category: .wine, defaultVolumeMl: 345, abv: 0.0537, icon: "🍷"))
        #expect(start(.wine, .template(template)).customName.isEmpty)
    }
}
