import Testing
@testable import drinkpulse

/// The strength that a second tap on a "Low or No Alcohol" capsule brings back after a type change:
/// the user's own one, but never the default of an earlier type.
@MainActor
struct TemplateFormLowAlcoholTests {

    private func empty() -> TemplateFormValues {
        TemplateFormValues(.empty(unitSystem: .metric, abvStepPermille: 5), profileCurrency: "EUR")
    }

    private func drink(abv: Double) -> TemplateFormValues {
        TemplateFormValues(
            .drink(category: .beer, icon: "🍺", volumeMl: 330, abv: abv, name: "Pils",
                   unitSystem: .metric, abvStepPermille: 5),
            profileCurrency: "EUR")
    }

    private func template(abv: Double) -> TemplateFormValues {
        let template = DrinkTemplate(name: "Pils", category: .beer, defaultVolumeMl: 330, abv: abv, icon: "🍺")
        return TemplateFormValues(.template(TemplateValues(template)), profileCurrency: "EUR")
    }

    // What `DrinkServingSection` does for a tap on a capsule and for a turn of the wheel.
    private func tap(_ choice: LowAlcoholChoice, _ values: inout TemplateFormValues) {
        let new = values.lowAlcohol.strength(
            tapping: choice, current: values.abv, values: values.abvValues(stepPermille: 5),
            defaultABV: values.preset.defaultABV)
        pick(new, &values)
    }

    private func pick(_ abv: Double, _ values: inout TemplateFormValues) {
        values.lowAlcohol.record(values.abv)
        values.abv = abv
    }

    private func change(to type: DrinkCategory, _ values: inout TemplateFormValues) {
        values.changeType(to: type, unitSystem: .metric, abvStepPermille: 5)
    }

    // MARK: - The form filled it in

    @Test(arguments: LowAlcoholChoice.allCases)
    func filledStrength_doesNotFollowToAnotherType(choice: LowAlcoholChoice) {
        var values = empty()
        tap(choice, &values)
        change(to: .vodka, &values)
        #expect(values.abv == choice.abv, "The type change keeps the low strength")
        tap(choice, &values)
        #expect(values.abv == DrinkTypePreset.vodka.defaultABV)
    }

    @Test(arguments: LowAlcoholChoice.allCases)
    func filledStrength_ofTheFirstType_isBackWithThatType(choice: LowAlcoholChoice) {
        var values = empty()
        tap(choice, &values)
        change(to: .vodka, &values)
        change(to: .beer, &values)
        tap(choice, &values)
        #expect(values.abv == DrinkTypePreset.beer.defaultABV)
    }

    /// The default that a capsule brought back is filled in by the form too.
    @Test func broughtBackDefault_followsTheType_andIsNotRemembered() {
        var values = empty()
        tap(.zero, &values)
        change(to: .vodka, &values)
        tap(.zero, &values)

        var normal = values
        change(to: .wine, &normal)
        #expect(normal.abv == DrinkTypePreset.wine.defaultABV)

        tap(.low, &values)
        change(to: .wine, &values)
        tap(.low, &values)
        #expect(values.abv == DrinkTypePreset.wine.defaultABV)
    }

    /// An alcohol-free drink has no normal strength of its own.
    @Test(arguments: [0, 0.005])
    func lowDrink_getsTheDefaultOfTheNewType(abv: Double) throws {
        let choice = try #require(LowAlcoholChoice(abv: abv))
        for start in [drink(abv: abv), template(abv: abv)] {
            var values = start
            tap(choice, &values)
            #expect(values.abv == DrinkTypePreset.beer.defaultABV)
            tap(choice, &values)
            change(to: .vodka, &values)
            #expect(values.abv == abv)
            tap(choice, &values)
            #expect(values.abv == DrinkTypePreset.vodka.defaultABV)
        }
    }

    // MARK: - The user's own

    @Test(arguments: LowAlcoholChoice.allCases)
    func pickedStrength_comesBackOnEveryType(choice: LowAlcoholChoice) {
        var values = empty()
        pick(0.065, &values)
        tap(choice, &values)
        for type in [DrinkCategory.wine, .beer] {
            change(to: type, &values)
            #expect(values.abv == choice.abv)
            tap(choice, &values)
            #expect(values.abv == 0.065)
            tap(choice, &values)
        }
    }

    /// 12.5 % is the default of Wine, which is on the way here, and still the user's.
    @Test func pickedStrength_equalToADefaultOnTheWay_isKept() {
        var values = empty()
        pick(DrinkTypePreset.wine.defaultABV, &values)
        tap(.zero, &values)
        change(to: .wine, &values)
        change(to: .fortifiedWine, &values)
        tap(.zero, &values)
        #expect(values.abv == DrinkTypePreset.wine.defaultABV)
    }

    /// 5 % is also the default of Beer, but here it is the strength of the drink.
    @Test(arguments: [0.05, 0.065])
    func strengthOfADrinkOrTemplate_comesBackOnAnotherType(abv: Double) {
        for start in [drink(abv: abv), template(abv: abv)] {
            var values = start
            tap(.zero, &values)
            change(to: .cider, &values)
            #expect(values.abv == 0)
            tap(.zero, &values)
            #expect(values.abv == abv)
        }
    }

    @Test func rememberedStrength_isNoChange() {
        let start = template(abv: 0.065)
        var values = start
        tap(.zero, &values)
        #expect(!values.isUnchanged(from: start))
        tap(.zero, &values)
        #expect(values.lowAlcohol != start.lowAlcohol)
        #expect(values.isUnchanged(from: start))
    }
}
