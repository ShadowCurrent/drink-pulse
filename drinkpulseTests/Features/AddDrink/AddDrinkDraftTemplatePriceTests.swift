import Testing
@testable import drinkpulse

/// A price typed on a template and its currency, across several forms: the template's currency goes when
/// the price goes, and a typed price or note goes only when the user saw it.
@MainActor
struct AddDrinkDraftTemplatePriceTests {

    private let draft = AddDrinkDraft()
    private let red = AddDrinkDraftTemplateTests.template("Cellar Red", price: 7.5, currency: "PLN", notes: "Cellar")
    private let white = AddDrinkDraftTemplateTests.template("Cellar White", price: 6, currency: "GBP", notes: "Fridge")
    private let entry = DrinkPrefill(volumeMl: 440, abv: 0.053, customName: "Tyskie", icon: "🍺")

    /// The forms that show a price typed elsewhere.
    private var otherSources: [DrinkFormSource] { [.type, .searchedName("Żywiec"), .pastDrink(entry)] }

    // MARK: - The template's currency goes with the price

    @Test func aPriceFromATemplateDeletedElsewhere_takesItsCurrencyAlong() {
        for source in otherSources {
            draft.visit(red) { $0.priceText = "8" }
            let shown = draft.visit(.beer, source: source) { $0.priceText = "" }
            #expect(shown.currency == "PLN", "The open form does not change under the user")
            for next in otherSources {
                let opened = draft.visit(.wine, source: next)
                #expect(opened.priceText.isEmpty)
                #expect(opened.currency == nil, "\(source), then \(next)")
            }
            #expect(!draft.hasChanges)
        }
    }

    @Test func theSameFormAgain_followsTheProfile_afterThePriceWasDeleted() {
        for source in otherSources {
            draft.visit(red) { $0.priceText = "8" }
            draft.visit(.beer, source: source) { $0.priceText = "" }
            #expect(draft.visit(.beer, source: source).currency == nil)
            draft.visit(.beer, source: source) { $0.priceText = "5" }
            #expect(draft.visit(.wine).savedCurrency == "EUR")
            draft.visit(.wine) { $0.priceText = "" }
        }
    }

