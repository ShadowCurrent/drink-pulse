import Testing
@testable import drinkpulse

@MainActor
struct EditDrinkServingTests {

    private func serving(
        volumeMl: Double = 500, abv: Double = 0.0525, category: DrinkCategory = .beer, icon: String = "🍺"
    ) -> EditDrinkServing {
        EditDrinkServing(event: ConsumptionEvent(volumeMl: volumeMl, abv: abv, category: category, icon: icon))
    }

    // MARK: - Strength

    @Test(arguments: [0.05, 0.051, 0.0525, 0.0525.nextUp, 0.05.nextUp, 0.0, 0.003], [5, 1])
    func test_start_selectsExactlyTheStoredStrength(abv: Double, step: Int) {
        let serving = serving(abv: abv)
        #expect(serving.abv == abv)
        #expect(serving.abvValues(stepPermille: step).contains(abv), "The selection must be one of the options")
    }

    @Test func test_storedStrength_staysAnOption_afterAnotherPick() {
        var serving = serving()
        serving.abv = 0.055
        #expect(serving.abvValues(stepPermille: 5).contains(0.0525))
    }

    @Test func test_afterSavingAnotherStrength_theOldOneIsNotOffered() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.0525, category: .beer, icon: "🍺")
        event.abv = 0.055
        #expect(!EditDrinkServing(event: event).abvValues(stepPermille: 5).contains(0.0525))
    }

    @Test(arguments: [5, 1])
    func test_precisionChange_keepsTheStoredStrengthSelected(step: Int) {
        var serving = serving()
        serving.applyPrecision(stepPermille: step)
        #expect(serving.abv == 0.0525)
    }

    @Test func test_precisionChange_movesAnotherPickToTheNearestOption() {
        var serving = serving()
        serving.abv = 0.068
        serving.applyPrecision(stepPermille: 5)
        #expect(serving.abv == 0.07)
    }

    // MARK: - Type change

    @Test func test_changeType_changesOnlyTypeAndIcon() {
        var serving = serving(volumeMl: 440)
        serving.changeType(to: .wine)
        #expect(serving.category == .wine)
        #expect(serving.icon == DrinkTypePreset.wine.icon)
        #expect(serving.volumeMl == 440)
        #expect(serving.abv == 0.0525)
    }

    @Test func test_changeType_offersAVolumeTheNewTypeLacks_asCurrent() {
        var serving = serving(volumeMl: 440)
        #expect(!DrinkTypePreset.wine.volumes(for: .metric).contains { $0.volumeMl == 440 })
        serving.changeType(to: .wine)
        let kept = serving.volumeOptions(in: .metric).first { $0.volumeMl == 440 }
        #expect(kept?.name(in: .metric) == "Current")
    }

    @Test func test_changeType_keepsPickedVolumeAndStrength() {
        var serving = serving(volumeMl: 500)
        serving.volumeMl = 330
        serving.abv = 0.065
        serving.changeType(to: .wine)
        #expect(serving.volumeMl == 330)
        #expect(serving.abv == 0.065)
        #expect(serving.volumeOptions(in: .metric).contains { $0.volumeMl == 330 })
        #expect(serving.abvValues(stepPermille: 5).contains(0.065))
        #expect(serving.abvValues(stepPermille: 5).contains(0.0525), "The stored strength stays an option")
    }

    @Test func test_changeType_toTheSameType_keepsTheStoredIcon() {
        var serving = serving(icon: "🍻")
        serving.changeType(to: .beer)
        #expect(serving.icon == "🍻")
    }

    // MARK: - Back to the stored type

    @Test func test_backToTheStoredType_bringsBackTheStoredIcon() {
        var serving = serving(icon: "🍻")
        serving.changeType(to: .wine)
        #expect(serving.icon == DrinkTypePreset.wine.icon)
        serving.changeType(to: .beer)
        #expect(serving.category == .beer)
        #expect(serving.icon == "🍻")
    }

    /// The list has one row for Brandy and Cognac, which picks `.brandy`.
    @Test(arguments: [DrinkCategory.cognac, .brandy])
    func test_theBrandyRow_bringsBackTheStoredType(stored: DrinkCategory) {
        var serving = serving(category: stored, icon: "🥂")
        serving.changeType(to: .wine)
        serving.changeType(to: .brandy)
        #expect(serving.category == stored)
        #expect(serving.icon == "🥂")
    }

    @Test func test_theBrandyRow_isBrandy_forAnotherStoredType() {
        var serving = serving()
        serving.changeType(to: .brandy)
        #expect(serving.category == .brandy)
        #expect(serving.icon == DrinkTypePreset.brandy.icon)
    }

    @Test func test_theStoredVolume_isOfferedAgain_onlyOnTheStoredType() {
        var serving = serving(volumeMl: 345)
        serving.changeType(to: .wine)
        serving.volumeMl = 150
        serving.changeType(to: .beer)
        let onBeer = serving.volumeOptions(in: .metric).map(\.volumeMl)
        #expect(onBeer.contains(345))
        #expect(onBeer.contains(150))
        serving.changeType(to: .wine)
        #expect(!serving.volumeOptions(in: .metric).contains { $0.volumeMl == 345 },
                "Another type offers only the volume selected when it was chosen")
    }
}
