import Testing
@testable import drinkpulse

@MainActor
struct LowAlcoholToggleTests {

    private func values(step: Int = 5, keeping abv: Double? = nil) -> [Double] {
        DrinkServingOptions.abvValues(for: .beer, stepPermille: step, keeping: abv)
    }

    /// One tap as the form does it: remember the old strength, then take the new one.
    private func tap(
        _ choice: LowAlcoholChoice, _ toggle: inout LowAlcoholToggle, abv: inout Double,
        values: [Double], defaultABV: Double = 0.05
    ) {
        toggle.record(abv)
        abv = toggle.strength(tapping: choice, current: abv, values: values, defaultABV: defaultABV)
    }

    @Test(arguments: [(LowAlcoholChoice.zero, 0.0), (.low, 0.005)], [5, 1])
    func test_tapOn_setsTheStrengthOfTheCapsule(tapped: (choice: LowAlcoholChoice, abv: Double), step: Int) {
        var toggle = LowAlcoholToggle()
        var abv = 0.05
        tap(tapped.choice, &toggle, abv: &abv, values: values(step: step))
        #expect(abv == tapped.abv)
    }

    @Test(arguments: LowAlcoholChoice.allCases)
    func test_secondTap_bringsBackTheExactStrength(choice: LowAlcoholChoice) {
        var toggle = LowAlcoholToggle()
        var abv = 0.0525
        tap(choice, &toggle, abv: &abv, values: values(keeping: 0.0525))
        #expect(abv == choice.abv)
        tap(choice, &toggle, abv: &abv, values: values(keeping: 0.0525))
        #expect(abv == 0.0525)
    }

    @Test func test_switchingCapsules_keepsTheMemory() {
        var toggle = LowAlcoholToggle()
        var abv = 0.07
        tap(.zero, &toggle, abv: &abv, values: values())
        tap(.low, &toggle, abv: &abv, values: values())
        #expect(abv == 0.005)
        tap(.low, &toggle, abv: &abv, values: values())
        #expect(abv == 0.07)
    }

    @Test(arguments: [0.0, 0.003, 0.005])
    func test_secondTap_withoutAnEarlierStrength_setsTheDefaultOfTheType(stored: Double) throws {
        var toggle = LowAlcoholToggle()
        var abv = stored
        let choice = try #require(LowAlcoholChoice(abv: stored))
        tap(choice, &toggle, abv: &abv, values: values(keeping: stored), defaultABV: 0.125)
        #expect(abv == 0.125)
    }

    @Test func test_memory_canBeHandedOver() {
        var toggle = LowAlcoholToggle()
        toggle.record(0.07)
        #expect(toggle.lastNormalABV == 0.07)
        #expect(LowAlcoholToggle(lastNormalABV: toggle.lastNormalABV) == toggle)
    }

    @Test func test_memory_survivesATypeChange() {
        var toggle = LowAlcoholToggle()
        var serving = EditDrinkServing(event: ConsumptionEvent(
            volumeMl: 500, abv: 0.0525, category: .beer, icon: "🍺"))
        tap(.zero, &toggle, abv: &serving.abv, values: serving.abvValues(stepPermille: 5))
        #expect(serving.abv == 0)
        serving.changeType(to: .wine)
        tap(.zero, &toggle, abv: &serving.abv, values: serving.abvValues(stepPermille: 5),
            defaultABV: serving.preset.defaultABV)
        #expect(serving.abv == 0.0525)
    }

    @Test func test_secondTap_afterAPrecisionChange_bringsBackTheExactStoredStrength() {
        var toggle = LowAlcoholToggle()
        var serving = EditDrinkServing(event: ConsumptionEvent(
            volumeMl: 500, abv: 0.0525, category: .beer, icon: "🍺"))
        tap(.low, &toggle, abv: &serving.abv, values: serving.abvValues(stepPermille: 1))
        #expect(serving.abv == 0.005)
        tap(.low, &toggle, abv: &serving.abv, values: serving.abvValues(stepPermille: 5))
        #expect(serving.abv == 0.0525)
    }

    @Test func test_secondTap_afterACoarserPrecision_setsTheNearestOption() {
        var toggle = LowAlcoholToggle()
        var abv = 0.068
        tap(.zero, &toggle, abv: &abv, values: values(step: 1))
        tap(.zero, &toggle, abv: &abv, values: values(step: 5))
        #expect(abv == 0.07)
    }

    /// 0.6 % is nearer to 0.5 % than to 1 %, but a second tap must turn the capsule off.
    @Test func test_secondTap_alwaysTurnsTheCapsuleOff() {
        var toggle = LowAlcoholToggle()
        var abv = 0.006
        tap(.low, &toggle, abv: &abv, values: values(step: 1))
        tap(.low, &toggle, abv: &abv, values: values(step: 5))
        #expect(abv == 0.01)
    }

    @Test func test_caption_saysHowTheDrinkCounts() {
        #expect(LowAlcoholToggle.caption(abv: 0) == "Doesn’t count as alcohol.")
        #expect(LowAlcoholToggle.caption(abv: 0.005) == "Logged as 0.5%. Counts as alcohol.")
        #expect(LowAlcoholToggle.caption(abv: 0.002) == "Logged as 0.2%. Counts as alcohol.")
        #expect(LowAlcoholToggle.caption(abv: 0.006) == nil)
    }
}
