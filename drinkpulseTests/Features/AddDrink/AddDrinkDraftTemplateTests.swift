import Foundation
import Testing
@testable import drinkpulse

/// A template as the source of step 2: it shows its own price, currency and notes, they never reach another
/// drink, and what the user typed on another form is never lost without a question. A template's volume,
/// strength and name follow the rules of an entry in `AddDrinkDraftTests`.
@MainActor
struct AddDrinkDraftTemplateTests {

    private let draft = AddDrinkDraft()
    private let red = template("Cellar Red", price: 7.5, currency: "PLN", notes: "Cellar")
    private let white = template("Cellar White", price: 6, currency: "GBP", notes: "Fridge")
    private let plain = template("House Lager")

    private static func template(
        _ name: String, price: Double? = nil, currency: String? = nil, notes: String? = nil
    ) -> TemplateValues {
        TemplateValues(DrinkTemplate(
            name: name, category: .wine, defaultVolumeMl: 187, abv: 0.135, icon: "🍷",
            price: price, priceCurrency: currency, notes: notes))
    }

    // MARK: - The template wins on its own form

    @Test func template_opensWithItsOwnPriceAndNotes_afterOthersWereTyped() {
        draft.visit(.beer) {
            $0.priceText = "5"
            $0.currency = "JPY"
            $0.notes = "With dinner"
            $0.volumeMl = 330
            $0.abv = 0.065
            $0.customName = "Hazy"
        }
        let opened = draft.visit(red)
        #expect(opened.priceText == "7.5")
        #expect(opened.currency == "PLN")
        #expect(opened.notes == "Cellar")
        #expect(opened.volumeMl == 187)
        #expect(opened.abv == 0.135)
        #expect(opened.customName == "Cellar Red")
    }

    @Test func templateWithoutPriceAndNotes_staysEmpty_afterOthersWereTyped() {
        draft.visit(.beer) { $0.priceText = "5"; $0.currency = "JPY"; $0.notes = "With dinner" }
        let opened = draft.visit(plain)
        #expect(opened.priceText.isEmpty)
        #expect(opened.currency == nil)
        #expect(opened.notes.isEmpty)
        #expect(draft.hasChanges)
    }

    @Test func anotherTemplate_opensWithItsOwnValues_afterAChangeOnTheFirst() {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        let opened = draft.visit(white)
        #expect(opened.priceText == "6")
        #expect(opened.currency == "GBP")
        #expect(opened.notes == "Fridge")
        #expect(draft.hasChanges)
    }

    // MARK: - The template's price and notes stay with it

    @Test func untouchedTemplate_leavesNothingBehind() {
        let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")
        for next in [DrinkFormSource.type, .searchedName("Żywiec"), .pastDrink(entry)] {
            draft.visit(red)
            let opened = draft.visit(.beer, source: next)
            #expect(opened.priceText.isEmpty)
            #expect(opened.currency == nil)
            #expect(opened.notes.isEmpty)
            #expect(!draft.hasChanges)
        }
    }

    /// The same number or text in another form is no change by the user.
    @Test(arguments: ["7.50", "7,5", " 7.5", "-7.5"], ["Cellar ", "\nCellar"])
    func aRewrittenPriceOrASpace_isNoPick(price: String, notes: String) {
        draft.visit(red) { $0.priceText = price; $0.notes = notes }
        #expect(!draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText.isEmpty)
        #expect(beer.notes.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test func priceAndNotesPutBackOnTheNextVisit_areNoPicks() {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        draft.visit(red) { $0.priceText = "7.50"; $0.notes = "Cellar " }
        #expect(!draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText.isEmpty)
        #expect(beer.currency == nil)
        #expect(beer.notes.isEmpty)
    }

    /// Without its price the picked currency would turn the template's 7.5 into a price of Beer.
    @Test func aCurrencyPickedForTheTemplatesPrice_takesNoPriceAlong() {
        draft.visit(red) { $0.currency = "JPY" }
        #expect(draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText.isEmpty)
        #expect(beer.currency == "JPY")
        #expect(!draft.hasChanges)
    }

    // MARK: - What the user typed is not lost

    @Test func template_untouched_alone_hasNoChanges() {
        draft.visit(red)
        #expect(!draft.hasChanges)
    }

    @Test(arguments: [DrinkFormField.price, .notes])
    func template_untouched_afterATypedPrice_stillHasChanges(field: DrinkFormField) {
        let first = draft.visit(.beer)
        draft.visit(.beer, change: field.change)
        draft.visit(red)
        #expect(draft.hasChanges)

        draft.visit(.beer) { field.restore(&$0, from: first) }
        draft.visit(red)
        #expect(!draft.hasChanges)
    }

    /// A currency without a price stores nothing, so there is nothing to lose.
    @Test func template_untouched_afterAPickedCurrency_hasNoChanges() {
        draft.visit(.beer) { $0.currency = "JPY" }
        draft.visit(red)
        #expect(!draft.hasChanges)
        #expect(draft.visit(.beer).currency == "JPY")
    }

    /// Nothing of these is stored either.
    @Test func template_untouched_afterABlankNoteAndAnUnreadablePrice_hasNoChanges() {
        draft.visit(.beer) { $0.notes = " "; $0.priceText = "-" }
        draft.visit(red)
        #expect(!draft.hasChanges)
    }

