import Foundation

extension DrinkFormValues {
    /// Stores the form of Edit Drink in `event`. A field that counts as unchanged since `start`
    /// keeps its stored value, because the form shows less than the store holds: the date picker
    /// has no seconds, and the price text has six digits at most.
    func write(to event: ConsumptionEvent, startingFrom start: DrinkFormValues, icon: String) {
        event.category = category
        event.icon = icon
        event.volumeMl = EditEventView.volumeToPersist(selected: volumeMl, original: start.volumeMl)
        event.quantity = count
        if AlcoholStrength.comparisonKey(abv) != AlcoholStrength.comparisonKey(start.abv) { event.abv = abv }
        if !Self.isSameMinute(date, start.date) { event.consumptionDate = date }
        // The form shows an unusable stored price as an empty field, so Save removes it.
        if savedPrice != start.savedPrice || PriceLimits.isUnusable(event.price) { event.price = savedPrice }
        event.priceCurrency = savedCurrency
        if savedName != start.savedName { event.customName = savedName }
        if savedNotes != start.savedNotes { event.notes = savedNotes }
    }
}
