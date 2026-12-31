import Foundation
import Observation

/// What the user entered in the open Add Drink sheet. The sheet owns it, in memory only, until it
/// closes, so going back from step 2 to the list loses nothing.
///
/// A visit is one opened form. The fields the user changed become `picks`:
/// - The same type, the same type with the same searched name, or the same entry (a template,
///   or a Recent or history row) again shows the last visit as it was. Its switch "Save as Template" is
///   kept too; on any other form it starts off.
/// - Another type takes its own defaults plus every pick.
/// - A type for a searched name does the same, but shows the searched phrase or the name the user
///   corrected that phrase to. A name typed anywhere else stays in the draft and is not shown.
/// - Another entry wins with its volume, strength and name; the other picks stay. A template also wins
///   with its price, currency and notes, filled in or empty.
///
/// What a template brings never leaves its form. A price or note the user changed there follows to other
/// forms, the price in the currency it was typed in. When that price is deleted, the template's currency
/// goes too, and the currency the user picked last or that of the profile applies. A currency picked for
/// the template's own price follows alone, unless a typed price has its own. A template form removes or
/// replaces its own picks only: clearing a field removes one it opened with, a new value replaces it.
///
/// An entry wins only on its own form. Beer at 12 %, then an entry, then Beer shows 12 % again,
/// and a strength changed on the entry is the newest pick and follows to other types. That is why
/// an untouched entry form can still have changes: a pick it does not show would be lost. The same
/// holds for a name on the form of a searched phrase, and for a price or note on a template form. A
/// currency alone is no change, because it is stored only with a price.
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
        struct Sourced<Value> {
            /// What the form started from on which the user picked the value.
            let source: DrinkFormSource
            let value: Value
        }

        struct Strength {
            let abv: Double
            /// What a second tap on a "Low or No Alcohol" capsule brings back. It belongs to the
            /// strength and ends with it.
            let lastNormalABV: Double?
        }

        struct DatePick {
            let date: Date
            /// The starting date of the form the date was picked on. Putting it back is no change,
            /// although a later form starts with a later date.
            let start: Date
        }

        struct Price {
            let text: String
            /// The price that Save would store; `nil` for a currency alone and for a text that is no price.
            let amount: Double?
            /// The currency the text was entered in; `nil` follows the profile.
            let currency: String?
            /// The currency the user picked last, which stays when the price is deleted. It differs from
            /// `currency` when that is the one of a template.
            let pickedCurrency: String?
        }

        /// The newest last, at most one for all types and phrases and one per entry.
        var volumes: [Sourced<Double>] = []
        var strengths: [Sourced<Strength>] = []
        /// The newest last, at most one for all types, one per phrase and one per entry.
        var names: [Sourced<String>] = []
        var count: Int?
        var date: DatePick?
        /// The newest last, at most one for all other forms and one per template.
        var notes: [Sourced<String>] = []
        var prices: [Sourced<Price>] = []
    }

    /// The switch "Save as Template" of the open form. Not a change to ask about: it stores nothing
    /// that is not on the form.
    var savesTemplate = false

    private var visit: Visit?
    /// The picks of all visits before the current one.
    private var picks = Picks()

    /// Whether closing the sheet would lose something. Every pick but count and date, which are visible
    /// on every form, counts also when the current form does not show it.
    var hasChanges: Bool {
        guard let visit else { return false }
        guard visit.values.isUnchanged(from: visit.baseline) else { return true }
        let picks = foldedPicks()
        return !picks.volumes.isEmpty || !picks.strengths.isEmpty
            || (picks.names + picks.notes).contains { DrinkIdentity.trimmedName($0.value) != nil }
            || picks.prices.contains { $0.value.amount != nil }
    }

    /// Starts a visit with the form's own starting values and returns the values to show.
    func open(_ start: DrinkFormValues, source: DrinkFormSource) -> DrinkFormValues {
        picks = foldedPicks()
        let values: DrinkFormValues
        if let visit, visit.isSameForm(start.category, source) {
            values = lastValues(of: visit, startingFrom: start)
        } else {
            values = applyPicks(to: start, source: source)
            savesTemplate = false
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

    private func lastValues(of visit: Visit, startingFrom start: DrinkFormValues) -> DrinkFormValues {
        var values = visit.values
        values.profileCurrency = start.profileCurrency
        if DrinkFormValues.isSameMinute(values.date, visit.baseline.date) { values.date = start.date }
        // The form still shows a template's currency after its price was deleted there; the pick does not.
        if visit.source.template == nil { values.currency = picks.prices.last?.value.currency ?? start.currency }
        return values
    }

    private func applyPicks(to start: DrinkFormValues, source: DrinkFormSource) -> DrinkFormValues {
        var values = start
        values.count = picks.count ?? start.count
        values.date = picks.date?.date ?? start.date
        if source.template == nil {
            values.notes = picks.notes.last?.value ?? start.notes
            values.priceText = picks.prices.last?.value.text ?? start.priceText
            values.currency = picks.prices.last?.value.currency ?? start.currency
        }
        if source.prefill == nil {
            values.volumeMl = picks.volumes.last?.value ?? start.volumeMl
            values.abv = picks.strengths.last?.value.abv ?? start.abv
            values.lastNormalABV = picks.strengths.last?.value.lastNormalABV
        }
        switch source {
        case .type:
            values.customName = picks.names.last?.value ?? start.customName
        case .searchedName:
            values.customName = picks.names.last { $0.source == source }?.value ?? start.customName
        case .pastDrink, .template:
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

        if values.volumeMl != opened.volumeMl {
            Self.replaceServing(
                &picks.volumes, of: visit.source, with: values.volumeMl == baseline.volumeMl ? nil : values.volumeMl)
        }
        Self.foldStrength(of: visit, into: &picks)
        if values.savedName != opened.savedName { Self.foldName(of: visit, into: &picks) }
        if values.count != opened.count { picks.count = values.count == baseline.count ? nil : values.count }
        Self.foldNotes(of: visit, into: &picks)
        Self.foldPrice(of: visit, into: &picks)
        if !DrinkFormValues.isSameMinute(values.date, opened.date) {
            picks.date = DrinkFormValues.isSameMinute(values.date, baseline.date)
                ? nil : .init(date: values.date, start: baseline.date)
        }
        return picks
    }

    private static func foldStrength(of visit: Visit, into picks: inout Picks) {
        let (values, opened, baseline) = (visit.values, visit.opened, visit.baseline)
        func isBaseline(_ abv: Double) -> Bool {
            AlcoholStrength.comparisonKey(abv) == AlcoholStrength.comparisonKey(baseline.abv)
        }
        let isPutBack = isBaseline(values.abv)
        // A strength turned away and back is no change, but it leaves a new remembered one behind.
        let isRememberedChanged = values.lastNormalABV != opened.lastNormalABV
        guard values.abv != opened.abv || (isRememberedChanged && !isPutBack) else { return }
        // The form's own strength is not the user's, so other types bring back theirs instead.
        let isOwn = isRememberedChanged && values.lastNormalABV.map(isBaseline) == true
        replaceServing(
            &picks.strengths, of: visit.source,
            with: isPutBack ? nil : .init(abv: values.abv, lastNormalABV: isOwn ? nil : values.lastNormalABV))
    }

    /// Replaces the volume or strength pick of a form; `nil` when it was put back. Types and
    /// phrases show the newest pick, also one from an entry, so a change there replaces all. An
    /// entry does not show the others, so they stay.
    private static func replaceServing<Value>(
        _ picks: inout [Picks.Sourced<Value>], of source: DrinkFormSource, with value: Value?
    ) {
        picks.removeAll { source.prefill == nil || $0.source == source }
        if let value { picks.append(.init(source: source, value: value)) }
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
            picks.names.append(.init(source: .type, value: isBaseline ? "" : visit.values.customName))
        case .searchedName, .pastDrink, .template:
            // The names of other forms are not shown here, so they stay.
            picks.names.removeAll { $0.source == visit.source }
            // A cleared name is no name, so other types show the phrase or the name typed before.
            if !isBaseline, visit.values.savedName != nil {
                picks.names.append(.init(source: visit.source, value: visit.values.customName))
            }
        }
    }

    /// On a template only what Save would store differently is a change, so that a space added to the
    /// template's notes does not carry them to another drink.
    private static func foldNotes(of visit: Visit, into picks: inout Picks) {
        let (values, opened, baseline) = (visit.values, visit.opened, visit.baseline)
        let pick = Picks.Sourced(source: visit.source, value: values.notes)
        if visit.source.template == nil {
            guard values.notes != opened.notes else { return }
            picks.notes = values.notes == baseline.notes ? [] : [pick]
        } else if values.savedNotes != opened.savedNotes {
            let isNew = values.savedNotes != nil && values.savedNotes != baseline.savedNotes
            picks.notes.removeAll {
                $0.source == visit.source && (isNew || DrinkIdentity.trimmedName($0.value) == opened.savedNotes)
            }
            if isNew { picks.notes.append(pick) }
        }
    }

    /// Price and currency are one pick, so that 8 EUR never becomes 8 USD on another form.
    private static func foldPrice(of visit: Visit, into picks: inout Picks) {
        guard visit.source.template == nil else { return foldTemplatePrice(of: visit, into: &picks) }
        let (values, opened, baseline) = (visit.values, visit.opened, visit.baseline)
        guard values.priceText != opened.priceText || values.currency != opened.currency else { return }
        let picked = values.currency == opened.currency ? picks.prices.last?.value.pickedCurrency : values.currency
        let currency = values.savedPrice == nil ? picked : values.currency
        let isPutBack = values.priceText == baseline.priceText && currency == baseline.currency
        picks.prices = isPutBack ? [] : [.init(source: visit.source, value: .init(
            text: values.priceText, amount: values.savedPrice, currency: currency, pickedCurrency: picked))]
    }

    private static func foldTemplatePrice(of visit: Visit, into picks: inout Picks) {
        let (values, opened, baseline) = (visit.values, visit.opened, visit.baseline)
        guard values.savedPrice != opened.savedPrice || values.currency != opened.currency else { return }
        let isCurrencyPicked = values.currency != baseline.currency
        if let amount = values.savedPrice, amount != baseline.savedPrice {
            // Put back to the template's currency, the earlier pick of this form no longer counts.
            let isPutBack = !isCurrencyPicked && values.currency != opened.currency
            let earlier = picks.prices.last { !isPutBack || $0.source != visit.source }
            let picked = isCurrencyPicked ? values.currency : earlier?.value.pickedCurrency
            picks.prices.removeAll { $0.source == visit.source }
            picks.prices.append(.init(source: visit.source, value: .init(
                text: values.priceText, amount: amount, currency: values.currency, pickedCurrency: picked)))
            return
        }
        // A price that the form did not open with stays: the user has not seen it here.
        let removed = picks.prices.last {
            $0.source == visit.source && $0.value.amount != nil && $0.value.amount == opened.savedPrice
        }
        picks.prices.removeAll { $0.source == removed?.source && $0.value.amount != nil }
        guard !picks.prices.contains(where: { $0.value.amount != nil }) else { return }
        // A currency picked before the removed price outlives it, unless the currency was put back too.
        let isUntouched = values.currency == opened.currency
        let picked = isCurrencyPicked ? values.currency : isUntouched ? removed?.value.pickedCurrency : nil
        guard picked != nil || !isUntouched else { return }
        picks.prices.removeAll { $0.source == visit.source }
        if let picked {
            picks.prices.append(.init(source: visit.source, value: .init(
                text: "", amount: nil, currency: picked, pickedCurrency: picked)))
        }
    }
}
