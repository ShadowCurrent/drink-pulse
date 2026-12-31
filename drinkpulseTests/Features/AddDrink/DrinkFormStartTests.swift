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
        let drink = DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: "House Red", icon: "🍷")
        let values = start(.wine, .pastDrink(drink), unitSystem: unitSystem, step: step)
        #expect(values.volumeMl == 345)
        #expect(values.abv == 0.0537)
        #expect(values.customName == "House Red")
    }

    @Test func test_pastDrinkWithoutAName_hasNoName() {
        let drink = DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: nil, icon: "🍺")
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

    /// The rule of the template form, so that both open a damaged template with the same values. Only an
    /// import can bring one.
    @Test(arguments: [0, -1, 100_001, .infinity, .nan] as [Double], UnitSystem.allCases)
    func test_templateWithADamagedVolume_takesTheDefaultOfItsType(volumeMl: Double, unitSystem: UnitSystem) {
        let source = damaged(volumeMl: volumeMl, abv: 0.0537)
        let values = start(.wine, source, unitSystem: unitSystem)
        #expect(values.volumeMl == DrinkTypePreset.wine.defaultVolumeMl)
        #expect(values.abv == 0.0537, "The strength is usable and stays")
        #expect(source.prefill?.volumeMl == values.volumeMl, "The wheel offers no damaged volume")
        assertEqualsTheTemplateForm(values, source)
    }

    @Test(arguments: [-0.1, 1.01, 7, .infinity, .nan] as [Double], [5, 1])
    func test_templateWithADamagedStrength_takesTheDefaultOfItsType(abv: Double, step: Int) {
        let source = damaged(volumeMl: 345, abv: abv)
        let values = start(.wine, source, step: step)
        #expect(values.abv == DrinkTypePreset.wine.defaultABV)
        #expect(values.volumeMl == 345, "The volume is usable and stays")
        #expect(source.prefill?.abv == values.abv, "The wheel offers no damaged strength")
        assertEqualsTheTemplateForm(values, source)
    }

    private func damaged(volumeMl: Double, abv: Double) -> DrinkFormSource {
        .template(TemplateValues(
            DrinkTemplate(name: "Odd", category: .wine, defaultVolumeMl: volumeMl, abv: abv, icon: "🍷")))
    }

    private func assertEqualsTheTemplateForm(_ values: DrinkFormValues, _ source: DrinkFormSource) {
        let form = source.template.map { TemplateFormStart.template($0).content }
        #expect(form?.volumeMl == values.volumeMl)
        #expect(form?.abv == values.abv)
    }

    // MARK: - Price, currency and notes

    private func red(price: Double? = 7.5, currency: String? = "PLN", notes: String? = "Cellar") -> DrinkFormSource {
        .template(TemplateValues(DrinkTemplate(
            name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍷",
            price: price, priceCurrency: currency, notes: notes)))
    }

    @Test func test_template_fillsPriceCurrencyAndNotes() {
        let values = start(.wine, red())
        #expect(values.savedPrice == 7.5)
        #expect(values.savedCurrency == "PLN")
        #expect(values.notes == "Cellar")
        #expect(values.count == 1)
        #expect(values.date == now)
    }

    @Test func test_templateWithoutPriceAndNotes_leavesThemEmpty() {
        let values = start(.wine, red(price: nil, currency: nil, notes: nil))
        #expect(values.priceText.isEmpty)
        #expect(values.currency == nil)
        #expect(values.notes.isEmpty)
    }

    /// A currency belongs to its price: a price typed later is in the currency of the profile.
    @Test(arguments: [nil, -1, .nan, .infinity, 2_000_000_000] as [Double?])
    func test_templateWithoutAUsablePrice_hasAnEmptyPriceAndNoCurrency(price: Double?) {
        let values = start(.wine, red(price: price))
        #expect(values.priceText.isEmpty)
        #expect(values.currency == nil)
        #expect(values.notes == "Cellar")
    }

    @Test func test_templateWithAPriceWithoutCurrency_followsTheProfile() {
        let values = start(.wine, red(currency: nil))
        #expect(values.currency == nil)
        #expect(values.savedCurrency == "EUR")
    }

    @Test func test_prefill_carriesTheIcon() {
        let drink = RecentDrink(category: .beer, icon: "🍻", volumeMl: 500, abv: 0.05, customName: nil)
        #expect(DrinkPrefill(drink).icon == "🍻")
        #expect(red().prefill?.icon == "🍷")
    }
}
