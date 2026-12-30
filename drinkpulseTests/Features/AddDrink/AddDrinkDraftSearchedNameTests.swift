import Foundation
import Testing
@testable import drinkpulse

/// Which name a form started from a searched name shows, and what follows to and from it.
@MainActor
struct AddDrinkDraftSearchedNameTests {

    private let draft = AddDrinkDraft()
    private let phrase = "Żywiec"
    private let otherPhrase = "Tyskie"
    private let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Porter", icon: "🍺")

    // MARK: - The same form again

    @Test func test_untouchedForm_showsThePhraseAndTypeDefaults_andHasNoChanges() {
        let beer = draft.visit(.beer, phrase: phrase)
        #expect(beer.customName == phrase)
        #expect(beer.volumeMl == DrinkTypePreset.beer.defaultVolumeMl)
        #expect(beer.abv == DrinkTypePreset.beer.defaultABV)
        #expect(!draft.hasChanges)
    }

    @Test(arguments: ["Żywiec 0.0", ""])
    func test_sameTypeAndPhrase_bringsBackTheForm(name: String) {
        let left = draft.visit(.beer, phrase: phrase) {
            $0.customName = name
            $0.volumeMl = 330
            $0.notes = "With dinner"
        }
        #expect(draft.visit(.beer, phrase: phrase) == left)
        #expect(draft.hasChanges)
    }

    // MARK: - A new phrase wins

    @Test(arguments: [DrinkCategory.beer, .wine])
    func test_anotherPhrase_winsOverTheOldPhraseAndTheOldCorrection(next: DrinkCategory) {
        draft.visit(.beer, phrase: phrase)
        #expect(draft.visit(next, phrase: otherPhrase).customName == otherPhrase)
        #expect(!draft.hasChanges)

        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        #expect(draft.visit(next, phrase: otherPhrase).customName == otherPhrase)
        #expect(draft.hasChanges)
    }

    @Test func test_aPhrase_winsOverANameTypedBefore_whichStillAsks() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        #expect(draft.visit(.beer, phrase: phrase).customName == phrase)
        #expect(draft.hasChanges)
        #expect(draft.visit(.beer).customName == "Hazy")
    }

    // MARK: - A corrected name

    @Test func test_aCorrectedName_followsToAnotherType_withTheSamePhrase() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        #expect(draft.visit(.wine, phrase: phrase).customName == "Żywiec 0.0")
        #expect(draft.hasChanges)
    }

    @Test func test_aCorrectedName_followsToAPlainType() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        #expect(draft.visit(.wine).customName == "Żywiec 0.0")
        #expect(draft.hasChanges)
    }

    @Test(arguments: ["Żywiec", "Żywiec "])
    func test_aCorrectionPutBack_isNoPick(name: String) {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        draft.visit(.beer, phrase: phrase) { $0.customName = name }
        #expect(!draft.hasChanges)
        #expect(draft.visit(.wine, phrase: phrase).customName == phrase)
        #expect(draft.visit(.wine).customName.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test func test_aCorrectionPutBack_leavesTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        draft.visit(.beer, phrase: phrase) { $0.customName = phrase }
        #expect(draft.hasChanges)
        #expect(draft.visit(.beer).customName == "Hazy")
    }

    @Test func test_detourToAnotherPhrase_keepsEachCorrectionWithItsPhrase() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        #expect(draft.visit(.beer, phrase: otherPhrase).customName == otherPhrase)
        #expect(draft.visit(.beer, phrase: phrase).customName == "Żywiec 0.0")
        draft.visit(.beer, phrase: otherPhrase) { $0.customName = "Tyskie Gronie" }
        #expect(draft.visit(.wine, phrase: phrase).customName == "Żywiec 0.0")
        #expect(draft.visit(.wine, phrase: otherPhrase).customName == "Tyskie Gronie")
        #expect(draft.visit(.wine).customName == "Tyskie Gronie")
    }

    /// The correction is still kept for its phrase, so closing asks.
    @Test func test_aCorrectionClearedOnAPlainType_staysAwayFromTypes_butNotFromItsPhrase() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        draft.visit(.wine) { $0.customName = "" }
        #expect(draft.hasChanges)
        #expect(draft.visit(.champagne).customName.isEmpty)
        #expect(draft.visit(.wine, phrase: phrase).customName == "Żywiec 0.0")
    }

    @Test func test_aNameTypedOnAPlainType_doesNotReplaceACorrection() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        draft.visit(.wine) { $0.customName = "House Red" }
        #expect(draft.visit(.champagne).customName == "House Red")
        #expect(draft.visit(.wine, phrase: phrase).customName == "Żywiec 0.0")
    }

    // MARK: - A cleared name

    @Test(arguments: ["", " "])
    func test_aClearedName_comesBackAsThePhrase_onAnotherType(name: String) {
        draft.visit(.beer, phrase: phrase) { $0.customName = name }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine, phrase: phrase).customName == phrase)
        #expect(!draft.hasChanges)
    }

    @Test func test_aClearedCorrection_isForgotten() {
        draft.visit(.beer, phrase: phrase) { $0.customName = "Żywiec 0.0" }
        draft.visit(.beer, phrase: phrase) { $0.customName = "" }
        #expect(draft.visit(.wine, phrase: phrase).customName == phrase)
        #expect(draft.visit(.wine).customName.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test func test_aClearedName_leavesTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, phrase: phrase) { $0.customName = "" }
        #expect(draft.visit(.beer).customName == "Hazy")
    }

    // MARK: - An untouched phrase

    @Test func test_anUntouchedPhrase_doesNotFollowToAPlainTypeOrAPastDrink() {
        draft.visit(.beer, phrase: phrase)
        #expect(draft.visit(.beer).customName.isEmpty)
        draft.visit(.beer, phrase: phrase)
        #expect(draft.visit(.beer, entry: entry).customName == "Porter")
        #expect(!draft.hasChanges)
    }

    // MARK: - The other fields

    @Test func test_volumeStrengthAndOtherPicks_followToAPhrase() {
        let picked = DraftVisit.noon.addingTimeInterval(-3600)
        draft.visit(.beer) {
            $0.volumeMl = 330
            $0.abv = 0.065
            $0.count = 2
            $0.date = picked
            $0.notes = "With dinner"
            $0.priceText = "5"
            $0.currency = "JPY"
        }
        let wine = draft.visit(.wine, phrase: phrase)
        #expect(wine.customName == phrase)
        #expect(wine.volumeMl == 330)
        #expect(wine.abv == 0.065)
        #expect(wine.count == 2)
        #expect(wine.date == picked)
        #expect(wine.notes == "With dinner")
        #expect(wine.priceText == "5")
        #expect(wine.currency == "JPY")
    }

    @Test func test_aVolumeChangedOnAPhrase_followsToAnotherPhrase_andAsks() {
        draft.visit(.beer, phrase: phrase) { $0.volumeMl = 330 }
        let wine = draft.visit(.wine, phrase: otherPhrase)
        #expect(wine.volumeMl == 330)
        #expect(wine.customName == otherPhrase)
        #expect(draft.hasChanges)
    }
}