    @Test func aReplacedPrice_keepsTheCurrency_untilItIsDeletedToo() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(.beer) { $0.priceText = "9" }
        let wine = draft.visit(.wine)
        #expect(wine.priceText == "9")
        #expect(wine.currency == "PLN")
        draft.visit(.wine) { $0.priceText = "" }
        #expect(draft.visit(.beer).currency == nil)
    }

    @Test func aPriceDeletedOnItsTemplate_leavesNoCurrency() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(red) { $0.priceText = "" }
        #expect(draft.visit(.beer).currency == nil)
        #expect(!draft.hasChanges)
    }

    @Test func aPriceDeletedOnAnotherTemplate_keepsTheOneTypedBefore() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(white) { $0.priceText = "" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.currency == "PLN")
        draft.visit(.beer) { $0.priceText = "" }
        #expect(draft.visit(.wine).currency == nil)
    }

    // MARK: - A picked currency stays

    @Test func aCurrencyPickedWithThePrice_staysWhenThePriceIsDeleted() {
        for source in otherSources {
            draft.visit(red) { $0.priceText = "8"; $0.currency = "JPY" }
            draft.visit(.beer, source: source) { $0.priceText = "" }
            #expect(draft.visit(.wine).currency == "JPY")
            draft.visit(.wine) { $0.currency = nil }
        }
    }

    @Test func aCurrencyPickedOnTheTypeThatShowsThePrice_stays() {
        draft.visit(red) { $0.priceText = "8" }
        draft.visit(.beer) { $0.currency = "JPY"; $0.priceText = "" }
        #expect(draft.visit(.wine).currency == "JPY")
    }

    @Test(arguments: ["", "5"], ["", "9"])
    func aCurrencyPickedBeforeTheTemplate_comesBack(typedBefore: String, typedAfter: String) {
        draft.visit(.beer) { $0.priceText = typedBefore; $0.currency = "JPY" }
        draft.visit(red) { $0.priceText = "8" }
        let beer = draft.visit(.beer) { $0.priceText = typedAfter }
        #expect(beer.currency == "PLN")
        draft.visit(.champagne) { $0.priceText = "" }
        let wine = draft.visit(.wine)
        #expect(wine.priceText.isEmpty)
        #expect(wine.currency == "JPY")
    }

    @Test func aCurrencyPickedForTheTemplatesPrice_stays_whenOnlyThePriceIsPutBack() {
        draft.visit(red) { $0.priceText = "8"; $0.currency = "JPY" }
        draft.visit(red) { $0.priceText = "7.5" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText.isEmpty)
        #expect(beer.currency == "JPY")
    }

    /// The form is in the template's currency again on the later visit, so only the earlier pick knows JPY.
    @Test func aCurrencyPickedOnATemplate_comesBack_afterAPriceTypedOnALaterVisit() {
        draft.visit(red) { $0.currency = "JPY" }
        #expect(draft.visit(.beer).currency == "JPY")
        #expect(draft.visit(red) { $0.priceText = "9" }.currency == "PLN")
        let beer = draft.visit(.beer) { $0.priceText = "" }
        #expect(beer.currency == "PLN", "The open form does not change under the user")
        #expect(draft.visit(.wine).currency == "JPY")
    }

    @Test func aCurrencyPutBackOnItsTemplate_isNoPickAnyMore() {
        draft.visit(red) { $0.priceText = "8"; $0.currency = "JPY" }
        draft.visit(red) { $0.currency = "PLN" }
        #expect(draft.visit(.beer) { $0.priceText = "" }.currency == "PLN")
        #expect(draft.visit(.wine).currency == nil)
    }

    // MARK: - Only what the form showed can be removed on it

    @Test(arguments: ["", "7.5", "7.50"], ["", " ", "Cellar"])
    func templateOpenedAgainWithItsOwnValues_keepsThePicksItDidNotShow(price: String, notes: String) {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        draft.visit(.beer)
        let again = draft.visit(red) { $0.priceText = price; $0.notes = notes }
        #expect(again.currency == "PLN")
        #expect(draft.hasChanges)

        // Also on a further visit of the same form, which opens with the cleared fields.
        draft.visit(red) { $0.priceText = "7.5"; $0.notes = "Cellar" }
        #expect(draft.hasChanges)
        let beer = draft.visit(.beer)
        #expect(beer.priceText == "8")
        #expect(beer.currency == "PLN")
        #expect(beer.notes == "Gift")
        #expect(draft.hasChanges)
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

    @Test func templateOpenedAgain_aNewPickReplacesTheOneItDidNotShow() {
        draft.visit(red) { $0.priceText = "8"; $0.notes = "Gift" }
        draft.visit(.beer)
        draft.visit(red) { $0.priceText = "9"; $0.notes = "Party" }
        draft.visit(red) { $0.priceText = ""; $0.notes = "" }
        let beer = draft.visit(.beer)
        #expect(beer.priceText.isEmpty)
        #expect(beer.currency == nil)
        #expect(beer.notes.isEmpty)
        #expect(!draft.hasChanges)
    }

    @Test(arguments: ["", "7.5"])
    func aCurrencyPickedBeforeThePrice_stays_whenThatPriceIsRemovedOnItsTemplate(price: String) {
        draft.visit(red) { $0.currency = "JPY" }
        draft.visit(.beer)
        draft.visit(red) { $0.priceText = "9" }
        draft.visit(red) { $0.priceText = price }
        let wine = draft.visit(.wine)
        #expect(wine.priceText.isEmpty)
        #expect(wine.currency == "JPY")
    }

    @Test func aCurrencyPickedBeforeThePrice_goes_whenAnotherOneIsPutBackWithThePrice() {
        draft.visit(red) { $0.currency = "JPY" }
        draft.visit(red) { $0.priceText = "9"; $0.currency = "GBP" }
        draft.visit(red) { $0.priceText = ""; $0.currency = "PLN" }
        #expect(draft.visit(.wine).currency == nil)
        #expect(!draft.hasChanges)
    }
}
