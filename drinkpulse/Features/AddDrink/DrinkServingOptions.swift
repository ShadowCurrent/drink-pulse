import Foundation

/// The values the serving wheels offer on every drink and template form (plan 0047).
enum DrinkServingOptions {
    /// The preset's servings for `unitSystem` (all of them if the unit system has none; the
    /// fine-grained custom list for `.custom`). A `keeping` volume that is not one of them is
    /// added as "Current", so a stored or recent volume is shown as itself and never snapped.
    static func volumeOptions(
        for preset: DrinkTypePreset,
        in unitSystem: UnitSystem,
        keeping volumesMl: [Double]
    ) -> [DrinkTypePreset.VolumeOption] {
        var options = preset.category == .custom
            ? DrinkTypePreset.customVolumes(for: unitSystem)
            : preset.volumes(for: unitSystem)
        if options.isEmpty { options = preset.volumes }
        let listed = options.count
        for volumeMl in volumesMl where !options.contains(where: { $0.volumeMl == volumeMl }) {
            options.append(.init(
                descriptor: String(localized: "editDrink.currentServing"),
                volumeMl: volumeMl,
                regions: [unitSystem]
            ))
        }
        return options.count == listed ? options : options.sorted { $0.volumeMl < $1.volumeMl }
    }

    static func volumeOptions(
        for preset: DrinkTypePreset,
        in unitSystem: UnitSystem,
        keeping volumeMl: Double?
    ) -> [DrinkTypePreset.VolumeOption] {
        volumeOptions(for: preset, in: unitSystem, keeping: volumeMl.map { [$0] } ?? [])
    }

    /// The preset's strength range on the user's precision grid (`stepPermille`). The exact
    /// `keeping` strength is always one of the values, in order; it replaces a grid value that
    /// differs from it only by floating-point noise.
    static func abvValues(
        for preset: DrinkTypePreset,
        stepPermille: Int,
        keeping abv: Double? = nil
    ) -> [Double] {
        let grid = DrinkTypePreset.abvRange(
            from: permille(preset.abvMin),
            through: permille(preset.abvMax),
            step: stepPermille
        )
        guard let abv, !grid.contains(abv) else { return grid }
        let key = AlcoholStrength.comparisonKey(abv)
        return (grid.filter { AlcoholStrength.comparisonKey($0) != key } + [abv]).sorted()
    }

    /// 1 to 20. A `keeping` count that is not one of them, which an import can bring, is added in
    /// order, so a stored count is shown as itself.
    static func counts(keeping count: Int? = nil) -> [Int] {
        let offered = Array(1...20)
        guard let count, !offered.contains(count) else { return offered }
        return (offered + [count]).sorted()
    }

    /// `abv` on the preset's strength grid at the user's precision. Snaps from the given value
    /// (a preset default), never from an already-snapped one.
    static func strength(_ abv: Double, for preset: DrinkTypePreset, stepPermille: Int) -> Double {
        nearest(abv, in: abvValues(for: preset, stepPermille: stepPermille))
    }

    /// The strength step 2 starts with: the exact prefill, which `abvValues(keeping:)` offers, or
    /// the preset's default on the user's grid.
    static func startingStrength(
        prefill: Double?,
        for preset: DrinkTypePreset,
        stepPermille: Int
    ) -> Double {
        prefill
            ?? strength(preset.defaultABV, for: preset, stepPermille: stepPermille)
    }

    /// A preset's range limit in whole tenths of a percent, the finest step of the grid.
    private static func permille(_ abv: Double) -> Int { Int((abv * 1000).rounded()) }

    /// The grid value closest to `abv`, or `abv` itself when the grid is empty. A strength above
    /// 0 % never becomes 0 %: that would turn a drink with alcohol into an alcohol-free one.
    static func nearest(_ abv: Double, in values: [Double]) -> Double {
        let hasAlcohol = LowAlcoholChoice(abv: abv) != .zero
        return values
            .filter { !hasAlcohol || LowAlcoholChoice(abv: $0) != .zero }
            .min(by: { abs($0 - abv) < abs($1 - abv) }) ?? abv
    }
}
