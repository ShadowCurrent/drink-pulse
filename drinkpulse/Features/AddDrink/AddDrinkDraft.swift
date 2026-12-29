import Foundation
import Observation

/// What the user entered in the open Add Drink sheet. The sheet owns it, in memory only, until it
/// closes, so going back from step 2 to the list loses nothing.
///
/// A visit is one opened form. The fields the user changed become `picks`:
/// - The same type, the same type with the same searched name, or the same entry (a Recent or
///   history row) again shows the last visit as it was.
/// - Another type takes its own defaults plus every pick.
/// - A type for a searched name does the same, but shows the searched phrase or the name the user
///   corrected that phrase to. A name typed anywhere else stays in the draft and is not shown.
/// - Another entry wins with its volume, strength and name; the other picks stay.
///
/// An entry wins only on its own form. Beer at 12 %, then an entry, then Beer shows 12 % again,
/// and a strength changed on the entry is the newest pick and follows to other types. That is why
/// an untouched entry form can still have changes: a pick it does not show would be lost. The same
/// holds for a name on the form of a searched phrase.
@Observable @MainActor
final class AddDrinkDraft {
    private struct Visit {
        /// The form's own starting values, which a changed field is compared with.
        let baseline: DrinkFormValues
        /// What the form showed first: the starting values with the picks in them.
        let opened: DrinkFormValues
        let source: DrinkFormSource
        var values: DrinkFormValues

        func isSameForm(_ category: DrinkCategory, _ source: DrinkFormSource) -> Bool {
            baseline.category == category && self.source == source
        }
    }

    /// The user's own values; `nil` for a field the user did not change.
    private struct Picks {
        struct NamePick {
            /// What the form started from on which the name was typed.
            let source: DrinkFormSource
            let name: String
        }

        struct DatePick {
            let date: Date
            /// The starting date of the form the date was picked on. Putting it back is no change,
            /// although a later form starts with a later date.
            let start: Date
        }

        var volumeMl: Double?
        var abv: Double?
        var lastNormalABV: Double?
        /// The newest last, at most one for all types, one per phrase and one per entry.
        var names: [NamePick] = []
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
        return picks.volumeMl != nil || picks.abv != nil
            || picks.names.contains { RecentDrinks.trimmedName($0.name) != nil }
    }

    /// Starts a visit with the form's own starting values and returns the values to show.
    func open(_ start: DrinkFormValues, source: DrinkFormSource) -> DrinkFormValues {
        picks = foldedPicks()
        let values: DrinkFormValues
        if let visit, visit.isSameForm(start.category, source) {
            values = Self.values(of: visit, startingFrom: start)
        } else {
            values = applyPicks(to: start, source: source)
        }
        var baseline = start
        if let date = picks.date { baseline.date = date.start }
        visit = Visit(baseline: baseline, opened: values, source: source, values: values)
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

    private func applyPicks(to start: DrinkFormValues, source: DrinkFormSource) -> DrinkFormValues {
        var values = start
        values.count = picks.count ?? start.count
        values.date = picks.date?.date ?? start.date
        values.notes = picks.notes ?? start.notes
        values.priceText = picks.priceText ?? start.priceText
        values.currency = picks.currency ?? start.currency
        if source.prefill == nil {
            values.volumeMl = picks.volumeMl ?? start.volumeMl
            values.abv = picks.abv ?? start.abv
            values.lastNormalABV = picks.lastNormalABV
        }
        switch source {
        case .type:
            values.customName = picks.names.last?.name ?? start.customName
        case .searchedName:
            values.customName = picks.names.last { $0.source == source }?.name ?? start.customName
        case .pastDrink:
            break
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
        if values.savedName != opened.savedName { Self.foldName(of: visit, into: &picks) }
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

    /// Replaces the name pick of the visit's form. Call only when the name to save has changed: a
    /// space more or less is no change.
    private static func foldName(of visit: Visit, into picks: inout Picks) {
        let isBaseline = visit.values.savedName == visit.baseline.savedName
        switch visit.source {
        case .type:
            // A type shows the newest name, also one typed on an entry, so a change here replaces both.
            picks.names.removeAll { $0.source == .type || $0.source.prefill != nil }
            // A cleared name is kept as an empty one, so that an older correction does not show up
            // on the next type.
            picks.names.append(.init(source: .type, name: isBaseline ? "" : visit.values.customName))
        case .searchedName, .pastDrink:
            // The names of other forms are not shown here, so they stay.
            picks.names.removeAll { $0.source == visit.source }
            // A cleared name is no name, so other types show the phrase or the name typed before.
            if !isBaseline, visit.values.savedName != nil {
                picks.names.append(.init(source: visit.source, name: visit.values.customName))
            }
        }
    }
}
