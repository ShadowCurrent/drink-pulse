import Foundation
import Observation

/// What the user entered in the open Add Drink sheet. The sheet owns it, in memory only, until it
/// closes, so going back from step 2 to the list loses nothing.
///
/// A visit is one opened form. The fields the user changed become `picks`:
/// - The same type or the same entry (a Recent or history row) again shows the last visit as it was.
/// - Another type takes its own defaults plus every pick.
/// - Another entry wins with its volume, strength and name; the other picks stay.
///
/// An entry wins only on its own form. Beer at 12 %, then an entry, then Beer shows 12 % again,
/// and a strength changed on the entry is the newest pick and follows to other types. That is why
/// an untouched entry form can still have changes: a pick it does not show would be lost.
@Observable @MainActor
final class AddDrinkDraft {
    private struct Visit {
        /// The form's own starting values, which a changed field is compared with.
        let baseline: DrinkFormValues
        /// What the form showed first: the starting values with the picks in them.
        let opened: DrinkFormValues
        let prefill: DrinkPrefill?
        var values: DrinkFormValues

        func isSameSource(_ category: DrinkCategory, _ prefill: DrinkPrefill?) -> Bool {
            baseline.category == category && self.prefill == prefill
        }
    }

    /// The user's own values; `nil` for a field the user did not change.
    private struct Picks {
        struct DatePick {
            let date: Date
            /// The starting date of the form the date was picked on. Putting it back is no change,
            /// although a later form starts with a later date.
            let start: Date
        }

        var volumeMl: Double?
        var abv: Double?
        var lastNormalABV: Double?
        var customName: String?
        var count: Int?
        var date: DatePick?
        var notes: String?
        var priceText: String?
        var currency: String?
    }

    private var visit: Visit?
    /// The picks of all visits before the current one.
    private var picks = Picks()

    /// Whether closing the sheet would lose something. Volume, strength and name picks count also
    /// when the current form does not show them; the other picks are visible on every form.
    var hasChanges: Bool {
        guard let visit else { return false }
        guard visit.values.isUnchanged(from: visit.baseline) else { return true }
        let picks = foldedPicks()
        return picks.volumeMl != nil || picks.abv != nil || RecentDrinks.trimmedName(picks.customName) != nil
    }

    /// Starts a visit with the form's own starting values and returns the values to show.
    func open(_ start: DrinkFormValues, prefill: DrinkPrefill?) -> DrinkFormValues {
        picks = foldedPicks()
        let values: DrinkFormValues
        if let visit, visit.isSameSource(start.category, prefill) {
            values = Self.values(of: visit, startingFrom: start)
        } else {
            values = applyPicks(to: start, isPlainType: prefill == nil)
        }
        var baseline = start
        if let date = picks.date { baseline.date = date.start }
        visit = Visit(baseline: baseline, opened: values, prefill: prefill, values: values)
        return values
    }

    /// Call with the form's values after every change.
    func update(_ values: DrinkFormValues) {
        visit?.values = values
    }

    private static func values(of visit: Visit, startingFrom start: DrinkFormValues) -> DrinkFormValues {
        var values = visit.values
        values.profileCurrency = start.profileCurrency
        if DrinkFormValues.isSameMinute(values.date, visit.baseline.date) { values.date = start.date }
        return values
    }

    private func applyPicks(to start: DrinkFormValues, isPlainType: Bool) -> DrinkFormValues {
        var values = start
        values.count = picks.count ?? start.count
        values.date = picks.date?.date ?? start.date
        values.notes = picks.notes ?? start.notes
        values.priceText = picks.priceText ?? start.priceText
        values.currency = picks.currency ?? start.currency
        if isPlainType {
            values.volumeMl = picks.volumeMl ?? start.volumeMl
            values.abv = picks.abv ?? start.abv
            values.lastNormalABV = picks.lastNormalABV
            values.customName = picks.customName ?? start.customName
        }
        return values
    }

    /// The picks with the current visit added. A field still as it was opened keeps its earlier
    /// pick, also when that equals the form's own starting value; a field put back to the starting
    /// value is no pick any more.
    private func foldedPicks() -> Picks {
        guard let visit else { return picks }
        let (values, opened, baseline) = (visit.values, visit.opened, visit.baseline)
        var picks = picks

        func fold<Value: Equatable>(
            _ pick: WritableKeyPath<Picks, Value?>, _ value: Value?, opened: Value?, isBaseline: Bool
        ) {
            if value != opened { picks[keyPath: pick] = isBaseline ? nil : value }
        }
        func isBaselineStrength(_ abv: Double) -> Bool {
            AlcoholStrength.comparisonKey(abv) == AlcoholStrength.comparisonKey(baseline.abv)
        }

        fold(\.volumeMl, values.volumeMl, opened: opened.volumeMl,
             isBaseline: values.volumeMl == baseline.volumeMl)
        fold(\.abv, values.abv, opened: opened.abv, isBaseline: isBaselineStrength(values.abv))
        fold(\.lastNormalABV, values.lastNormalABV, opened: opened.lastNormalABV,
             isBaseline: isBaselineStrength(values.lastNormalABV ?? baseline.abv))
        // The remembered strength belongs to a strength pick and ends with it.
        if picks.abv == nil { picks.lastNormalABV = nil }
        fold(\.customName, values.customName, opened: opened.customName,
             isBaseline: values.savedName == baseline.savedName)
        fold(\.count, values.count, opened: opened.count, isBaseline: values.count == baseline.count)
        fold(\.notes, values.notes, opened: opened.notes, isBaseline: values.notes == baseline.notes)
        fold(\.priceText, values.priceText, opened: opened.priceText,
             isBaseline: values.priceText == baseline.priceText)
        fold(\.currency, values.currency, opened: opened.currency,
             isBaseline: values.currency == baseline.currency)
        if !DrinkFormValues.isSameMinute(values.date, opened.date) {
            picks.date = DrinkFormValues.isSameMinute(values.date, baseline.date)
                ? nil : .init(date: values.date, start: baseline.date)
        }
        return picks
    }
}
