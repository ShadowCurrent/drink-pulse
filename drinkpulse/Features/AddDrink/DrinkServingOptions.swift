import Foundation

/// The values the serving wheels offer, shared by Add Drink step 2 and Edit Drink (plan 0047).
enum DrinkServingOptions {
    /// The preset's servings for `unitSystem` (all of them if the unit system has none; the
    /// fine-grained custom list for `.custom`). A `keeping` volume that is not one of them is
    /// added as "Current", so a stored or recent volume is shown as itself and never snapped.
    static func volumeOptions(
        for preset: DrinkTypePreset,
        in unitSystem: UnitSystem,
        keeping volumeMl: Double?
    ) -> [DrinkTypePreset.VolumeOption] {
        var options = preset.category == .custom
            ? DrinkTypePreset.customVolumes(for: unitSystem)
            : preset.volumes(for: unitSystem)
        if options.isEmpty { options = preset.volumes }
        guard let volumeMl, !options.contains(where: { $0.volumeMl == volumeMl }) else {
            return options
        }
        options.append(.init(
            descriptor: String(localized: "editDrink.currentServing"),
            volumeMl: volumeMl,
            regions: [unitSystem]
        ))
        return options.sorted { $0.volumeMl < $1.volumeMl }
    }

    /// The preset's strength range on the user's precision grid (`stepPermille`). A `keeping`
    /// strength, rounded to 0.1 %, that is off the grid is added in order, so a past drink's
    /// strength is offered as itself.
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
        guard let kept = abv.map(roundedStrength), !grid.contains(kept) else { return grid }
        return (grid + [kept]).sorted()
    }

    /// `abv` on the preset's strength grid at the user's precision. Snaps from the given value
    /// (a stored ABV or a preset default), never from an already-snapped one.
    static func strength(_ abv: Double, for preset: DrinkTypePreset, stepPermille: Int) -> Double {
        nearest(abv, in: abvValues(for: preset, stepPermille: stepPermille))
    }

    /// The strength step 2 starts with: the prefill at 0.1 %, which `abvValues(keeping:)` offers,
    /// or the preset's default on the user's grid.
    static func startingStrength(
        prefill: Double?,
        for preset: DrinkTypePreset,
        stepPermille: Int
    ) -> Double {
        prefill.map(roundedStrength)
            ?? strength(preset.abvValues[preset.defaultABVIndex], for: preset, stepPermille: stepPermille)
    }

    /// `abv` in whole tenths of a percent, the precision the app shows and the finest it offers.
    static func permille(_ abv: Double) -> Int { Int((abv * 1000).rounded()) }

    static func roundedStrength(_ abv: Double) -> Double { Double(permille(abv)) / 1000 }

    /// The grid value closest to `abv`, or `abv` itself when the grid is empty.
    static func nearest(_ abv: Double, in values: [Double]) -> Double {
        values.min(by: { abs($0 - abv) < abs($1 - abv) }) ?? abv
    }
}
