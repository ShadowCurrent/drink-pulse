import Foundation

extension DrinkFormValues {
    /// The values step 2 starts with, before the draft adds what the user changed: the type's
    /// defaults for the user's settings, the exact volume and strength of a past drink, or all values of a
    /// template, with the type's defaults for what is damaged there.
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
            customName: source.startingName, notes: source.startingNotes, priceText: source.startingPriceText,
            currency: source.startingCurrency, profileCurrency: profileCurrency
        )
    }
}
