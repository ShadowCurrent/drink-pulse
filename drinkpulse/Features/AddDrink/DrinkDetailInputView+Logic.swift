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

    /// The drink is stored once: after the first confirm the form only waits to be closed, by itself or by
    /// the OK of the alert.
    func save() {
        guard !isSaved else { return }
        isSaved = true
        let form = DrinkFormSave(
            values: formValues, source: source, savesTemplate: savesTemplate.wrappedValue,
            unitSystem: unitSystem, abvStepPermille: abvStepPermille)
        let event = form.makeEvent()
        var isComplete = true
        withMotion(reduceMotion: reduceMotion) {
            isComplete = form.insert(event, in: modelContext, save: {
                if UITestSeed.failsTemplateSave { throw CocoaError(.fileWriteUnknown) }
                try $0.save()
            })
        }
        HealthWriteHooks.write(event, in: modelContext, using: healthService)
        drinkLogged(event)
        if isComplete { dismissSheet() } else { showsTemplateFailure = true }
    }
}
