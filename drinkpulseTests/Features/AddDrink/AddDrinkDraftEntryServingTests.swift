import Testing
@testable import drinkpulse

/// A volume or strength picked on a type stays in the draft, whatever the user does to that of a
/// past drink. The same rules for the name are covered in `AddDrinkDraftEntryNameTests`.
@MainActor
struct AddDrinkDraftEntryServingTests {

    private let draft = AddDrinkDraft()
    private let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")
    private let otherEntry = DrinkPrefill(volumeMl: 330, abv: 0.07, customName: "Porter", icon: "🍺")

    // MARK: - Volume

    @Test func test_anEntrysVolumePutBackOnTheNextVisit_bringsBackTheVolumePickedBefore() {
        draft.visit(.beer) { $0.volumeMl = 1000 }
        draft.visit(.beer, entry: entry) { $0.volumeMl = 250 }
        draft.visit(.beer, entry: entry) { $0.volumeMl = 440 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).volumeMl == 1000)
    }

    @Test func test_anotherEntrysVolumePutBack_keepsTheVolumeOfTheFirstEntry() {
        draft.visit(.beer, entry: entry) { $0.volumeMl = 250 }
        draft.visit(.beer, entry: otherEntry) { $0.volumeMl = 1000 }
        draft.visit(.beer, entry: otherEntry) { $0.volumeMl = 330 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).volumeMl == 250)
    }

    @Test func test_anEntrysVolumePutBack_bringsBackTheVolumePickedForAPhrase() {
        draft.visit(.beer, phrase: "Żywiec") { $0.volumeMl = 1000 }
        draft.visit(.beer, entry: entry) { $0.volumeMl = 250 }
        draft.visit(.beer, entry: entry) { $0.volumeMl = 440 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine, phrase: "Tyskie").volumeMl == 1000)
    }

    /// The newest volume still wins on a type, and putting it back there forgets the older ones.
    @Test func test_anEntrysVolume_followsToAType_andIsForgottenWhenPutBackThere() {
        draft.visit(.beer) { $0.volumeMl = 1000 }
        draft.visit(.beer, entry: entry) { $0.volumeMl = 250 }
        #expect(draft.visit(.wine).volumeMl == 250)
        draft.visit(.wine) { $0.volumeMl = DrinkTypePreset.wine.defaultVolumeMl }
        #expect(!draft.hasChanges)
        #expect(draft.visit(.beer).volumeMl == DrinkTypePreset.beer.defaultVolumeMl)
    }

    // MARK: - Strength

    @Test func test_anEntrysStrengthPutBackOnTheNextVisit_bringsBackTheStrengthPickedBefore() {
        draft.visit(.beer) { $0.abv = 0.12 }
        draft.visit(.beer, entry: entry) { $0.abv = 0.06 }
        draft.visit(.beer, entry: entry) { $0.abv = 0.053 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).abv == 0.12)
    }

    @Test func test_anotherEntrysStrengthPutBack_keepsTheStrengthOfTheFirstEntry() {
        draft.visit(.beer, entry: entry) { $0.abv = 0.06 }
        draft.visit(.beer, entry: otherEntry) { $0.abv = 0.12 }
        draft.visit(.beer, entry: otherEntry) { $0.abv = 0.07 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).abv == 0.06)
    }

    @Test func test_anEntrysStrengthPutBack_bringsBackTheStrengthPickedForAPhrase() {
        draft.visit(.beer, phrase: "Żywiec") { $0.abv = 0.12 }
        draft.visit(.beer, entry: entry) { $0.abv = 0.06 }
        draft.visit(.beer, entry: entry) { $0.abv = 0.053 }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine, phrase: "Tyskie").abv == 0.12)
    }

    @Test func test_anEntrysStrength_followsToAType_andIsForgottenWhenPutBackThere() {
        draft.visit(.beer) { $0.abv = 0.12 }
        draft.visit(.beer, entry: entry) { $0.abv = 0.06 }
        #expect(draft.visit(.wine).abv == 0.06)
        draft.visit(.wine) { $0.abv = DrinkTypePreset.wine.defaultABV }
        #expect(!draft.hasChanges)
        #expect(draft.visit(.beer).abv == DrinkTypePreset.beer.defaultABV)
    }
}
