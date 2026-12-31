import Foundation

/// The type, volume and strength on the Edit Drink form, and the options its wheels offer. It
/// starts with exactly the stored values, so an untouched value is saved as it was.
struct EditDrinkServing: Equatable {
    private(set) var category: DrinkCategory
    private(set) var icon: String
    var volumeMl: Double
    /// The volume selected when the type was chosen. Offered as "Current" when the type has no
    /// such serving.
    private(set) var keptVolumeMl: Double
    var abv: Double
    private let storedCategory: DrinkCategory
    private let storedIcon: String
    /// Offered next to the kept volume on the stored type.
    private let storedVolumeMl: Double
    /// Stays an option while the form is open, also after another pick.
    private let storedABV: Double

    init(event: ConsumptionEvent) {
        category = event.category
        icon = event.icon
        volumeMl = event.volumeMl
        keptVolumeMl = event.volumeMl
        abv = event.abv
        storedCategory = event.category
        storedIcon = event.icon
        storedVolumeMl = event.volumeMl
        storedABV = event.abv
    }

    var preset: DrinkTypePreset { DrinkTypePreset.preset(for: category) }

    /// The icon in the type row. A blank one, which only an import can bring, shows as the type's and
    /// stays stored as it is.
    var shownIcon: String { DrinkIdentity.trimmedName(icon) == nil ? preset.icon : icon }

    func volumeOptions(in unitSystem: UnitSystem) -> [DrinkTypePreset.VolumeOption] {
        let kept = category == storedCategory ? [keptVolumeMl, storedVolumeMl] : [keptVolumeMl]
        return DrinkServingOptions.volumeOptions(for: preset, in: unitSystem, keeping: kept)
    }

    func abvValues(stepPermille: Int) -> [Double] {
        DrinkServingOptions.abvValues(for: preset, stepPermille: stepPermille, keeping: storedABV)
    }

    /// Changes only the type and its icon. `tapped` is a row of the type list; the row of the
    /// stored type brings back the stored category (Cognac shares a row with Brandy) and icon.
    /// The selected volume is kept as an option, because the new type may not have it; every type
    /// has the same strength range.
    mutating func changeType(to tapped: DrinkCategory) {
        guard tapped != category else { return }
        if DrinkTypeGroup.pickerCategory(for: storedCategory) == tapped {
            category = storedCategory
            icon = storedIcon
        } else {
            category = tapped
            icon = preset.icon
        }
        keptVolumeMl = volumeMl
    }

    /// After a precision change the stored strength stays selected; another pick moves to the
    /// nearest option.
    mutating func applyPrecision(stepPermille: Int) {
        abv = DrinkServingOptions.nearest(abv, in: abvValues(stepPermille: stepPermille))
    }
}
