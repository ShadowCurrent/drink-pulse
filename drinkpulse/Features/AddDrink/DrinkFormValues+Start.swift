import Foundation

extension DrinkFormValues {
    /// The values step 2 starts with, before the draft adds what the user changed: the type's
    /// defaults for the user's settings, or the exact volume and strength of a past drink.
    static func start(
        preset: DrinkTypePreset, source: DrinkFormSource, unitSystem: UnitSystem,
        abvStepPermille: Int, profileCurrency: String, now: Date
    ) -> DrinkFormValues {
        DrinkFormValues(
            category: preset.category,
            volumeMl: source.prefill?.volumeMl ?? preset.defaultVolumeMl(for: unitSystem),
            abv: DrinkServingOptions.startingStrength(
                prefill: source.prefill?.abv, for: preset, stepPermille: abvStepPermille),
            lastNormalABV: nil, count: 1, date: now,
            customName: source.startingName, notes: "", priceText: "",
            currency: nil, profileCurrency: profileCurrency
        )
    }
}
