import Foundation
import Testing
@testable import drinkpulse

/// What the open Add Drink sheet remembers between visits to step 2. The strength memory of the
/// "Low or No Alcohol" capsules is covered in `AddDrinkDraftLowAlcoholTests`, a searched name in
/// `AddDrinkDraftSearchedNameTests`.
@MainActor
struct AddDrinkDraftTests {

    private let draft = AddDrinkDraft()
    private let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")
    private let otherEntry = DrinkPrefill(volumeMl: 330, abv: 0.07, customName: "Porter", icon: "🍺")

    // MARK: - No changes

    @Test func test_nothingOpened_hasNoChanges() {
        #expect(!draft.hasChanges)
    }

    @Test func test_openedAndUntouched_hasNoChanges() {
        draft.visit(.beer)
        #expect(!draft.hasChanges)
        draft.visit(.beer, entry: entry)
        #expect(!draft.hasChanges)
        draft.visit(.wine)
        #expect(!draft.hasChanges)
    }

    // MARK: - Same type again

    @Test func test_sameType_bringsBackEveryChangedField() {
        let left = draft.visit(.beer) {
            $0.customName = " Hazy "
            $0.volumeMl = 330
            $0.abv = 0.065
            $0.count = 2
            $0.date = DraftVisit.noon.addingTimeInterval(-3600)
            $0.notes = "With dinner "
            $0.priceText = "5,"
            $0.currency = "JPY"
        }
        #expect(draft.visit(.beer, at: 600) == left)
        #expect(draft.hasChanges)
    }

    @Test func test_sameType_bringsBackACurrencyWithoutAPrice() {
        draft.visit(.beer) { $0.currency = "JPY" }
        #expect(draft.visit(.beer).currency == "JPY")
        #expect(!draft.hasChanges)
    }

    @Test(arguments: DrinkFormField.allCases.filter { $0 != .category })
    func test_aFieldPutBackOnTheNextVisit_leavesNoChanges(field: DrinkFormField) {
        let first = DraftVisit.start(.beer)
        draft.visit(.beer, change: field.change)
        #expect(draft.hasChanges)
        draft.visit(.beer, at: 600) { field.restore(&$0, from: first) }
        #expect(!draft.hasChanges)
    }

    // MARK: - Date

    @Test func test_anUnchangedDate_takesTheNewStartDate() {
        draft.visit(.beer) { $0.notes = "With dinner" }
        #expect(draft.visit(.beer, at: 600).date == DraftVisit.noon.addingTimeInterval(600))
        #expect(draft.visit(.wine, at: 1200).date == DraftVisit.noon.addingTimeInterval(1200))
    }

    @Test func test_aChangedDate_staysForAnotherType_andCanBePutBack() {
        let picked = DraftVisit.noon.addingTimeInterval(-3600)
        draft.visit(.beer) { $0.date = picked }
        #expect(draft.visit(.wine, at: 600).date == picked)
        #expect(draft.hasChanges)
        draft.visit(.champagne, at: 1200) { $0.date = DraftVisit.noon }
        #expect(!draft.hasChanges)
    }

    // MARK: - Another type

    @Test func test_otherType_keepsChangedFields_andTakesItsOwnDefaults() {
        draft.visit(.beer) {
            $0.customName = "Hazy"
            $0.count = 2
            $0.notes = "With dinner"
            $0.priceText = "5"
            $0.currency = "JPY"
        }
        let wine = draft.visit(.wine)
        #expect(wine.category == .wine)
        #expect(wine.volumeMl == DrinkTypePreset.wine.defaultVolumeMl)
        #expect(wine.abv == DrinkTypePreset.wine.defaultABV)
        #expect(wine.customName == "Hazy")
        #expect(wine.count == 2)
        #expect(wine.notes == "With dinner")
        #expect(wine.priceText == "5")
        #expect(wine.currency == "JPY")
    }

    @Test func test_otherType_keepsAChangedVolumeAndStrength() {
        draft.visit(.beer) { $0.volumeMl = 330; $0.abv = 0.065 }
        let wine = draft.visit(.wine)
        #expect(wine.volumeMl == 330)
        #expect(wine.abv == 0.065)
    }

    /// 12.5 % is the default of Wine, so there the user's strength looks untouched.
    @Test func test_aPickThatEqualsTheNextDefault_isRemembered() {
        let pick = DrinkTypePreset.wine.defaultABV
        draft.visit(.beer) { $0.abv = pick }
        draft.visit(.wine)
        #expect(draft.hasChanges)
        #expect(draft.visit(.beer).abv == pick)
    }

    @Test func test_aStrengthPutBackOnTheSecondVisit_isNoPick() {
        draft.visit(.beer) { $0.abv = 0.12 }
        draft.visit(.beer) { $0.abv = DrinkTypePreset.beer.defaultABV }
        #expect(draft.visit(.wine).abv == DrinkTypePreset.wine.defaultABV)
        #expect(!draft.hasChanges)
    }

    // MARK: - An entry wins

