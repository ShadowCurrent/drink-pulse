import Foundation
import Testing
@testable import drinkpulse

/// Every field of the drink form that the user can change. `currency` comes with a price, because
/// a currency without a price is not stored.
enum DrinkFormField: CaseIterable, Sendable {
    case category, name, volume, strength, count, date, notes, price, currency

    @MainActor func change(_ values: inout DrinkFormValues) {
        switch self {
        case .category: values.category = .wine
        case .name: values.customName = "Hazy IPA"
        case .volume: values.volumeMl = 330
        case .strength: values.abv = 0.065
        case .count: values.count = 3
        case .date: values.date = values.date.addingTimeInterval(-3600)
        case .notes: values.notes = "With dinner"
        case .price: values.priceText = "7.50"
        case .currency:
            values.priceText = "5"
            values.currency = "JPY"
        }
    }

    @MainActor func restore(_ values: inout DrinkFormValues, from start: DrinkFormValues) {
        switch self {
        case .category: values.category = start.category
        case .name: values.customName = start.customName
        case .volume: values.volumeMl = start.volumeMl
        case .strength: values.abv = start.abv
        case .count: values.count = start.count
        case .date: values.date = start.date
        case .notes: values.notes = start.notes
        case .price: values.priceText = start.priceText
        case .currency:
            values.priceText = start.priceText
            values.currency = start.currency
        }
    }
}

@MainActor
struct DrinkFormValuesTests {

    /// 12:00:00 of a fixed day, the start of a minute.
    private let noon = Date(timeIntervalSinceReferenceDate: 800_020_800)

    private func form(_ change: (inout DrinkFormValues) -> Void = { _ in }) -> DrinkFormValues {
        var values = DrinkFormValues(
            category: .beer, volumeMl: 500, abv: 0.05, lastNormalABV: nil, count: 1, date: noon,
            customName: "", notes: "", priceText: "5", currency: nil, profileCurrency: "EUR"
        )
        change(&values)
        return values
    }

    // MARK: - Every field

    @Test(arguments: DrinkFormField.allCases)
    func test_aChangedField_countsAsChanged(field: DrinkFormField) {
        #expect(!form(field.change).isUnchanged(from: form()))
    }

    @Test(arguments: DrinkFormField.allCases)
    func test_aFieldPutBack_countsAsUnchanged(field: DrinkFormField) {
        var values = form(field.change)
        field.restore(&values, from: form())
        #expect(values.isUnchanged(from: form()))
    }

    // MARK: - Strength

    @Test func test_lowAlcoholTappedOnAndOff_isUnchanged() {
        var values = form()
        var toggle = LowAlcoholToggle(lastNormalABV: values.lastNormalABV)
        let options = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        for _ in 0..<2 {
            toggle.record(values.abv)
            values.abv = toggle.strength(
                tapping: .zero, current: values.abv, values: options, defaultABV: 0.05)
        }
        values.lastNormalABV = toggle.lastNormalABV
        #expect(values.lastNormalABV == 0.05)
        #expect(values.isUnchanged(from: form()))
    }

    @Test func test_anotherRememberedStrengthAlone_isNotAChange() {
        #expect(form { $0.lastNormalABV = 0.08 }.isUnchanged(from: form { $0.lastNormalABV = 0.04 }))
    }

    @Test func test_strengthsThatDifferByNoise_areUnchanged() {
        #expect(form { $0.abv = 0.05.nextUp }.isUnchanged(from: form()))
    }

    // MARK: - Name and notes

    @Test func test_surroundingWhitespace_isNotAChange() {
        let start = form { $0.customName = "Hazy IPA"; $0.notes = "With dinner" }
        let padded = form { $0.customName = " Hazy IPA \n"; $0.notes = "\nWith dinner  " }
        #expect(padded.isUnchanged(from: start))
    }

    @Test func test_onlyWhitespace_equalsEmpty() {
        let blank = form { $0.customName = "  "; $0.notes = " \n " }
        #expect(blank.isUnchanged(from: form()))
        #expect(blank.savedName == nil)
        #expect(blank.savedNotes == nil)
    }

    // MARK: - Price and currency

    @Test(arguments: ["5.0", "5,0"])
    func test_theSamePriceWrittenDifferently_isUnchanged(text: String) {
        #expect(form { $0.priceText = text }.isUnchanged(from: form()))
    }

    @Test(arguments: ["abc", "nan"])
    func test_unparseablePrice_equalsNoPrice(text: String) {
        #expect(form { $0.priceText = text }.isUnchanged(from: form { $0.priceText = "" }))
    }

    @Test func test_anotherPrice_isChanged() {
        #expect(!form { $0.priceText = "6" }.isUnchanged(from: form()))
    }

    @Test func test_theProfileCurrencyPickedExplicitly_isUnchanged() {
        #expect(form { $0.currency = "EUR" }.isUnchanged(from: form()))
    }

    @Test func test_anotherCurrency_countsOnlyWithAPrice() {
        #expect(!form { $0.currency = "JPY" }.isUnchanged(from: form()))
        let noPrice = form { $0.priceText = "" }
        let noPriceOtherCurrency = form { $0.priceText = ""; $0.currency = "JPY" }
        #expect(noPriceOtherCurrency.isUnchanged(from: noPrice))
        #expect(noPriceOtherCurrency.savedCurrency == nil)
    }

    // MARK: - Date

    @Test func test_onlyTheMinuteOfTheDateCounts() {
        let start = form { $0.date = noon.addingTimeInterval(42) }
        #expect(form().isUnchanged(from: start))
        #expect(form { $0.date = noon.addingTimeInterval(59) }.isUnchanged(from: start))
        #expect(!form { $0.date = noon.addingTimeInterval(60) }.isUnchanged(from: start))
    }
}
