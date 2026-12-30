import Foundation

/// The values on the template form as entered, and what Save stores for them.
struct TemplateFormValues: Equatable {
    var name: String
    private(set) var category: DrinkCategory
    private(set) var icon: String
    var volumeMl: Double
    var abv: Double
    var priceText: String
    /// The stored currency or the one picked on the form; `nil` follows the profile.
    var currency: String?
    var profileCurrency: String
    var notes: String
    var isHidden: Bool

    private let start: TemplateContent
    /// The volume and strength an empty form filled in for its type. `nil` once they are the user's,
    /// as those of a drink or a saved template are from the start.
    private var filledVolumeMl: Double?
    private var filledABV: Double?
    /// False for an icon that was picked or that was not the one of its type from the start.
    private var iconFollowsType: Bool
    /// The volume at the last type change, which the new type may not list.
    private var keptVolumeMl: Double

    init(_ start: TemplateFormStart, profileCurrency: String) {
        let content = start.content
        self.start = content
        name = content.name
        category = content.category
        icon = content.icon
        volumeMl = content.volumeMl
        abv = content.abv
        priceText = DrinkPrice.text(for: content.price)
        currency = content.priceCurrency
        self.profileCurrency = profileCurrency
        notes = content.notes ?? ""
        isHidden = content.isHidden
        filledVolumeMl = start.origin == .empty ? content.volumeMl : nil
        filledABV = start.origin == .empty ? content.abv : nil
        iconFollowsType = content.icon == DrinkTypePreset.preset(for: content.category).icon
        keptVolumeMl = content.volumeMl
    }

    var preset: DrinkTypePreset { DrinkTypePreset.preset(for: category) }

    // MARK: - Type and icon

    mutating func pickIcon(_ icon: String) {
        self.icon = icon
        iconFollowsType = false
    }

    /// `tapped` is a row of the type list. The row that Cognac shares with Brandy brings back a stored
    /// Cognac, as in `EditDrinkServing`.
    mutating func changeType(to tapped: DrinkCategory, unitSystem: UnitSystem, abvStepPermille: Int) {
        guard let new = DrinkTypeSelection.apply(tapped, to: category) else { return }
        category = DrinkTypeGroup.pickerCategory(for: start.category) == new ? start.category : new
        if iconFollowsType { icon = preset.icon }

        if volumeMl == filledVolumeMl {
            volumeMl = preset.defaultVolumeMl(for: unitSystem)
            filledVolumeMl = volumeMl
        } else {
            filledVolumeMl = nil
        }
        if abv == filledABV {
            abv = DrinkServingOptions.strength(preset.defaultABV, for: preset, stepPermille: abvStepPermille)
            filledABV = abv
        } else {
            filledABV = nil
        }
        keptVolumeMl = volumeMl
    }

    // MARK: - Options of the wheels

    /// Always with the exact volume of the drink or template, so that it is never snapped.
    func volumeOptions(in unitSystem: UnitSystem) -> [DrinkTypePreset.VolumeOption] {
        let kept = category == start.category ? [keptVolumeMl, start.volumeMl] : [keptVolumeMl]
        return DrinkServingOptions.volumeOptions(for: preset, in: unitSystem, keeping: kept)
    }

    func abvValues(stepPermille: Int) -> [Double] {
        DrinkServingOptions.abvValues(for: preset, stepPermille: stepPermille, keeping: start.abv)
    }

    // MARK: - Saving

    var canSave: Bool { DrinkIdentity.trimmedName(name) != nil }

    var content: TemplateContent {
        TemplateContent(
            name: name, category: category, icon: icon, volumeMl: volumeMl, abv: abv,
            price: savedPrice, priceCurrency: currency ?? profileCurrency, notes: savedNotes, isHidden: isHidden
        ).normalized
    }

    /// Compares what Save would store. A change of the profile's currency is no change of the template.
    func isUnchanged(from other: TemplateFormValues) -> Bool {
        var other = other
        other.profileCurrency = profileCurrency
        return content == other.content
    }

    /// The field shows six digits at most, so an untouched text stands for the stored price.
    private var savedPrice: Double? {
        let entered = DrinkPrice.parse(DrinkPrice.withoutMinusSign(priceText))
        let shown = DrinkPrice.parse(DrinkPrice.text(for: start.price))
        return entered != nil && entered == shown ? start.price : entered
    }

    /// Trimmed, unless only spaces differ from the stored notes.
    private var savedNotes: String? {
        let entered = DrinkIdentity.trimmedName(notes)
        return entered == DrinkIdentity.trimmedName(start.notes) ? start.notes : entered
    }
}