    @Test func backToTheType_bringsTheTypedPriceBack() {
        draft.visit(.beer) { $0.priceText = "5,"; $0.currency = "JPY"; $0.notes = "With dinner " }
        draft.visit(red)
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "5,")
        #expect(beer.currency == "JPY")
        #expect(beer.notes == "With dinner ")
        #expect(draft.hasChanges)
    }

    @Test(arguments: ["", " ", "7.50"], ["", " ", "Cellar "])
    func aClearedOrRewrittenTemplateField_keepsWhatWasTypedBefore(price: String, notes: String) {
        draft.visit(.beer) { $0.priceText = "5"; $0.currency = "JPY"; $0.notes = "With dinner" }
        draft.visit(red) { $0.priceText = price; $0.notes = notes }
        #expect(draft.hasChanges)
        let wine = draft.visit(.wine)
        #expect(wine.priceText == "5")
        #expect(wine.currency == "JPY")
        #expect(wine.notes == "With dinner")
    }

    @Test func aChangePutBackOnTheTemplate_bringsBackWhatWasTypedBefore() {
        draft.visit(.beer) { $0.priceText = "5"; $0.currency = "JPY"; $0.notes = "With dinner" }
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        draft.visit(red) { $0.priceText = "7.5"; $0.notes = "Cellar" }
        #expect(draft.hasChanges)
        let wine = draft.visit(.wine)
        #expect(wine.priceText == "5")
        #expect(wine.currency == "JPY")
        #expect(wine.notes == "With dinner")
    }

    /// 5 JPY must not become 5 GBP.
    @Test func aCurrencyPickedOnATemplate_doesNotChangeAPriceTypedBefore() {
        draft.visit(.beer) { $0.priceText = "5"; $0.currency = "JPY" }
        draft.visit(red) { $0.currency = "GBP" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "5")
        #expect(beer.currency == "JPY")
    }

    @Test func aCurrencyPickedOnALaterVisit_keepsThePriceTypedOnTheEarlierOne() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(.beer)
        draft.visit(red) { $0.currency = "JPY" }
        draft.visit(white)
        #expect(draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.currency == "PLN")
    }

    @Test func anUntouchedLaterVisit_keepsThePicksOfTheEarlierOne() {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        draft.visit(white)
        draft.visit(red)
        #expect(draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.notes == "Gift")
    }

    // MARK: - What follows

    /// With the currency it was typed in, which is the template's.
    @Test func aPriceAndNoteTypedOnATemplate_followToAType_andCanBeRemovedThere() {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.currency == "PLN")
        #expect(beer.notes == "Gift")
        #expect(draft.hasChanges)

        draft.visit(.beer) { $0.priceText = ""; $0.currency = nil; $0.notes = "" }
        #expect(!draft.hasChanges)
        #expect(draft.visit(.wine).priceText.isEmpty)
        #expect(draft.visit(.wine).notes.isEmpty)
    }

    @Test func aPriceTypedAgainOnTheTemplate_withAnotherCurrency_followsWithIt() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(red) { $0.currency = "JPY" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.currency == "JPY")
    }

    @Test func template_countAndDateFollow() {
        let picked = DraftVisit.noon.addingTimeInterval(-3600)
        draft.visit(.beer) { $0.count = 2; $0.date = picked }
        let opened = draft.visit(red, at: 600)
        #expect(opened.count == 2)
        #expect(opened.date == picked)
        #expect(draft.hasChanges)

        draft.visit(red) { $0.count = 3 }
        #expect(draft.visit(.wine).count == 3)
        #expect(draft.visit(.wine).date == picked)
    }

    @Test func sameTemplateAgain_showsTheLastVisit() {
        let left = draft.visit(red) {
            $0.priceText = ""
            $0.notes = "Gift "
            $0.count = 2
            $0.volumeMl = 330
            $0.customName = "Red"
        }
        #expect(draft.visit(red) == left)
        #expect(draft.hasChanges)
    }

    // MARK: - The switch

    @Test func savesTemplate_isKeptForTheSameForm_andOffForAnother() {
        #expect(!draft.savesTemplate)
        draft.visit(.beer, phrase: "Żywiec")
        draft.savesTemplate = true
        draft.visit(.beer, phrase: "Żywiec")
        #expect(draft.savesTemplate)
        draft.visit(.wine, phrase: "Żywiec")
        #expect(!draft.savesTemplate)

        draft.savesTemplate = true
        draft.visit(.wine)
        #expect(!draft.savesTemplate)
        draft.savesTemplate = true
        draft.visit(red)
        #expect(!draft.savesTemplate)
        draft.visit(.wine)
        #expect(!draft.savesTemplate, "It does not come back")
    }
}

private extension AddDrinkDraft {
    /// Opens a template as step 2 does. The profile has EUR, which no template here uses.
    @discardableResult
    func visit(
        _ template: TemplateValues, at seconds: TimeInterval = 0,
        change: (inout DrinkFormValues) -> Void = { _ in }
    ) -> DrinkFormValues {
        visit(template.category, source: .template(template), at: seconds, change: change)
    }

    @discardableResult
    func visit(
        _ category: DrinkCategory, source: DrinkFormSource, at seconds: TimeInterval = 0,
        change: (inout DrinkFormValues) -> Void = { _ in }
    ) -> DrinkFormValues {
        let start = DrinkFormValues.start(
            preset: .preset(for: category), source: source, unitSystem: .metric, abvStepPermille: 5,
            profileCurrency: "EUR", now: DraftVisit.noon.addingTimeInterval(seconds))
        var values = open(start, source: source)
        change(&values)
        update(values)
        return values
    }
}
