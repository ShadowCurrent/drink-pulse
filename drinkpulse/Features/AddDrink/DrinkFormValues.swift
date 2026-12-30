import Foundation

/// The values on a drink form (Add Drink step 2 and Edit Drink) exactly as entered, and what Save
/// stores for them. `==` compares the raw values; `isUnchanged(from:)` compares what Save would
/// store, so a question about unsaved changes and the save itself cannot disagree.
struct DrinkFormValues: Equatable {
    var category: DrinkCategory
    var volumeMl: Double
    var abv: Double
    /// The memory of the "Low or No Alcohol" capsules (`LowAlcoholToggle`). It is not stored, so
    /// it never counts as a change.
    var lastNormalABV: Double?
    var count: Int
    var date: Date
    var customName: String
    var notes: String
    var priceText: String
    /// The currency picked on the form; `nil` follows the profile.
    var currency: String?
    var profileCurrency: String

    var savedName: String? { DrinkIdentity.trimmedName(customName) }
    var savedNotes: String? { DrinkIdentity.trimmedName(notes) }
    var savedPrice: Double? { DrinkPrice.parse(DrinkPrice.withoutMinusSign(priceText)) }
    /// A currency without a price is not stored.
    var savedCurrency: String? { savedPrice == nil ? nil : currency ?? profileCurrency }

    /// Whether Save would store the same drink as for `start`. Strengths may differ by
    /// floating-point noise, and dates by seconds, which the date picker does not show.
    func isUnchanged(from start: DrinkFormValues) -> Bool {
        category == start.category
            && volumeMl == start.volumeMl
            && AlcoholStrength.comparisonKey(abv) == AlcoholStrength.comparisonKey(start.abv)
            && count == start.count
            && Self.isSameMinute(date, start.date)
            && savedName == start.savedName
            && savedNotes == start.savedNotes
            && savedPrice == start.savedPrice
            && savedCurrency == start.savedCurrency
    }

    static func isSameMinute(_ first: Date, _ second: Date) -> Bool {
        func minute(_ date: Date) -> Double { (date.timeIntervalSinceReferenceDate / 60).rounded(.down) }
        return minute(first) == minute(second)
    }
}
