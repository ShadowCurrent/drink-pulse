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
        let entry = DrinkPrefill(volumeMl: 150, abv: 0.13, customName: nil, icon: "🍷")
        draft.visit(.wine, entry: entry, change: tapZero)
        var values = draft.visit(.wine, entry: entry)
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == 0.13)
    }

    /// The wheel remembers the strength it left, also when the user turns it back in one visit.
    @Test(arguments: [false, true])
    func test_anEntrysStrengthPutBack_keepsTheUsersOwnStrength(onTheNextVisit: Bool) {
        let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")
        draft.visit(.beer) {
            $0.lastNormalABV = $0.abv
            $0.abv = 0.065
            tapZero(&$0)
        }
        draft.visit(.beer, entry: entry) {
            $0.lastNormalABV = $0.abv
            $0.abv = 0.09
            if !onTheNextVisit { $0.lastNormalABV = 0.09; $0.abv = 0.053 }
        }
        if onTheNextVisit {
            draft.visit(.beer, entry: entry) { $0.lastNormalABV = 0.09; $0.abv = 0.053 }
        }
        var values = draft.visit(.wine)
        #expect(values.abv == 0)
        tapZero(&values)
        #expect(values.abv == 0.065)
    }

    /// 12.5 % is the default of Wine, so there the remembered strength looks like no pick.
    @Test func test_anotherLowStrength_keepsTheRememberedStrength() {
        draft.visit(.beer) { $0.lastNormalABV = 0.125; $0.abv = 0 }
        draft.visit(.wine) { $0.abv = 0.005 }
        #expect(draft.visit(.beer).lastNormalABV == 0.125)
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
