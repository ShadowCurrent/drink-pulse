import Foundation
import SwiftData
import SwiftUI

// MARK: - Pure math helpers (unit-testable without SwiftUI)

nonisolated enum DrinkMassCalculator {
    static func massGrams(volumeMl: Double, count: Int, abv: Double, density: Double) -> Double {
        volumeMl * Double(count) * abv * density
    }

    static func nearestVolumeMl(to target: Double, in options: [DrinkTypePreset.VolumeOption]) -> Double? {
        options.min(by: { abs($0.volumeMl - target) < abs($1.volumeMl - target) })?.volumeMl
    }
}

// MARK: - DrinkDetailInputView non-trivial logic

extension DrinkDetailInputView {

    var previewMassGrams: Double {
        DrinkMassCalculator.massGrams(
            volumeMl: selectedVolumeMl,
            count: count,
            abv: selectedABV,
            density: display.density
        )
    }

    func resolveVolumeForUnit() {
        if let nearest = DrinkMassCalculator.nearestVolumeMl(to: volumeMl, in: volumeOptions) {
            volumeMl = nearest
        }
    }

    /// A new precision keeps the strength the form opened with among the options, so it stays
    /// selected; any other pick moves to the nearest option.
    func syncAbvValues() {
        let values = DrinkServingOptions.abvValues(
            for: preset, stepPermille: abvStepPermille, keeping: keptABV)
        guard values != abvValues else { return }
        abvValues = values
        abvValue = DrinkServingOptions.nearest(abvValue, in: values)
    }

    func save() {
        let form = DrinkFormSave(
            values: formValues, source: source, savesTemplate: savesTemplate.wrappedValue,
            unitSystem: unitSystem, abvStepPermille: abvStepPermille)
        let event = form.makeEvent()
        withMotion(reduceMotion: reduceMotion) {
            form.insert(event, in: modelContext)
        }
        HealthWriteHooks.write(event, in: modelContext, using: healthService)
        drinkLogged(event)
        dismissSheet()
    }
}
