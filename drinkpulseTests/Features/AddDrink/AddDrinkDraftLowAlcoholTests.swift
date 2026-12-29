import Testing
@testable import drinkpulse

/// The strength a second tap on a "Low or No Alcohol" capsule brings back, across visits.
@MainActor
struct AddDrinkDraftLowAlcoholTests {

    private let draft = AddDrinkDraft()

    private func tapZero(_ values: inout DrinkFormValues) {
        let preset = DrinkTypePreset.preset(for: values.category)
        var toggle = LowAlcoholToggle(lastNormalABV: values.lastNormalABV)
        toggle.record(values.abv)
        values.abv = toggle.strength(
            tapping: .zero, current: values.abv,
            values: DrinkServingOptions.abvValues(for: preset, stepPermille: 5),
            defaultABV: preset.defaultABV
        )
        values.lastNormalABV = toggle.lastNormalABV
    }

    @Test(arguments: [DrinkCategory.beer, .wine])
    func test_theUsersOwnStrength_comesBack(next: DrinkCategory) {
        draft.visit(.beer) {
            $0.lastNormalABV = $0.abv
            $0.abv = 0.065
            tapZero(&$0)
        }
        var values = draft.visit(next)
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == 0.065)
    }

    @Test func test_theUsersOwnStrength_comesBackOnASearchedName() {
        draft.visit(.beer) {
            $0.lastNormalABV = $0.abv
            $0.abv = 0.065
            tapZero(&$0)
        }
        var values = draft.visit(.wine, phrase: "Żywiec")
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == 0.065)
    }

    @Test func test_theDefaultOfTheFirstType_doesNotFollowToAnotherType() {
        draft.visit(.beer, change: tapZero)
        var values = draft.visit(.wine)
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == DrinkTypePreset.wine.defaultABV)
    }

    @Test func test_theSameEntry_getsItsOwnStrengthBack() {
        let entry = DrinkPrefill(volumeMl: 150, abv: 0.13, customName: nil)
        draft.visit(.wine, entry: entry, change: tapZero)
        var values = draft.visit(.wine, entry: entry)
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == 0.13)
    }

    /// Putting the strength back ends the pick, and the remembered strength with it.
    @Test func test_afterTheStrengthIsPutBack_nothingIsRemembered() {
        draft.visit(.beer) {
            $0.lastNormalABV = $0.abv
            $0.abv = 0.065
            tapZero(&$0)
        }
        draft.visit(.beer) { $0.abv = DrinkTypePreset.beer.defaultABV }
        #expect(!draft.hasChanges)
        let wine = draft.visit(.wine)
        #expect(wine.abv == DrinkTypePreset.wine.defaultABV)
        #expect(wine.lastNormalABV == nil)
    }
}