    @Test(arguments: [false, true])
    func test_anEntry_winsWithServingStrengthAndName(fromAnotherEntry: Bool) {
        draft.visit(.beer, entry: fromAnotherEntry ? otherEntry : nil) {
            $0.volumeMl = 500
            $0.abv = 0.12
            $0.customName = "Hazy"
            $0.count = 2
            $0.date = DraftVisit.noon.addingTimeInterval(-3600)
            $0.notes = "With dinner"
            $0.priceText = "5"
            $0.currency = "JPY"
        }
        let opened = draft.visit(.beer, entry: entry)
        #expect(opened.volumeMl == 440)
        #expect(opened.abv == 0.053)
        #expect(opened.customName == "Tyskie")
        #expect(opened.count == 2)
        #expect(opened.date == DraftVisit.noon.addingTimeInterval(-3600))
        #expect(opened.notes == "With dinner")
        #expect(opened.priceText == "5")
        #expect(opened.currency == "JPY")
    }

    @Test(arguments: ["Hazy", ""])
    func test_theSameEntryAgain_bringsBackAllChanges(name: String) {
        let left = draft.visit(.beer, entry: entry) {
            $0.volumeMl = 330
            $0.abv = 0.065
            $0.customName = name
            $0.notes = "With dinner"
        }
        #expect(draft.visit(.beer, entry: entry) == left)
        #expect(draft.hasChanges)
    }

    // MARK: - Detour through an entry

    @Test func test_detour_theEntryShowsItsOwnStrength_andTheTypeGetsThePickBack() {
        draft.visit(.beer) { $0.abv = 0.12 }
        #expect(draft.visit(.beer, entry: entry).abv == 0.053)
        #expect(draft.visit(.beer, entry: entry).abv == 0.053)
        #expect(draft.hasChanges)
        #expect(draft.visit(.beer).abv == 0.12)
    }

    @Test func test_aStrengthChangedOnAnEntry_followsToAType_butNotBackToTheEntry() {
        draft.visit(.beer, entry: entry) { $0.abv = 0.065 }
        #expect(draft.visit(.wine).abv == 0.065)
        #expect(draft.visit(.beer, entry: entry).abv == 0.053)
    }

    @Test func test_theEntrysOwnName_doesNotFollowToAType() {
        draft.visit(.beer, entry: entry)
        #expect(draft.visit(.wine).customName.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test func test_aSpaceAddedToTheEntrysName_isNoPick() {
        draft.visit(.beer, entry: entry) { $0.customName = "Tyskie " }
        #expect(draft.visit(.wine).customName.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test func test_anEntrysNamePutBackOnTheNextVisit_isNoPick() {
        draft.visit(.beer, entry: entry) { $0.customName = "Hazy" }
        draft.visit(.beer, entry: entry) { $0.customName = "Tyskie" }
        #expect(!draft.hasChanges)
        #expect(draft.visit(.wine).customName.isEmpty)
    }

    /// A blank name is what a plain type starts with, so it is not worth a question there.
    @Test func test_anEntrysNameClearedByTheUser_isNoChangeOnAType() {
        draft.visit(.beer, entry: entry) { $0.customName = "" }
        draft.visit(.wine)
        #expect(!draft.hasChanges)
    }

    @Test(arguments: [DrinkFormField.volume, .strength, .name])
    func test_anUntouchedEntry_asksOnlyForAnEarlierPick(field: DrinkFormField) {
        let first = draft.visit(.beer)
        draft.visit(.beer, change: field.change)
        draft.visit(.beer, entry: entry)
        #expect(draft.hasChanges)

        let restored = AddDrinkDraft()
        var values = restored.visit(.beer, change: field.change)
        field.restore(&values, from: first)
        restored.update(values)
        restored.visit(.beer, entry: entry)
        #expect(!restored.hasChanges)
    }
}

/// One visit to step 2, as the form does it: open, change, report the change.
@MainActor
enum DraftVisit {
    /// The start of a minute.
    static let noon = Date(timeIntervalSinceReferenceDate: 800_020_800)

    static func start(
        _ category: DrinkCategory, entry: DrinkPrefill? = nil, phrase: String? = nil,
        at seconds: TimeInterval = 0
    ) -> DrinkFormValues {
        let preset = DrinkTypePreset.preset(for: category)
        return DrinkFormValues(
            category: category,
            volumeMl: entry?.volumeMl ?? preset.defaultVolumeMl,
            abv: entry?.abv ?? preset.defaultABV,
            lastNormalABV: nil, count: 1, date: noon.addingTimeInterval(seconds),
            customName: phrase ?? entry?.customName ?? "", notes: "", priceText: "", currency: nil,
            profileCurrency: "EUR"
        )
    }
}

extension AddDrinkDraft {
    /// Opens a past drink (`entry`), a type for a searched name (`phrase`) or a type from the list.
    /// Returns the values the form shows when the user leaves it.
    @discardableResult
    func visit(
        _ category: DrinkCategory, entry: DrinkPrefill? = nil, phrase: String? = nil,
        at seconds: TimeInterval = 0,
        change: (inout DrinkFormValues) -> Void = { _ in }
    ) -> DrinkFormValues {
        let source: DrinkFormSource = entry.map { .pastDrink($0) } ?? phrase.map { .searchedName($0) } ?? .type
        var values = open(
            DraftVisit.start(category, entry: entry, phrase: phrase, at: seconds), source: source)
        change(&values)
        update(values)
        return values
    }
}
