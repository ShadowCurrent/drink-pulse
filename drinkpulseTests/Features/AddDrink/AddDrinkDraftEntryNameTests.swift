import Testing
@testable import drinkpulse

/// A name typed on a type stays in the draft, whatever the user does to the name of a past drink.
/// Other rules of the draft are covered in `AddDrinkDraftTests`.
@MainActor
struct AddDrinkDraftEntryNameTests {

    private let draft = AddDrinkDraft()
    private let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")
    private let otherEntry = DrinkPrefill(volumeMl: 330, abv: 0.07, customName: "Porter", icon: "🍺")
    private let unnamedEntry = DrinkPrefill(volumeMl: 500, abv: 0.05, customName: nil, icon: "🍺")

    @Test func test_aSpaceAddedToAnEntrysName_keepsTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: entry) { $0.customName = "Tyskie " }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).customName == "Hazy")
    }

    @Test func test_aSpaceOnAnUnnamedEntry_keepsTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: unnamedEntry) { $0.customName = " " }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).customName == "Hazy")
    }

    @Test func test_anEntrysNamePutBackOnTheNextVisit_bringsBackTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: entry) { $0.customName = "Stout" }
        draft.visit(.beer, entry: entry) { $0.customName = "Tyskie" }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).customName == "Hazy")
    }

    @Test func test_anEntrysNameCleared_keepsTheNameTypedBefore() {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: entry) { $0.customName = "" }
        #expect(draft.visit(.wine).customName == "Hazy")
        #expect(draft.hasChanges)
    }

    @Test func test_anotherEntrysNamePutBack_keepsTheNameOfTheFirstEntry() {
        draft.visit(.beer, entry: entry) { $0.customName = "Stout" }
        draft.visit(.beer, entry: otherEntry) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: otherEntry) { $0.customName = "Porter" }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).customName == "Stout")
    }

    @Test func test_aSpaceAddedOnALaterVisit_keepsTheEntrysEarlierName() {
        draft.visit(.beer, entry: entry) { $0.customName = "Stout" }
        draft.visit(.beer, entry: otherEntry)
        draft.visit(.beer, entry: entry) { $0.customName = "Tyskie " }
        #expect(draft.hasChanges)
        #expect(draft.visit(.wine).customName == "Stout")
    }

    /// The newest name still wins on a type, and what the user does to it there is final.
    @Test(arguments: ["", "Lager"])
    func test_anEntrysNewName_followsToAType_andIsReplacedThere(name: String) {
        draft.visit(.beer) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: entry) { $0.customName = "Stout" }
        #expect(draft.visit(.wine).customName == "Stout")
        draft.visit(.wine) { $0.customName = name }
        #expect(draft.hasChanges == !name.isEmpty)
        #expect(draft.visit(.champagne).customName == name)
    }
}
