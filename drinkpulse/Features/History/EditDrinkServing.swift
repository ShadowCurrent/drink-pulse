import Foundation

/// The type, volume and strength on the Edit Drink form, and the options its wheels offer. It
/// starts with exactly the stored values, so an untouched value is saved as it was.
struct EditDrinkServing: Equatable {
    private(set) var category: DrinkCategory
    private(set) var icon: String
    var volumeMl: Double
    /// Offered as "Current" when the type has no such serving.
    private(set) var keptVolumeMl: Double
    var abv: Double
    /// Stays an option while the form is open, also after another pick.
    private let storedABV: Double

    init(event: ConsumptionEvent) {
        category = event.category
        icon = event.icon
        volumeMl = event.volumeMl
        keptVolumeMl = event.volumeMl
        abv = event.abv
        storedABV = event.abv
    }

    var preset: DrinkTypePreset { DrinkTypePreset.preset(for: category) }

    func volumeOptions(in unitSystem: UnitSystem) -> [DrinkTypePreset.VolumeOption] {
        DrinkServingOptions.volumeOptions(for: preset, in: unitSystem, keeping: keptVolumeMl)
    }

    func abvValues(stepPermille: Int) -> [Double] {
        DrinkServingOptions.abvValues(for: preset, stepPermille: stepPermille, keeping: storedABV)
    }

    /// Changes only the type and its icon. The selected volume is kept as an option, because the
    /// new type may not have it; every type has the same strength range.
    mutating func changeType(to newCategory: DrinkCategory) {
        guard newCategory != category else { return }
        category = newCategory
        icon = preset.icon
        keptVolumeMl = volumeMl
    }

    /// After a precision change the stored strength stays selected; another pick moves to the
    /// nearest option.
    mutating func applyPrecision(stepPermille: Int) {
        abv = DrinkServingOptions.nearest(abv, in: abvValues(stepPermille: stepPermille))
    }
}
