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
            density: alcoholUnit.density(for: guideline)
        )
    }

    func resolveVolumeForUnit() {
        if let nearest = DrinkMassCalculator.nearestVolumeMl(to: volumeMl, in: volumeOptions) {
            volumeMl = nearest
        }
    }

    /// A new precision keeps the prefilled strength among the options, so it stays selected; any
    /// other pick moves to the nearest option.
    func syncAbvValues() {
        let values = DrinkServingOptions.abvValues(
            for: preset, stepPermille: abvStepPermille, keeping: prefill?.abv)
        guard values != abvValues else { return }
        abvValues = values
        abvValue = DrinkServingOptions.nearest(abvValue, in: values)
    }

    var parsedPrice: Double? {
        let normalized = priceText.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    func save() {
        let trimmedNotes = notesText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCustomName = customNameText.trimmingCharacters(in: .whitespacesAndNewlines)
        let event = ConsumptionEvent(
            consumptionDate: date,
            volumeMl: selectedVolumeMl,
            abv: selectedABV,
            quantity: count,
            enteredUnit: unitSystem,
            category: preset.category,
            icon: preset.icon,
            customName: trimmedCustomName.isEmpty ? nil : trimmedCustomName,
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes,
            price: parsedPrice,
            priceCurrency: parsedPrice == nil ? nil : priceCurrency
        )
        withMotion(reduceMotion: reduceMotion) {
            modelContext.insert(event)
            RecordDeduplicator.ensureUniqueIdentity(event, in: modelContext)
        }
        HealthWriteHooks.write(event, in: modelContext, using: healthService)
        drinkLogged(event)
        dismissSheet()
    }
}
